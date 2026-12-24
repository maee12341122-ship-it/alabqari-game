-- AL ABQARI | Migration 0007
-- Server-owned profile bootstrap, idempotent progress writes and safe guest claims.
-- These RPCs are callable by service_role only. Never expose service_role to a client.

create table if not exists public.guest_claim_receipts (
  id uuid primary key default gen_random_uuid(),
  parent_user_id uuid not null references auth.users(id) on delete cascade,
  player_id uuid not null references public.player_profiles(id) on delete cascade,
  claim_id uuid not null,
  imported_levels integer not null default 0 check (imported_levels >= 0),
  created_at timestamptz not null default now(),
  unique(parent_user_id, claim_id)
);

alter table public.guest_claim_receipts enable row level security;
create policy guest_claim_receipts_read_owner on public.guest_claim_receipts
for select to authenticated
using (parent_user_id = (select auth.uid()) or public.is_active_admin());
revoke insert, update, delete on public.guest_claim_receipts from anon, authenticated;
grant select on public.guest_claim_receipts to authenticated;

-- Server-issued sessions bind an online attempt to an authenticated player and level.
create table if not exists public.attempt_sessions (
  id uuid primary key default gen_random_uuid(),
  parent_user_id uuid not null references auth.users(id) on delete cascade,
  player_id uuid not null references public.player_profiles(id) on delete cascade,
  level_id uuid not null references public.game_levels(id) on delete restrict,
  content_version integer not null default 1 check (content_version > 0),
  started_at timestamptz not null default now(),
  expires_at timestamptz not null default (now() + interval '2 hours'),
  completed_at timestamptz,
  created_at timestamptz not null default now(),
  check (expires_at > started_at)
);
create index if not exists attempt_sessions_player_idx
  on public.attempt_sessions(player_id, started_at desc);
alter table public.attempt_sessions enable row level security;
revoke all on public.attempt_sessions from anon, authenticated;

-- Server-recorded daily activity drives trusted streak achievements.
create table if not exists public.player_daily_activity (
  player_id uuid not null references public.player_profiles(id) on delete cascade,
  activity_date date not null,
  created_at timestamptz not null default now(),
  primary key (player_id, activity_date)
);
create index if not exists player_daily_activity_date_idx
  on public.player_daily_activity(activity_date desc);
alter table public.player_daily_activity enable row level security;
create policy player_daily_activity_read_owner on public.player_daily_activity
for select to authenticated
using (public.owns_player(player_id) or public.is_active_admin());
revoke insert, update, delete on public.player_daily_activity from anon, authenticated;
grant select on public.player_daily_activity to authenticated;

-- Every new player gets a wallet and settings atomically.
create or replace function public.bootstrap_player_profile()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.player_settings(player_id) values (new.id)
  on conflict (player_id) do nothing;
  insert into public.parental_settings(player_id) values (new.id)
  on conflict (player_id) do nothing;
  insert into public.player_wallets(player_id) values (new.id)
  on conflict (player_id) do nothing;
  return new;
end;
$$;

drop trigger if exists player_profiles_bootstrap on public.player_profiles;
create trigger player_profiles_bootstrap
after insert on public.player_profiles
for each row execute function public.bootstrap_player_profile();

-- Backfill support for profiles that existed before this migration was applied.
insert into public.player_settings(player_id)
select p.id from public.player_profiles p
on conflict (player_id) do nothing;
insert into public.parental_settings(player_id)
select p.id from public.player_profiles p
on conflict (player_id) do nothing;
insert into public.player_wallets(player_id)
select p.id from public.player_profiles p
on conflict (player_id) do nothing;

-- Return published content only when its world and mode are also published.
drop policy if exists level_content_read_published on public.level_content;
create policy level_content_read_published on public.level_content
for select to anon, authenticated
using (
  exists (
    select 1
    from public.game_levels l
    join public.game_modes m on m.id = l.mode_id
    join public.game_worlds w on w.id = m.world_id
    where l.id = level_id
      and l.status = 'published'
      and m.status = 'published'
      and w.status = 'published'
  )
  or public.is_active_admin()
);

