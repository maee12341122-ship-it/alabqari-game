-- AL ABQARI | Migration 0041
-- Authenticated PostgREST entry points replacing the corresponding Node API routes.
-- All functions derive the parent account from auth.uid(); clients never receive
-- service_role privileges and never write protected economy/progress tables.

begin;

create or replace function public.alabqari_assert_owned_player(p_player_id uuid)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare v_user_id uuid := auth.uid();
begin
  if v_user_id is null then
    raise exception 'authentication_required' using errcode = '28000';
  end if;
  if p_player_id is null or not exists (
    select 1 from public.player_profiles p
    where p.id = p_player_id and p.parent_user_id = v_user_id and p.is_active = true
  ) then
    raise exception 'player_not_owned_or_inactive' using errcode = '42501';
  end if;
  return v_user_id;
end;
$$;
revoke all on function public.alabqari_assert_owned_player(uuid) from public, anon, authenticated;

create or replace function public.alabqari_normalize_answer(p_value text)
returns text
language sql
immutable
set search_path = ''
as $$
  select lower(regexp_replace(translate(coalesce(p_value,''),
    '٠١٢٣٤٥٦٧٨٩۰۱۲۳۴۵۶۷۸۹أإآىًٌٍَُِّْـ',
    '01234567890123456789اااي'), '[[:space:]]', '', 'g'));
$$;
revoke all on function public.alabqari_normalize_answer(text) from public,anon,authenticated;

-- Start a server-timed attempt session. Challenge context is validated here,
-- not trusted from client-side route arguments.
create or replace function public.alabqari_start_attempt(
  p_player_id uuid,
  p_level_id uuid,
  p_friend_challenge_id uuid default null,
  p_daily_challenge_id uuid default null,
  p_tournament_round_id uuid default null
) returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid;
  v_player_kind text;
  v_level public.game_levels%rowtype;
  v_session public.attempt_sessions%rowtype;
  v_cooldown timestamptz;
  v_tournament_id uuid;
  v_daily_count integer := 0;
  v_parental_allows boolean := false;
begin
  v_user := public.alabqari_assert_owned_player(p_player_id);
  if (case when p_friend_challenge_id is not null then 1 else 0 end
      + case when p_daily_challenge_id is not null then 1 else 0 end
      + case when p_tournament_round_id is not null then 1 else 0 end) > 1 then
    raise exception 'invalid_attempt_context' using errcode='22023';
  end if;
  select player_kind into v_player_kind from public.player_profiles
    where id=p_player_id and parent_user_id=v_user and is_active=true;
  select l.* into v_level
  from public.game_levels l
  join public.game_modes m on m.id=l.mode_id and m.status='published'
  join public.game_worlds w on w.id=m.world_id and w.status='published'
  where l.id=p_level_id and l.status='published';
  if not found then raise exception 'published_level_not_found' using errcode='P0002'; end if;

  select cooldown_until into v_cooldown from public.level_attempt_cooldowns
    where player_id=p_player_id and level_id=p_level_id;
  if v_cooldown is not null and v_cooldown > now() then
    raise exception 'level_cooldown_active:%', ceil(extract(epoch from (v_cooldown-now())))::integer
      using errcode='P0001';
  end if;

  if p_friend_challenge_id is not null then
    if not exists (
      select 1 from public.friend_challenges c
      where c.id=p_friend_challenge_id and c.status='active' and c.expires_at>now()
        and c.level_id=p_level_id and c.content_version=v_level.content_version
        and p_player_id in (c.creator_player_id,c.opponent_player_id)
    ) then raise exception 'friend_challenge_not_available' using errcode='22023'; end if;
    if v_player_kind='child' then
      select coalesce((select ps.social_features_disabled=false from public.parental_settings ps
        where ps.player_id=p_player_id),false) into v_parental_allows;
      if not v_parental_allows then raise exception 'social_features_disabled_by_parent' using errcode='42501'; end if;
    end if;
  elsif p_daily_challenge_id is not null then
    if not exists (
      select 1 from public.daily_challenges dc
      where dc.id=p_daily_challenge_id and dc.level_id=p_level_id
        and dc.challenge_date=(timezone('UTC',now()))::date and dc.status='published'
    ) then raise exception 'daily_challenge_not_available' using errcode='22023'; end if;
  elsif p_tournament_round_id is not null then
    select r.tournament_id into v_tournament_id
    from public.tournament_rounds r join public.tournaments t on t.id=r.tournament_id
    where r.id=p_tournament_round_id and r.level_id=p_level_id
      and r.status='open' and r.opens_at<=now() and r.closes_at>now()
      and t.status in ('published','active') and t.starts_at<=now() and t.ends_at>now();
    if v_tournament_id is null then raise exception 'tournament_round_not_open' using errcode='22023'; end if;
    if not exists (select 1 from public.tournament_participants tp
      where tp.tournament_id=v_tournament_id and tp.player_id=p_player_id and tp.status='active') then
      raise exception 'tournament_registration_required' using errcode='42501';
    end if;
    if v_player_kind='child' then
      select coalesce((select ps.social_features_disabled=false from public.parental_settings ps
        where ps.player_id=p_player_id),false) into v_parental_allows;
      if not v_parental_allows then raise exception 'social_features_disabled_by_parent' using errcode='42501'; end if;
    end if;
  end if;

  insert into public.attempt_sessions(
    parent_user_id,player_id,level_id,content_version,friend_challenge_id,daily_challenge_id,tournament_round_id
  ) values (
    v_user,p_player_id,p_level_id,v_level.content_version,p_friend_challenge_id,p_daily_challenge_id,p_tournament_round_id
  ) returning * into v_session;
  return jsonb_build_object(
    'attemptId',v_session.id,'expiresAt',v_session.expires_at,'contentVersion',v_session.content_version
  );
