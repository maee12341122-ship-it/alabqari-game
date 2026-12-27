-- AL ABQARI | Migration 0037
-- Make scheduled notification creation atomic/idempotent and serialize pair reward claims.

-- Older jobs created before this migration receive stable one-off request IDs.
alter table public.admin_notification_jobs
  add column if not exists request_id uuid;
update public.admin_notification_jobs
set request_id = gen_random_uuid()
where request_id is null;
alter table public.admin_notification_jobs
  alter column request_id set not null;
create unique index if not exists admin_notification_jobs_actor_request_uidx
  on public.admin_notification_jobs(created_by, request_id);

create or replace function public.admin_schedule_notification_job(
  p_actor_user_id uuid,
  p_title_ar text,
  p_body_ar text,
  p_audience text,
  p_selected_player_ids uuid[],
  p_scheduled_at timestamptz,
  p_request_id uuid
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_selected_ids uuid[] := '{}'::uuid[];
  v_job public.admin_notification_jobs%rowtype;
  v_active_count integer;
begin
  if not exists (
    select 1 from public.admin_members a
    where a.user_id=p_actor_user_id and a.is_active=true
      and a.role in ('owner','admin')
  ) then
    raise exception 'admin_permission_required' using errcode='42501';
  end if;
  if p_request_id is null then
    raise exception 'invalid_notification_request' using errcode='22023';
  end if;

  -- Return an already-created job before validating time/recipient state. A
  -- retried request must remain idempotent even after its scheduled time passes
  -- or a selected player becomes inactive.
  select * into v_job from public.admin_notification_jobs
  where created_by=p_actor_user_id and request_id=p_request_id;
  if found then
    return jsonb_build_object(
      'already_exists',true,
      'job',jsonb_build_object(
        'id',v_job.id,'title_ar',v_job.title_ar,'body_ar',v_job.body_ar,
        'audience',v_job.audience,'scheduled_at',v_job.scheduled_at,
        'status',v_job.status,'created_at',v_job.created_at
      )
    );
  end if;

  select coalesce(array_agg(distinct selected.id order by selected.id), '{}'::uuid[])
    into v_selected_ids
  from unnest(coalesce(p_selected_player_ids, '{}'::uuid[])) as selected(id);

  if length(trim(coalesce(p_title_ar,''))) not between 1 and 100
    or length(trim(coalesce(p_body_ar,''))) not between 1 and 1000
    or p_audience is null or p_audience not in ('all_active','selected')
    or p_scheduled_at is null
    or p_scheduled_at < now() - interval '1 minute'
    or p_scheduled_at > now() + interval '365 days'
    or cardinality(v_selected_ids) > 1000 then
    raise exception 'invalid_notification_request' using errcode='22023';
  end if;

  if p_audience='selected' then
    select count(distinct id)::integer into v_active_count
    from public.player_profiles
    where is_active=true and id=any(v_selected_ids);
    if cardinality(v_selected_ids)=0 or v_active_count <> cardinality(v_selected_ids) then
      raise exception 'selected_players_invalid_or_inactive' using errcode='22023';
    end if;
  else
    v_selected_ids := '{}'::uuid[];
  end if;

  insert into public.admin_notification_jobs(
    created_by,request_id,title_ar,body_ar,audience,selected_player_ids,scheduled_at,status
  ) values (
    p_actor_user_id,p_request_id,trim(p_title_ar),trim(p_body_ar),p_audience,v_selected_ids,p_scheduled_at,'queued'
  )
  on conflict(created_by,request_id) do nothing
  returning * into v_job;

  if v_job.id is null then
    select * into v_job from public.admin_notification_jobs
    where created_by=p_actor_user_id and request_id=p_request_id;
    return jsonb_build_object(
      'already_exists',true,
      'job',jsonb_build_object(
        'id',v_job.id,'title_ar',v_job.title_ar,'body_ar',v_job.body_ar,
        'audience',v_job.audience,'scheduled_at',v_job.scheduled_at,
        'status',v_job.status,'created_at',v_job.created_at
      )
    );
  end if;

  insert into public.admin_audit_logs(actor_user_id,action,entity_type,entity_id,details)
  values(p_actor_user_id,'notification.scheduled','admin_notification_job',v_job.id::text,
    jsonb_build_object(
      'audience',v_job.audience,
      'scheduled_at',v_job.scheduled_at,
      'recipient_selection_count',case when v_job.audience='selected' then cardinality(v_selected_ids) else null end,
      'request_id',p_request_id
    ));

  return jsonb_build_object(
    'already_exists',false,
    'job',jsonb_build_object(
      'id',v_job.id,'title_ar',v_job.title_ar,'body_ar',v_job.body_ar,
      'audience',v_job.audience,'scheduled_at',v_job.scheduled_at,
      'status',v_job.status,'created_at',v_job.created_at
    )
  );
end;
$$;
revoke all on function public.admin_schedule_notification_job(uuid,text,text,text,uuid[],timestamptz,uuid)
  from public,anon,authenticated;
grant execute on function public.admin_schedule_notification_job(uuid,text,text,text,uuid[],timestamptz,uuid)
  to service_role;

-- Lock the wallet before checking unlock/claim state. The unique player/pair
-- constraint remains the final guard, while the row lock makes retries linearizable.
create or replace function public.claim_world_pair_reward(
  p_parent_user_id uuid,p_player_id uuid,p_pair_number smallint,p_request_id uuid
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_status jsonb;
  v_pair jsonb;
  v_claim public.world_pair_reward_claims%rowtype;
  v_coins integer;
  v_xp integer;
  v_coins_balance bigint;
  v_xp_balance bigint;
begin
  if not exists(select 1 from public.player_profiles p where p.id=p_player_id
    and p.parent_user_id=p_parent_user_id and p.is_active=true) then
    raise exception 'player_not_owned' using errcode='42501';
  end if;
  if p_pair_number not between 1 and 5 or p_request_id is null then
    raise exception 'invalid_reward_request' using errcode='22023';
  end if;

  perform 1 from public.player_wallets where player_id=p_player_id for update;
  if not found then raise exception 'wallet_not_found' using errcode='P0002'; end if;

  select * into v_claim from public.world_pair_reward_claims
  where player_id=p_player_id and pair_number=p_pair_number;
  if found then
    select coins_balance,xp_balance into v_coins_balance,v_xp_balance
    from public.player_wallets where player_id=p_player_id;
    return jsonb_build_object('already_claimed',true,
      'coins_balance',v_coins_balance,'xp_balance',v_xp_balance);
  end if;

  v_status := public.get_world_pair_reward_status(p_parent_user_id,p_player_id);
  select value into v_pair from jsonb_array_elements(v_status)
    where (value->>'pairNumber')::smallint=p_pair_number;
  if v_pair is null then raise exception 'reward_pair_not_available' using errcode='P0002'; end if;
  if not coalesce((v_pair->>'unlocked')::boolean,false) then
    raise exception 'world_pair_not_completed' using errcode='22023';
  end if;

  v_coins := (v_pair->>'rewardCoins')::integer;
  v_xp := (v_pair->>'rewardXp')::integer;
  insert into public.world_pair_reward_claims(player_id,pair_number,request_id,reward_coins,reward_xp)
  values(p_player_id,p_pair_number,p_request_id,v_coins,v_xp)
  on conflict(player_id,pair_number) do nothing
  returning * into v_claim;
  if v_claim.id is null then
    select coins_balance,xp_balance into v_coins_balance,v_xp_balance
    from public.player_wallets where player_id=p_player_id;
    return jsonb_build_object('already_claimed',true,
      'coins_balance',v_coins_balance,'xp_balance',v_xp_balance);
  end if;

  insert into public.wallet_transactions(player_id,transaction_type,currency,amount,source,reference_id,idempotency_key,metadata)
  values(p_player_id,'earn','coins',v_coins,'world_pair_reward',p_pair_number::text,
    'world_pair:'||p_pair_number::text||':coins',jsonb_build_object('pair_number',p_pair_number,'request_id',p_request_id));
  insert into public.wallet_transactions(player_id,transaction_type,currency,amount,source,reference_id,idempotency_key,metadata)
  values(p_player_id,'earn','xp',v_xp,'world_pair_reward',p_pair_number::text,
    'world_pair:'||p_pair_number::text||':xp',jsonb_build_object('pair_number',p_pair_number,'request_id',p_request_id));
  update public.player_wallets set coins_balance=coins_balance+v_coins,xp_balance=xp_balance+v_xp,updated_at=now()
  where player_id=p_player_id returning coins_balance,xp_balance into v_coins_balance,v_xp_balance;
  return jsonb_build_object('already_claimed',false,'coins_awarded',v_coins,'xp_awarded',v_xp,
    'coins_balance',v_coins_balance,'xp_balance',v_xp_balance);
end;
$$;
revoke all on function public.claim_world_pair_reward(uuid,uuid,smallint,uuid) from public,anon,authenticated;
grant execute on function public.claim_world_pair_reward(uuid,uuid,smallint,uuid) to service_role;
