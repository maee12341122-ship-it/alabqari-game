-- AL ABQARI 0033: durable idempotency for offline failed-answer events.
-- Existing cooldowns and player progress are preserved.
begin;

create table if not exists public.level_attempt_failure_events (
  request_id uuid primary key,
  player_id uuid not null references public.player_profiles(id) on delete cascade,
  level_id uuid not null references public.game_levels(id) on delete cascade,
  occurred_at timestamptz not null,
  response jsonb,
  created_at timestamptz not null default now()
);

create index if not exists level_attempt_failure_events_player_created_idx
  on public.level_attempt_failure_events(player_id, created_at desc);

alter table public.level_attempt_failure_events enable row level security;
revoke all on public.level_attempt_failure_events from public, anon, authenticated;
grant all on public.level_attempt_failure_events to service_role;

create or replace function public.record_level_attempt_failure_idempotent(
  p_request_id uuid,
  p_player_id uuid,
  p_level_id uuid,
  p_occurred_at timestamptz default null
) returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_now timestamptz := now();
  v_occurred_at timestamptz;
  v_player uuid;
  v_level uuid;
  v_response jsonb;
  v_cooldown_until timestamptz;
  v_updated_at timestamptz;
  v_failed smallint;
begin
  if p_request_id is null or p_player_id is null or p_level_id is null then
    raise exception 'invalid_attempt_guard_request' using errcode = '22023';
  end if;

  -- Never allow a client clock to move an event into the future. An offline
  -- backlog is replayed against its original time so the player does
  -- not wait an additional 30 seconds after reconnecting.
  v_occurred_at := least(coalesce(p_occurred_at, v_now), v_now);

  insert into public.level_attempt_failure_events(request_id, player_id, level_id, occurred_at)
  values (p_request_id, p_player_id, p_level_id, v_occurred_at)
  on conflict (request_id) do nothing;

  select player_id, level_id, response
    into v_player, v_level, v_response
  from public.level_attempt_failure_events
  where request_id = p_request_id
  for update;

  if v_player <> p_player_id or v_level <> p_level_id then
    raise exception 'attempt_failure_request_id_reused' using errcode = '23505';
  end if;

  if v_response is not null then
    select cooldown_until into v_cooldown_until
    from public.level_attempt_cooldowns
    where player_id = p_player_id and level_id = p_level_id;
    return jsonb_set(
      v_response,
      '{cooldown_seconds}',
      to_jsonb(greatest(0, ceil(extract(epoch from (coalesce(v_cooldown_until, v_now) - v_now)))::integer)),
      true
    );
  end if;

  insert into public.level_attempt_cooldowns(player_id, level_id)
  values (p_player_id, p_level_id)
  on conflict (player_id, level_id) do nothing;

  select failed_attempts, cooldown_until, updated_at
    into v_failed, v_cooldown_until, v_updated_at
  from public.level_attempt_cooldowns
  where player_id = p_player_id and level_id = p_level_id
  for update;

  if exists (
    select 1
    from public.attempt_sessions s
    where s.player_id = p_player_id
      and s.level_id = p_level_id
      and s.completed_at is not null
      and s.completed_at >= v_occurred_at
  ) then
    -- A correct completion supersedes delayed offline failure events from
    -- the same or an earlier play session.
    v_response := jsonb_build_object(
      'cooldown_seconds', greatest(0, ceil(extract(epoch from (coalesce(v_cooldown_until, v_now) - v_now)))::integer),
      'cooldown_until', v_cooldown_until,
      'failed_attempts', coalesce(v_failed, 0),
      'event_accepted', false
    );
  elsif v_cooldown_until is not null and v_occurred_at <= v_cooldown_until then
    -- This event occurred during a previously-established lock and must not
    -- count as another answer attempt.
    v_response := jsonb_build_object(
      'cooldown_seconds', greatest(0, ceil(extract(epoch from (coalesce(v_cooldown_until, v_now) - v_now)))::integer),
      'cooldown_until', v_cooldown_until,
      'failed_attempts', 0,
      'event_accepted', false
    );
  else
    if v_cooldown_until is not null or v_updated_at is null then
      v_failed := 0;
    end if;
    v_failed := coalesce(v_failed, 0) + 1;

    if v_failed >= 2 then
      v_cooldown_until := v_occurred_at + interval '30 seconds';
      if v_cooldown_until <= v_now then
        update public.level_attempt_cooldowns
           set failed_attempts = 0, cooldown_until = null, updated_at = v_now
         where player_id = p_player_id and level_id = p_level_id;
        v_response := jsonb_build_object(
          'cooldown_seconds', 0,
          'cooldown_until', null,
          'failed_attempts', 0,
          'event_accepted', true
        );
      else
        update public.level_attempt_cooldowns
           set failed_attempts = 0, cooldown_until = v_cooldown_until, updated_at = v_occurred_at
         where player_id = p_player_id and level_id = p_level_id;
        v_response := jsonb_build_object(
          'cooldown_seconds', ceil(extract(epoch from (v_cooldown_until - v_now)))::integer,
          'cooldown_until', v_cooldown_until,
          'failed_attempts', 0,
          'event_accepted', true
        );
      end if;
    else
      update public.level_attempt_cooldowns
         set failed_attempts = v_failed, cooldown_until = null, updated_at = v_occurred_at
       where player_id = p_player_id and level_id = p_level_id;
      v_response := jsonb_build_object(
        'cooldown_seconds', 0,
        'cooldown_until', null,
        'failed_attempts', v_failed,
        'event_accepted', true
      );
    end if;
  end if;

  update public.level_attempt_failure_events
     set response = v_response
   where request_id = p_request_id;
  return v_response;
end;
$$;

revoke all on function public.record_level_attempt_failure_idempotent(uuid, uuid, uuid, timestamptz)
  from public, anon, authenticated;
grant execute on function public.record_level_attempt_failure_idempotent(uuid, uuid, uuid, timestamptz)
  to service_role;

commit;
