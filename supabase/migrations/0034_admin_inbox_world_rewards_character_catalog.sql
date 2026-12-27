-- AL ABQARI | Migration 0034
-- Audited admin wallet operations, scheduled in-app notifications, guaranteed
-- world-pair rewards, and an expanded editable cosmetic catalogue.

-- Distinct equipment slots let the player combine an avatar with accessories.
alter table public.player_settings
  add column if not exists active_cosmetics jsonb not null default '{}'::jsonb;

-- Player-facing notification inbox. Only the owning account can read/mark read.
create table if not exists public.admin_notification_jobs (
  id uuid primary key default gen_random_uuid(),
  created_by uuid not null references auth.users(id) on delete restrict,
  title_ar text not null check (char_length(trim(title_ar)) between 1 and 100),
  body_ar text not null check (char_length(trim(body_ar)) between 1 and 1000),
  audience text not null check (audience in ('all_active','selected')),
  selected_player_ids uuid[] not null default '{}',
  scheduled_at timestamptz not null default now(),
  status text not null default 'queued' check (status in ('queued','sent','failed')),
  recipient_count integer not null default 0 check (recipient_count >= 0),
  sent_at timestamptz,
  error_code text,
  created_at timestamptz not null default now(),
  check ((audience = 'all_active') or cardinality(selected_player_ids) > 0)
);
create index if not exists admin_notification_jobs_due_idx
  on public.admin_notification_jobs(status, scheduled_at) where status='queued';

create table if not exists public.player_notifications (
  id uuid primary key default gen_random_uuid(),
  job_id uuid not null references public.admin_notification_jobs(id) on delete cascade,
  player_id uuid not null references public.player_profiles(id) on delete cascade,
  title_ar text not null,
  body_ar text not null,
  created_at timestamptz not null default now(),
  read_at timestamptz,
  unique(job_id, player_id)
);
create index if not exists player_notifications_unread_idx
  on public.player_notifications(player_id, created_at desc) where read_at is null;

alter table public.admin_notification_jobs enable row level security;
alter table public.player_notifications enable row level security;
create policy admin_notification_jobs_admin_read on public.admin_notification_jobs
  for select to authenticated
  using (public.has_admin_role(array['owner','admin','content_editor','support','analyst']::public.admin_role[]));
create policy player_notifications_owner_read on public.player_notifications
  for select to authenticated using (public.owns_player(player_id));
create policy player_notifications_owner_mark_read on public.player_notifications
  for update to authenticated using (public.owns_player(player_id))
  with check (public.owns_player(player_id));
revoke all on public.admin_notification_jobs from anon, authenticated;
grant select on public.admin_notification_jobs to authenticated;
grant all on public.admin_notification_jobs to service_role;
revoke insert, delete on public.player_notifications from anon, authenticated;
grant select on public.player_notifications to authenticated;
grant update(read_at) on public.player_notifications to authenticated;
grant all on public.player_notifications to service_role;

-- A job is expanded into one durable inbox message per active recipient.
-- The unique(job_id, player_id) key makes repeated scheduler ticks idempotent.
create or replace function public.dispatch_due_admin_notification_jobs(p_limit integer default 20)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_job public.admin_notification_jobs%rowtype;
  v_added integer;
  v_total integer := 0;
begin
  if p_limit < 1 or p_limit > 100 then
    raise exception 'invalid_dispatch_limit' using errcode='22023';
  end if;
  for v_job in
    select * from public.admin_notification_jobs
    where status='queued' and scheduled_at <= now()
    order by scheduled_at, created_at
    limit p_limit
    for update skip locked
  loop
    begin
      if v_job.audience='all_active' then
        insert into public.player_notifications(job_id,player_id,title_ar,body_ar)
        select v_job.id,p.id,v_job.title_ar,v_job.body_ar
        from public.player_profiles p
        where p.is_active=true
        on conflict(job_id,player_id) do nothing;
      else
        insert into public.player_notifications(job_id,player_id,title_ar,body_ar)
        select v_job.id,p.id,v_job.title_ar,v_job.body_ar
        from public.player_profiles p
        where p.is_active=true and p.id=any(v_job.selected_player_ids)
        on conflict(job_id,player_id) do nothing;
      end if;
      get diagnostics v_added = row_count;
      update public.admin_notification_jobs
      set status='sent', sent_at=now(), recipient_count=recipient_count+v_added, error_code=null
      where id=v_job.id;
      v_total := v_total + 1;
    exception when others then
      update public.admin_notification_jobs
      set status='failed', error_code='dispatch_failed'
      where id=v_job.id;
    end;
  end loop;
  return v_total;
