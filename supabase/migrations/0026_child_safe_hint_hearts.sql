-- AL ABQARI 0026 - secure five-heart hint wallet and parent-approved second hint.
-- Additive migration: does not delete or rewrite existing progress, balances,
-- hint purchases, level IDs, challenge entries or player records.
begin;

create table if not exists public.player_hint_wallets (
  player_id uuid primary key references public.player_profiles(id) on delete cascade,
  hearts smallint not null default 5 check (hearts between 0 and 5),
  next_heart_at timestamptz,
  updated_at timestamptz not null default now(),
  check ((hearts = 5 and next_heart_at is null) or hearts < 5)
);

create table if not exists public.player_hint_unlocks (
  player_id uuid not null references public.player_profiles(id) on delete cascade,
  level_id uuid not null references public.game_levels(id) on delete cascade,
  hint_index smallint not null check (hint_index in (1, 2)),
  unlocked_at timestamptz not null default now(),
  primary key (player_id, level_id, hint_index)
);

alter table public.player_hint_wallets enable row level security;
alter table public.player_hint_unlocks enable row level security;

revoke all on public.player_hint_wallets, public.player_hint_unlocks
  from public, anon, authenticated;
grant select on public.player_hint_wallets, public.player_hint_unlocks to authenticated;
grant all on public.player_hint_wallets, public.player_hint_unlocks to service_role;

drop policy if exists player_hint_wallets_parent_read on public.player_hint_wallets;
create policy player_hint_wallets_parent_read on public.player_hint_wallets
  for select to authenticated
  using (exists (
    select 1 from public.player_profiles p
    where p.id = player_id and p.parent_user_id = auth.uid()
  ));

drop policy if exists player_hint_unlocks_parent_read on public.player_hint_unlocks;
create policy player_hint_unlocks_parent_read on public.player_hint_unlocks
  for select to authenticated
  using (exists (
    select 1 from public.player_profiles p
    where p.id = player_id and p.parent_user_id = auth.uid()
  ));

create or replace function public.get_hint_wallet_secure(
  p_player_id uuid
) returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_parent_id uuid := auth.uid();
  v_hearts integer;
  v_next timestamptz;
  v_now timestamptz := now();
  v_gained integer := 0;
begin
  if v_parent_id is null then
    return jsonb_build_object('ok', false, 'code', 'auth_required');
  end if;
  if p_player_id is null or not exists (
    select 1 from public.player_profiles p
    where p.id = p_player_id
      and p.parent_user_id = v_parent_id
      and p.is_active = true
  ) then
    return jsonb_build_object('ok', false, 'code', 'player_not_owned');
  end if;

  insert into public.player_hint_wallets(player_id, hearts)
  values (p_player_id, 5)
  on conflict (player_id) do nothing;

  select hearts, next_heart_at
    into v_hearts, v_next
    from public.player_hint_wallets
   where player_id = p_player_id
   for update;

  if v_hearts < 5 and v_next is not null and v_now >= v_next then
    v_gained := 1 + floor(extract(epoch from (v_now - v_next)) / 1800)::integer;
    v_hearts := least(5, v_hearts + v_gained);
    if v_hearts = 5 then
      v_next := null;
    else
      v_next := v_next + make_interval(secs => v_gained * 1800);
    end if;
  elsif v_hearts < 5 and v_next is null then
    v_next := v_now + interval '30 minutes';
  end if;

  update public.player_hint_wallets
     set hearts = v_hearts, next_heart_at = v_next, updated_at = v_now
   where player_id = p_player_id;

  return jsonb_build_object(
    'ok', true, 'hearts', v_hearts, 'next_heart_at', v_next
  );
end;
$$;

create or replace function public.unlock_first_hint_heart_secure(
  p_player_id uuid,
  p_level_id uuid
) returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_parent_id uuid := auth.uid();
  v_hearts integer;
  v_next timestamptz;
  v_now timestamptz := now();
  v_gained integer := 0;
  v_rows integer := 0;