end;
$$;

-- SQL-side answer evaluation. The level content remains authoritative in
-- level_content; rewards, duration and score are computed server-side.
create or replace function public.alabqari_submit_attempt(
  p_attempt_id uuid,
  p_answers jsonb
) returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := auth.uid();
  v_session public.attempt_sessions%rowtype;
  v_level public.game_levels%rowtype;
  v_content jsonb;
  v_kind text;
  v_answer text;
  v_correct boolean := false;
  v_mistakes integer := 0;
  v_pairs integer := 0;
  v_matched integer := 0;
  v_duration integer;
  v_stars smallint;
  v_score integer;
  v_coin_reward integer;
  v_xp_reward integer;
  v_result jsonb;
  v_cooldown timestamptz;
begin
  if v_user is null then raise exception 'authentication_required' using errcode='28000'; end if;
  if p_attempt_id is null or p_answers is null or jsonb_typeof(p_answers)<>'object' then
    raise exception 'invalid_attempt_payload' using errcode='22023';
  end if;
  select * into v_session from public.attempt_sessions s
    where s.id=p_attempt_id and s.parent_user_id=v_user for update;
  if not found then raise exception 'attempt_session_not_found' using errcode='P0002'; end if;
  if v_session.completed_at is not null then raise exception 'attempt_already_submitted' using errcode='23505'; end if;
  if now()>v_session.expires_at or now()-v_session.started_at<interval '1 second' then
    raise exception 'attempt_session_expired_or_too_fast' using errcode='22023';
  end if;
  perform public.alabqari_assert_owned_player(v_session.player_id);

  select l.* into v_level
  from public.game_levels l
  join public.game_modes m on m.id=l.mode_id and m.status='published'
  join public.game_worlds w on w.id=m.world_id and w.status='published'
  where l.id=v_session.level_id and l.status='published';
  if not found or v_level.content_version<>v_session.content_version then
    raise exception 'content_version_changed_restart_attempt' using errcode='22023';
  end if;
  select lc.content into v_content from public.level_content lc where lc.level_id=v_session.level_id;
  if v_content is null then raise exception 'level_content_not_found' using errcode='P0002'; end if;

  select cooldown_until into v_cooldown from public.level_attempt_cooldowns
    where player_id=v_session.player_id and level_id=v_session.level_id;
  if v_cooldown is not null and v_cooldown>now() then
    raise exception 'level_cooldown_active:%',ceil(extract(epoch from (v_cooldown-now())))::integer using errcode='P0001';
  end if;

  v_kind := v_content->>'kind';
  v_answer := coalesce(p_answers->>'answer','');
  v_duration := greatest(0,least(7200,floor(extract(epoch from (now()-v_session.started_at)))::integer));
  begin v_mistakes := coalesce((p_answers->>'mistakes')::integer,0); exception when others then v_mistakes := -1; end;

  if v_kind in ('choice','word','sequence','pattern','deduction','spatial') then
    if v_kind='deduction' and jsonb_typeof(v_content->'options')='array'
       and jsonb_typeof(v_content->'options'->0)='object'
       and exists (select 1 from jsonb_array_elements(v_content->'options') o
         where o->>'key'=v_content->>'answer') then
      v_correct := v_answer = v_content->>'answer';
    elsif v_kind in ('spatial','pattern') and jsonb_typeof(v_content->'options')='array'
       and exists (select 1 from jsonb_array_elements(v_content->'options') o
         where case when jsonb_typeof(o)='object' then o->>'key' else o#>>'{}' end = v_content->>'answer') then
      v_correct := v_answer = v_content->>'answer';
    else
      v_correct := public.alabqari_normalize_answer(v_answer)
        = public.alabqari_normalize_answer(v_content->>'answer');
    end if;
  elsif v_kind='arithmetic' then
    v_answer := regexp_replace(translate(v_answer,
      '٠١٢٣٤٥٦٧٨٩۰۱۲۳۴۵۶۷۸۹','01234567890123456789'), '[[:space:]]', '', 'g');
    v_correct := v_answer ~ '^-?(?:[0-9]+(?:\.[0-9]*)?|\.[0-9]+)$'
      and abs(v_answer::numeric - (v_content->>'answer')::numeric) < 0.000000001;
  elsif v_kind='ordering' then
    v_correct := case when jsonb_typeof(p_answers->'order')='array'
      then p_answers->'order'=v_content->'answer'
        and jsonb_array_length(p_answers->'order')=jsonb_array_length(v_content->'items')
      else false end;
  elsif v_kind='matching' then
    v_pairs := jsonb_array_length(coalesce(v_content->'pairs','[]'::jsonb));
    v_correct := case when jsonb_typeof(p_answers->'matches')='array'
      then jsonb_array_length(p_answers->'matches')=v_pairs and v_mistakes between 0 and 500
        and (select count(distinct m->>'left') from jsonb_array_elements(p_answers->'matches') m)=v_pairs
        and (select count(distinct m->>'right') from jsonb_array_elements(p_answers->'matches') m)=v_pairs
        and not exists (
          select 1 from jsonb_array_elements(p_answers->'matches') m
          where not exists (
            select 1 from jsonb_array_elements(v_content->'pairs') e
            where e->>'left'=m->>'left' and e->>'right'=m->>'right'
          )
        )
      else false end;
  elsif v_kind='maze' then
    v_correct := jsonb_typeof(p_answers->'path')='array'
      and p_answers->'path'=v_content->'solution';
  elsif v_kind='memory' then
    v_pairs := jsonb_array_length(coalesce(v_content->'pairs','[]'::jsonb));
    begin v_matched := (p_answers->>'matchedPairs')::integer; exception when others then v_matched := -1; end;
    v_correct := v_pairs>0 and v_matched=v_pairs and v_mistakes between 0 and 500;
  else
    raise exception 'unsupported_level_kind' using errcode='22023';
  end if;

  if coalesce(v_correct,false)=false then
    return jsonb_build_object('ok',false,'evaluation',jsonb_build_object('accepted',false,'reason','incorrect_answer'));
  end if;
  if v_kind in ('memory','matching') then
    v_stars := case when v_mistakes=0 and v_duration <= case when v_kind='matching' then 75 else 60 end then 3
      when v_mistakes<=2 then 2 else 1 end;
  else
    v_stars := case when v_duration<=20 then 3 when v_duration<=45 then 2 else 1 end;
  end if;
  v_score := greatest(100,case when v_kind='memory' then v_pairs*100-v_mistakes*25
    when v_kind='matching' then v_pairs*200-v_mistakes*30 else 1000-least(700,v_duration*5) end);
  v_coin_reward := 5+v_stars*2;
  v_xp_reward := 25+v_stars*5;

  v_result := public.record_level_attempt(
    v_user,v_session.player_id,v_session.level_id,v_session.id,
    v_score,v_stars,true,v_duration,v_session.content_version,v_coin_reward,v_xp_reward
  );
  update public.attempt_sessions set completed_at=now() where id=v_session.id and completed_at is null;
  delete from public.level_attempt_cooldowns where player_id=v_session.player_id and level_id=v_session.level_id;
  return jsonb_build_object('ok',true,
    'evaluation',jsonb_build_object('accepted',true,'completed',true,'score',v_score,'stars',v_stars,
      'durationSeconds',v_duration,'coinReward',v_coin_reward,'xpReward',v_xp_reward),
    'result',v_result);
end;
$$;

create or replace function public.alabqari_record_failed_attempt(
  p_request_id uuid,p_player_id uuid,p_level_id uuid,p_occurred_at timestamptz default null
) returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid;
  v_now timestamptz := now();
  v_time timestamptz;
  v_event public.level_attempt_failure_events%rowtype;
  v_failed smallint;
  v_until timestamptz;
  v_updated timestamptz;
  v_response jsonb;
begin
  v_user := public.alabqari_assert_owned_player(p_player_id);
  if p_request_id is null or p_level_id is null then raise exception 'invalid_attempt_guard_request' using errcode='22023'; end if;
  if not exists(select 1 from public.game_levels where id=p_level_id) then raise exception 'level_not_found' using errcode='P0002'; end if;
  v_time := least(coalesce(p_occurred_at,v_now),v_now);
  insert into public.level_attempt_failure_events(request_id,player_id,level_id,occurred_at)
  values(p_request_id,p_player_id,p_level_id,v_time) on conflict(request_id) do nothing;
  select * into v_event from public.level_attempt_failure_events where request_id=p_request_id for update;
  if v_event.player_id<>p_player_id or v_event.level_id<>p_level_id then
    raise exception 'attempt_failure_request_id_reused' using errcode='23505';
  end if;
  if v_event.response is not null then
    select cooldown_until into v_until from public.level_attempt_cooldowns where player_id=p_player_id and level_id=p_level_id;
    return jsonb_set(v_event.response,'{cooldown_seconds}',to_jsonb(greatest(0,ceil(extract(epoch from (coalesce(v_until,v_now)-v_now)))::integer)),true);
  end if;
  insert into public.level_attempt_cooldowns(player_id,level_id) values(p_player_id,p_level_id) on conflict do nothing;
  select failed_attempts,cooldown_until,updated_at into v_failed,v_until,v_updated
    from public.level_attempt_cooldowns where player_id=p_player_id and level_id=p_level_id for update;
  if exists(select 1 from public.attempt_sessions s where s.player_id=p_player_id and s.level_id=p_level_id
      and s.completed_at is not null and s.completed_at>=v_time) then
    v_response:=jsonb_build_object('cooldown_seconds',greatest(0,ceil(extract(epoch from (coalesce(v_until,v_now)-v_now)))::integer),'cooldown_until',v_until,'failed_attempts',coalesce(v_failed,0),'event_accepted',false);
  elsif v_until is not null and v_time<=v_until then
    v_response:=jsonb_build_object('cooldown_seconds',greatest(0,ceil(extract(epoch from (v_until-v_now)))::integer),'cooldown_until',v_until,'failed_attempts',0,'event_accepted',false);
  else
    if v_until is not null or v_updated is null then v_failed:=0; end if;
    v_failed:=coalesce(v_failed,0)+1;
    if v_failed>=2 then
      v_until:=v_time+interval '30 seconds';
      if v_until<=v_now then
        update public.level_attempt_cooldowns set failed_attempts=0,cooldown_until=null,updated_at=v_now where player_id=p_player_id and level_id=p_level_id;
        v_response:=jsonb_build_object('cooldown_seconds',0,'cooldown_until',null,'failed_attempts',0,'event_accepted',true);
      else
        update public.level_attempt_cooldowns set failed_attempts=0,cooldown_until=v_until,updated_at=v_time where player_id=p_player_id and level_id=p_level_id;
        v_response:=jsonb_build_object('cooldown_seconds',ceil(extract(epoch from (v_until-v_now)))::integer,'cooldown_until',v_until,'failed_attempts',0,'event_accepted',true);
      end if;
    else
      update public.level_attempt_cooldowns set failed_attempts=v_failed,cooldown_until=null,updated_at=v_time where player_id=p_player_id and level_id=p_level_id;
      v_response:=jsonb_build_object('cooldown_seconds',0,'cooldown_until',null,'failed_attempts',v_failed,'event_accepted',true);
    end if;
  end if;
  update public.level_attempt_failure_events set response=v_response where request_id=p_request_id;
  return v_response;
end;
$$;

create or replace function public.alabqari_get_progress(p_player_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare v_user uuid;
begin
  v_user:=public.alabqari_assert_owned_player(p_player_id);
  return jsonb_build_object(
    'progress',coalesce((select jsonb_agg(jsonb_build_object(
      'level_id',pp.level_id,'best_score',pp.best_score,'best_stars',pp.best_stars,
      'completed',pp.completed,'attempts_count',pp.attempts_count,'content_version',pp.content_version,
      'server_verified',pp.server_verified,'first_completed_at',pp.first_completed_at,
      'last_played_at',pp.last_played_at
    ) order by gl.level_number) from public.player_progress pp join public.game_levels gl on gl.id=pp.level_id where pp.player_id=p_player_id),'[]'::jsonb),
    'wallet',(select jsonb_build_object('coins_balance',w.coins_balance,'xp_balance',w.xp_balance,'gems_balance',w.gems_balance)
      from public.player_wallets w where w.player_id=p_player_id)
  );
end;
$$;

create or replace function public.alabqari_claim_guest_progress(p_player_id uuid,p_claim_id uuid,p_progress jsonb)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare v_user uuid;
begin
  v_user:=public.alabqari_assert_owned_player(p_player_id);
  return public.claim_guest_progress(v_user,p_player_id,p_claim_id,p_progress);
end;
$$;

create or replace function public.alabqari_store_snapshot(p_player_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare v_user uuid;
begin
  v_user:=public.alabqari_assert_owned_player(p_player_id);
  return jsonb_build_object(
    'products',coalesce((select jsonb_agg(to_jsonb(s) order by s.product_key) from public.store_products s where s.product_type='cosmetic' and s.is_active=true),'[]'::jsonb),
    'ownedProductIds',coalesce((select jsonb_agg(pc.product_id) from public.player_cosmetics pc where pc.player_id=p_player_id),'[]'::jsonb),
    'activeCosmeticKey',(select ps.active_cosmetic_key from public.player_settings ps where ps.player_id=p_player_id),
    'activeCosmetics',coalesce((select ps.active_cosmetics from public.player_settings ps where ps.player_id=p_player_id),'{}'::jsonb),
    'coinsBalance',coalesce((select w.coins_balance from public.player_wallets w where w.player_id=p_player_id),0)
  );
end;
$$;

create or replace function public.alabqari_purchase_cosmetic(p_player_id uuid,p_product_id uuid)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_user uuid; begin v_user:=public.alabqari_assert_owned_player(p_player_id);
return public.purchase_player_cosmetic(v_user,p_player_id,p_product_id); end; $$;

create or replace function public.alabqari_equip_cosmetic(p_player_id uuid,p_product_id uuid)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_user uuid; begin v_user:=public.alabqari_assert_owned_player(p_player_id);
return public.equip_player_cosmetic(v_user,p_player_id,p_product_id); end; $$;

create or replace function public.alabqari_hints(p_player_id uuid,p_level_id uuid)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_user uuid; v_row public.level_hints%rowtype;
begin v_user:=public.alabqari_assert_owned_player(p_player_id);
if not exists(select 1 from public.game_levels where id=p_level_id and status='published') then raise exception 'published_level_not_found' using errcode='P0002'; end if;
select * into v_row from public.level_hints where level_id=p_level_id;
if not found then raise exception 'hints_not_found' using errcode='P0002'; end if;
return jsonb_build_object('ok',true,'hintOne',v_row.hint_one,'hintTwo',v_row.hint_two);
end; $$;

create or replace function public.alabqari_unlock_third_hint(p_player_id uuid,p_level_id uuid)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_user uuid; begin v_user:=public.alabqari_assert_owned_player(p_player_id);
return public.unlock_level_hint_with_coins(v_user,p_player_id,p_level_id,3,40); end; $$;

create or replace function public.alabqari_claim_task(p_player_id uuid,p_progress_id uuid)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_user uuid; begin v_user:=public.alabqari_assert_owned_player(p_player_id);
return public.claim_player_task(v_user,p_player_id,p_progress_id); end; $$;

create or replace function public.alabqari_notifications(p_player_id uuid)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_user uuid;
begin v_user:=public.alabqari_assert_owned_player(p_player_id);
return jsonb_build_object('ok',true,'notifications',coalesce((select jsonb_agg(x.payload order by x.created_at desc) from (
  select n.id,n.title_ar,n.body_ar,n.created_at,n.read_at,
    jsonb_build_object('id',n.id,'title_ar',n.title_ar,'body_ar',n.body_ar,'created_at',n.created_at,'read_at',n.read_at) as payload
  from public.player_notifications n where n.player_id=p_player_id order by n.created_at desc limit 100
) x),'[]'::jsonb));
end; $$;

create or replace function public.alabqari_mark_notification_read(p_player_id uuid,p_notification_id uuid)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_user uuid; v_read timestamptz;
begin v_user:=public.alabqari_assert_owned_player(p_player_id);
update public.player_notifications set read_at=now() where id=p_notification_id and player_id=p_player_id and read_at is null returning read_at into v_read;
return jsonb_build_object('ok',true,'updated',v_read is not null,'notification',case when v_read is null then null else jsonb_build_object('id',p_notification_id,'read_at',v_read) end);
end; $$;

create or replace function public.alabqari_world_pair_rewards(p_player_id uuid)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_user uuid;
begin v_user:=public.alabqari_assert_owned_player(p_player_id);
return jsonb_build_object('ok',true,'pairs',public.get_world_pair_reward_status(v_user,p_player_id)); end; $$;

create or replace function public.alabqari_claim_world_pair_reward(p_player_id uuid,p_pair_number smallint,p_request_id uuid)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_user uuid;
begin v_user:=public.alabqari_assert_owned_player(p_player_id);
return public.claim_world_pair_reward(v_user,p_player_id,p_pair_number,p_request_id); end; $$;

-- Authenticated FID registry wrappers; service-role-only internal routines remain closed.
create or replace function public.alabqari_register_push_fid(p_player_id uuid,p_device_id uuid,p_platform text,p_fcm_fid text)
returns uuid language plpgsql security definer set search_path = '' as $$
declare v_user uuid; v_id uuid;
begin
v_user:=public.alabqari_assert_owned_player(p_player_id);
if p_device_id is null or p_platform is null or p_platform not in ('android','web')
   or p_fcm_fid is null or char_length(p_fcm_fid) not between 10 and 256 then
  raise exception 'invalid_push_device' using errcode='22023';
end if;
if exists(select 1 from public.player_push_devices d where d.fcm_fid=p_fcm_fid
    and d.parent_user_id<>v_user) then
  raise exception 'push_fid_already_bound' using errcode='23505';
end if;
delete from public.player_push_devices
where parent_user_id=v_user
  and (device_id=p_device_id or fcm_fid=p_fcm_fid);
insert into public.player_push_devices(parent_user_id,player_id,device_id,platform,fcm_token,fcm_fid,is_active,last_seen_at,updated_at)
values(v_user,p_player_id,p_device_id,p_platform,null,p_fcm_fid,true,now(),now()) returning id into v_id;
insert into public.player_push_deliveries(notification_id,player_id,device_registration_id)
select n.id,n.player_id,v_id from public.player_notifications n
where n.player_id=p_player_id and n.read_at is null and n.created_at>=now()-interval '30 days'
on conflict(notification_id,device_registration_id) do nothing;
return v_id;
end; $$;

create or replace function public.alabqari_unregister_push_fid(p_player_id uuid,p_device_id uuid,p_fcm_fid text)
returns boolean language plpgsql security definer set search_path = '' as $$
declare v_user uuid; v_count integer;
begin v_user:=public.alabqari_assert_owned_player(p_player_id);
update public.player_push_devices set is_active=false,updated_at=now()
where parent_user_id=v_user and player_id=p_player_id and device_id=p_device_id and fcm_fid=p_fcm_fid and is_active=true;
get diagnostics v_count=row_count;
if v_count>0 then
 update public.player_push_deliveries d set status='skipped',locked_until=null,last_error_code='device_unregistered',updated_at=now()
 from public.player_push_devices pd where d.device_registration_id=pd.id and pd.parent_user_id=v_user
 and pd.player_id=p_player_id and pd.device_id=p_device_id and pd.fcm_fid=p_fcm_fid and d.status in ('pending','sending');
end if;
return v_count>0;
end; $$;

create or replace function public.alabqari_join_tournament(p_player_id uuid,p_tournament_id uuid)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_user uuid; v_kind text; v_social boolean := false;
begin
  v_user:=public.alabqari_assert_owned_player(p_player_id);
  select player_kind into v_kind from public.player_profiles where id=p_player_id;
  if v_kind='child' then
    select coalesce((select ps.social_features_disabled=false from public.parental_settings ps where ps.player_id=p_player_id),false) into v_social;
    if not v_social then raise exception 'social_features_disabled_by_parent' using errcode='42501'; end if;
  end if;
  return public.join_tournament(v_user,p_player_id,p_tournament_id);
end; $$;

create or replace function public.alabqari_create_friend_challenge(p_player_id uuid,p_level_id uuid)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_user uuid; v_kind text; v_social boolean := false; v_level public.game_levels%rowtype; v_code text; v_row public.friend_challenges%rowtype;
begin
  v_user:=public.alabqari_assert_owned_player(p_player_id);
  select player_kind into v_kind from public.player_profiles where id=p_player_id;
  if v_kind='child' then
    select coalesce((select ps.social_features_disabled=false from public.parental_settings ps where ps.player_id=p_player_id),false) into v_social;
    if not v_social then raise exception 'social_features_disabled_by_parent' using errcode='42501'; end if;
  end if;
  select l.* into v_level from public.game_levels l join public.game_modes m on m.id=l.mode_id and m.status='published'
    join public.game_worlds w on w.id=m.world_id and w.status='published' where l.id=p_level_id and l.status='published';
  if not found then raise exception 'published_level_not_found' using errcode='P0002'; end if;
  v_code:=upper(substr(encode(gen_random_bytes(8),'hex'),1,12));
  insert into public.friend_challenges(invite_code,creator_player_id,level_id,content_version,status,expires_at)
  values(v_code,p_player_id,p_level_id,v_level.content_version,'waiting',now()+interval '48 hours') returning * into v_row;
  return jsonb_build_object('ok',true,'challenge',jsonb_build_object('id',v_row.id,'invite_code',v_row.invite_code,
    'level_id',v_row.level_id,'status',v_row.status,'expires_at',v_row.expires_at));
end; $$;

create or replace function public.alabqari_join_friend_challenge(p_player_id uuid,p_invite_code text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_user uuid; v_kind text; v_social boolean := false; v_challenge public.friend_challenges%rowtype; v_updated public.friend_challenges%rowtype;
begin
  v_user:=public.alabqari_assert_owned_player(p_player_id);
  if p_invite_code is null or length(trim(p_invite_code)) not between 6 and 16 or upper(trim(p_invite_code)) !~ '^[A-Z0-9]+$' then
    raise exception 'invalid_invite_code' using errcode='22023';
  end if;
  select player_kind into v_kind from public.player_profiles where id=p_player_id;
  if v_kind='child' then
    select coalesce((select ps.social_features_disabled=false from public.parental_settings ps where ps.player_id=p_player_id),false) into v_social;
    if not v_social then raise exception 'social_features_disabled_by_parent' using errcode='42501'; end if;
  end if;
  select * into v_challenge from public.friend_challenges where invite_code=upper(trim(p_invite_code)) for update;
  if not found or v_challenge.status<>'waiting' or v_challenge.expires_at<=now() then raise exception 'challenge_not_available' using errcode='P0002'; end if;
  if v_challenge.creator_player_id=p_player_id then raise exception 'cannot_join_own_challenge' using errcode='22023'; end if;
  update public.friend_challenges set opponent_player_id=p_player_id,status='active'
  where id=v_challenge.id and status='waiting' and opponent_player_id is null returning * into v_updated;
  if not found then raise exception 'challenge_already_joined' using errcode='23505'; end if;
  return jsonb_build_object('ok',true,'challenge',jsonb_build_object('id',v_updated.id,'invite_code',v_updated.invite_code,
    'level_id',v_updated.level_id,'status',v_updated.status,'expires_at',v_updated.expires_at,'content_version',v_updated.content_version));
end; $$;

create or replace function public.alabqari_friend_challenges(p_player_id uuid)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_user uuid;
begin
  v_user:=public.alabqari_assert_owned_player(p_player_id);
  return jsonb_build_object('ok',true,'challenges',coalesce((
    select jsonb_agg(jsonb_build_object(
      'id',c.id,'inviteCode',case when c.creator_player_id=p_player_id then c.invite_code else null end,
      'isCreator',c.creator_player_id=p_player_id,'levelId',c.level_id,'levelTitle',coalesce(l.title_ar,'تحدي صديق'),
      'levelNumber',coalesce(l.level_number,0),
      'status',case when c.status in ('waiting','active') and c.expires_at<=now() then 'expired' else c.status end,
      'creatorScore',c.creator_score,'creatorStars',c.creator_stars,'opponentScore',c.opponent_score,
      'opponentStars',c.opponent_stars,'expiresAt',c.expires_at
    ) order by c.created_at desc)
    from (select * from public.friend_challenges f where f.creator_player_id=p_player_id or f.opponent_player_id=p_player_id
      order by f.created_at desc limit 30) c left join public.game_levels l on l.id=c.level_id
  ),'[]'::jsonb));
end; $$;

create or replace function public.alabqari_tournaments(p_player_id uuid)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_user uuid;
begin
  v_user:=public.alabqari_assert_owned_player(p_player_id);
  return jsonb_build_object('ok',true,'tournaments',coalesce((
    select jsonb_agg(jsonb_build_object(
      'id',t.id,'slug',t.slug,'title',t.title_ar,'description',t.description_ar,'status',t.status,
      'startsAt',t.starts_at,'endsAt',t.ends_at,
      'registrationOpen',(now()>=t.registration_opens_at and now()<t.registration_closes_at and now()<t.ends_at),
      'joined',coalesce(tp.status='active',false),'participantStatus',tp.status,
      'totalScore',coalesce(tp.total_score,0),'totalStars',coalesce(tp.total_stars,0),
      'roundsCompleted',coalesce(tp.rounds_completed,0),
      'rounds',coalesce((select jsonb_agg(jsonb_build_object(
        'id',r.id,'number',r.round_number,'levelId',r.level_id,'levelTitle',coalesce(gl.title_ar,'جولة'),
        'levelNumber',coalesce(gl.level_number,0),'difficulty',coalesce(gl.difficulty,'medium'),
        'status',r.status,'opensAt',r.opens_at,'closesAt',r.closes_at
      ) order by r.round_number) from public.tournament_rounds r left join public.game_levels gl on gl.id=r.level_id where r.tournament_id=t.id),'[]'::jsonb),
      'currentRound',(select jsonb_build_object('id',r.id,'levelId',r.level_id,'number',r.round_number,
        'title',coalesce(gl.title_ar,'جولة البطولة'))
        from public.tournament_rounds r left join public.game_levels gl on gl.id=r.level_id
        where r.tournament_id=t.id and r.status='open' and r.opens_at<=now() and r.closes_at>now()
        order by r.round_number limit 1),
      'leaderboard',coalesce((select jsonb_agg(jsonb_build_object(
        'rank',ranked.rank,'score',ranked.total_score,'roundsCompleted',ranked.rounds_completed,
        'stars',ranked.total_stars,'isCurrentPlayer',ranked.player_id=p_player_id
      ) order by ranked.rank) from (
        select row_number() over(order by p.total_score desc,p.rounds_completed desc,p.total_stars desc,p.joined_at asc) as rank,
          p.player_id,p.total_score,p.rounds_completed,p.total_stars
        from public.tournament_participants p where p.tournament_id=t.id and p.status='active' order by p.total_score desc,p.rounds_completed desc,p.total_stars desc,p.joined_at asc limit 10
      ) ranked),'[]'::jsonb)
    ) order by t.starts_at)
    from (select * from public.tournaments
      where status in ('published','active') and ends_at>now()
      order by starts_at limit 30) t
    left join public.tournament_participants tp
      on tp.tournament_id=t.id and tp.player_id=p_player_id
  ),'[]'::jsonb));
end; $$;


-- The authenticated surface is limited to the wrappers above. Protected base
-- tables stay revoked from direct writes; internal service-role RPCs stay private.
revoke all on function public.alabqari_join_tournament(uuid,uuid) from public,anon;
revoke all on function public.alabqari_create_friend_challenge(uuid,uuid) from public,anon;
revoke all on function public.alabqari_join_friend_challenge(uuid,text) from public,anon;
revoke all on function public.alabqari_friend_challenges(uuid) from public,anon;
revoke all on function public.alabqari_tournaments(uuid) from public,anon;
revoke all on function public.alabqari_start_attempt(uuid,uuid,uuid,uuid,uuid) from public,anon;
revoke all on function public.alabqari_submit_attempt(uuid,jsonb) from public,anon;
revoke all on function public.alabqari_record_failed_attempt(uuid,uuid,uuid,timestamptz) from public,anon;
revoke all on function public.alabqari_get_progress(uuid) from public,anon;
revoke all on function public.alabqari_claim_guest_progress(uuid,uuid,jsonb) from public,anon;
revoke all on function public.alabqari_store_snapshot(uuid) from public,anon;
revoke all on function public.alabqari_purchase_cosmetic(uuid,uuid) from public,anon;
revoke all on function public.alabqari_equip_cosmetic(uuid,uuid) from public,anon;
revoke all on function public.alabqari_hints(uuid,uuid) from public,anon;
revoke all on function public.alabqari_unlock_third_hint(uuid,uuid) from public,anon;
revoke all on function public.alabqari_claim_task(uuid,uuid) from public,anon;
revoke all on function public.alabqari_notifications(uuid) from public,anon;
revoke all on function public.alabqari_mark_notification_read(uuid,uuid) from public,anon;
revoke all on function public.alabqari_world_pair_rewards(uuid) from public,anon;
revoke all on function public.alabqari_claim_world_pair_reward(uuid,smallint,uuid) from public,anon;
revoke all on function public.alabqari_register_push_fid(uuid,uuid,text,text) from public,anon;
revoke all on function public.alabqari_unregister_push_fid(uuid,uuid,text) from public,anon;

grant execute on function public.alabqari_join_tournament(uuid,uuid) to authenticated;
grant execute on function public.alabqari_create_friend_challenge(uuid,uuid) to authenticated;
grant execute on function public.alabqari_join_friend_challenge(uuid,text) to authenticated;
grant execute on function public.alabqari_friend_challenges(uuid) to authenticated;
grant execute on function public.alabqari_tournaments(uuid) to authenticated;
grant execute on function public.alabqari_start_attempt(uuid,uuid,uuid,uuid,uuid) to authenticated;
grant execute on function public.alabqari_submit_attempt(uuid,jsonb) to authenticated;
grant execute on function public.alabqari_record_failed_attempt(uuid,uuid,uuid,timestamptz) to authenticated;
grant execute on function public.alabqari_get_progress(uuid) to authenticated;
grant execute on function public.alabqari_claim_guest_progress(uuid,uuid,jsonb) to authenticated;
grant execute on function public.alabqari_store_snapshot(uuid) to authenticated;
grant execute on function public.alabqari_purchase_cosmetic(uuid,uuid) to authenticated;
grant execute on function public.alabqari_equip_cosmetic(uuid,uuid) to authenticated;
grant execute on function public.alabqari_hints(uuid,uuid) to authenticated;
grant execute on function public.alabqari_unlock_third_hint(uuid,uuid) to authenticated;
grant execute on function public.alabqari_claim_task(uuid,uuid) to authenticated;
grant execute on function public.alabqari_notifications(uuid) to authenticated;
grant execute on function public.alabqari_mark_notification_read(uuid,uuid) to authenticated;
grant execute on function public.alabqari_world_pair_rewards(uuid) to authenticated;
grant execute on function public.alabqari_claim_world_pair_reward(uuid,smallint,uuid) to authenticated;
grant execute on function public.alabqari_register_push_fid(uuid,uuid,text,text) to authenticated;
grant execute on function public.alabqari_unregister_push_fid(uuid,uuid,text) to authenticated;

commit;
