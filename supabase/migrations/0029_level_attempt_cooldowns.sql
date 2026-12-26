-- AL ABQARI 0029: per-player/per-level failed-attempt cooldowns.
-- Additive only. Existing progress, scores, attempts, and stage IDs are untouched.
begin;

create table if not exists public.level_attempt_cooldowns (
  player_id uuid not null references public.player_profiles(id) on delete cascade,
  level_id uuid not null references public.game_levels(id) on delete cascade,
  failed_attempts smallint not null default 0 check (failed_attempts between 0 and 1),
  cooldown_until timestamptz,
  updated_at timestamptz not null default now(),
  primary key (player_id, level_id)
);

alter table public.level_attempt_cooldowns enable row level security;
revoke all on public.level_attempt_cooldowns from public, anon, authenticated;
grant all on public.level_attempt_cooldowns to service_role;

create or replace function public.get_level_attempt_cooldown(
  p_player_id uuid,
  p_level_id uuid
) returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_until timestamptz;
begin
  if p_player_id is null or p_level_id is null then
    raise exception 'invalid_attempt_guard_request' using errcode = '22023';
  end if;
  select cooldown_until into v_until
  from public.level_attempt_cooldowns
  where player_id = p_player_id and level_id = p_level_id;
  return jsonb_build_object(
    'cooldown_seconds', greatest(0, ceil(extract(epoch from (coalesce(v_until, now()) - now())))::integer),
    'cooldown_until', v_until
  );
end;
$$;

create or replace function public.record_level_attempt_failure(
  p_player_id uuid,
  p_level_id uuid
) returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_failed smallint;
  v_until timestamptz;
  v_now timestamptz := now();
begin
  if p_player_id is null or p_level_id is null then
    raise exception 'invalid_attempt_guard_request' using errcode = '22023';
  end if;
  insert into public.level_attempt_cooldowns(player_id, level_id)
  values (p_player_id, p_level_id)
  on conflict (player_id, level_id) do nothing;

  select failed_attempts, cooldown_until into v_failed, v_until
  from public.level_attempt_cooldowns
  where player_id = p_player_id and level_id = p_level_id
  for update;

  if v_until is not null and v_until > v_now then
    return jsonb_build_object(
      'cooldown_seconds', greatest(1, ceil(extract(epoch from (v_until - v_now)))::integer),
      'cooldown_until', v_until,
      'failed_attempts', 0
    );
  end if;

  if v_until is not null then v_failed := 0; end if;
  v_failed := coalesce(v_failed, 0) + 1;
  if v_failed >= 2 then
    v_until := v_now + interval '30 seconds';
    update public.level_attempt_cooldowns
       set failed_attempts = 0, cooldown_until = v_until, updated_at = v_now
     where player_id = p_player_id and level_id = p_level_id;
    return jsonb_build_object('cooldown_seconds', 30, 'cooldown_until', v_until, 'failed_attempts', 0);
  end if;

  update public.level_attempt_cooldowns
     set failed_attempts = v_failed, cooldown_until = null, updated_at = v_now
   where player_id = p_player_id and level_id = p_level_id;
  return jsonb_build_object('cooldown_seconds', 0, 'cooldown_until', null, 'failed_attempts', v_failed);
end;
$$;

create or replace function public.reset_level_attempt_failures(
  p_player_id uuid,
  p_level_id uuid
) returns void
language sql
security definer
set search_path = ''
as $$
  delete from public.level_attempt_cooldowns
  where player_id = p_player_id and level_id = p_level_id;
$$;

revoke all on function public.get_level_attempt_cooldown(uuid, uuid) from public, anon, authenticated;
revoke all on function public.record_level_attempt_failure(uuid, uuid) from public, anon, authenticated;
revoke all on function public.reset_level_attempt_failures(uuid, uuid) from public, anon, authenticated;
grant execute on function public.get_level_attempt_cooldown(uuid, uuid) to service_role;
grant execute on function public.record_level_attempt_failure(uuid, uuid) to service_role;
grant execute on function public.reset_level_attempt_failures(uuid, uuid) to service_role;

commit;