-- Server calculates correctness, stars and reward. The client cannot call this RPC.
create or replace function public.record_level_attempt(
  p_parent_user_id uuid,
  p_player_id uuid,
  p_level_id uuid,
  p_client_attempt_id uuid,
  p_score integer,
  p_stars smallint,
  p_completed boolean,
  p_duration_seconds integer,
  p_content_version integer,
  p_coin_reward integer,
  p_xp_reward integer
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_attempt_id uuid;
  v_existing public.level_attempts%rowtype;
  v_level public.game_levels%rowtype;
  v_balance bigint;
  v_xp_balance bigint;
  v_inserted_transaction uuid;
  v_inserted_xp_transaction uuid;
  v_was_completed boolean := false;
  v_achievements_awarded integer := 0;
  v_streak_days integer := 0;
  v_day integer;
  v_activity_date date;
  v_additional_achievements integer := 0;
begin
  if p_parent_user_id is null or p_player_id is null or p_level_id is null or p_client_attempt_id is null then
    raise exception 'missing_required_fields' using errcode = '22023';
  end if;
  if p_score < 0 or p_score > 1000000 or p_stars < 0 or p_stars > 3
     or p_duration_seconds < 0 or p_duration_seconds > 86400
     or p_coin_reward < 0 or p_coin_reward > 100
     or p_xp_reward < 0 or p_xp_reward > 500 then
    raise exception 'invalid_attempt_values' using errcode = '22023';
  end if;

  if not exists (
    select 1 from public.player_profiles p
    where p.id = p_player_id and p.parent_user_id = p_parent_user_id and p.is_active = true
  ) then
    raise exception 'player_not_owned_or_inactive' using errcode = '42501';
  end if;

  select * into v_level from public.game_levels l
  where l.id = p_level_id and l.status = 'published';
  if not found then
    raise exception 'level_not_published' using errcode = '22023';
  end if;
  if v_level.content_version <> p_content_version then
    raise exception 'content_version_mismatch' using errcode = '22023';
  end if;

  insert into public.level_attempts (
    player_id, level_id, client_attempt_id, score, stars, completed,
    duration_seconds, content_version, validation_status
  ) values (
    p_player_id, p_level_id, p_client_attempt_id, p_score, p_stars, p_completed,
    p_duration_seconds, p_content_version, 'accepted'
  ) on conflict (player_id, client_attempt_id) do nothing
  returning id into v_attempt_id;

  if v_attempt_id is null then
    select * into v_existing from public.level_attempts a
    where a.player_id = p_player_id and a.client_attempt_id = p_client_attempt_id;
    select coalesce(w.coins_balance, 0) into v_balance
    from public.player_wallets w where w.player_id = p_player_id;
    return jsonb_build_object(
      'duplicate', true,
      'attempt_id', v_existing.id,
      'score', v_existing.score,
      'stars', v_existing.stars,
      'completed', v_existing.completed,
      'coins_balance', coalesce(v_balance, 0),
      'xp_balance', (select coalesce(w.xp_balance, 0) from public.player_wallets w where w.player_id = p_player_id)
    );
  end if;

  perform 1 from public.player_wallets w where w.player_id = p_player_id for update;

  v_activity_date := timezone('UTC', now())::date;
  insert into public.player_daily_activity(player_id, activity_date)
  values (p_player_id, v_activity_date)
  on conflict (player_id, activity_date) do nothing;

  for v_day in 0..6 loop
    if exists (
      select 1 from public.player_daily_activity a
      where a.player_id = p_player_id
        and a.activity_date = v_activity_date - v_day
    ) then
      v_streak_days := v_streak_days + 1;
    else
      exit;
    end if;
  end loop;

  select coalesce(pp.completed and pp.content_version = p_content_version, false) into v_was_completed
  from public.player_progress pp
  where pp.player_id = p_player_id and pp.level_id = p_level_id
  for update;
  v_was_completed := coalesce(v_was_completed, false);

  insert into public.player_progress (
    player_id, level_id, best_score, best_stars, completed,
    attempts_count, first_completed_at, last_played_at, content_version
  ) values (
    p_player_id, p_level_id, p_score, p_stars, p_completed,
    1, case when p_completed then now() else null end, now(), p_content_version
  ) on conflict (player_id, level_id) do update set
    best_score = case when public.player_progress.content_version = excluded.content_version
      then greatest(public.player_progress.best_score, excluded.best_score) else excluded.best_score end,
    best_stars = case when public.player_progress.content_version = excluded.content_version
      then greatest(public.player_progress.best_stars, excluded.best_stars) else excluded.best_stars end,
    completed = case when public.player_progress.content_version = excluded.content_version
      then public.player_progress.completed or excluded.completed else excluded.completed end,
    attempts_count = public.player_progress.attempts_count + 1,
    first_completed_at = case when public.player_progress.content_version = excluded.content_version
      then coalesce(public.player_progress.first_completed_at, excluded.first_completed_at) else excluded.first_completed_at end,
    last_played_at = now(),
    content_version = excluded.content_version,
    updated_at = now();

  if p_completed and not v_was_completed then
    if p_coin_reward > 0 then
      insert into public.wallet_transactions (
        player_id, transaction_type, currency, amount, source, reference_id,
        idempotency_key, metadata
      ) values (
        p_player_id, 'earn', 'coins', p_coin_reward, 'level_completion',
        v_attempt_id::text, 'attempt:' || p_client_attempt_id::text || ':coins',
        jsonb_build_object('level_id', p_level_id, 'stars', p_stars)
      ) on conflict (player_id, idempotency_key) do nothing
      returning id into v_inserted_transaction;
    end if;

    if p_xp_reward > 0 then
      insert into public.wallet_transactions (
        player_id, transaction_type, currency, amount, source, reference_id,
        idempotency_key, metadata
      ) values (
        p_player_id, 'earn', 'xp', p_xp_reward, 'level_completion',
        v_attempt_id::text, 'attempt:' || p_client_attempt_id::text || ':xp',
        jsonb_build_object('level_id', p_level_id, 'stars', p_stars)
      ) on conflict (player_id, idempotency_key) do nothing
      returning id into v_inserted_xp_transaction;
    end if;

    update public.player_wallets
    set coins_balance = coins_balance + case when v_inserted_transaction is null then 0 else p_coin_reward end,
        xp_balance = xp_balance + case when v_inserted_xp_transaction is null then 0 else p_xp_reward end,
        updated_at = now()
    where player_id = p_player_id;

    -- Unlock achievements from trusted server records, not client-supplied counters.
    insert into public.player_achievements(player_id, achievement_id)
    select p_player_id, a.id
    from public.achievements a
    where a.status = 'published'
      and (
        (a.code = 'first_level' and (select count(*) from public.player_progress pp where pp.player_id = p_player_id and pp.completed) >= 1)
        or (a.code = 'five_levels' and (select count(*) from public.player_progress pp where pp.player_id = p_player_id and pp.completed) >= 5)
        or (a.code = 'ten_levels' and (select count(*) from public.player_progress pp where pp.player_id = p_player_id and pp.completed) >= 10)
        or (a.code = 'twenty_five' and (select count(*) from public.player_progress pp where pp.player_id = p_player_id and pp.completed) >= 25)
        or (a.code = 'fifty_levels' and (select count(*) from public.player_progress pp where pp.player_id = p_player_id and pp.completed) >= 50)
        or (a.code = 'all_memory' and not exists (
          select 1 from public.game_levels l join public.game_modes m on m.id = l.mode_id
          where m.mode_key = 'memory' and l.status = 'published'
            and not exists (select 1 from public.player_progress pp where pp.player_id = p_player_id and pp.level_id = l.id and pp.completed)
        ))
        or (a.code = 'all_math' and not exists (
          select 1 from public.game_levels l join public.game_modes m on m.id = l.mode_id
          where m.mode_key = 'math' and l.status = 'published'
            and not exists (select 1 from public.player_progress pp where pp.player_id = p_player_id and pp.level_id = l.id and pp.completed)
        ))
        or (a.code = 'all_logic' and not exists (
          select 1 from public.game_levels l join public.game_modes m on m.id = l.mode_id
          where m.mode_key = 'logic' and l.status = 'published'
            and not exists (select 1 from public.player_progress pp where pp.player_id = p_player_id and pp.level_id = l.id and pp.completed)
        ))
        or (a.code = 'all_words' and not exists (
          select 1 from public.game_levels l join public.game_modes m on m.id = l.mode_id
          where m.mode_key = 'words' and l.status = 'published'
            and not exists (select 1 from public.player_progress pp where pp.player_id = p_player_id and pp.level_id = l.id and pp.completed)
        ))
        or (a.code = 'three_stars' and exists (select 1 from public.player_progress pp where pp.player_id = p_player_id and pp.best_stars = 3))
        or (a.code = 'perfect_memory' and exists (
          select 1 from public.level_attempts la join public.game_levels l on l.id = la.level_id
          join public.game_modes m on m.id = l.mode_id
          where la.player_id = p_player_id and la.completed and la.stars = 3 and m.mode_key = 'memory'
        ))
        or (a.code = 'math_master' and (select count(*) from public.player_progress pp join public.game_levels l on l.id = pp.level_id join public.game_modes m on m.id = l.mode_id where pp.player_id = p_player_id and pp.completed and m.mode_key = 'math') >= 10)
        or (a.code = 'word_builder' and (select count(*) from public.player_progress pp join public.game_levels l on l.id = pp.level_id join public.game_modes m on m.id = l.mode_id where pp.player_id = p_player_id and pp.completed and m.mode_key = 'words') >= 10)
      )
    on conflict (player_id, achievement_id) do nothing;
    get diagnostics v_achievements_awarded = row_count;
  end if;

  insert into public.player_achievements(player_id, achievement_id)
  select p_player_id, a.id
  from public.achievements a
  where a.status = 'published'
    and ((a.code = 'streak_3' and v_streak_days >= 3)
      or (a.code = 'streak_7' and v_streak_days >= 7))
  on conflict (player_id, achievement_id) do nothing;
  get diagnostics v_additional_achievements = row_count;
  v_achievements_awarded := v_achievements_awarded + v_additional_achievements;

  select coalesce(w.coins_balance, 0), coalesce(w.xp_balance, 0)
    into v_balance, v_xp_balance
  from public.player_wallets w where w.player_id = p_player_id;

  return jsonb_build_object(
    'duplicate', false,
    'attempt_id', v_attempt_id,
    'score', p_score,
    'stars', p_stars,
    'completed', p_completed,
    'coins_awarded', case when v_inserted_transaction is null then 0 else p_coin_reward end,
    'xp_awarded', case when v_inserted_xp_transaction is null then 0 else p_xp_reward end,
    'achievements_awarded', v_achievements_awarded,
    'coins_balance', coalesce(v_balance, 0),
    'xp_balance', coalesce(v_xp_balance, 0)
  );
end;
$$;

-- Guest import merges completion and best scores only; it never imports guest currency.
create or replace function public.claim_guest_progress(
  p_parent_user_id uuid,
  p_player_id uuid,
  p_claim_id uuid,
  p_progress jsonb
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_item jsonb;
  v_count integer := 0;
  v_level_id uuid;
  v_score integer;
  v_stars smallint;
  v_completed boolean;
  v_version integer;
  v_receipt uuid;
begin
  if p_parent_user_id is null or p_player_id is null or p_claim_id is null
     or p_progress is null or jsonb_typeof(p_progress) <> 'array'
     or jsonb_array_length(p_progress) > 500 then
    raise exception 'invalid_claim_payload' using errcode = '22023';
  end if;
  if not exists (
    select 1 from public.player_profiles p
    where p.id = p_player_id and p.parent_user_id = p_parent_user_id and p.is_active = true
  ) then
    raise exception 'player_not_owned_or_inactive' using errcode = '42501';
  end if;

  insert into public.guest_claim_receipts(parent_user_id, player_id, claim_id, imported_levels)
  values (p_parent_user_id, p_player_id, p_claim_id, 0)
  on conflict (parent_user_id, claim_id) do nothing
  returning id into v_receipt;
  if v_receipt is null then
    return jsonb_build_object('duplicate', true, 'imported_levels', 0);
  end if;

  for v_item in select value from jsonb_array_elements(p_progress)
  loop
    begin
      v_level_id := (v_item ->> 'level_id')::uuid;
      v_score := greatest(0, least(1000000, (v_item ->> 'best_score')::integer));
      v_stars := greatest(0, least(3, (v_item ->> 'best_stars')::smallint));
      v_completed := coalesce((v_item ->> 'completed')::boolean, false);
      v_version := greatest(1, (v_item ->> 'content_version')::integer);
    exception when others then
      raise exception 'invalid_claim_item' using errcode = '22023';
    end;

    if exists (
      select 1 from public.game_levels l
      join public.game_modes m on m.id = l.mode_id
      join public.game_worlds w on w.id = m.world_id
      where l.id = v_level_id and l.status = 'published'
        and m.status = 'published' and w.status = 'published'
        and l.content_version = v_version
    ) then
      insert into public.player_progress (
        player_id, level_id, best_score, best_stars, completed,
        attempts_count, first_completed_at, last_played_at, content_version
      ) values (
        p_player_id, v_level_id, v_score, v_stars, v_completed,
        0, case when v_completed then now() else null end, now(), v_version
      ) on conflict (player_id, level_id) do update set
        best_score = case when public.player_progress.content_version = excluded.content_version
          then greatest(public.player_progress.best_score, excluded.best_score) else excluded.best_score end,
        best_stars = case when public.player_progress.content_version = excluded.content_version
          then greatest(public.player_progress.best_stars, excluded.best_stars) else excluded.best_stars end,
        completed = case when public.player_progress.content_version = excluded.content_version
          then public.player_progress.completed or excluded.completed else excluded.completed end,
        first_completed_at = case when public.player_progress.content_version = excluded.content_version
          then coalesce(public.player_progress.first_completed_at, excluded.first_completed_at) else excluded.first_completed_at end,
        last_played_at = greatest(public.player_progress.last_played_at, excluded.last_played_at),
        content_version = excluded.content_version,
        updated_at = now();
      v_count := v_count + 1;
    end if;
  end loop;

  update public.guest_claim_receipts set imported_levels = v_count where id = v_receipt;
  return jsonb_build_object('duplicate', false, 'imported_levels', v_count);
end;
$$;

revoke all on function public.record_level_attempt(uuid,uuid,uuid,uuid,integer,smallint,boolean,integer,integer,integer,integer) from public, anon, authenticated;
revoke all on function public.claim_guest_progress(uuid,uuid,uuid,jsonb) from public, anon, authenticated;
grant execute on function public.record_level_attempt(uuid,uuid,uuid,uuid,integer,smallint,boolean,integer,integer,integer,integer) to service_role;
grant execute on function public.claim_guest_progress(uuid,uuid,uuid,jsonb) to service_role;

commit;
