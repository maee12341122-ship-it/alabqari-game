-- AL ABQARI | Migration 0047
-- Offline-first result reconciliation and private player friendships.
-- No player progress, level IDs, profiles, or existing friend challenges are deleted.

begin;

-- ---------------------------------------------------------------------------
-- Offline attempt outbox reconciliation. The client stores attempts locally
-- and submits their actual answers when a previously authenticated user is
-- online again. The server still evaluates answers against current content.
-- ---------------------------------------------------------------------------
create table if not exists public.offline_attempt_receipts (
  id uuid primary key default gen_random_uuid(),
  parent_user_id uuid not null references auth.users(id) on delete cascade,
  request_id uuid not null,
  player_id uuid not null references public.player_profiles(id) on delete cascade,
  level_id uuid not null references public.game_levels(id) on delete restrict,
  content_version integer not null check (content_version > 0),
  result jsonb,
  created_at timestamptz not null default now(),
  unique(parent_user_id, request_id)
);
alter table public.offline_attempt_receipts enable row level security;
revoke all on public.offline_attempt_receipts from public, anon, authenticated;
grant all on public.offline_attempt_receipts to service_role;

create or replace function public.alabqari_submit_offline_attempt(
  p_request_id uuid,
  p_player_id uuid,
  p_level_id uuid,
  p_content_version integer,
  p_elapsed_seconds integer,
  p_answers jsonb,
  p_friend_challenge_id uuid default null,
  p_daily_challenge_id uuid default null,
  p_tournament_round_id uuid default null
) returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := auth.uid();
  v_cached jsonb;
  v_level_version integer;
  v_started jsonb;
  v_attempt_id uuid;
  v_result jsonb;
  v_duration integer;
begin
  if v_user is null then
    raise exception 'authentication_required' using errcode='28000';
  end if;
  if p_request_id is null or p_player_id is null or p_level_id is null
     or p_content_version is null or p_content_version < 1
     or p_elapsed_seconds is null or p_elapsed_seconds < 1
     or p_answers is null or jsonb_typeof(p_answers) <> 'object' then
    raise exception 'invalid_offline_attempt_payload' using errcode='22023';
  end if;
  if (case when p_friend_challenge_id is null then 0 else 1 end
      + case when p_daily_challenge_id is null then 0 else 1 end
      + case when p_tournament_round_id is null then 0 else 1 end) > 1 then
    raise exception 'invalid_attempt_context' using errcode='22023';
  end if;

  perform pg_advisory_xact_lock(hashtextextended(v_user::text || ':' || p_request_id::text, 0));
  select r.result into v_cached
  from public.offline_attempt_receipts r
  where r.parent_user_id=v_user and r.request_id=p_request_id;
  if v_cached is not null then
    return v_cached || jsonb_build_object('already_processed', true);
  end if;

  perform public.alabqari_assert_owned_player(p_player_id);
  select l.content_version into v_level_version
  from public.game_levels l
  join public.game_modes m on m.id=l.mode_id and m.status='published'
  join public.game_worlds w on w.id=m.world_id and w.status='published'
  where l.id=p_level_id and l.status='published';
  if v_level_version is null then
    raise exception 'published_level_not_found' using errcode='P0002';
  end if;
  if v_level_version <> p_content_version then
    raise exception 'content_version_changed_restart_attempt' using errcode='22023';
  end if;

  insert into public.offline_attempt_receipts(
    parent_user_id,request_id,player_id,level_id,content_version
  ) values (v_user,p_request_id,p_player_id,p_level_id,p_content_version);

  v_started := public.alabqari_start_attempt(
    p_player_id,p_level_id,p_friend_challenge_id,p_daily_challenge_id,p_tournament_round_id
  );
  v_attempt_id := (v_started->>'attemptId')::uuid;
  -- An offline duration is device-reported, so bound it and apply a 30-second
  -- minimum. Answers and reward calculations remain server-validated. Offline
  -- results should not be treated as tamper-proof tournament timing evidence.
  v_duration := greatest(30,least(7200,p_elapsed_seconds));
  update public.attempt_sessions
  set started_at=now()-make_interval(secs=>v_duration),
      expires_at=now()+interval '2 hours'
  where id=v_attempt_id and parent_user_id=v_user;

  v_result := public.alabqari_submit_attempt(v_attempt_id,p_answers);
  update public.offline_attempt_receipts
  set result=v_result
  where parent_user_id=v_user and request_id=p_request_id;
  return v_result || jsonb_build_object('offline_reconciled', true);
