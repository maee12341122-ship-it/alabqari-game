-- AL ABQARI | Migration 0011
-- Hints, daily/weekly missions, seasonal leaderboards and cosmetic economy.
-- Apply after 0010_verified_progress.sql.

begin;

create table if not exists public.level_hints (
  level_id uuid primary key references public.game_levels(id) on delete cascade,
  hint_one text not null,
  hint_two text not null,
  hint_three text not null,
  updated_at timestamptz not null default now(),
  check (char_length(trim(hint_one)) between 1 and 500),
  check (char_length(trim(hint_two)) between 1 and 500),
  check (char_length(trim(hint_three)) between 1 and 500)
);

insert into public.level_hints(level_id, hint_one, hint_two, hint_three)
select
  lc.level_id,
  case lc.content->>'kind'
    when 'word' then 'اربط معنى الصورة والوصف بالكلمة قبل ترتيب الحروف.'
    when 'memory' then 'ركز على الرموز ومواقع البطاقات، وحاول تذكر ما ظهر لك.'
    else 'حدد المطلوب أولاً، ثم استبعد الخيار الذي لا يطابق المعطيات.'
  end,
  case lc.content->>'kind'
    when 'word' then 'تبدأ الكلمة بحرف: ' || coalesce(substring(lc.content->>'answer' from 1 for 1), '؟')
    when 'memory' then 'اقلب البطاقات بهدوء، وابدأ بالرموز التي تتذكر أماكنها.'
    else coalesce(nullif(lc.content->>'explanation_ar',''), 'قارن بين الخيارات واستبعد ما لا يطابق المعطيات.')
  end,
  case lc.content->>'kind'
    when 'word' then 'الإجابة: ' || coalesce(lc.content->>'answer','راجع الحروف المتاحة.')
    when 'memory' then 'ابحث عن كل زوج متطابق، ولا تكرر فتح البطاقات التي حفظت مكانها.'
    else 'راجع قاعدة السؤال خطوة بخطوة، ولا تتسرع في الاختيار.'
  end
from public.level_content lc
on conflict (level_id) do nothing;

-- Ensure future content additions receive editable hints automatically.
create or replace function public.seed_level_hints_for_new_content()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.level_hints(level_id,hint_one,hint_two,hint_three)
  select
    new.level_id,
    case new.content->>'kind'
      when 'word' then 'اربط معنى الصورة والوصف بالكلمة قبل ترتيب الحروف.'
      when 'memory' then 'ركز على الرموز ومواقع البطاقات، وحاول تذكر ما ظهر لك.'
      else 'حدد المطلوب أولاً، ثم استبعد الخيار الذي لا يطابق المعطيات.'
    end,
    case new.content->>'kind'
      when 'word' then 'تبدأ الكلمة بحرف: ' || coalesce(substring(new.content->>'answer' from 1 for 1), '؟')
      when 'memory' then 'اقلب البطاقات بهدوء، وابدأ بالرموز التي تتذكر أماكنها.'
      else coalesce(nullif(new.content->>'explanation_ar',''), 'قارن بين الخيارات واستبعد ما لا يطابق المعطيات.')
    end,
    case new.content->>'kind'
      when 'word' then 'الإجابة: ' || coalesce(new.content->>'answer','راجع الحروف المتاحة.')
      when 'memory' then 'ابحث عن كل زوج متطابق، ولا تكرر فتح البطاقات التي حفظت مكانها.'
      else 'الإجابة الصحيحة: ' || coalesce(new.content->>'answer', 'راجع قاعدة السؤال خطوة بخطوة.')
    end
  where exists (
    select 1 from public.game_levels l
    where l.id=new.level_id and l.status in ('draft','published')
  )
  on conflict (level_id) do nothing;

  return new;
end;
$$;

drop trigger if exists level_content_seed_hints on public.level_content;
create trigger level_content_seed_hints
after insert on public.level_content
for each row execute function public.seed_level_hints_for_new_content();

