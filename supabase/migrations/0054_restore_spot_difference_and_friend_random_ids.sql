-- AL ABQARI 0054: restore spot-difference validation and qualify pgcrypto.
-- Preserves the current authenticated submission checks, scoring for all existing
-- modes, and existing function ACLs. No player rows or balances are changed.

begin;

CREATE OR REPLACE FUNCTION public.alabqari_submit_attempt(p_attempt_id uuid, p_answers jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$;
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

  elsif v_kind='spot_difference' then
    v_correct := v_mistakes between 0 and 500
      and jsonb_typeof(p_answers->'differences')='array'
      and jsonb_typeof(v_content->'reference_tiles')='array'
      and jsonb_typeof(v_content->'target_tiles')='array'
      and jsonb_typeof(v_content->'difference_indices')='array'
      and jsonb_array_length(v_content->'reference_tiles')=(v_content->>'grid_size')::integer*(v_content->>'grid_size')::integer
      and jsonb_array_length(v_content->'target_tiles')=(v_content->>'grid_size')::integer*(v_content->>'grid_size')::integer
      and p_answers->'differences'=v_content->'difference_indices'
      and v_content->'difference_indices'=(
        select coalesce(jsonb_agg(to_jsonb(i) order by i),'[]'::jsonb)
        from generate_series(0,(v_content->>'grid_size')::integer*(v_content->>'grid_size')::integer-1) i
        where v_content->'reference_tiles'->i <> v_content->'target_tiles'->i
      );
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
  if v_kind in ('memory','matching','spot_difference') then
    v_stars := case when v_mistakes=0 and v_duration <= case when v_kind='matching' then 75 when v_kind='spot_difference' then 45 else 60 end then 3
      when v_mistakes<=2 then 2 else 1 end;
  else
    v_stars := case when v_duration<=20 then 3 when v_duration<=45 then 2 else 1 end;
  end if;
  v_score := greatest(100,case
    when v_kind='memory' then v_pairs*100-v_mistakes*25
    when v_kind='matching' then v_pairs*200-v_mistakes*30
    when v_kind='spot_difference' then 1100-least(700,v_duration*5)-v_mistakes*35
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
$function$;


CREATE OR REPLACE FUNCTION public.alabqari_create_friend_challenge_v2(p_player_id uuid, p_level_id uuid DEFAULT NULL::uuid, p_world_id uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$;
declare
  v_user uuid;
  v_kind text;
  v_social boolean := false;
  v_level public.game_levels%rowtype;
  v_world_title text;
  v_world_id uuid;
  v_target_count integer;
  v_scope text;
  v_code text;
  v_row public.friend_challenges%rowtype;
begin
  v_user:=public.alabqari_assert_owned_player(p_player_id);
  if (case when p_level_id is null then 0 else 1 end + case when p_world_id is null then 0 else 1 end) <> 1 then
    raise exception 'select_one_challenge_target' using errcode='22023';
  end if;
  select player_kind into v_kind from public.player_profiles where id=p_player_id;
  if v_kind='child' then
    select coalesce((select ps.social_features_disabled=false from public.parental_settings ps where ps.player_id=p_player_id),false) into v_social;
    if not v_social then raise exception 'social_features_disabled_by_parent' using errcode='42501'; end if;
  end if;
  if p_level_id is not null then
    select l.* into v_level from public.game_levels l
      join public.game_modes m on m.id=l.mode_id and m.status='published'
      join public.game_worlds w on w.id=m.world_id and w.status='published'
      where l.id=p_level_id and l.status='published';
    if not found then raise exception 'published_level_not_found' using errcode='P0002'; end if;
    v_scope:='level';
    v_world_id:=null;
    v_target_count:=1;
  else
    select w.id,w.title_ar,count(l.id)::integer into v_world_id,v_world_title,v_target_count
    from public.game_worlds w
      join public.game_modes m on m.world_id=w.id and m.status='published'
      join public.game_levels l on l.mode_id=m.id and l.status='published'
    where w.id=p_world_id and w.status='published'
    group by w.id,w.title_ar;
    if not found or v_target_count<1 then raise exception 'published_world_not_found' using errcode='P0002'; end if;
    select l.* into v_level from public.game_levels l
      join public.game_modes m on m.id=l.mode_id and m.status='published'
      where m.world_id=v_world_id and l.status='published'
      order by l.level_number,l.id limit 1;
    v_scope:='world';
  end if;
  v_code:=upper(substr(encode(extensions.gen_random_bytes(8),'hex'),1,12));
  insert into public.friend_challenges(
    invite_code,creator_player_id,level_id,content_version,status,expires_at,
    scope,world_id,target_level_count,creator_completed_levels,opponent_completed_levels
  ) values(
    v_code,p_player_id,v_level.id,v_level.content_version,'waiting',
    now()+case when v_scope='world' then interval '7 days' else interval '48 hours' end,
    v_scope,v_world_id,v_target_count,0,0
  ) returning * into v_row;
  return jsonb_build_object('ok',true,'challenge',jsonb_build_object(
    'id',v_row.id,'invite_code',v_row.invite_code,'scope',v_row.scope,
    'level_id',v_row.level_id,'world_id',v_row.world_id,'world_title',v_world_title,
    'target_level_count',v_row.target_level_count,'status',v_row.status,'expires_at',v_row.expires_at
  ));
end;
$function$;


CREATE OR REPLACE FUNCTION public.alabqari_create_friend_challenge(p_player_id uuid, p_level_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$;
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
  v_code:=upper(substr(encode(extensions.gen_random_bytes(8),'hex'),1,12));
  insert into public.friend_challenges(invite_code,creator_player_id,level_id,content_version,status,expires_at)
  values(v_code,p_player_id,p_level_id,v_level.content_version,'waiting',now()+interval '48 hours') returning * into v_row;
  return jsonb_build_object('ok',true,'challenge',jsonb_build_object('id',v_row.id,'invite_code',v_row.invite_code,
    'level_id',v_row.level_id,'status',v_row.status,'expires_at',v_row.expires_at));
end; $function$;


CREATE OR REPLACE FUNCTION public.alabqari_my_friend_code(p_player_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$;
declare v_code text;
begin
  perform public.alabqari_assert_owned_player(p_player_id);
  perform public.alabqari_assert_social_allowed(p_player_id);
  select friend_code into v_code from public.player_friend_codes where player_id=p_player_id;
  if v_code is null then
    loop
      v_code := upper(substr(encode(extensions.gen_random_bytes(8),'hex'),1,10));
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
$function$;


commit;