end;
$$;
revoke all on function public.alabqari_submit_offline_attempt(uuid,uuid,uuid,integer,integer,jsonb,uuid,uuid,uuid) from public,anon;
grant execute on function public.alabqari_submit_offline_attempt(uuid,uuid,uuid,integer,integer,jsonb,uuid,uuid,uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- Friendship system. Child social restrictions are deliberately preserved:
-- both players must have guardian approval before adding/challenging friends.
-- ---------------------------------------------------------------------------
create table if not exists public.player_friend_codes (
  player_id uuid primary key references public.player_profiles(id) on delete cascade,
  friend_code text not null unique check (friend_code ~ '^[A-F0-9]{10}$'),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.player_friendships (
  id uuid primary key default gen_random_uuid(),
  player_low uuid not null references public.player_profiles(id) on delete cascade,
  player_high uuid not null references public.player_profiles(id) on delete cascade,
  requested_by uuid not null references public.player_profiles(id) on delete cascade,
  status text not null default 'pending'
    check (status in ('pending','accepted','declined','blocked')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  accepted_at timestamptz,
  constraint player_friendships_distinct check (player_low < player_high),
  constraint player_friendships_requester_member check (requested_by in (player_low,player_high)),
  unique(player_low,player_high)
);
create index if not exists player_friendships_low_status_idx
  on public.player_friendships(player_low,status,updated_at desc);
create index if not exists player_friendships_high_status_idx
  on public.player_friendships(player_high,status,updated_at desc);

alter table public.player_friend_codes enable row level security;
alter table public.player_friendships enable row level security;
revoke all on public.player_friend_codes from public,anon,authenticated;
revoke all on public.player_friendships from public,anon,authenticated;
grant all on public.player_friend_codes to service_role;
grant all on public.player_friendships to service_role;

create or replace function public.alabqari_assert_social_allowed(p_player_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare v_kind text; v_allowed boolean := false;
begin
  if p_player_id is null then raise exception 'player_not_found' using errcode='P0002'; end if;
  select p.player_kind::text into v_kind
  from public.player_profiles p
  where p.id=p_player_id and p.is_active=true;
  if v_kind is null then raise exception 'player_not_found' using errcode='P0002'; end if;
  if v_kind='child' then
    select coalesce(ps.social_features_disabled=false,false) into v_allowed
    from public.parental_settings ps where ps.player_id=p_player_id;
    if not coalesce(v_allowed,false) then
      raise exception 'social_features_disabled_by_parent' using errcode='42501';
    end if;
  end if;
end;
$$;
revoke all on function public.alabqari_assert_social_allowed(uuid) from public,anon,authenticated;

create or replace function public.alabqari_my_friend_code(p_player_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare v_code text;
begin
  perform public.alabqari_assert_owned_player(p_player_id);
  perform public.alabqari_assert_social_allowed(p_player_id);
  select friend_code into v_code from public.player_friend_codes where player_id=p_player_id;
  if v_code is null then
    loop
      v_code := upper(substr(encode(gen_random_bytes(8),'hex'),1,10));
      begin
        insert into public.player_friend_codes(player_id,friend_code)
        values(p_player_id,v_code)
        on conflict(player_id) do nothing;
        exit;
      exception when unique_violation then
        v_code := null;
      end;
      select friend_code into v_code from public.player_friend_codes where player_id=p_player_id;
      if v_code is not null then exit; end if;
    end loop;
  end if;
  return jsonb_build_object('ok',true,'friendCode',v_code);
end;
$$;

create or replace function public.alabqari_send_friend_request(
  p_player_id uuid,p_friend_code text
) returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare v_target uuid; v_low uuid; v_high uuid; v_row public.player_friendships%rowtype;
begin
  perform public.alabqari_assert_owned_player(p_player_id);
  perform public.alabqari_assert_social_allowed(p_player_id);
  if p_friend_code is null or p_friend_code !~* '^[A-F0-9]{10}$' then
    raise exception 'invalid_friend_code' using errcode='22023';
  end if;
  select c.player_id into v_target
  from public.player_friend_codes c
  join public.player_profiles p on p.id=c.player_id and p.is_active=true
  where upper(c.friend_code)=upper(trim(p_friend_code));
  if v_target is null then raise exception 'friend_code_not_found' using errcode='P0002'; end if;
  if v_target=p_player_id then raise exception 'cannot_add_self' using errcode='22023'; end if;
  perform public.alabqari_assert_social_allowed(v_target);
  v_low:=least(p_player_id,v_target); v_high:=greatest(p_player_id,v_target);
  insert into public.player_friendships(player_low,player_high,requested_by,status)
  values(v_low,v_high,p_player_id,'pending')
  on conflict(player_low,player_high) do update
  set status=case
        when public.player_friendships.status='pending'
         and public.player_friendships.requested_by<>excluded.requested_by then 'accepted'
        else public.player_friendships.status end,
      accepted_at=case
        when public.player_friendships.status='pending'
         and public.player_friendships.requested_by<>excluded.requested_by then now()
        else public.player_friendships.accepted_at end,
      updated_at=now()
  returning * into v_row;
  return jsonb_build_object('ok',true,'status',v_row.status,'friendshipId',v_row.id);
end;
$$;

create or replace function public.alabqari_friend_list(p_player_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare v_code text;
begin
  perform public.alabqari_assert_owned_player(p_player_id);
  perform public.alabqari_assert_social_allowed(p_player_id);
  select friend_code into v_code from public.player_friend_codes where player_id=p_player_id;
  return jsonb_build_object(
    'ok',true,
    'friendCode',v_code,
    'friends',coalesce((
      select jsonb_agg(jsonb_build_object(
        'friendshipId',f.id,'playerId',p.id,'displayName',p.display_name,
        'avatarKey',p.avatar_key,'friendCode',c.friend_code
      ) order by p.display_name)
      from public.player_friendships f
      join public.player_profiles p on p.id=case when f.player_low=p_player_id then f.player_high else f.player_low end
      left join public.player_friend_codes c on c.player_id=p.id
      where p_player_id in (f.player_low,f.player_high) and f.status='accepted' and p.is_active=true
    ),'[]'::jsonb),
    'incoming',coalesce((
      select jsonb_agg(jsonb_build_object(
        'friendshipId',f.id,'playerId',p.id,'displayName',p.display_name,'avatarKey',p.avatar_key
      ) order by f.created_at desc)
      from public.player_friendships f
      join public.player_profiles p on p.id=f.requested_by
      where p_player_id in (f.player_low,f.player_high) and f.status='pending' and f.requested_by<>p_player_id
    ),'[]'::jsonb),
    'outgoing',coalesce((
      select jsonb_agg(jsonb_build_object(
        'friendshipId',f.id,'playerId',p.id,'displayName',p.display_name
      ) order by f.created_at desc)
      from public.player_friendships f
      join public.player_profiles p on p.id=case when f.player_low=p_player_id then f.player_high else f.player_low end
      where p_player_id in (f.player_low,f.player_high) and f.status='pending' and f.requested_by=p_player_id
    ),'[]'::jsonb)
  );
end;
$$;

create or replace function public.alabqari_respond_friend_request(
  p_player_id uuid,p_friendship_id uuid,p_accept boolean
) returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare v_row public.player_friendships%rowtype;
begin
  perform public.alabqari_assert_owned_player(p_player_id);
  perform public.alabqari_assert_social_allowed(p_player_id);
  select * into v_row from public.player_friendships f
  where f.id=p_friendship_id and p_player_id in (f.player_low,f.player_high)
    and f.status='pending' and f.requested_by<>p_player_id
  for update;
  if not found then raise exception 'friend_request_not_found' using errcode='P0002'; end if;
  perform public.alabqari_assert_social_allowed(
    case when v_row.player_low=p_player_id then v_row.player_high else v_row.player_low end
  );
  update public.player_friendships
  set status=case when p_accept then 'accepted' else 'declined' end,
      accepted_at=case when p_accept then now() else null end,
      updated_at=now()
  where id=p_friendship_id;
  return jsonb_build_object('ok',true,'status',case when p_accept then 'accepted' else 'declined' end);
end;
$$;

create or replace function public.alabqari_create_friend_challenge_for_friend(
  p_player_id uuid,
  p_friend_player_id uuid,
  p_level_id uuid default null,
  p_world_id uuid default null
) returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare v_low uuid; v_high uuid; v_created jsonb; v_challenge_id uuid; v_challenge public.friend_challenges%rowtype;
begin
  perform public.alabqari_assert_owned_player(p_player_id);
  perform public.alabqari_assert_social_allowed(p_player_id);
  perform public.alabqari_assert_social_allowed(p_friend_player_id);
  if p_player_id=p_friend_player_id then raise exception 'cannot_challenge_self' using errcode='22023'; end if;
  v_low:=least(p_player_id,p_friend_player_id); v_high:=greatest(p_player_id,p_friend_player_id);
  if not exists(select 1 from public.player_friendships f
    where f.player_low=v_low and f.player_high=v_high and f.status='accepted') then
    raise exception 'friendship_required' using errcode='42501';
  end if;
  v_created:=public.alabqari_create_friend_challenge_v2(p_player_id,p_level_id,p_world_id);
  v_challenge_id:=(v_created->'challenge'->>'id')::uuid;
  update public.friend_challenges
  set opponent_player_id=p_friend_player_id,status='active'
  where id=v_challenge_id and creator_player_id=p_player_id and status='waiting'
  returning * into v_challenge;
  if not found then raise exception 'friend_challenge_create_failed' using errcode='P0001'; end if;
  return jsonb_build_object('ok',true,'challenge',
    (v_created->'challenge') || jsonb_build_object(
      'id',v_challenge.id,'opponent_player_id',v_challenge.opponent_player_id,'status',v_challenge.status
    )
  );
end;
$$;

revoke all on function public.alabqari_my_friend_code(uuid) from public,anon;
revoke all on function public.alabqari_send_friend_request(uuid,text) from public,anon;
revoke all on function public.alabqari_friend_list(uuid) from public,anon;
revoke all on function public.alabqari_respond_friend_request(uuid,uuid,boolean) from public,anon;
revoke all on function public.alabqari_create_friend_challenge_for_friend(uuid,uuid,uuid,uuid) from public,anon;
grant execute on function public.alabqari_my_friend_code(uuid) to authenticated;
grant execute on function public.alabqari_send_friend_request(uuid,text) to authenticated;
grant execute on function public.alabqari_friend_list(uuid) to authenticated;
grant execute on function public.alabqari_respond_friend_request(uuid,uuid,boolean) to authenticated;
grant execute on function public.alabqari_create_friend_challenge_for_friend(uuid,uuid,uuid,uuid) to authenticated;

commit;
