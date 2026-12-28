-- AL ABQARI | Migration 0051
-- Daily challenge rewards are claimed explicitly by the player after completion.
-- Existing results are marked claimed because the previous trigger auto-credited them.

begin;

alter table public.challenge_results
  add column if not exists claimed_at timestamptz;

update public.challenge_results
set claimed_at=completed_at
where claimed_at is null and completed_at is not null;

create or replace function public.apply_level_engagement()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_season_id uuid;
  v_old_points integer;
  v_new_points integer;
  v_delta integer := 0;
  v_is_new_level boolean := false;
  v_task public.task_definitions%rowtype;
  v_period_start date;
  v_event_rows integer;
  v_daily_challenge_id uuid;
  v_challenge public.daily_challenges%rowtype;
begin
  if new.validation_status <> 'accepted' or not new.completed then return new; end if;

  -- Ensure the current UTC month has a season even if players never open the hub.
  insert into public.leaderboard_seasons(season_key,title_ar,starts_at,ends_at,status)
  values (
    'season-' || to_char(timezone('UTC',now()), 'YYYY-MM'),
    'موسم ' || to_char(timezone('UTC',now()), 'YYYY / MM'),
    date_trunc('month',timezone('UTC',now())),
    date_trunc('month',timezone('UTC',now())) + interval '1 month',
    'active'
  )
  on conflict (season_key) do nothing;

  select id into v_season_id from public.leaderboard_seasons
  where status='active' and starts_at <= now() and ends_at > now()
  order by starts_at desc limit 1;

  if v_season_id is not null then
    v_new_points := greatest(0,new.score) + greatest(0,new.stars) * 50;
    select best_points into v_old_points from public.season_level_bests
      where season_id=v_season_id and player_id=new.player_id and level_id=new.level_id
      for update;
    if not found then
      insert into public.season_level_bests(season_id,player_id,level_id,best_points)
      values(v_season_id,new.player_id,new.level_id,v_new_points);
      v_delta := v_new_points;
      v_is_new_level := true;
    elsif v_new_points > v_old_points then
      update public.season_level_bests set best_points=v_new_points,updated_at=now()
      where season_id=v_season_id and player_id=new.player_id and level_id=new.level_id;
      v_delta := v_new_points-v_old_points;
    end if;
    insert into public.season_player_scores(season_id,player_id,score_points,completed_levels)
    values(v_season_id,new.player_id,v_delta,case when v_is_new_level then 1 else 0 end)
    on conflict(season_id,player_id) do update set
      score_points=public.season_player_scores.score_points+excluded.score_points,
      completed_levels=public.season_player_scores.completed_levels+excluded.completed_levels,
      updated_at=now();
  end if;

  -- Update each active daily/weekly mission once per distinct level in its period.
  for v_task in
    select * from public.task_definitions
    where status='published' and metric='complete_unique_levels'
      and (starts_at is null or starts_at <= now())
      and (ends_at is null or ends_at > now())
  loop
    v_period_start := case when v_task.period='daily'
      then timezone('UTC',now())::date
      else date_trunc('week',timezone('UTC',now()))::date end;

    insert into public.player_task_events(player_id,task_id,level_id,period_start)
    values(new.player_id,v_task.id,new.level_id,v_period_start)
    on conflict(player_id,task_id,level_id,period_start) do nothing;
    get diagnostics v_event_rows = row_count;

    if v_event_rows > 0 then
      insert into public.player_task_progress(player_id,task_id,period_start,progress_count,completed_at)
      select new.player_id,v_task.id,v_period_start,1,
        case when v_task.target_count <= 1 then now() else null end
      on conflict(player_id,task_id,period_start) do update set
        progress_count=public.player_task_progress.progress_count+1,
        completed_at=case
          when public.player_task_progress.progress_count+1 >= v_task.target_count
          then coalesce(public.player_task_progress.completed_at,now())
          else public.player_task_progress.completed_at end,
        updated_at=now();
    end if;
  end loop;

  -- A daily reward is granted only when the player entered the published
  -- challenge card; completing the same level from the normal world is not enough.
  select s.daily_challenge_id into v_daily_challenge_id
  from public.attempt_sessions s
  where s.id = new.client_attempt_id
    and s.player_id = new.player_id
    and s.level_id = new.level_id
  limit 1;

  if v_daily_challenge_id is not null then
    select * into v_challenge
    from public.daily_challenges
    where id = v_daily_challenge_id
      and challenge_date = timezone('UTC',now())::date
      and level_id = new.level_id
      and status = 'published';

    if found then
      insert into public.challenge_results(challenge_id,player_id,score,completed_at,validation_status)
      values(v_challenge.id,new.player_id,new.score,now(),'accepted')
      on conflict(challenge_id,player_id) do nothing;
    end if;
  end if;

  return new;
end;
$$;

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
      'claimed',coalesce(cr.claimed_at is not null,false),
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

create or replace function public.alabqari_claim_daily_challenge(
  p_player_id uuid,
  p_challenge_id uuid
) returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid;
  v_reward_coins integer := 0;
  v_claimed_at timestamptz;
  v_transaction_rows integer := 0;
  v_coins_balance bigint := 0;
begin
  v_user := public.alabqari_assert_owned_player(p_player_id);
  if p_challenge_id is null then
    raise exception 'daily_challenge_not_found' using errcode='P0002';
  end if;

  select dc.reward_coins, cr.claimed_at
    into v_reward_coins, v_claimed_at
  from public.daily_challenges dc
  join public.challenge_results cr on cr.challenge_id=dc.id
  where dc.id=p_challenge_id
    and dc.challenge_date=timezone('UTC',now())::date
    and dc.status='published'
    and cr.player_id=p_player_id
    and cr.validation_status='accepted'
    and cr.completed_at is not null
  for update of cr;

  if not found then
    raise exception 'daily_challenge_not_completed' using errcode='P0002';
  end if;

  if v_claimed_at is null then
    update public.challenge_results
      set claimed_at=now()
    where challenge_id=p_challenge_id
      and player_id=p_player_id
      and claimed_at is null;

    if v_reward_coins > 0 then
      insert into public.wallet_transactions(
        player_id,transaction_type,currency,amount,source,reference_id,idempotency_key,metadata
      ) values (
        p_player_id,'earn','coins',v_reward_coins,'daily_challenge',p_challenge_id::text,
        'daily-challenge:' || p_challenge_id::text,
        jsonb_build_object('challenge_id',p_challenge_id)
      ) on conflict(player_id,idempotency_key) do nothing;
      get diagnostics v_transaction_rows = row_count;

      if v_transaction_rows > 0 then
        update public.player_wallets
          set coins_balance=coins_balance+v_reward_coins,updated_at=now()
        where player_id=p_player_id;
      end if;
    end if;
  end if;

  select coins_balance into v_coins_balance
  from public.player_wallets where player_id=p_player_id;
  if not found then
    raise exception 'wallet_not_found' using errcode='P0002';
  end if;

  return jsonb_build_object(
    'already_claimed',v_claimed_at is not null,
    'coins_awarded',case when v_claimed_at is null then v_reward_coins else 0 end,
    'coins_balance',v_coins_balance
  );
end;
$$;

revoke all on function public.alabqari_claim_daily_challenge(uuid,uuid) from public,anon;
grant execute on function public.alabqari_claim_daily_challenge(uuid,uuid) to authenticated;

revoke all on function public.alabqari_engagement_snapshot(uuid) from public,anon;
grant execute on function public.alabqari_engagement_snapshot(uuid) to authenticated;

commit;
