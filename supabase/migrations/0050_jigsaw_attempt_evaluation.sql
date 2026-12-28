-- AL ABQARI | Migration 0050
-- Keep the former code_breaker content contract while validating the new
-- picture-arrangement game. No mistake/attempt penalty is applied to Jigsaw.

begin;

-- Jigsaw levels do not use mistake cooldowns. Keep a server attempt session
-- so the normal authenticated result pipeline can still credit progress.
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
  v_parental_allows boolean := false;
  v_is_jigsaw boolean := false;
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

  select exists (
    select 1 from public.level_content lc
    where lc.level_id=p_level_id and lc.content->>'kind'='code_breaker'
  ) into v_is_jigsaw;
  if not v_is_jigsaw then
    select cooldown_until into v_cooldown from public.level_attempt_cooldowns
      where player_id=p_player_id and level_id=p_level_id;
    if v_cooldown is not null and v_cooldown > now() then
      raise exception 'level_cooldown_active:%', ceil(extract(epoch from (v_cooldown-now())))::integer
        using errcode='P0001';
    end if;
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

  v_kind := v_content->>'kind';
  if v_kind <> 'code_breaker' then
    select cooldown_until into v_cooldown from public.level_attempt_cooldowns
      where player_id=v_session.player_id and level_id=v_session.level_id;
    if v_cooldown is not null and v_cooldown>now() then
      raise exception 'level_cooldown_active:%',ceil(extract(epoch from (v_cooldown-now())))::integer using errcode='P0001';
    end if;
  end if;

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
  elsif v_kind='code_breaker' then
    -- The visual Jigsaw client submits the existing content answer token.
    -- Moves are informational; wrong attempts and mistake penalties are not used.
    v_correct := nullif(v_content->>'answer','') is not null
      and p_answers->>'code'=v_content->>'answer';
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
  v_score := greatest(100,case
    when v_kind='memory' then v_pairs*100-v_mistakes*25
    when v_kind='matching' then v_pairs*200-v_mistakes*30
    when v_kind='code_breaker' then 1200-v_duration*5
    else 1000-least(700,v_duration*5)
  end);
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

commit;
