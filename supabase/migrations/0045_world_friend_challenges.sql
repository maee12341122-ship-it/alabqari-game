-- AL ABQARI | Migration 0045 — world-wide friend challenges and live progress.
-- Backward compatible: existing single-level invitations remain valid and level UUIDs are unchanged.
begin;

alter table public.friend_challenges
  add column if not exists scope text not null default 'level' check (scope in ('level','world')),
  add column if not exists world_id uuid references public.game_worlds(id) on delete restrict,
  add column if not exists target_level_count integer not null default 1 check (target_level_count > 0),
  add column if not exists creator_completed_levels integer not null default 0 check (creator_completed_levels >= 0),
  add column if not exists opponent_completed_levels integer not null default 0 check (opponent_completed_levels >= 0);

alter table public.friend_challenges drop constraint if exists friend_challenges_scope_target_check;
alter table public.friend_challenges add constraint friend_challenges_scope_target_check
  check ((scope='level' and world_id is null and target_level_count=1)
      or (scope='world' and world_id is not null));

create table if not exists public.friend_challenge_entries (
  challenge_id uuid not null references public.friend_challenges(id) on delete cascade,
  player_id uuid not null references public.player_profiles(id) on delete cascade,
  level_id uuid not null references public.game_levels(id) on delete restrict,
  best_score integer not null default 0 check (best_score >= 0),
  best_stars smallint not null default 0 check (best_stars between 0 and 3),
  updated_at timestamptz not null default now(),
  primary key(challenge_id,player_id,level_id)
);
create index if not exists friend_challenge_entries_player_idx
  on public.friend_challenge_entries(challenge_id,player_id,updated_at desc);
alter table public.friend_challenge_entries enable row level security;
drop policy if exists friend_challenge_entries_participant_read on public.friend_challenge_entries;
create policy friend_challenge_entries_participant_read on public.friend_challenge_entries
  for select to authenticated using (exists (
    select 1 from public.friend_challenges c where c.id=challenge_id
      and (public.owns_player(c.creator_player_id) or public.owns_player(c.opponent_player_id))
  ));
