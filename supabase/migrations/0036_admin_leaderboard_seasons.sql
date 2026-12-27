-- AL ABQARI | Migration 0036
-- Secure administrative management and review of seasonal leaderboards.

-- Admins can review all season scores, while players continue to see only
-- scores belonging to their own player profiles.
create policy season_scores_admin_read on public.season_player_scores
  for select to authenticated
  using (public.is_active_admin());

create or replace function public.admin_upsert_leaderboard_season(
  p_actor_user_id uuid,
  p_season_key text,
  p_title_ar text,
  p_starts_at timestamptz,
  p_ends_at timestamptz,
  p_status text,
  p_request_id uuid
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_season public.leaderboard_seasons%rowtype;
begin
  if not exists (
    select 1 from public.admin_members a
    where a.user_id=p_actor_user_id and a.is_active=true
      and a.role in ('owner','admin')
  ) then
    raise exception 'admin_permission_required' using errcode='42501';
  end if;
  if p_season_key is null or p_season_key !~ '^[a-z0-9][a-z0-9_-]{2,59}$'
    or length(trim(coalesce(p_title_ar,''))) < 2
    or length(trim(p_title_ar)) > 120
    or p_starts_at is null or p_ends_at is null or p_ends_at <= p_starts_at
    or p_status not in ('draft','active','completed')
    or p_request_id is null then
    raise exception 'invalid_leaderboard_season' using errcode='22023';
  end if;

  insert into public.leaderboard_seasons(season_key,title_ar,starts_at,ends_at,status)
  values(trim(p_season_key),trim(p_title_ar),p_starts_at,p_ends_at,p_status)
  on conflict(season_key) do update set
    title_ar=excluded.title_ar,
    starts_at=excluded.starts_at,
    ends_at=excluded.ends_at,
    status=excluded.status
  returning * into v_season;

  insert into public.admin_audit_logs(actor_user_id,action,entity_type,entity_id,details)
  values(p_actor_user_id,'leaderboard.season.upserted','leaderboard_season',v_season.id::text,
    jsonb_build_object(
      'season_key',v_season.season_key,
      'title_ar',v_season.title_ar,
      'starts_at',v_season.starts_at,
      'ends_at',v_season.ends_at,
      'status',v_season.status,
      'request_id',p_request_id
    ));

  return jsonb_build_object(
    'id',v_season.id,
    'season_key',v_season.season_key,
    'title_ar',v_season.title_ar,
    'starts_at',v_season.starts_at,
    'ends_at',v_season.ends_at,
    'status',v_season.status
  );
end;
$$;

revoke all on function public.admin_upsert_leaderboard_season(uuid,text,text,timestamptz,timestamptz,text,uuid)
  from public,anon,authenticated;
grant execute on function public.admin_upsert_leaderboard_season(uuid,text,text,timestamptz,timestamptz,text,uuid)
  to service_role;
