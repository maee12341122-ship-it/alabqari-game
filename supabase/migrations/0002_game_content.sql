-- AL ABQARI | Migration 0002
-- Published game content is readable by guests and signed-in players.
-- Content writes are restricted to authorized administrators.

create type public.content_status as enum ('draft', 'published', 'archived');
create type public.level_difficulty as enum ('easy', 'medium', 'hard', 'expert');

create table public.game_worlds (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique,
  title_ar text not null,
  title_en text,
  description_ar text,
  description_en text,
  sort_order integer not null default 0,
  min_age smallint,
  max_age smallint,
  status public.content_status not null default 'draft',
  cover_asset_path text,
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (min_age is null or min_age between 0 and 120),
  check (max_age is null or max_age between 0 and 120),
  check (min_age is null or max_age is null or min_age <= max_age)
);

create index game_worlds_status_order_idx on public.game_worlds(status, sort_order);

create table public.game_modes (
  id uuid primary key default gen_random_uuid(),
  world_id uuid not null references public.game_worlds(id) on delete restrict,
  slug text not null unique,
  mode_key text not null,
  title_ar text not null,
  title_en text,
  description_ar text,
  description_en text,
  engine_version integer not null default 1 check (engine_version > 0),
  status public.content_status not null default 'draft',
  sort_order integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index game_modes_world_status_idx on public.game_modes(world_id, status, sort_order);
create index game_modes_key_idx on public.game_modes(mode_key);

create table public.game_levels (
  id uuid primary key default gen_random_uuid(),
  mode_id uuid not null references public.game_modes(id) on delete restrict,
  level_number integer not null check (level_number > 0),
  title_ar text,
  title_en text,
  difficulty public.level_difficulty not null default 'easy',
  recommended_min_age smallint,
  recommended_max_age smallint,
  time_limit_seconds integer check (time_limit_seconds is null or time_limit_seconds between 1 and 7200),
  max_stars smallint not null default 3 check (max_stars between 1 and 3),
  content_version integer not null default 1 check (content_version > 0),
  status public.content_status not null default 'draft',
  published_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(mode_id, level_number),
  check (recommended_min_age is null or recommended_min_age between 0 and 120),
  check (recommended_max_age is null or recommended_max_age between 0 and 120),
  check (recommended_min_age is null or recommended_max_age is null or recommended_min_age <= recommended_max_age)
);

create index game_levels_mode_status_number_idx
  on public.game_levels(mode_id, status, level_number);

create table public.level_content (
  level_id uuid primary key references public.game_levels(id) on delete cascade,
  schema_version integer not null default 1 check (schema_version > 0),
  content jsonb not null,
  asset_manifest jsonb not null default '[]'::jsonb,
  checksum text,
  updated_at timestamptz not null default now(),
  constraint level_content_is_object check (jsonb_typeof(content) = 'object'),
  constraint level_assets_is_array check (jsonb_typeof(asset_manifest) = 'array')
);

create table public.content_versions (
  id bigint generated always as identity primary key,
  entity_type text not null check (entity_type in ('world', 'mode', 'level')),
  entity_id uuid not null,
  version integer not null check (version > 0),
  change_summary text,
  published_by uuid references auth.users(id) on delete set null,
  published_at timestamptz not null default now(),
  unique(entity_type, entity_id, version)
);

create index content_versions_entity_idx
  on public.content_versions(entity_type, entity_id, version desc);

create trigger game_worlds_set_updated_at
before update on public.game_worlds
for each row execute function public.set_updated_at();

create trigger game_modes_set_updated_at
before update on public.game_modes
for each row execute function public.set_updated_at();

create trigger game_levels_set_updated_at
before update on public.game_levels
for each row execute function public.set_updated_at();

create trigger level_content_set_updated_at
before update on public.level_content
for each row execute function public.set_updated_at();