end;
$$;
revoke all on function public.dispatch_due_admin_notification_jobs(integer) from public, anon, authenticated;
grant execute on function public.dispatch_due_admin_notification_jobs(integer) to service_role;

-- Guaranteed rewards for each consecutive pair of published worlds (1+2, 3+4, ...).
create table if not exists public.world_pair_reward_definitions (
  pair_number smallint primary key check (pair_number between 1 and 5),
  reward_coins integer not null check (reward_coins > 0),
  reward_xp integer not null check (reward_xp > 0),
  is_active boolean not null default true
);
insert into public.world_pair_reward_definitions(pair_number,reward_coins,reward_xp,is_active)
values (1,250,100,true),(2,350,140,true),(3,450,180,true),(4,600,240,true),(5,800,320,true)
on conflict(pair_number) do update set
  reward_coins=excluded.reward_coins,reward_xp=excluded.reward_xp,is_active=true;

create table if not exists public.world_pair_reward_claims (
  id uuid primary key default gen_random_uuid(),
  player_id uuid not null references public.player_profiles(id) on delete cascade,
  pair_number smallint not null references public.world_pair_reward_definitions(pair_number),
  request_id uuid not null,
  reward_coins integer not null,
  reward_xp integer not null,
  claimed_at timestamptz not null default now(),
  unique(player_id,pair_number),
  unique(player_id,request_id)
);
create index if not exists world_pair_reward_claims_player_idx
  on public.world_pair_reward_claims(player_id,pair_number);
alter table public.world_pair_reward_definitions enable row level security;
alter table public.world_pair_reward_claims enable row level security;
create policy world_pair_reward_definitions_read on public.world_pair_reward_definitions
  for select to anon,authenticated using (is_active=true);
create policy world_pair_reward_claims_owner_read on public.world_pair_reward_claims
  for select to authenticated using (public.owns_player(player_id));
grant select on public.world_pair_reward_definitions to anon,authenticated;
grant select on public.world_pair_reward_claims to authenticated;
grant all on public.world_pair_reward_claims to service_role;