create table if not exists public.task_definitions (
  id uuid primary key default gen_random_uuid(),
  task_key text not null unique,
  title_ar text not null,
  description_ar text not null default '',
  period text not null check (period in ('daily','weekly')),
  metric text not null default 'complete_unique_levels'
    check (metric in ('complete_unique_levels')),
  target_count integer not null check (target_count between 1 and 100),
  reward_coins integer not null default 0 check (reward_coins between 0 and 5000),
  reward_xp integer not null default 0 check (reward_xp between 0 and 10000),
  status public.content_status not null default 'published',
  starts_at timestamptz,
  ends_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists public.player_task_progress (
  id uuid primary key default gen_random_uuid(),
  player_id uuid not null references public.player_profiles(id) on delete cascade,
  task_id uuid not null references public.task_definitions(id) on delete cascade,
  period_start date not null,
  progress_count integer not null default 0 check (progress_count >= 0),
  completed_at timestamptz,
  claimed_at timestamptz,
  updated_at timestamptz not null default now(),
  unique(player_id, task_id, period_start)
);

create table if not exists public.player_task_events (
  player_id uuid not null references public.player_profiles(id) on delete cascade,
  task_id uuid not null references public.task_definitions(id) on delete cascade,
  level_id uuid not null references public.game_levels(id) on delete cascade,
  period_start date not null,
  created_at timestamptz not null default now(),
  primary key(player_id, task_id, level_id, period_start)
);

create table if not exists public.leaderboard_seasons (
  id uuid primary key default gen_random_uuid(),
  season_key text not null unique,
  title_ar text not null,
  starts_at timestamptz not null,
  ends_at timestamptz not null,
  status text not null default 'active' check (status in ('draft','active','completed')),
  created_at timestamptz not null default now(),
  check (ends_at > starts_at)
);

create table if not exists public.season_player_scores (
  season_id uuid not null references public.leaderboard_seasons(id) on delete cascade,
  player_id uuid not null references public.player_profiles(id) on delete cascade,
  score_points bigint not null default 0 check (score_points >= 0),
  completed_levels integer not null default 0 check (completed_levels >= 0),
  updated_at timestamptz not null default now(),
  primary key(season_id, player_id)
);

create table if not exists public.season_level_bests (
  season_id uuid not null references public.leaderboard_seasons(id) on delete cascade,
  player_id uuid not null references public.player_profiles(id) on delete cascade,
  level_id uuid not null references public.game_levels(id) on delete cascade,
  best_points integer not null check (best_points >= 0),
  updated_at timestamptz not null default now(),
  primary key(season_id, player_id, level_id)
);

create table if not exists public.player_hint_purchases (
  player_id uuid not null references public.player_profiles(id) on delete cascade,
  level_id uuid not null references public.game_levels(id) on delete cascade,
  hint_index smallint not null check (hint_index = 3),
  coins_spent integer not null check (coins_spent > 0),
  purchased_at timestamptz not null default now(),
  primary key(player_id, level_id, hint_index)
);

create table if not exists public.player_cosmetics (
  player_id uuid not null references public.player_profiles(id) on delete cascade,
  product_id uuid not null references public.store_products(id) on delete restrict,
  purchased_at timestamptz not null default now(),
  primary key(player_id, product_id)
);

create table if not exists public.ad_reward_sessions (
  id uuid primary key default gen_random_uuid(),
  parent_user_id uuid not null references auth.users(id) on delete cascade,
  player_id uuid not null references public.player_profiles(id) on delete cascade,
  level_id uuid not null references public.game_levels(id) on delete cascade,
  reward_kind text not null check (reward_kind in ('hint_two')),
  expected_ad_unit text not null,
  status text not null default 'pending' check (status in ('pending','rewarded','expired')),
  transaction_id text unique,
  expires_at timestamptz not null default (now() + interval '15 minutes'),
  rewarded_at timestamptz,
  created_at timestamptz not null default now(),
  check ((status = 'rewarded' and transaction_id is not null and rewarded_at is not null)
      or (status <> 'rewarded'))
);

create index if not exists player_task_progress_lookup_idx
  on public.player_task_progress(player_id, period_start desc);
create index if not exists season_scores_ranking_idx
  on public.season_player_scores(season_id, score_points desc, updated_at asc);

-- Create one monthly season if no active season currently covers today.
insert into public.leaderboard_seasons(season_key, title_ar, starts_at, ends_at, status)
select
  'season-' || to_char(date_trunc('month', now()), 'YYYY-MM'),
  'موسم ' || to_char(now(), 'YYYY / MM'),
  date_trunc('month', now()),
  date_trunc('month', now()) + interval '1 month',
  'active'
where not exists (
  select 1 from public.leaderboard_seasons s
  where s.status = 'active' and s.starts_at <= now() and s.ends_at > now()
)
on conflict (season_key) do nothing;

insert into public.task_definitions(task_key,title_ar,description_ar,period,target_count,reward_coins,reward_xp,status)
values
 ('daily_3_levels','نشاط اليوم','أكمل 3 مراحل مختلفة اليوم.','daily',3,20,35,'published'),
 ('daily_5_levels','همة العبقري','أكمل 5 مراحل مختلفة اليوم.','daily',5,35,60,'published'),
 ('weekly_10_levels','أسبوع الإنجاز','أكمل 10 مراحل مختلفة هذا الأسبوع.','weekly',10,90,160,'published'),
 ('weekly_20_levels','تحدي الأسبوع','أكمل 20 مرحلة مختلفة هذا الأسبوع.','weekly',20,180,300,'published')
on conflict (task_key) do nothing;

-- Seed a rolling daily challenge calendar so the app never fabricates a different
-- challenge locally. The same published level is assigned to every player on a date.
with candidates as (
  select l.id as level_id, l.mode_id,
         row_number() over(order by l.id) as rn,
         count(*) over() as total
  from public.game_levels l
  join public.game_modes m on m.id=l.mode_id
  join public.game_worlds w on w.id=m.world_id
  where l.status='published' and m.status='published' and w.status='published'
), dates as (
  select generate_series(current_date - 7, current_date + 60, interval '1 day')::date as challenge_day
)
insert into public.daily_challenges(challenge_date,mode_id,level_id,title_ar,rules,reward_coins,status)
select
  d.challenge_day,
  c.mode_id,
  c.level_id,
  'تحدي العبقري اليومي',
  jsonb_build_object('rule','complete_level','score_weight',1),
  25,
  'published'
from dates d
join candidates c
  on c.rn = (((d.challenge_day - date '2000-01-01') % c.total) + 1)
on conflict (challenge_date, mode_id) do nothing;

-- Seed a small cosmetic catalogue. These are coin purchases, not real-money billing.
insert into public.store_products(product_key,product_type,title_ar,description_ar,grants,is_active)
values
 ('cosmetic_gold_frame','cosmetic','إطار ذهبي','إطار ذهبي لملف اللاعب.','{"coins_cost":150,"cosmetic_key":"gold_frame"}'::jsonb,true),
 ('cosmetic_purple_theme','cosmetic','ثيم بنفسجي','ثيم بنفسجي أنيق للملف.','{"coins_cost":120,"cosmetic_key":"purple_theme"}'::jsonb,true),
 ('cosmetic_owl_avatar','cosmetic','أفاتار البومة','افتح شخصية البومة لملفك.','{"coins_cost":200,"cosmetic_key":"owl_avatar"}'::jsonb,true)
on conflict (product_key) do nothing;

alter table public.player_settings
  add column if not exists active_cosmetic_key text;

alter table public.level_hints enable row level security;
alter table public.task_definitions enable row level security;
alter table public.player_task_progress enable row level security;
alter table public.player_task_events enable row level security;
alter table public.leaderboard_seasons enable row level security;
alter table public.season_player_scores enable row level security;
alter table public.season_level_bests enable row level security;
alter table public.player_hint_purchases enable row level security;
alter table public.player_cosmetics enable row level security;
alter table public.ad_reward_sessions enable row level security;

create policy level_hints_admin_manage on public.level_hints
for all to authenticated
using (public.has_admin_role(array['owner','admin','content_editor']::public.admin_role[]))
with check (public.has_admin_role(array['owner','admin','content_editor']::public.admin_role[]));

create policy task_definitions_read_published on public.task_definitions
for select to anon, authenticated using (status='published');
create policy task_definitions_admin_manage on public.task_definitions
for all to authenticated
using (public.has_admin_role(array['owner','admin','content_editor']::public.admin_role[]))
with check (public.has_admin_role(array['owner','admin','content_editor']::public.admin_role[]));

create policy task_progress_owner_read on public.player_task_progress
for select to authenticated using (public.owns_player(player_id));
create policy task_events_owner_read on public.player_task_events
for select to authenticated using (public.owns_player(player_id));
create policy seasons_read_active on public.leaderboard_seasons
for select to anon, authenticated using (status='active' or public.is_active_admin());
create policy season_scores_owner_read on public.season_player_scores
for select to authenticated using (public.owns_player(player_id));
create policy season_level_bests_owner_read on public.season_level_bests
for select to authenticated using (public.owns_player(player_id));
create policy hint_purchases_owner_read on public.player_hint_purchases
for select to authenticated using (public.owns_player(player_id));
create policy cosmetics_owner_read on public.player_cosmetics
for select to authenticated using (public.owns_player(player_id));
create policy ad_reward_sessions_owner_read on public.ad_reward_sessions
for select to authenticated using (public.owns_player(player_id) or public.is_active_admin());

-- Explicit grants for tables created after migration 0005's broad table grant.
grant select on public.level_hints to authenticated;
grant select, insert, update, delete on public.level_hints to authenticated;
grant select on public.task_definitions to anon, authenticated;
grant insert, update, delete on public.task_definitions to authenticated;
grant select on public.player_task_progress, public.player_task_events,
  public.leaderboard_seasons, public.season_player_scores, public.season_level_bests,
  public.player_hint_purchases, public.player_cosmetics, public.ad_reward_sessions
to authenticated;
grant select on public.leaderboard_seasons to anon;
grant all on public.level_hints, public.task_definitions, public.player_task_progress,
  public.player_task_events, public.leaderboard_seasons, public.season_player_scores,
  public.season_level_bests, public.player_hint_purchases, public.player_cosmetics,
  public.ad_reward_sessions to service_role;

-- A secure, idempotent hint-3 purchase. The app never sends a balance or a hint body.
create or replace function public.unlock_level_hint_with_coins(
  p_parent_user_id uuid,
  p_player_id uuid,
  p_level_id uuid,
  p_hint_index smallint default 3,
  p_coin_cost integer default 40
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_hint text;
  v_balance bigint;
  v_existing boolean;
  v_key text;
begin
  if p_hint_index <> 3 or p_coin_cost < 1 or p_coin_cost > 500 then
    raise exception 'invalid_hint_purchase' using errcode='22023';
  end if;
  if not exists (
    select 1 from public.player_profiles p
    where p.id=p_player_id and p.parent_user_id=p_parent_user_id and p.is_active=true
  ) then
    raise exception 'player_not_owned' using errcode='42501';
  end if;
  select hint_three into v_hint from public.level_hints where level_id=p_level_id;
  if v_hint is null then raise exception 'hint_not_found' using errcode='P0002'; end if;

  select coins_balance into v_balance
  from public.player_wallets where player_id=p_player_id for update;
  if v_balance is null then
    raise exception 'wallet_not_found' using errcode='P0002';
  end if;

  select exists(select 1 from public.player_hint_purchases
    where player_id=p_player_id and level_id=p_level_id and hint_index=3)
    into v_existing;
  if v_existing then
    return jsonb_build_object('already_unlocked',true,'hint_text',v_hint,'coins_spent',0,
      'coins_balance',v_balance);
  end if;

  if v_balance < p_coin_cost then
    raise exception 'insufficient_coins' using errcode='22023';
  end if;

  v_key := 'hint3:' || p_level_id::text;
  insert into public.player_hint_purchases(player_id,level_id,hint_index,coins_spent)
  values (p_player_id,p_level_id,3,p_coin_cost);

  insert into public.wallet_transactions(player_id,transaction_type,currency,amount,source,reference_id,idempotency_key,metadata)
  values (p_player_id,'spend','coins',-p_coin_cost,'hint_purchase',p_level_id::text,v_key,
          jsonb_build_object('level_id',p_level_id,'hint_index',3));

  update public.player_wallets
  set coins_balance=coins_balance-p_coin_cost,updated_at=now()
  where player_id=p_player_id;

  return jsonb_build_object('already_unlocked',false,'hint_text',v_hint,'coins_spent',p_coin_cost,
    'coins_balance',(select coins_balance from public.player_wallets where player_id=p_player_id));
end;
$$;

create or replace function public.claim_player_task(
  p_parent_user_id uuid,
  p_player_id uuid,
  p_task_progress_id uuid
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_progress public.player_task_progress%rowtype;
  v_task public.task_definitions%rowtype;
  v_coins bigint;
  v_xp bigint;
  v_key text;
begin
  if not exists(select 1 from public.player_profiles p
    where p.id=p_player_id and p.parent_user_id=p_parent_user_id and p.is_active=true) then
    raise exception 'player_not_owned' using errcode='42501';
  end if;
  select * into v_progress from public.player_task_progress
    where id=p_task_progress_id and player_id=p_player_id for update;
  if not found then raise exception 'task_progress_not_found' using errcode='P0002'; end if;
  if v_progress.completed_at is null then raise exception 'task_not_completed' using errcode='22023'; end if;
  if v_progress.claimed_at is not null then
    return jsonb_build_object('already_claimed',true,'coins_awarded',0,'xp_awarded',0);
  end if;
  select * into v_task from public.task_definitions where id=v_progress.task_id and status='published';
  if not found then raise exception 'task_not_available' using errcode='P0002'; end if;

  v_key := 'task:' || v_progress.id::text;
  update public.player_task_progress set claimed_at=now(),updated_at=now() where id=v_progress.id;
  insert into public.wallet_transactions(player_id,transaction_type,currency,amount,source,reference_id,idempotency_key,metadata)
  select p_player_id,'earn','coins',v_task.reward_coins,'task_reward',v_progress.id::text,v_key || ':coins',
         jsonb_build_object('task_key',v_task.task_key)
  where v_task.reward_coins > 0
  on conflict(player_id,idempotency_key) do nothing;
  insert into public.wallet_transactions(player_id,transaction_type,currency,amount,source,reference_id,idempotency_key,metadata)
  select p_player_id,'earn','xp',v_task.reward_xp,'task_reward',v_progress.id::text,v_key || ':xp',
         jsonb_build_object('task_key',v_task.task_key)
  where v_task.reward_xp > 0
  on conflict(player_id,idempotency_key) do nothing;

  update public.player_wallets set
    coins_balance=coins_balance+v_task.reward_coins,
    xp_balance=xp_balance+v_task.reward_xp,
    updated_at=now()
  where player_id=p_player_id
  returning coins_balance,xp_balance into v_coins,v_xp;

  return jsonb_build_object('already_claimed',false,'coins_awarded',v_task.reward_coins,
    'xp_awarded',v_task.reward_xp,'coins_balance',coalesce(v_coins,0),'xp_balance',coalesce(v_xp,0));
end;
$$;

create or replace function public.purchase_player_cosmetic(
  p_parent_user_id uuid,
  p_player_id uuid,
  p_product_id uuid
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
  if not exists(select 1 from public.player_profiles p
    where p.id=p_player_id and p.parent_user_id=p_parent_user_id and p.is_active=true) then
    raise exception 'player_not_owned' using errcode='42501';
  end if;
  select * into v_product from public.store_products
    where id=p_product_id and is_active=true and product_type='cosmetic';
  if not found then raise exception 'product_not_available' using errcode='P0002'; end if;
  v_cost := coalesce((v_product.grants->>'coins_cost')::integer,0);
  if v_cost < 1 or v_cost > 10000 then raise exception 'invalid_product_cost' using errcode='22023'; end if;
  select coins_balance into v_balance from public.player_wallets where player_id=p_player_id for update;
  if v_balance is null then raise exception 'wallet_not_found' using errcode='P0002'; end if;
  if exists(select 1 from public.player_cosmetics where player_id=p_player_id and product_id=p_product_id) then
    return jsonb_build_object('already_owned',true,'coins_spent',0,'coins_balance',v_balance);
  end if;
  if v_balance < v_cost then raise exception 'insufficient_coins' using errcode='22023'; end if;

  insert into public.player_cosmetics(player_id,product_id) values(p_player_id,p_product_id) returning product_id into v_inserted;
  insert into public.wallet_transactions(player_id,transaction_type,currency,amount,source,reference_id,idempotency_key,metadata)
  values(p_player_id,'spend','coins',-v_cost,'cosmetic_purchase',p_product_id::text,
    'cosmetic:' || p_product_id::text,jsonb_build_object('product_key',v_product.product_key));
  update public.player_wallets set coins_balance=coins_balance-v_cost,updated_at=now() where player_id=p_player_id;
  return jsonb_build_object('already_owned',false,'coins_spent',v_cost,
    'coins_balance',(select coins_balance from public.player_wallets where player_id=p_player_id));
end;
$$;

create or replace function public.equip_player_cosmetic(
  p_parent_user_id uuid,
  p_player_id uuid,
  p_product_id uuid
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_cosmetic_key text;
begin
  if not exists(select 1 from public.player_profiles p
    where p.id=p_player_id and p.parent_user_id=p_parent_user_id and p.is_active=true) then
    raise exception 'player_not_owned' using errcode='42501';
  end if;

  select sp.grants->>'cosmetic_key' into v_cosmetic_key
  from public.store_products sp
  join public.player_cosmetics pc on pc.product_id=sp.id and pc.player_id=p_player_id
  where sp.id=p_product_id and sp.product_type='cosmetic' and sp.is_active=true;

  if v_cosmetic_key is null or length(trim(v_cosmetic_key))=0 then
    raise exception 'cosmetic_not_owned' using errcode='42501';
  end if;

  update public.player_settings
  set active_cosmetic_key=v_cosmetic_key, updated_at=now()
  where player_id=p_player_id;

  return jsonb_build_object('equipped_cosmetic_key',v_cosmetic_key);
end;
$$;

-- Award season points based on each player's best accepted performance per level.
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
  v_challenge_inserted uuid;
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
      on conflict(challenge_id,player_id) do nothing
      returning id into v_challenge_inserted;
      if v_challenge_inserted is not null and v_challenge.reward_coins > 0 then
        insert into public.wallet_transactions(player_id,transaction_type,currency,amount,source,reference_id,idempotency_key,metadata)
        values(new.player_id,'earn','coins',v_challenge.reward_coins,'daily_challenge',
          v_challenge.id::text,'daily-challenge:' || v_challenge.id::text,
          jsonb_build_object('challenge_id',v_challenge.id))
        on conflict(player_id,idempotency_key) do nothing;
        update public.player_wallets set coins_balance=coins_balance+v_challenge.reward_coins,updated_at=now()
        where player_id=new.player_id;
      end if;
    end if;
  end if;

  return new;
end;
$$;

drop trigger if exists level_attempts_apply_engagement on public.level_attempts;
create trigger level_attempts_apply_engagement
after insert on public.level_attempts
for each row execute function public.apply_level_engagement();


-- Asynchronous friend challenges. Invite codes are short-lived and contain no
-- player identity. All writes and result verification happen through Backend.
create table if not exists public.friend_challenges (
  id uuid primary key default gen_random_uuid(),
  invite_code text not null unique,
  creator_player_id uuid not null references public.player_profiles(id) on delete cascade,
  opponent_player_id uuid references public.player_profiles(id) on delete cascade,
  level_id uuid not null references public.game_levels(id) on delete restrict,
  content_version integer not null check (content_version >= 1),
  status text not null default 'waiting'
    check (status in ('waiting','active','completed','expired','cancelled')),
  creator_score integer,
  creator_stars smallint,
  opponent_score integer,
  opponent_stars smallint,
  expires_at timestamptz not null,
  completed_at timestamptz,
  created_at timestamptz not null default now(),
  check (opponent_player_id is null or opponent_player_id <> creator_player_id),
  check (creator_score is null or creator_score >= 0),
  check (opponent_score is null or opponent_score >= 0),
  check (creator_stars is null or creator_stars between 0 and 3),
  check (opponent_stars is null or opponent_stars between 0 and 3)
);

create index if not exists friend_challenges_creator_idx
  on public.friend_challenges(creator_player_id, created_at desc);
create index if not exists friend_challenges_opponent_idx
  on public.friend_challenges(opponent_player_id, created_at desc);
create index if not exists friend_challenges_expiry_idx
  on public.friend_challenges(status, expires_at);

alter table public.friend_challenges enable row level security;
create policy friend_challenges_participant_read on public.friend_challenges
for select to authenticated
using (public.owns_player(creator_player_id) or public.owns_player(opponent_player_id));

grant select on public.friend_challenges to authenticated;
grant all on public.friend_challenges to service_role;

alter table public.attempt_sessions
  add column if not exists friend_challenge_id uuid
  references public.friend_challenges(id) on delete set null;

alter table public.attempt_sessions
  add column if not exists daily_challenge_id uuid
  references public.daily_challenges(id) on delete set null;

create or replace function public.apply_friend_challenge_result()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_challenge_id uuid;
  v_challenge public.friend_challenges%rowtype;
  v_creator_score integer;
  v_opponent_score integer;
begin
  if new.validation_status <> 'accepted' or not new.completed then
    return new;
  end if;

  select s.friend_challenge_id into v_challenge_id
  from public.attempt_sessions s
  where s.id = new.client_attempt_id
    and s.player_id = new.player_id
    and s.level_id = new.level_id
  limit 1;

  if v_challenge_id is null then
    return new;
  end if;

  select * into v_challenge
  from public.friend_challenges
  where id = v_challenge_id
    and status in ('active','completed')
    and expires_at > now()
  for update;

  if not found then
    return new;
  end if;

  if v_challenge.creator_player_id = new.player_id then
    update public.friend_challenges
    set creator_score = greatest(coalesce(creator_score,0), new.score),
        creator_stars = greatest(coalesce(creator_stars,0), new.stars)
    where id = v_challenge_id;
  elsif v_challenge.opponent_player_id = new.player_id then
    update public.friend_challenges
    set opponent_score = greatest(coalesce(opponent_score,0), new.score),
        opponent_stars = greatest(coalesce(opponent_stars,0), new.stars)
    where id = v_challenge_id;
  else
    return new;
  end if;

  select creator_score, opponent_score
    into v_creator_score, v_opponent_score
  from public.friend_challenges
  where id = v_challenge_id;

  update public.friend_challenges
  set status = case
        when v_creator_score is not null and v_opponent_score is not null then 'completed'
        else 'active'
      end,
      completed_at = case
        when v_creator_score is not null and v_opponent_score is not null then coalesce(completed_at,now())
        else completed_at
      end
  where id = v_challenge_id;

  return new;
end;
$$;

drop trigger if exists level_attempts_friend_challenge on public.level_attempts;
create trigger level_attempts_friend_challenge
after insert on public.level_attempts
for each row execute function public.apply_friend_challenge_result();

revoke all on function public.unlock_level_hint_with_coins(uuid,uuid,uuid,smallint,integer) from public, anon, authenticated;
revoke all on function public.claim_player_task(uuid,uuid,uuid) from public, anon, authenticated;
revoke all on function public.purchase_player_cosmetic(uuid,uuid,uuid) from public, anon, authenticated;
revoke all on function public.equip_player_cosmetic(uuid,uuid,uuid) from public, anon, authenticated;
grant execute on function public.unlock_level_hint_with_coins(uuid,uuid,uuid,smallint,integer) to service_role;
grant execute on function public.claim_player_task(uuid,uuid,uuid) to service_role;
grant execute on function public.purchase_player_cosmetic(uuid,uuid,uuid) to service_role;
grant execute on function public.equip_player_cosmetic(uuid,uuid,uuid) to service_role;

commit;
