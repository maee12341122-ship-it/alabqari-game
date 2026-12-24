-- AL ABQARI | Migration 0010
-- Separate offline/local completion from server-verified scores and achievements.

alter table public.player_progress
  add column if not exists server_verified boolean not null default false;

create index if not exists player_progress_verified_idx
  on public.player_progress(player_id, level_id)
  where server_verified = true and completed = true;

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

  select coalesce(pp.completed and pp.server_verified and pp.content_version = p_content_version, false) into v_was_completed
  from public.player_progress pp
  where pp.player_id = p_player_id and pp.level_id = p_level_id
  for update;
  v_was_completed := coalesce(v_was_completed, false);

  insert into public.player_progress (
    player_id, level_id, best_score, best_stars, completed,
    attempts_count, first_completed_at, last_played_at, content_version, server_verified
  ) values (
    p_player_id, p_level_id, p_score, p_stars, p_completed,
    1, case when p_completed then now() else null end, now(), p_content_version, true
  ) on conflict (player_id, level_id) do update set
    best_score = case when public.player_progress.content_version = excluded.content_version and public.player_progress.server_verified
      then greatest(public.player_progress.best_score, excluded.best_score) else excluded.best_score end,
    best_stars = case when public.player_progress.content_version = excluded.content_version and public.player_progress.server_verified
      then greatest(public.player_progress.best_stars, excluded.best_stars) else excluded.best_stars end,
    completed = case when public.player_progress.content_version = excluded.content_version
      then public.player_progress.completed or excluded.completed else excluded.completed end,
    attempts_count = public.player_progress.attempts_count + 1,
    first_completed_at = case when public.player_progress.content_version = excluded.content_version and public.player_progress.server_verified
      then coalesce(public.player_progress.first_completed_at, excluded.first_completed_at) else excluded.first_completed_at end,
    last_played_at = now(),
    content_version = excluded.content_version,
    server_verified = true,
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
        (a.code = 'first_level' and (select count(*) from public.player_progress pp join public.game_levels l on l.id = pp.level_id join public.game_modes m on m.id = l.mode_id join public.game_worlds w on w.id = m.world_id where pp.player_id = p_player_id and pp.completed and pp.server_verified and pp.content_version = l.content_version and l.status = 'published' and m.status = 'published' and w.status = 'published') >= 1)
        or (a.code = 'five_levels' and (select count(*) from public.player_progress pp join public.game_levels l on l.id = pp.level_id join public.game_modes m on m.id = l.mode_id join public.game_worlds w on w.id = m.world_id where pp.player_id = p_player_id and pp.completed and pp.server_verified and pp.content_version = l.content_version and l.status = 'published' and m.status = 'published' and w.status = 'published') >= 5)
        or (a.code = 'ten_levels' and (select count(*) from public.player_progress pp join public.game_levels l on l.id = pp.level_id join public.game_modes m on m.id = l.mode_id join public.game_worlds w on w.id = m.world_id where pp.player_id = p_player_id and pp.completed and pp.server_verified and pp.content_version = l.content_version and l.status = 'published' and m.status = 'published' and w.status = 'published') >= 10)
        or (a.code = 'twenty_five' and (select count(*) from public.player_progress pp join public.game_levels l on l.id = pp.level_id join public.game_modes m on m.id = l.mode_id join public.game_worlds w on w.id = m.world_id where pp.player_id = p_player_id and pp.completed and pp.server_verified and pp.content_version = l.content_version and l.status = 'published' and m.status = 'published' and w.status = 'published') >= 25)
        or (a.code = 'fifty_levels' and (select count(*) from public.player_progress pp join public.game_levels l on l.id = pp.level_id join public.game_modes m on m.id = l.mode_id join public.game_worlds w on w.id = m.world_id where pp.player_id = p_player_id and pp.completed and pp.server_verified and pp.content_version = l.content_version and l.status = 'published' and m.status = 'published' and w.status = 'published') >= 50)
        or (a.code = 'all_memory' and not exists (
          select 1 from public.game_levels l join public.game_modes m on m.id = l.mode_id join public.game_worlds w on w.id = m.world_id
          where m.mode_key = 'memory' and l.status = 'published' and m.status = 'published' and w.status = 'published'
            and not exists (select 1 from public.player_progress pp where pp.player_id = p_player_id and pp.level_id = l.id and pp.content_version = l.content_version and pp.completed and pp.server_verified)
        ))
        or (a.code = 'all_math' and not exists (
          select 1 from public.game_levels l join public.game_modes m on m.id = l.mode_id join public.game_worlds w on w.id = m.world_id
          where m.mode_key = 'math' and l.status = 'published' and m.status = 'published' and w.status = 'published'
            and not exists (select 1 from public.player_progress pp where pp.player_id = p_player_id and pp.level_id = l.id and pp.content_version = l.content_version and pp.completed and pp.server_verified)
        ))
        or (a.code = 'all_logic' and not exists (
          select 1 from public.game_levels l join public.game_modes m on m.id = l.mode_id join public.game_worlds w on w.id = m.world_id
          where m.mode_key = 'logic' and l.status = 'published' and m.status = 'published' and w.status = 'published'
            and not exists (select 1 from public.player_progress pp where pp.player_id = p_player_id and pp.level_id = l.id and pp.content_version = l.content_version and pp.completed and pp.server_verified)
        ))
        or (a.code = 'all_words' and not exists (
          select 1 from public.game_levels l join public.game_modes m on m.id = l.mode_id join public.game_worlds w on w.id = m.world_id
          where m.mode_key = 'words' and l.status = 'published' and m.status = 'published' and w.status = 'published'
            and not exists (select 1 from public.player_progress pp where pp.player_id = p_player_id and pp.level_id = l.id and pp.content_version = l.content_version and pp.completed and pp.server_verified)
        ))
        or (a.code = 'three_stars' and exists (select 1 from public.player_progress pp where pp.player_id = p_player_id and pp.best_stars = 3 and pp.server_verified and exists (select 1 from public.game_levels l join public.game_modes m on m.id = l.mode_id join public.game_worlds w on w.id = m.world_id where l.id = pp.level_id and pp.content_version = l.content_version and l.status = 'published' and m.status = 'published' and w.status = 'published')))
        or (a.code = 'perfect_memory' and exists (
          select 1 from public.level_attempts la join public.game_levels l on l.id = la.level_id
          join public.game_modes m on m.id = l.mode_id
          join public.game_worlds w on w.id = m.world_id
          where la.player_id = p_player_id and la.completed and la.validation_status = 'accepted' and la.stars = 3 and la.content_version = l.content_version and l.status = 'published' and m.status = 'published' and w.status = 'published' and m.mode_key = 'memory'
        ))
        or (a.code = 'math_master' and (select count(*) from public.player_progress pp join public.game_levels l on l.id = pp.level_id join public.game_modes m on m.id = l.mode_id join public.game_worlds w on w.id = m.world_id where pp.player_id = p_player_id and pp.completed and pp.server_verified and l.status = 'published' and m.status = 'published' and w.status = 'published' and pp.content_version = l.content_version and m.mode_key = 'math') >= 10)
        or (a.code = 'word_builder' and (select count(*) from public.player_progress pp join public.game_levels l on l.id = pp.level_id join public.game_modes m on m.id = l.mode_id join public.game_worlds w on w.id = m.world_id where pp.player_id = p_player_id and pp.completed and pp.server_verified and l.status = 'published' and m.status = 'published' and w.status = 'published' and pp.content_version = l.content_version and m.mode_key = 'words') >= 10)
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
        attempts_count, first_completed_at, last_played_at, content_version, server_verified
      ) values (
        p_player_id, v_level_id, 0, 0, v_completed,
        0, case when v_completed then now() else null end, now(), v_version, false
      ) on conflict (player_id, level_id) do update set
        best_score = case when public.player_progress.content_version = excluded.content_version and public.player_progress.server_verified
          then public.player_progress.best_score else 0 end,
        best_stars = case when public.player_progress.content_version = excluded.content_version and public.player_progress.server_verified
          then public.player_progress.best_stars else 0 end,
        completed = case when public.player_progress.content_version = excluded.content_version
          then public.player_progress.completed or excluded.completed else excluded.completed end,
        first_completed_at = case when public.player_progress.content_version = excluded.content_version and public.player_progress.server_verified
          then coalesce(public.player_progress.first_completed_at, excluded.first_completed_at) else excluded.first_completed_at end,
        last_played_at = greatest(public.player_progress.last_played_at, excluded.last_played_at),
        server_verified = case when public.player_progress.content_version = excluded.content_version
          then public.player_progress.server_verified else false end,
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