create or replace function public.get_world_pair_reward_status(p_parent_user_id uuid,p_player_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_result jsonb;
begin
  if not exists(select 1 from public.player_profiles p where p.id=p_player_id
    and p.parent_user_id=p_parent_user_id and p.is_active=true) then
    raise exception 'player_not_owned' using errcode='42501';
  end if;
  with ranked_worlds as (
    select w.id,row_number() over(order by w.sort_order,w.id) as world_number
    from public.game_worlds w where w.status='published'
  ), pairs as (
    select d.pair_number,d.reward_coins,d.reward_xp,
      w1.id as first_world_id,w2.id as second_world_id
    from public.world_pair_reward_definitions d
    left join ranked_worlds w1 on w1.world_number=(d.pair_number*2)-1
    left join ranked_worlds w2 on w2.world_number=d.pair_number*2
    where d.is_active=true
  ), counts as (
    select p.*,
      (select count(*) from public.game_levels gl
        join public.game_modes gm on gm.id=gl.mode_id
        where gm.status='published' and gl.status='published'
          and gm.world_id in (p.first_world_id,p.second_world_id))::integer as total_levels,
      (select count(*) from public.game_levels gl
        join public.game_modes gm on gm.id=gl.mode_id
        join public.player_progress pp on pp.level_id=gl.id and pp.player_id=p_player_id and pp.completed=true
        where gm.status='published' and gl.status='published'
          and gm.world_id in (p.first_world_id,p.second_world_id))::integer as completed_levels,
      exists(select 1 from public.world_pair_reward_claims c
        where c.player_id=p_player_id and c.pair_number=p.pair_number) as claimed
    from pairs p
  )
  select coalesce(jsonb_agg(jsonb_build_object(
    'pairNumber',pair_number,
    'firstWorldNumber',(pair_number*2)-1,
    'secondWorldNumber',pair_number*2,
    'title',format('العالمان %s و%s',(pair_number*2)-1,pair_number*2),
    'rewardCoins',reward_coins,
    'rewardXp',reward_xp,
    'completedLevels',completed_levels,
    'totalLevels',total_levels,
    'unlocked',(total_levels>0 and completed_levels=total_levels),
    'claimed',claimed
  ) order by pair_number),'[]'::jsonb)
  into v_result from counts;
  return v_result;
end;
$$;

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
  v_status := public.get_world_pair_reward_status(p_parent_user_id,p_player_id);
  select value into v_pair from jsonb_array_elements(v_status) where (value->>'pairNumber')::smallint=p_pair_number;
  if v_pair is null then raise exception 'reward_pair_not_available' using errcode='P0002'; end if;
  if coalesce((v_pair->>'claimed')::boolean,false) then
    select * into v_claim from public.world_pair_reward_claims
      where player_id=p_player_id and pair_number=p_pair_number;
    select coins_balance,xp_balance into v_coins_balance,v_xp_balance
      from public.player_wallets where player_id=p_player_id;
    return jsonb_build_object('already_claimed',true,'coins_balance',v_coins_balance,'xp_balance',v_xp_balance);
  end if;
  if not coalesce((v_pair->>'unlocked')::boolean,false) then
    raise exception 'world_pair_not_completed' using errcode='22023';
  end if;
  v_coins := (v_pair->>'rewardCoins')::integer;
  v_xp := (v_pair->>'rewardXp')::integer;
  perform 1 from public.player_wallets where player_id=p_player_id for update;
  insert into public.world_pair_reward_claims(player_id,pair_number,request_id,reward_coins,reward_xp)
  values(p_player_id,p_pair_number,p_request_id,v_coins,v_xp)
  on conflict(player_id,pair_number) do nothing
  returning * into v_claim;
  if v_claim.id is null then
    select coins_balance,xp_balance into v_coins_balance,v_xp_balance
      from public.player_wallets where player_id=p_player_id;
    return jsonb_build_object('already_claimed',true,'coins_balance',v_coins_balance,'xp_balance',v_xp_balance);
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
revoke all on function public.get_world_pair_reward_status(uuid,uuid) from public,anon,authenticated;
revoke all on function public.claim_world_pair_reward(uuid,uuid,smallint,uuid) from public,anon,authenticated;
grant execute on function public.get_world_pair_reward_status(uuid,uuid) to service_role;
grant execute on function public.claim_world_pair_reward(uuid,uuid,smallint,uuid) to service_role;

-- Admin wallet operations are performed only by service_role after Backend
-- authenticates the caller; this RPC independently checks the actor's role.
create or replace function public.admin_adjust_player_wallet(
  p_actor_user_id uuid,p_player_id uuid,p_currency text,p_amount bigint,p_reason text,p_request_id uuid
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_balance bigint;
  v_coins bigint;
  v_gems bigint;
  v_xp bigint;
  v_key text := 'admin_adjust:'||p_request_id::text;
  v_exists boolean;
begin
  if not exists(select 1 from public.admin_members a where a.user_id=p_actor_user_id
    and a.is_active=true and a.role in ('owner','admin')) then
    raise exception 'admin_permission_required' using errcode='42501';
  end if;
  if p_currency not in ('coins','gems','xp') or p_amount=0 or abs(p_amount)>1000000
    or length(trim(coalesce(p_reason,'')))<3 or length(trim(p_reason))>250 or p_request_id is null then
    raise exception 'invalid_wallet_adjustment' using errcode='22023';
  end if;
  if not exists(select 1 from public.player_profiles p where p.id=p_player_id and p.is_active=true) then
    raise exception 'player_not_found' using errcode='P0002';
  end if;
  perform 1 from public.player_wallets where player_id=p_player_id for update;
  select exists(select 1 from public.wallet_transactions where player_id=p_player_id and idempotency_key=v_key)
    into v_exists;
  if v_exists then
    select coins_balance,gems_balance,xp_balance into v_coins,v_gems,v_xp
      from public.player_wallets where player_id=p_player_id;
    return jsonb_build_object('already_processed',true,'coins_balance',v_coins,'gems_balance',v_gems,'xp_balance',v_xp);
  end if;
  if p_currency='coins' then
    update public.player_wallets set coins_balance=coins_balance+p_amount,updated_at=now()
      where player_id=p_player_id and coins_balance+p_amount>=0 returning coins_balance into v_balance;
  elsif p_currency='gems' then
    update public.player_wallets set gems_balance=gems_balance+p_amount,updated_at=now()
      where player_id=p_player_id and gems_balance+p_amount>=0 returning gems_balance into v_balance;
  else
    update public.player_wallets set xp_balance=xp_balance+p_amount,updated_at=now()
      where player_id=p_player_id and xp_balance+p_amount>=0 returning xp_balance into v_balance;
  end if;
  if v_balance is null then raise exception 'wallet_balance_cannot_be_negative' using errcode='22023'; end if;
  insert into public.wallet_transactions(player_id,transaction_type,currency,amount,source,reference_id,idempotency_key,metadata)
  values(p_player_id,'adjustment',p_currency,p_amount,'admin_adjustment',p_actor_user_id::text,v_key,
    jsonb_build_object('reason',trim(p_reason),'actor_user_id',p_actor_user_id,'request_id',p_request_id));
  insert into public.admin_audit_logs(actor_user_id,action,entity_type,entity_id,details)
  values(p_actor_user_id,'wallet.adjusted','player_wallet',p_player_id::text,
    jsonb_build_object('currency',p_currency,'amount',p_amount,'reason',trim(p_reason),'request_id',p_request_id));
  select coins_balance,gems_balance,xp_balance into v_coins,v_gems,v_xp
    from public.player_wallets where player_id=p_player_id;
  return jsonb_build_object('already_processed',false,'coins_balance',v_coins,'gems_balance',v_gems,'xp_balance',v_xp);
end;
$$;
revoke all on function public.admin_adjust_player_wallet(uuid,uuid,text,bigint,text,uuid) from public,anon,authenticated;
grant execute on function public.admin_adjust_player_wallet(uuid,uuid,text,bigint,text,uuid) to service_role;

-- Eight ocean-adventure character avatars and further cosmetic slots. Prices
-- are virtual coins; they are not real-money billing products.
insert into public.store_products(product_key,product_type,title_ar,description_ar,grants,is_active)
values
 ('cosmetic_ocean_octopus','cosmetic','أخطبوط المحيط','شخصية أخطبوط صغيرة مرحة.','{"coins_cost":500,"cosmetic_key":"ocean_octopus","slot_key":"avatar","emoji":"🐙","rarity":"common"}',true),
 ('cosmetic_ocean_turtle','cosmetic','السلحفاة المستكشفة','سلحفاة بحرية تحمل أدوات الاستكشاف.','{"coins_cost":900,"cosmetic_key":"ocean_turtle","slot_key":"avatar","emoji":"🐢","rarity":"common"}',true),
 ('cosmetic_fox_avatar','cosmetic','الثعلب المغامر','ثعلب سريع يحب الاكتشاف.','{"coins_cost":1500,"cosmetic_key":"fox_avatar","slot_key":"avatar","emoji":"🦊","rarity":"rare"}',true),
 ('cosmetic_owl_avatar','cosmetic','البومة العالمة','بومة ذكية تجمع أسرار المحيط.','{"coins_cost":2400,"cosmetic_key":"owl_avatar","slot_key":"avatar","emoji":"🦉","rarity":"rare"}',true),
 ('cosmetic_robot_avatar','cosmetic','الروبوت الذكي','روبوت يساعدك في حل الألغاز.','{"coins_cost":3500,"cosmetic_key":"robot_avatar","slot_key":"avatar","emoji":"🤖","rarity":"epic"}',true),
 ('cosmetic_ocean_whale_pirate','cosmetic','الحوت القرصان','حوت قرصان يبحث عن الكنوز.','{"coins_cost":5000,"cosmetic_key":"ocean_whale_pirate","slot_key":"avatar","emoji":"🐳","rarity":"epic"}',true),
 ('cosmetic_ocean_dragon','cosmetic','تنين المحيط','تنين أسطوري من أعماق البحر.','{"coins_cost":7500,"cosmetic_key":"ocean_dragon","slot_key":"avatar","emoji":"🐉","rarity":"legendary"}',true),
 ('cosmetic_ocean_phoenix','cosmetic','العنقاء الأسطورية','عنقاء نادرة تضيء أعماق المحيط.','{"coins_cost":11000,"cosmetic_key":"ocean_phoenix","slot_key":"avatar","emoji":"🔥","rarity":"legendary"}',true),
 ('cosmetic_ocean_hat','cosmetic','قبعة المستكشف','قبعة بحرية لمغامرتك.','{"coins_cost":700,"cosmetic_key":"ocean_hat","slot_key":"hat","emoji":"🧢"}',true),
 ('cosmetic_ocean_glasses','cosmetic','نظارات الغواص','نظارات أنيقة للغوص.','{"coins_cost":500,"cosmetic_key":"ocean_glasses","slot_key":"glasses","emoji":"🥽"}',true),
 ('cosmetic_ocean_outfit','cosmetic','بدلة الغواص','ملابس مناسبة لمغامرات الأعماق.','{"coins_cost":1200,"cosmetic_key":"ocean_outfit","slot_key":"outfit","emoji":"🦺"}',true),
 ('cosmetic_ocean_frame','cosmetic','إطار اللؤلؤ','إطار بحري لصورة الحساب.','{"coins_cost":800,"cosmetic_key":"ocean_frame","slot_key":"frame","emoji":"🖼️"}',true),
 ('cosmetic_ocean_background','cosmetic','خلفية الشعب المرجانية','خلفية ملونة للشخصية.','{"coins_cost":900,"cosmetic_key":"ocean_background","slot_key":"background","emoji":"🪸"}',true),
 ('cosmetic_ocean_companion','cosmetic','مرافق السمكة الصغيرة','رفيق يرافقك في الرحلة.','{"coins_cost":1500,"cosmetic_key":"ocean_companion","slot_key":"companion","emoji":"🐠"}',true),
 ('cosmetic_ocean_win_effect','cosmetic','أثر الفوز الفيروزي','مؤثر بصري عند إكمال المرحلة.','{"coins_cost":1300,"cosmetic_key":"ocean_win_effect","slot_key":"win_effect","emoji":"✨"}',true)
on conflict(product_key) do update set
  title_ar=excluded.title_ar,description_ar=excluded.description_ar,
  grants=excluded.grants,is_active=true;

-- Keep existing single-slot clients compatible while enabling independent
-- cosmetic slots for future Flutter UI.
create or replace function public.equip_player_cosmetic(
  p_parent_user_id uuid,p_player_id uuid,p_product_id uuid
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_cosmetic_key text;
  v_slot_key text;
  v_active jsonb;
begin
  if not exists(select 1 from public.player_profiles p where p.id=p_player_id
    and p.parent_user_id=p_parent_user_id and p.is_active=true) then
    raise exception 'player_not_owned' using errcode='42501';
  end if;
  select sp.grants->>'cosmetic_key',coalesce(sp.grants->>'slot_key','avatar')
    into v_cosmetic_key,v_slot_key
  from public.store_products sp
  join public.player_cosmetics pc on pc.product_id=sp.id and pc.player_id=p_player_id
  where sp.id=p_product_id and sp.product_type='cosmetic' and sp.is_active=true;
  if v_cosmetic_key is null or length(trim(v_cosmetic_key))=0 then
    raise exception 'cosmetic_not_owned' using errcode='42501';
  end if;
  if v_slot_key !~ '^[a-z_]{2,24}$' then raise exception 'invalid_cosmetic_slot' using errcode='22023'; end if;
  update public.player_settings
  set active_cosmetics=jsonb_set(coalesce(active_cosmetics,'{}'::jsonb),array[v_slot_key],to_jsonb(v_cosmetic_key),true),
      active_cosmetic_key=case when v_slot_key='avatar' then v_cosmetic_key else active_cosmetic_key end,
      updated_at=now()
  where player_id=p_player_id
  returning active_cosmetics into v_active;
  return jsonb_build_object('equipped_cosmetic_key',v_cosmetic_key,'slot_key',v_slot_key,'active_cosmetics',coalesce(v_active,'{}'::jsonb));
end;
$$;
revoke all on function public.equip_player_cosmetic(uuid,uuid,uuid) from public,anon,authenticated;
grant execute on function public.equip_player_cosmetic(uuid,uuid,uuid) to service_role;

-- The existing RPC had a hard-coded 10,000 coin ceiling. Raise only that guard
-- to permit the requested 11,000-coin phoenix; preserve all ledger semantics.
create or replace function public.purchase_player_cosmetic(
  p_parent_user_id uuid,p_player_id uuid,p_product_id uuid
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_product public.store_products%rowtype;
  v_cost integer;
  v_balance bigint;
  v_inserted uuid;
begin
  if not exists(select 1 from public.player_profiles p where p.id=p_player_id and p.parent_user_id=p_parent_user_id and p.is_active=true) then
    raise exception 'player_not_owned' using errcode='42501';
  end if;
  select * into v_product from public.store_products
    where id=p_product_id and is_active=true and product_type='cosmetic';
  if not found then raise exception 'product_not_available' using errcode='P0002'; end if;
  v_cost := coalesce((v_product.grants->>'coins_cost')::integer,0);
  if v_cost < 1 or v_cost > 20000 then raise exception 'invalid_product_cost' using errcode='22023'; end if;
  select coins_balance into v_balance from public.player_wallets where player_id=p_player_id for update;
  if v_balance is null then raise exception 'wallet_not_found' using errcode='P0002'; end if;
  if exists(select 1 from public.player_cosmetics where player_id=p_player_id and product_id=p_product_id) then
    return jsonb_build_object('already_owned',true,'coins_spent',0,'coins_balance',v_balance);
  end if;
  if v_balance < v_cost then raise exception 'insufficient_coins' using errcode='22023'; end if;
  insert into public.player_cosmetics(player_id,product_id) values(p_player_id,p_product_id) returning product_id into v_inserted;
  insert into public.wallet_transactions(player_id,transaction_type,currency,amount,source,reference_id,idempotency_key,metadata)
  values(p_player_id,'spend','coins',-v_cost,'cosmetic_purchase',p_product_id::text,
    'cosmetic:'||p_product_id::text,jsonb_build_object('product_key',v_product.product_key));
  update public.player_wallets set coins_balance=coins_balance-v_cost,updated_at=now() where player_id=p_player_id;
  return jsonb_build_object('already_owned',false,'coins_spent',v_cost,
    'coins_balance',(select coins_balance from public.player_wallets where player_id=p_player_id));
end;
$$;
revoke all on function public.purchase_player_cosmetic(uuid,uuid,uuid) from public,anon,authenticated;
grant execute on function public.purchase_player_cosmetic(uuid,uuid,uuid) to service_role;
