-- AL ABQARI | Migration 0001
-- Extensions and account identity.
-- Guest progress is device-local until explicitly claimed by a parent account.

create extension if not exists pgcrypto with schema extensions;

create type public.player_kind as enum ('adult', 'child');
create type public.admin_role as enum ('owner', 'admin', 'content_editor', 'support', 'analyst');

create table public.profiles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  display_name text,
  preferred_language text not null default 'ar' check (preferred_language in ('ar', 'en')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.player_profiles (
  id uuid primary key default gen_random_uuid(),
  parent_user_id uuid not null references auth.users(id) on delete cascade,
  player_kind public.player_kind not null,
  display_name text not null check (char_length(trim(display_name)) between 1 and 40),
  avatar_key text,
  age_band text check (age_band is null or age_band in ('preschool', 'early_school', 'preteen', 'teen', 'adult')),
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint child_profile_requires_parent_account check (player_kind in ('adult', 'child'))
);

create index player_profiles_parent_idx on public.player_profiles(parent_user_id);
create index player_profiles_active_idx on public.player_profiles(parent_user_id, is_active);

create table public.player_settings (
  player_id uuid primary key references public.player_profiles(id) on delete cascade,
  sound_enabled boolean not null default true,
  music_enabled boolean not null default true,
  vibration_enabled boolean not null default true,
  language text not null default 'ar' check (language in ('ar', 'en')),
  reduced_motion boolean not null default false,
  updated_at timestamptz not null default now()
);

create table public.parental_settings (
  player_id uuid primary key references public.player_profiles(id) on delete cascade,
  purchases_require_approval boolean not null default true,
  external_links_disabled boolean not null default true,
  social_features_disabled boolean not null default true,
  personalized_ads_disabled boolean not null default true,
  daily_play_limit_minutes integer check (daily_play_limit_minutes is null or daily_play_limit_minutes between 1 and 1440),
  updated_at timestamptz not null default now()
);

create table public.player_devices (
  id uuid primary key default gen_random_uuid(),
  parent_user_id uuid not null references auth.users(id) on delete cascade,
  device_installation_id text not null,
  platform text not null check (platform in ('android', 'web', 'ios', 'other')),
  app_version text,
  last_seen_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  unique(parent_user_id, device_installation_id)
);

create table public.admin_members (
  user_id uuid primary key references auth.users(id) on delete cascade,
  role public.admin_role not null,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

create table public.admin_audit_logs (
  id bigint generated always as identity primary key,
  actor_user_id uuid references auth.users(id) on delete set null,
  action text not null,
  entity_type text not null,
  entity_id text,
  details jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create index admin_audit_logs_created_idx on public.admin_audit_logs(created_at desc);
create index admin_audit_logs_actor_idx on public.admin_audit_logs(actor_user_id, created_at desc);

create or replace function public.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create trigger profiles_set_updated_at
before update on public.profiles
for each row execute function public.set_updated_at();

create trigger player_profiles_set_updated_at
before update on public.player_profiles
for each row execute function public.set_updated_at();

create trigger player_settings_set_updated_at
before update on public.player_settings
for each row execute function public.set_updated_at();

create trigger parental_settings_set_updated_at
before update on public.parental_settings
for each row execute function public.set_updated_at();

-- Create the account profile on Supabase Auth signup.
create or replace function public.handle_new_auth_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles(user_id, display_name)
  values (new.id, nullif(new.raw_user_meta_data ->> 'display_name', ''))
  on conflict (user_id) do nothing;
  return new;
end;
$$;

create trigger on_auth_user_created
after insert on auth.users
for each row execute function public.handle_new_auth_user();
