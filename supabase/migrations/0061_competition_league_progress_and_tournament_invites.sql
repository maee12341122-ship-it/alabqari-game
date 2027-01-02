-- AL ABQARI | Season divisions and safe tournament invitation codes.
-- League status is derived from the server-owned monthly unique-level record.
-- Tournament codes live in a separately protected table, not in the public tournament row.

begin;

create table if not exists public.tournament_invite_codes (
  tournament_id uuid primary key references public.tournaments(id) on delete cascade,
  invite_code text not null unique,
  created_at timestamptz not null default now(),
  check (invite_code ~ '^[A-F0-9]{10}$')
);

insert into public.tournament_invite_codes(tournament_id,invite_code)
select t.id,upper(substr(replace(gen_random_uuid()::text,'-',''),1,10))
from public.tournaments t
on conflict(tournament_id) do nothing;

alter table public.tournament_invite_codes enable row level security;
revoke all on public.tournament_invite_codes from public,anon,authenticated;
grant all on public.tournament_invite_codes to service_role;

create or replace function public.create_tournament_invite_code()
returns trigger
language plpgsql
security definer
set search_path = ''
as $invite$
begin
  insert into public.tournament_invite_codes(tournament_id,invite_code)
  values(new.id,upper(substr(replace(gen_random_uuid()::text,'-',''),1,10)))
  on conflict(tournament_id) do nothing;
  return new;
end;
$invite$;
revoke all on function public.create_tournament_invite_code() from public,anon,authenticated;
drop trigger if exists create_tournament_invite_code_after_insert on public.tournaments;
create trigger create_tournament_invite_code_after_insert
after insert on public.tournaments
for each row execute function public.create_tournament_invite_code();

create or replace function public.alabqari_get_tournament_invite_code(
  p_player_id uuid,
  p_tournament_id uuid
)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_parent uuid;
  v_code text;
begin
  v_parent := public.alabqari_assert_owned_player(p_player_id);
  if p_tournament_id is null then
    raise exception 'tournament_id_required' using errcode='22023';
  end if;

  select c.invite_code into v_code
  from public.tournament_invite_codes c
  join public.tournaments t on t.id=c.tournament_id
  join public.tournament_participants p
    on p.tournament_id=t.id and p.player_id=p_player_id
  where t.id=p_tournament_id
    and p.status='active'
    and t.status in ('published','active')
    and now() < t.registration_closes_at
    and now() < t.ends_at;

  if v_code is null then
    raise exception 'tournament_invite_unavailable' using errcode='42501';
  end if;
  return v_code;
end;
$$;