grant select on public.friend_challenge_entries to authenticated;
grant all on public.friend_challenge_entries to service_role;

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
        and p_player_id in (c.creator_player_id,c.opponent_player_id)
        and (
          (coalesce(c.scope,'level')='level' and c.level_id=p_level_id
            and c.content_version=v_level.content_version)
          or (c.scope='world' and c.world_id in (
            select m.world_id from public.game_modes m where m.id=v_level.mode_id
          ))
        )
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
    v_answer := coalesce(p_answers->>'code','');
    v_correct := v_answer ~ '^[1-9][0-9]{3}$'
      and v_answer=v_content->>'answer'
      and length(v_content->>'answer')=4
      and substr(v_content->>'answer',1,1)<>substr(v_content->>'answer',2,1)
      and substr(v_content->>'answer',1,1)<>substr(v_content->>'answer',3,1)
      and substr(v_content->>'answer',1,1)<>substr(v_content->>'answer',4,1)
      and substr(v_content->>'answer',2,1)<>substr(v_content->>'answer',3,1)
      and substr(v_content->>'answer',2,1)<>substr(v_content->>'answer',4,1)
      and substr(v_content->>'answer',3,1)<>substr(v_content->>'answer',4,1)
      and v_mistakes between 0 and 500
      and jsonb_typeof(v_content->'clues')='array'
      and jsonb_array_length(v_content->'clues') between 2 and 8
      and (select count(distinct clue->>'guess') from jsonb_array_elements(v_content->'clues') clue)=jsonb_array_length(v_content->'clues')
      and not exists (
        select 1 from jsonb_array_elements(v_content->'clues') clue
        where (clue->>'guess') !~ '^[0-9]{4}$'
          or (clue->>'exact')::integer < 0
          or (clue->>'misplaced')::integer < 0
          or (clue->>'exact')::integer+(clue->>'misplaced')::integer > 4
          or (select count(*) from generate_series(1,4) pos
              where substr(v_content->>'answer',pos,1)=substr(clue->>'guess',pos,1)) <> (clue->>'exact')::integer
          or ((select count(*) from generate_series(1,4) pos
              where position(substr(v_content->>'answer',pos,1) in clue->>'guess')>0)
              - (clue->>'exact')::integer) <> (clue->>'misplaced')::integer
      )
      and (select count(*) from generate_series(1000,9999) candidate
        where substr(candidate::text,1,1)<>substr(candidate::text,2,1)
          and substr(candidate::text,1,1)<>substr(candidate::text,3,1)
          and substr(candidate::text,1,1)<>substr(candidate::text,4,1)
          and substr(candidate::text,2,1)<>substr(candidate::text,3,1)
          and substr(candidate::text,2,1)<>substr(candidate::text,4,1)
          and substr(candidate::text,3,1)<>substr(candidate::text,4,1)
          and not exists (
            select 1 from jsonb_array_elements(v_content->'clues') clue
            where (select count(*) from generate_series(1,4) pos
                     where substr(candidate::text,pos,1)=substr(clue->>'guess',pos,1)) <> (clue->>'exact')::integer
              or ((select count(*) from generate_series(1,4) pos
                     where position(substr(candidate::text,pos,1) in clue->>'guess')>0)
                  - (select count(*) from generate_series(1,4) pos
                     where substr(candidate::text,pos,1)=substr(clue->>'guess',pos,1))) <> (clue->>'misplaced')::integer
          ))=1;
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
  if v_kind in ('memory','matching','spot_difference','code_breaker') then
    v_stars := case when v_mistakes=0 and v_duration <=
      case when v_kind='matching' then 75 when v_kind='spot_difference' then 45 else 60 end then 3
      when v_mistakes<=2 then 2 else 1 end;
  else
    v_stars := case when v_duration<=20 then 3 when v_duration<=45 then 2 else 1 end;
  end if;
  v_score := greatest(100,case when v_kind='memory' then v_pairs*100-v_mistakes*25
    when v_kind='matching' then v_pairs*200-v_mistakes*30
    when v_kind='spot_difference' then 1100-least(700,v_duration*5)-v_mistakes*35
    when v_kind='code_breaker' then 1200-least(700,v_duration*5)-v_mistakes*45
    else 1000-least(700,v_duration*5) end);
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

create or replace function public.alabqari_create_friend_challenge_v2(
  p_player_id uuid,
  p_level_id uuid default null,
  p_world_id uuid default null
) returns jsonb
language plpgsql security definer set search_path = '' as $$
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
  v_code:=upper(substr(encode(gen_random_bytes(8),'hex'),1,12));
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
$$;

create or replace function public.alabqari_friend_challenges(p_player_id uuid)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_user uuid;
begin
  v_user:=public.alabqari_assert_owned_player(p_player_id);
  return jsonb_build_object('ok',true,'challenges',coalesce((
    select jsonb_agg(jsonb_build_object(
      'id',c.id,
      'inviteCode',case when c.creator_player_id=p_player_id then c.invite_code else null end,
      'isCreator',c.creator_player_id=p_player_id,
      'scope',coalesce(c.scope,'level'),
      'levelId',c.level_id,
      'levelTitle',coalesce(l.title_ar,'تحدي صديق'),
      'levelNumber',coalesce(l.level_number,0),
      'worldId',c.world_id,
      'worldTitle',coalesce(w.title_ar,'عالم العبقري'),
      'targetLevelCount',coalesce(c.target_level_count,1),
      'creatorCompletedLevels',coalesce(c.creator_completed_levels,0),
      'opponentCompletedLevels',coalesce(c.opponent_completed_levels,0),
      'status',case when c.status in ('waiting','active') and c.expires_at<=now() then 'expired' else c.status end,
      'creatorScore',c.creator_score,'creatorStars',c.creator_stars,
      'opponentScore',c.opponent_score,'opponentStars',c.opponent_stars,
      'expiresAt',c.expires_at
    ) order by c.created_at desc)
    from (select * from public.friend_challenges f where f.creator_player_id=p_player_id or f.opponent_player_id=p_player_id
      order by f.created_at desc limit 30) c
      left join public.game_levels l on l.id=c.level_id
      left join public.game_worlds w on w.id=c.world_id
  ),'[]'::jsonb));