begin
  if v_parent_id is null then
    return jsonb_build_object('ok', false, 'code', 'auth_required');
  end if;
  if p_player_id is null or p_level_id is null or not exists (
    select 1 from public.player_profiles p
    where p.id = p_player_id
      and p.parent_user_id = v_parent_id
      and p.is_active = true
  ) then
    return jsonb_build_object('ok', false, 'code', 'player_not_owned');
  end if;
  if not exists (
    select 1
    from public.game_levels l
    join public.game_modes m on m.id = l.mode_id and m.status = 'published'
    join public.game_worlds w on w.id = m.world_id and w.status = 'published'
    where l.id = p_level_id and l.status = 'published'
  ) then
    return jsonb_build_object('ok', false, 'code', 'level_not_found');
  end if;

  insert into public.player_hint_wallets(player_id, hearts)
  values (p_player_id, 5)
  on conflict (player_id) do nothing;

  select hearts, next_heart_at
    into v_hearts, v_next
    from public.player_hint_wallets
   where player_id = p_player_id
   for update;

  if v_hearts < 5 and v_next is not null and v_now >= v_next then
    v_gained := 1 + floor(extract(epoch from (v_now - v_next)) / 1800)::integer;
    v_hearts := least(5, v_hearts + v_gained);
    if v_hearts = 5 then
      v_next := null;
    else
      v_next := v_next + make_interval(secs => v_gained * 1800);
    end if;
  elsif v_hearts < 5 and v_next is null then
    v_next := v_now + interval '30 minutes';
  end if;

  if exists (
    select 1 from public.player_hint_unlocks u
    where u.player_id = p_player_id and u.level_id = p_level_id and u.hint_index = 1
  ) then
    update public.player_hint_wallets
       set hearts = v_hearts, next_heart_at = v_next, updated_at = v_now
     where player_id = p_player_id;
    return jsonb_build_object(
      'ok', true, 'already_unlocked', true,
      'hearts', v_hearts, 'next_heart_at', v_next
    );
  end if;

  if v_hearts <= 0 then
    update public.player_hint_wallets
       set hearts = v_hearts, next_heart_at = v_next, updated_at = v_now
     where player_id = p_player_id;
    return jsonb_build_object(
      'ok', false, 'code', 'no_hearts',
      'hearts', 0, 'next_heart_at', v_next
    );
  end if;

  insert into public.player_hint_unlocks(player_id, level_id, hint_index)
  values (p_player_id, p_level_id, 1)
  on conflict (player_id, level_id, hint_index) do nothing;
  get diagnostics v_rows = row_count;
  if v_rows = 0 then
    return jsonb_build_object(
      'ok', true, 'already_unlocked', true,
      'hearts', v_hearts, 'next_heart_at', v_next
    );
  end if;

  v_hearts := v_hearts - 1;
  if v_hearts = 4 and v_next is null then
    v_next := v_now + interval '30 minutes';
  end if;
  update public.player_hint_wallets
     set hearts = v_hearts, next_heart_at = v_next, updated_at = v_now
   where player_id = p_player_id;

  return jsonb_build_object(
    'ok', true, 'already_unlocked', false,
    'hearts', v_hearts, 'next_heart_at', v_next
  );
end;
$$;

create or replace function public.approve_second_hint_secure(
  p_player_id uuid,
  p_level_id uuid
) returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_parent_id uuid := auth.uid();
  v_hint text;
  v_rows integer := 0;
  v_now timestamptz := now();
  v_auth_time bigint := nullif(auth.jwt() ->> 'auth_time', '')::bigint;
begin
  if v_parent_id is null then
    return jsonb_build_object('ok', false, 'code', 'auth_required');
  end if;
  if v_auth_time is null or to_timestamp(v_auth_time) < v_now - interval '5 minutes' then
    return jsonb_build_object('ok', false, 'code', 'parent_confirmation_required');
  end if;
  if p_player_id is null or p_level_id is null or not exists (
    select 1 from public.player_profiles p
    where p.id = p_player_id
      and p.parent_user_id = v_parent_id
      and p.is_active = true
  ) then
    return jsonb_build_object('ok', false, 'code', 'player_not_owned');
  end if;
  if not exists (
    select 1 from public.game_levels l
    join public.game_modes m on m.id = l.mode_id and m.status = 'published'
    join public.game_worlds w on w.id = m.world_id and w.status = 'published'
    where l.id = p_level_id and l.status = 'published'
  ) then
    return jsonb_build_object('ok', false, 'code', 'level_not_found');
  end if;
  if not exists (
    select 1 from public.player_hint_unlocks u
    where u.player_id = p_player_id
      and u.level_id = p_level_id
      and u.hint_index = 1
  ) then
    return jsonb_build_object('ok', false, 'code', 'first_hint_required');
  end if;

  select h.hint_two into v_hint
    from public.level_hints h
   where h.level_id = p_level_id;
  if v_hint is null or length(trim(v_hint)) = 0 then
    return jsonb_build_object('ok', false, 'code', 'hint_not_found');
  end if;

  insert into public.player_hint_unlocks(player_id, level_id, hint_index)
  values (p_player_id, p_level_id, 2)
  on conflict (player_id, level_id, hint_index) do nothing;
  get diagnostics v_rows = row_count;

  return jsonb_build_object(
    'ok', true,
    'already_unlocked', v_rows = 0,
    'hint_text', v_hint
  );
end;
$$;

revoke all on function public.get_hint_wallet_secure(uuid)
  from public, anon;
grant execute on function public.get_hint_wallet_secure(uuid) to authenticated;
revoke all on function public.unlock_first_hint_heart_secure(uuid, uuid)
  from public, anon;
revoke all on function public.approve_second_hint_secure(uuid, uuid)
  from public, anon;
grant execute on function public.unlock_first_hint_heart_secure(uuid, uuid)
  to authenticated;
grant execute on function public.approve_second_hint_secure(uuid, uuid)
  to authenticated;

commit;