create or replace function public.alabqari_join_tournament_by_code(
  p_player_id uuid,
  p_invite_code text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_parent uuid;
  v_tournament_id uuid;
begin
  v_parent := public.alabqari_assert_owned_player(p_player_id);
  if p_invite_code is null or length(trim(p_invite_code)) <> 10
     or trim(p_invite_code) !~ '^[A-Fa-f0-9]{10}$' then
    raise exception 'invalid_tournament_invite' using errcode='22023';
  end if;

  select c.tournament_id into v_tournament_id
  from public.tournament_invite_codes c
  join public.tournaments t on t.id=c.tournament_id
  where c.invite_code=upper(trim(p_invite_code))
    and t.status in ('published','active')
    and now() >= t.registration_opens_at
    and now() < t.registration_closes_at
    and now() < t.ends_at;

  if v_tournament_id is null then
    raise exception 'tournament_invite_unavailable' using errcode='P0002';
  end if;

  return public.join_tournament(v_parent,p_player_id,v_tournament_id);
end;
$$;

revoke all on function public.alabqari_get_tournament_invite_code(uuid,uuid)
  from public,anon;
revoke all on function public.alabqari_join_tournament_by_code(uuid,text)
  from public,anon;
grant execute on function public.alabqari_get_tournament_invite_code(uuid,uuid)
  to authenticated;
grant execute on function public.alabqari_join_tournament_by_code(uuid,text)
  to authenticated;

create or replace function public.alabqari_season_league_snapshot(
  p_player_id uuid
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_parent uuid;
  v_today date := (now() at time zone 'UTC')::date;
  v_month_start date;
  v_month_end date;
  v_season_key text;
  v_season public.leaderboard_seasons%rowtype;
  v_points bigint := 0;
  v_completed integer := 0;
  v_rank bigint;
  v_league text;
  v_next_levels integer;
  v_rows jsonb;
begin
  v_parent := public.alabqari_assert_owned_player(p_player_id);
  v_month_start := date_trunc('month',v_today::timestamp)::date;
  v_month_end := (v_month_start + interval '1 month')::date;
  v_season_key := 'season-' || to_char(v_month_start,'YYYY-MM');

  insert into public.leaderboard_seasons(
    season_key,title_ar,starts_at,ends_at,status
  ) values (
    v_season_key,
    'موسم ' || to_char(v_month_start,'YYYY') || ' / ' || to_char(v_month_start,'MM'),
    v_month_start::timestamp at time zone 'UTC',
    v_month_end::timestamp at time zone 'UTC',
    'active'
  )
  on conflict(season_key) do nothing;

  select * into v_season
  from public.leaderboard_seasons
  where season_key=v_season_key;

  select coalesce(s.score_points,0),coalesce(s.completed_levels,0)
    into v_points,v_completed
  from public.season_player_scores s
  where s.season_id=v_season.id and s.player_id=p_player_id;

  v_points := coalesce(v_points,0);
  v_completed := coalesce(v_completed,0);

  select ranked.rank_position into v_rank
  from (
    select s.player_id,
      row_number() over(
        order by s.score_points desc,s.updated_at asc,s.player_id
      ) as rank_position
    from public.season_player_scores s
    where s.season_id=v_season.id
  ) ranked
  where ranked.player_id=p_player_id;

  v_league := case
    when v_completed >= 100 then 'diamond'
    when v_completed >= 50 then 'platinum'
    when v_completed >= 20 then 'gold'
    when v_completed >= 5 then 'silver'
    else 'bronze'
  end;
  v_next_levels := case
    when v_completed < 5 then 5
    when v_completed < 20 then 20
    when v_completed < 50 then 50
    when v_completed < 100 then 100
    else 0
  end;

  select coalesce(jsonb_agg(to_jsonb(ranked) order by ranked.rank_position),'[]'::jsonb)
  into v_rows
  from (
    select
      row_number() over(
        order by s.score_points desc,s.updated_at asc,s.player_id
      ) as rank_position,
      'لاعب ' || row_number() over(
        order by s.score_points desc,s.updated_at asc,s.player_id
      )::text as display_name,
      s.score_points,
      s.completed_levels,
      case
        when s.completed_levels >= 100 then 'diamond'
        when s.completed_levels >= 50 then 'platinum'
        when s.completed_levels >= 20 then 'gold'
        when s.completed_levels >= 5 then 'silver'
        else 'bronze'
      end as league
    from public.season_player_scores s
    where s.season_id=v_season.id
    order by s.score_points desc,s.updated_at asc,s.player_id
    limit 5
  ) ranked;

  return jsonb_build_object(
    'season',jsonb_build_object(
      'id',v_season.id,
      'season_key',v_season.season_key,
      'title_ar',v_season.title_ar,
      'starts_at',v_season.starts_at,
      'ends_at',v_season.ends_at,
      'status',v_season.status
    ),
    'player',jsonb_build_object(
      'score_points',v_points,
      'completed_levels',v_completed,
      'rank_position',v_rank,
      'league',v_league,
      'next_league_levels',v_next_levels,
      'levels_to_next',case when v_next_levels=0 then 0 else greatest(v_next_levels-v_completed,0) end
    ),
    'leaderboard',v_rows
  );
end;
$$;

revoke all on function public.alabqari_season_league_snapshot(uuid)
  from public,anon;
grant execute on function public.alabqari_season_league_snapshot(uuid)
  to authenticated;

commit;
