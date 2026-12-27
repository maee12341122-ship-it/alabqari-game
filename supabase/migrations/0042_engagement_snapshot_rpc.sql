-- AL ABQARI | Migration 0042
-- Replace the read-heavy engagement dashboard API with one authenticated RPC.
-- All player-specific rows are scoped to auth.uid() through owned-player check.

begin;

create or replace function public.alabqari_engagement_snapshot(p_player_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid;
  v_today date := (now() at time zone 'UTC')::date;
  v_week_start date;
  v_month_start date;
  v_month_end date;
  v_season_key text;
  v_season jsonb;
  v_challenge_id uuid;
  v_challenge jsonb;
  v_tasks jsonb;
  v_leaderboard jsonb;
  v_player_rank bigint;
  v_products jsonb;
  v_active_cosmetic_key text;
  v_active_cosmetics jsonb;
  v_world_rewards jsonb;
  v_published_levels jsonb;
  v_owned_product_ids jsonb;
begin
  v_user := public.alabqari_assert_owned_player(p_player_id);
  v_week_start := v_today - (extract(isodow from v_today)::integer - 1);
  v_month_start := date_trunc('month', v_today::timestamp)::date;
  v_month_end := (v_month_start + interval '1 month')::date;
  v_season_key := 'season-' || to_char(v_month_start, 'YYYY-MM');

  insert into public.leaderboard_seasons(season_key,title_ar,starts_at,ends_at,status)
  values(v_season_key,
    'موسم ' || to_char(v_month_start,'YYYY') || ' / ' || to_char(v_month_start,'MM'),
    v_month_start::timestamp at time zone 'UTC',
    v_month_end::timestamp at time zone 'UTC',
    'active')
  on conflict(season_key) do nothing;

  select jsonb_build_object('id',s.id,'season_key',s.season_key,'title_ar',s.title_ar,
      'starts_at',s.starts_at,'ends_at',s.ends_at)
    into v_season
  from public.leaderboard_seasons s where s.season_key=v_season_key;

  -- Preserve the former API's deterministic daily challenge fallback. The
  -- fallback is inserted once per UTC date and remains stable for all players.
  select dc.id into v_challenge_id
  from public.daily_challenges dc
  where dc.challenge_date=v_today and dc.status='published'
  order by dc.mode_id limit 1;

  if v_challenge_id is null then
    insert into public.daily_challenges(
      challenge_date,mode_id,level_id,title_ar,rules,reward_coins,status
    )
    select v_today,c.mode_id,c.id,'تحدي العبقري اليومي',
      jsonb_build_object('rule','complete_level','score_weight',1),25,'published'
    from (
      select gl.id,gm.id as mode_id,
        row_number() over(order by gl.level_number,gl.id) as row_number,
        count(*) over() as total_count
      from public.game_levels gl
      join public.game_modes gm on gm.id=gl.mode_id and gm.status='published'
      join public.game_worlds gw on gw.id=gm.world_id and gw.status='published'
      join public.level_content lc on lc.level_id=gl.id
      where gl.status='published'
      order by gl.level_number,gl.id
      limit 1000
    ) c
    where c.row_number=((floor(extract(epoch from (v_today::timestamp at time zone 'UTC'))/86400)::bigint % c.total_count)+1)
    on conflict(challenge_date,mode_id) do nothing;

    select dc.id into v_challenge_id
    from public.daily_challenges dc
    where dc.challenge_date=v_today and dc.status='published'
    order by dc.mode_id limit 1;
  end if;

  if v_challenge_id is not null then
    select jsonb_build_object(
      'id',dc.id,
      'challenge_date',dc.challenge_date,
      'title_ar',dc.title_ar,
      'reward_coins',dc.reward_coins,
      'level_id',dc.level_id,
      'mode_id',dc.mode_id,
      'completed',coalesce(cr.completed_at is not null,false),
      'score',cr.score,
      'completedAt',cr.completed_at,
      'level',jsonb_build_object(
        'id',gl.id,'number',gl.level_number,'title',gl.title_ar,
        'difficulty',gl.difficulty,'contentVersion',gl.content_version,
        'content',coalesce(lc.content,'{}'::jsonb)
      )
    ) into v_challenge
    from public.daily_challenges dc
    join public.game_levels gl on gl.id=dc.level_id and gl.status='published'
    join public.level_content lc on lc.level_id=gl.id
    left join public.challenge_results cr
      on cr.challenge_id=dc.id and cr.player_id=p_player_id and cr.validation_status='accepted'
    where dc.id=v_challenge_id;
  end if;

  select coalesce(jsonb_agg(jsonb_build_object(
      'id',td.id,'task_key',td.task_key,'title_ar',td.title_ar,
      'description_ar',td.description_ar,'period',td.period,
      'target_count',td.target_count,'reward_coins',td.reward_coins,'reward_xp',td.reward_xp,
      'progressId',ptp.id,'periodStart',case when td.period='daily' then v_today else v_week_start end,
      'progressCount',coalesce(ptp.progress_count,0),
      'completed',coalesce(ptp.completed_at is not null,false),
      'claimed',coalesce(ptp.claimed_at is not null,false)
    ) order by td.period,td.task_key),'[]'::jsonb)
  into v_tasks
  from public.task_definitions td
  left join public.player_task_progress ptp
    on ptp.task_id=td.id and ptp.player_id=p_player_id
    and ptp.period_start=case when td.period='daily' then v_today else v_week_start end
  where td.status='published'
    and (td.starts_at is null or td.starts_at<=now())
    and (td.ends_at is null or td.ends_at>now());

  select coalesce(jsonb_agg(jsonb_build_object(
      'rank',ranked.rank,'playerId',ranked.player_id,
      'displayName','لاعب ' || ranked.rank::text,
      'score',ranked.score_points,'completedLevels',ranked.completed_levels,
      'isCurrentPlayer',ranked.player_id=p_player_id
    ) order by ranked.rank),'[]'::jsonb)
  into v_leaderboard
  from (
    select row_number() over(order by s.score_points desc,s.updated_at asc,s.player_id) as rank,
      s.player_id,s.score_points,s.completed_levels
    from public.season_player_scores s
    where s.season_id=(select id from public.leaderboard_seasons where season_key=v_season_key)
    order by s.score_points desc,s.updated_at asc,s.player_id
    limit 50
  ) ranked;

  select ranked.rank into v_player_rank
  from (
    select row_number() over(order by s.score_points desc,s.updated_at asc,s.player_id) as rank,s.player_id
    from public.season_player_scores s
    where s.season_id=(select id from public.leaderboard_seasons where season_key=v_season_key)
    order by s.score_points desc,s.updated_at asc,s.player_id
    limit 50
  ) ranked where ranked.player_id=p_player_id;

  if v_player_rank is null and exists(
    select 1 from public.season_player_scores s
    where s.season_id=(select id from public.leaderboard_seasons where season_key=v_season_key)
      and s.player_id=p_player_id
  ) then
    select 1+count(*) into v_player_rank
    from public.season_player_scores own
    join public.season_player_scores other on other.season_id=own.season_id
      and other.score_points>own.score_points
    where own.season_id=(select id from public.leaderboard_seasons where season_key=v_season_key)
      and own.player_id=p_player_id;
  end if;

  select coalesce(jsonb_agg(jsonb_build_object(
    'id',sp.id,'product_key',sp.product_key,'title_ar',sp.title_ar,
    'description_ar',sp.description_ar,'grants',sp.grants
  ) order by sp.product_key),'[]'::jsonb)
  into v_products
  from public.store_products sp
  where sp.is_active=true and sp.product_type='cosmetic';

  select ps.active_cosmetic_key,coalesce(ps.active_cosmetics,'{}'::jsonb)
    into v_active_cosmetic_key,v_active_cosmetics
  from public.player_settings ps where ps.player_id=p_player_id;

  select coalesce(public.get_world_pair_reward_status(v_user,p_player_id),'[]'::jsonb)
    into v_world_rewards;

  select coalesce(jsonb_agg(jsonb_build_object(
    'id',levels.id,'number',levels.level_number,'title',levels.title_ar,
    'difficulty',levels.difficulty,'contentVersion',levels.content_version,
    'content',levels.content
  ) order by levels.level_number,levels.id),'[]'::jsonb)
  into v_published_levels
  from (
    select gl.id,gl.level_number,gl.title_ar,gl.difficulty,gl.content_version,lc.content
    from public.game_levels gl
    join public.game_modes gm on gm.id=gl.mode_id and gm.status='published'
    join public.game_worlds gw on gw.id=gm.world_id and gw.status='published'
    join public.level_content lc on lc.level_id=gl.id
    where gl.status='published'
    order by gl.level_number,gl.id
    limit 1000
  ) levels;

  select coalesce(jsonb_agg(pc.product_id),'[]'::jsonb)
  into v_owned_product_ids from public.player_cosmetics pc where pc.player_id=p_player_id;

  return jsonb_build_object(
    'ok',true,'date',v_today,'season',v_season,'challenge',v_challenge,
    'tasks',v_tasks,'leaderboard',v_leaderboard,'playerRank',v_player_rank,
    'products',v_products,'activeCosmeticKey',v_active_cosmetic_key,
    'activeCosmetics',coalesce(v_active_cosmetics,'{}'::jsonb),
    'worldPairRewards',v_world_rewards,'publishedLevels',v_published_levels,
    'ownedProductIds',v_owned_product_ids
  );
end;
$$;

revoke all on function public.alabqari_engagement_snapshot(uuid) from public,anon;
grant execute on function public.alabqari_engagement_snapshot(uuid) to authenticated;

commit;
