-- AL ABQARI | Migration 0024
-- Multi-round tournaments with server-owned registration, round windows and scoring.

begin;

create table if not exists public.tournaments (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique check (slug ~ '^[a-z0-9][a-z0-9-]{1,59}$'),
  title_ar text not null check (length(btrim(title_ar)) between 2 and 120),
  description_ar text not null default '',
  status text not null default 'draft'
    check (status in ('draft','published','active','completed','cancelled')),
  registration_opens_at timestamptz not null,
  registration_closes_at timestamptz not null,
  starts_at timestamptz not null,
  ends_at timestamptz not null,
  max_participants integer not null default 256 check (max_participants between 2 and 10000),
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (registration_closes_at > registration_opens_at),
  check (starts_at >= registration_closes_at),
  check (ends_at > starts_at)
);

create table if not exists public.tournament_rounds (
  id uuid primary key default gen_random_uuid(),
  tournament_id uuid not null references public.tournaments(id) on delete cascade,
  round_number integer not null check (round_number between 1 and 20),
  level_id uuid not null references public.game_levels(id) on delete restrict,
  opens_at timestamptz not null,
  closes_at timestamptz not null,
  status text not null default 'scheduled'
    check (status in ('scheduled','open','closed','cancelled')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (tournament_id, round_number),
  check (closes_at > opens_at)
);

create table if not exists public.tournament_participants (
  tournament_id uuid not null references public.tournaments(id) on delete cascade,
  player_id uuid not null references public.player_profiles(id) on delete cascade,
  status text not null default 'active' check (status in ('active','withdrawn','disqualified')),
  total_score bigint not null default 0 check (total_score >= 0),
  total_stars integer not null default 0 check (total_stars >= 0),
  rounds_completed integer not null default 0 check (rounds_completed between 0 and 20),
  joined_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (tournament_id, player_id)
);

create table if not exists public.tournament_round_entries (
  id uuid primary key default gen_random_uuid(),
  tournament_id uuid not null references public.tournaments(id) on delete cascade,
  round_id uuid not null references public.tournament_rounds(id) on delete cascade,
  player_id uuid not null references public.player_profiles(id) on delete cascade,
  attempt_session_id uuid not null unique references public.attempt_sessions(id) on delete restrict,
  score integer not null check (score between 0 and 1000000),
  stars smallint not null check (stars between 0 and 3),
  duration_seconds integer not null check (duration_seconds between 0 and 86400),
  submitted_at timestamptz not null default now(),
  unique (round_id, player_id)
);

alter table public.attempt_sessions
  add column if not exists tournament_round_id uuid references public.tournament_rounds(id) on delete set null;

create index if not exists tournaments_schedule_idx
  on public.tournaments(status, starts_at, ends_at);
create index if not exists tournament_rounds_window_idx
  on public.tournament_rounds(tournament_id, status, opens_at, closes_at);
create index if not exists tournament_participants_rank_idx
  on public.tournament_participants(tournament_id, status, total_score desc, total_stars desc, joined_at asc);
create index if not exists tournament_entries_round_idx
  on public.tournament_round_entries(round_id, score desc, stars desc, duration_seconds asc);

alter table public.tournaments enable row level security;
alter table public.tournament_rounds enable row level security;
alter table public.tournament_participants enable row level security;
alter table public.tournament_round_entries enable row level security;

 drop policy if exists tournaments_public_read on public.tournaments;
create policy tournaments_public_read on public.tournaments
  for select to anon, authenticated
  using (status in ('published','active','completed') or public.is_active_admin());
drop policy if exists tournaments_admin_write on public.tournaments;
create policy tournaments_admin_write on public.tournaments
  for all to authenticated
  using (public.is_active_admin())
  with check (public.is_active_admin());

drop policy if exists tournament_rounds_public_read on public.tournament_rounds;
create policy tournament_rounds_public_read on public.tournament_rounds
  for select to anon, authenticated
  using (exists (
    select 1 from public.tournaments t
    where t.id = tournament_id and t.status in ('published','active','completed')
  ) or public.is_active_admin());
drop policy if exists tournament_rounds_admin_write on public.tournament_rounds;
create policy tournament_rounds_admin_write on public.tournament_rounds
  for all to authenticated
  using (public.is_active_admin())
  with check (public.is_active_admin());

drop policy if exists tournament_participants_owner_read on public.tournament_participants;
create policy tournament_participants_owner_read on public.tournament_participants
  for select to authenticated
  using (public.owns_player(player_id) or public.is_active_admin());
drop policy if exists tournament_entries_admin_read on public.tournament_round_entries;
create policy tournament_entries_admin_read on public.tournament_round_entries
  for select to authenticated
  using (public.is_active_admin());

revoke all on public.tournaments, public.tournament_rounds,
  public.tournament_participants, public.tournament_round_entries from anon, authenticated;
grant select on public.tournaments, public.tournament_rounds to anon, authenticated;
grant insert, update, delete on public.tournaments, public.tournament_rounds to authenticated;
grant select on public.tournament_participants to authenticated;
grant select on public.tournament_round_entries to authenticated;
grant all on public.tournaments, public.tournament_rounds,
  public.tournament_participants, public.tournament_round_entries to service_role;

create or replace function public.join_tournament(
  p_parent_user_id uuid,
  p_player_id uuid,
  p_tournament_id uuid
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_tournament public.tournaments%rowtype;
  v_existing public.tournament_participants%rowtype;
  v_count integer;
begin
  if p_parent_user_id is null or p_player_id is null or p_tournament_id is null then
    raise exception 'missing_required_fields' using errcode = '22023';
  end if;
  if not exists (
    select 1 from public.player_profiles p
    where p.id = p_player_id and p.parent_user_id = p_parent_user_id and p.is_active = true
  ) then
    raise exception 'player_not_owned_or_inactive' using errcode = '42501';
  end if;
  select * into v_tournament from public.tournaments t
    where t.id = p_tournament_id for update;
  if not found or v_tournament.status not in ('published','active') then
    raise exception 'tournament_not_open' using errcode = '22023';
  end if;
  if now() < v_tournament.registration_opens_at or now() >= v_tournament.registration_closes_at
     or now() >= v_tournament.ends_at then
    raise exception 'tournament_registration_closed' using errcode = '22023';
  end if;
  select * into v_existing from public.tournament_participants p
    where p.tournament_id = p_tournament_id and p.player_id = p_player_id;
  if found and v_existing.status = 'active' then
    return jsonb_build_object('joined', true, 'already_joined', true);
  end if;
  if found and v_existing.status = 'disqualified' then
    raise exception 'participant_disqualified' using errcode = '42501';
  end if;
  select count(*) into v_count from public.tournament_participants p
    where p.tournament_id = p_tournament_id and p.status = 'active';
  if v_count >= v_tournament.max_participants then
    raise exception 'tournament_full' using errcode = '22023';
  end if;
  insert into public.tournament_participants(tournament_id, player_id, status)
    values (p_tournament_id, p_player_id, 'active')
    on conflict (tournament_id, player_id) do update
      set status = 'active', updated_at = now()
      where public.tournament_participants.status = 'withdrawn';
  return jsonb_build_object('joined', true, 'already_joined', false);
end;
$$;
revoke all on function public.join_tournament(uuid,uuid,uuid) from public, anon, authenticated;
grant execute on function public.join_tournament(uuid,uuid,uuid) to service_role;

create or replace function public.apply_tournament_round_result()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_session public.attempt_sessions%rowtype;
  v_round public.tournament_rounds%rowtype;
  v_tournament public.tournaments%rowtype;
  v_entry_id uuid;
begin
  if new.validation_status <> 'accepted' or new.completed <> true then
    return new;
  end if;
  select * into v_session from public.attempt_sessions s
    where s.id = new.client_attempt_id;
  if not found or v_session.tournament_round_id is null
     or v_session.player_id <> new.player_id or v_session.level_id <> new.level_id then
    return new;
  end if;
  select * into v_round from public.tournament_rounds r
    where r.id = v_session.tournament_round_id for update;
  if not found or v_round.level_id <> new.level_id or v_round.status <> 'open'
     or now() < v_round.opens_at or now() >= v_round.closes_at then
    return new;
  end if;
  select * into v_tournament from public.tournaments t
    where t.id = v_round.tournament_id for update;
  if not found or v_tournament.status not in ('published','active')
     or now() < v_tournament.starts_at or now() >= v_tournament.ends_at then
    return new;
  end if;
  if not exists (
    select 1 from public.tournament_participants p
    where p.tournament_id = v_round.tournament_id and p.player_id = new.player_id and p.status = 'active'
  ) then
    return new;
  end if;
  insert into public.tournament_round_entries(
    tournament_id, round_id, player_id, attempt_session_id,
    score, stars, duration_seconds
  ) values (
    v_round.tournament_id, v_round.id, new.player_id, v_session.id,
    new.score, new.stars, coalesce(new.duration_seconds, 0)
  ) on conflict (round_id, player_id) do nothing
  returning id into v_entry_id;
  if v_entry_id is not null then
    update public.tournament_participants p
      set total_score = p.total_score + new.score,
          total_stars = p.total_stars + new.stars,
          rounds_completed = p.rounds_completed + 1,
          updated_at = now()
      where p.tournament_id = v_round.tournament_id
        and p.player_id = new.player_id and p.status = 'active';
  end if;
  return new;
end;
$$;
revoke all on function public.apply_tournament_round_result() from public, anon, authenticated;
create trigger apply_tournament_round_result_after_attempt
  after insert on public.level_attempts
  for each row execute function public.apply_tournament_round_result();

-- Enforce valid round levels and non-overlapping windows before administrators save them.
create or replace function public.validate_tournament_round()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_tournament public.tournaments%rowtype;
begin
  select * into v_tournament from public.tournaments t where t.id = new.tournament_id;
  if not found then
    raise exception 'tournament_not_found' using errcode = '23503';
  end if;
  if new.opens_at < v_tournament.starts_at or new.closes_at > v_tournament.ends_at then
    raise exception 'round_outside_tournament_window' using errcode = '22023';
  end if;
  if not exists (
    select 1 from public.game_levels l
    join public.game_modes m on m.id = l.mode_id
    join public.game_worlds w on w.id = m.world_id
    where l.id = new.level_id and l.status = 'published'
      and m.status = 'published' and w.status = 'published'
  ) then
    raise exception 'round_level_not_published' using errcode = '22023';
  end if;
  if exists (
    select 1 from public.tournament_rounds r
    where r.tournament_id = new.tournament_id
      and r.id <> coalesce(new.id, '00000000-0000-0000-0000-000000000000'::uuid)
      and r.opens_at < new.closes_at and new.opens_at < r.closes_at
      and r.status <> 'cancelled' and new.status <> 'cancelled'
  ) then
    raise exception 'tournament_round_window_overlap' using errcode = '23P01';
  end if;
  return new;
end;
$$;
revoke all on function public.validate_tournament_round() from public, anon, authenticated;
create trigger validate_tournament_round_before_write
  before insert or update on public.tournament_rounds
  for each row execute function public.validate_tournament_round();

-- A tournament cannot become visible until it has at least one valid, playable round.
create or replace function public.validate_tournament_publish()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_round_count integer;
begin
  if new.status in ('published','active') then
    select count(*) into v_round_count
    from public.tournament_rounds r
    where r.tournament_id = new.id and r.status <> 'cancelled';
    if v_round_count < 1 then
      raise exception 'tournament_requires_at_least_one_round' using errcode = '22023';
    end if;
    if exists (
      select 1 from public.tournament_rounds r
      where r.tournament_id = new.id
        and (r.opens_at < new.starts_at or r.closes_at > new.ends_at)
    ) then
      raise exception 'tournament_round_outside_schedule' using errcode = '22023';
    end if;
  end if;
  return new;
end;
$$;
revoke all on function public.validate_tournament_publish() from public, anon, authenticated;
create trigger validate_tournament_publish_before_write
  before insert or update on public.tournaments
  for each row execute function public.validate_tournament_publish();

create or replace function public.audit_tournament_change()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_row jsonb;
begin
  v_row := case when tg_op = 'DELETE' then to_jsonb(old) else to_jsonb(new) end;
  insert into public.admin_audit_logs(actor_user_id, action, entity_type, entity_id, details)
  values (auth.uid(), lower(tg_op), tg_table_name,
    coalesce(v_row ->> 'id', v_row ->> 'slug'),
    jsonb_build_object('status', v_row ->> 'status', 'round_number', v_row ->> 'round_number'));
  if tg_op = 'DELETE' then return old; end if;
  return new;
end;
$$;
revoke all on function public.audit_tournament_change() from public, anon, authenticated;
create trigger audit_tournaments after insert or update or delete on public.tournaments
  for each row execute function public.audit_tournament_change();
create trigger audit_tournament_rounds after insert or update or delete on public.tournament_rounds
  for each row execute function public.audit_tournament_change();

commit;
