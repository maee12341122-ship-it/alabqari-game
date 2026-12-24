-- AL ABQARI | Migration 0004
-- Wallet ledger and commerce records.
-- No client-side INSERT/UPDATE/DELETE access to these tables.

create type public.wallet_transaction_type as enum
  ('earn', 'spend', 'purchase', 'refund', 'adjustment', 'expiration');

create table public.player_wallets (
  player_id uuid primary key references public.player_profiles(id) on delete cascade,
  coins_balance bigint not null default 0 check (coins_balance >= 0),
  gems_balance bigint not null default 0 check (gems_balance >= 0),
  xp_balance bigint not null default 0 check (xp_balance >= 0),
  updated_at timestamptz not null default now()
);

create table public.wallet_transactions (
  id uuid primary key default gen_random_uuid(),
  player_id uuid not null references public.player_profiles(id) on delete cascade,
  transaction_type public.wallet_transaction_type not null,
  currency text not null check (currency in ('coins', 'gems', 'xp')),
  amount bigint not null check (amount <> 0),
  source text not null,
  reference_id text,
  idempotency_key text not null,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  unique(player_id, idempotency_key),
  check (jsonb_typeof(metadata) = 'object')
);

create index wallet_transactions_player_date_idx
  on public.wallet_transactions(player_id, created_at desc);
create index wallet_transactions_source_idx
  on public.wallet_transactions(source, created_at desc);

create table public.store_products (
  id uuid primary key default gen_random_uuid(),
  product_key text not null unique,
  product_type text not null check (product_type in ('remove_ads', 'coin_pack', 'hint_pack', 'subscription', 'cosmetic', 'content_unlock')),
  title_ar text not null,
  title_en text,
  description_ar text,
  description_en text,
  platform_product_ids jsonb not null default '{}'::jsonb,
  grants jsonb not null default '{}'::jsonb,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (jsonb_typeof(platform_product_ids) = 'object'),
  check (jsonb_typeof(grants) = 'object')
);

create index store_products_active_type_idx on public.store_products(is_active, product_type);

create table public.purchases (
  id uuid primary key default gen_random_uuid(),
  parent_user_id uuid not null references auth.users(id) on delete restrict,
  player_id uuid references public.player_profiles(id) on delete set null,
  product_id uuid not null references public.store_products(id) on delete restrict,
  platform text not null check (platform in ('google_play', 'web', 'other')),
  provider_transaction_id text not null,
  provider_original_transaction_id text,
  status text not null check (status in ('pending', 'verified', 'rejected', 'refunded', 'revoked')),
  amount_minor bigint check (amount_minor is null or amount_minor >= 0),
  currency_code text,
  purchased_at timestamptz,
  verified_at timestamptz,
  provider_payload jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  unique(platform, provider_transaction_id),
  check (jsonb_typeof(provider_payload) = 'object')
);

create index purchases_parent_date_idx on public.purchases(parent_user_id, created_at desc);
create index purchases_player_idx on public.purchases(player_id);

create table public.subscriptions (
  id uuid primary key default gen_random_uuid(),
  parent_user_id uuid not null references auth.users(id) on delete cascade,
  product_id uuid not null references public.store_products(id) on delete restrict,
  platform text not null check (platform in ('google_play', 'web', 'other')),
  provider_subscription_id text not null,
  status text not null check (status in ('pending', 'active', 'grace_period', 'paused', 'expired', 'cancelled', 'revoked')),
  current_period_start timestamptz,
  current_period_end timestamptz,
  auto_renew boolean,
  last_verified_at timestamptz,
  provider_payload jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(platform, provider_subscription_id),
  check (jsonb_typeof(provider_payload) = 'object')
);

create index subscriptions_parent_status_idx on public.subscriptions(parent_user_id, status);
create index subscriptions_period_end_idx on public.subscriptions(current_period_end);

create trigger player_wallets_set_updated_at
before update on public.player_wallets
for each row execute function public.set_updated_at();

create trigger store_products_set_updated_at
before update on public.store_products
for each row execute function public.set_updated_at();

create trigger subscriptions_set_updated_at
before update on public.subscriptions
for each row execute function public.set_updated_at();