end; $$;

create or replace function public.apply_friend_challenge_result()
returns trigger language plpgsql security definer set search_path = '' as $$
declare
  v_challenge_id uuid;
  v_challenge public.friend_challenges%rowtype;
  v_world_id uuid;
  v_player_score integer;
  v_player_stars integer;
  v_player_completed integer;
  v_creator_score integer;
  v_creator_stars integer;
  v_creator_completed integer;
  v_opponent_score integer;
  v_opponent_stars integer;
  v_opponent_completed integer;
begin
  if new.validation_status <> 'accepted' or not new.completed then return new; end if;
  select s.friend_challenge_id into v_challenge_id
    from public.attempt_sessions s
    where s.id=new.client_attempt_id and s.player_id=new.player_id and s.level_id=new.level_id limit 1;
  if v_challenge_id is null then return new; end if;
  select * into v_challenge from public.friend_challenges
    where id=v_challenge_id and status='active' and expires_at>now() for update;
  if not found then return new; end if;
  if new.player_id not in (v_challenge.creator_player_id,v_challenge.opponent_player_id) then return new; end if;
  if coalesce(v_challenge.scope,'level')='level' then
    if new.level_id<>v_challenge.level_id then return new; end if;
  else
    select m.world_id into v_world_id from public.game_levels l join public.game_modes m on m.id=l.mode_id where l.id=new.level_id;
    if v_world_id is null or v_world_id<>v_challenge.world_id then return new; end if;
  end if;
  insert into public.friend_challenge_entries(challenge_id,player_id,level_id,best_score,best_stars)
    values(v_challenge_id,new.player_id,new.level_id,new.score,new.stars)
    on conflict(challenge_id,player_id,level_id) do update
      set best_score=greatest(public.friend_challenge_entries.best_score,excluded.best_score),
          best_stars=greatest(public.friend_challenge_entries.best_stars,excluded.best_stars),
          updated_at=now();
  select coalesce(sum(e.best_score),0),coalesce(sum(e.best_stars),0),count(*)::integer
    into v_player_score,v_player_stars,v_player_completed
    from public.friend_challenge_entries e where e.challenge_id=v_challenge_id and e.player_id=new.player_id;
  if new.player_id=v_challenge.creator_player_id then
    update public.friend_challenges set creator_score=v_player_score,creator_stars=v_player_stars,
      creator_completed_levels=v_player_completed where id=v_challenge_id;
  else
    update public.friend_challenges set opponent_score=v_player_score,opponent_stars=v_player_stars,
      opponent_completed_levels=v_player_completed where id=v_challenge_id;
  end if;
  select creator_score,creator_stars,creator_completed_levels,
         opponent_score,opponent_stars,opponent_completed_levels
    into v_creator_score,v_creator_stars,v_creator_completed,
         v_opponent_score,v_opponent_stars,v_opponent_completed
    from public.friend_challenges where id=v_challenge_id;
  update public.friend_challenges set
    status=case when v_creator_completed>=target_level_count and v_opponent_completed>=target_level_count then 'completed' else 'active' end,
    completed_at=case when v_creator_completed>=target_level_count and v_opponent_completed>=target_level_count then coalesce(completed_at,now()) else null end
    where id=v_challenge_id;
  return new;
end;
$$;

drop trigger if exists level_attempts_friend_challenge on public.level_attempts;
create trigger level_attempts_friend_challenge
after insert on public.level_attempts
for each row execute function public.apply_friend_challenge_result();

revoke all on function public.alabqari_create_friend_challenge_v2(uuid,uuid,uuid) from public,anon;
grant execute on function public.alabqari_create_friend_challenge_v2(uuid,uuid,uuid) to authenticated;
revoke all on function public.alabqari_friend_challenges(uuid) from public,anon;
grant execute on function public.alabqari_friend_challenges(uuid) to authenticated;

commit;
