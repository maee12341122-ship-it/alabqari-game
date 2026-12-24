-- AL ABQARI | Migration 0003
-- Progress, attempts, achievements and daily challenges.
-- Sensitive result writes should go through the trusted Node.js API.

create table public.player_progress (
  id uuid primary key default gen_random_uuid(),
  player_id uuid not null references public.player_profiles(id) on delete cascade,
  level_id uuid not null references public.game_levels(id) on delete restrict,
  best_score integer not null default 0 check (best_score >= 0),
  best_stars smallint not null default 0 check (best_stars between 0 and 3),
  completed boolean not null default false,
  attempts_count integer not null default 0 check (attempts_count >= 0),
  first_completed_at timestamptz,
  last_played_at timestamptz,
  content_version integer not null default 1,
  updated_at timestamptz not null default now(),
  unique(player_id, level_id)
);

create index player_progress_player_idx on public.player_progress(player_id, updated_at desc);
create index player_progress_level_idx on public.player_progress(level_id);

create table public.level_attempts (
  id uuid primary key default gen_random_uuid(),
  player_id uuid not null references public.player_profiles(id) on delete cascade,
  level_id uuid not null references public.game_levels(id) on delete restrict,
  client_attempt_id uuid not null,
  score integer not null default 0 check (score >= 0),
  stars smallint not null default 0 check (stars between 0 and 3),
  completed boolean not null default false,
  duration_seconds integer check (duration_seconds is null or duration_seconds between 0 and 86400),
  content_version integer not null,
  validation_status text not null default 'pending'
    check (validation_status in ('pending', 'accepted', 'rejected')),
  played_at timestamptz not null default now(),
  received_at timestamptz not null default now(),
  unique(player_id, client_attempt_id)
);

create index level_attempts_player_date_idx on public.level_attempts(player_id, played_at desc);
create index level_attempts_level_date_idx on public.level_attempts(level_id, played_at desc);

create table public.achievements (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,
  title_ar text not null,
  title_en text,
  description_ar text,
  description_en text,
  icon_path text,
  criteria jsonb not null default '{}'::jsonb,
  status public.content_status not null default 'draft',
  created_at timestamptz not null default now(),
  check (jsonb_typeof(criteria) = 'object')
);

create table public.player_achievements (
  player_id uuid not null references public.player_profiles(id) on delete cascade,
  achievement_id uuid not null references public.achievements(id) on delete restrict,
  unlocked_at timestamptz not null default now(),
  primary key(player_id, achievement_id)
);

create index player_achievements_achievement_idx
  on public.player_achievements(achievement_id, unlocked_at desc);

create table public.daily_challenges (
  id uuid primary key default gen_random_uuid(),
  challenge_date date not null,
  mode_id uuid not null references public.game_modes(id) on delete restrict,
  level_id uuid references public.game_levels(id) on delete restrict,
  title_ar text not null,
  title_en text,
  rules jsonb not null default '{}'::jsonb,
  reward_coins integer not null default 0 check (reward_coins >= 0),
  status public.content_status not null default 'draft',
  created_at timestamptz not null default now(),
  unique(challenge_date, mode_id),
  check (jsonb_typeof(rules) = 'object')
);

create index daily_challenges_date_status_idx
  on public.daily_challenges(challenge_date, status);

create table public.challenge_results (
  id uuid primary key default gen_random_uuid(),
  challenge_id uuid not null references public.daily_challenges(id) on delete cascade,
  player_id uuid not null references public.player_profiles(id) on delete cascade,
  score integer not null default 0 check (score >= 0),
  completed_at timestamptz,
  validation_status text not null default 'pending'
    check (validation_status in ('pending', 'accepted', 'rejected')),
  unique(challenge_id, player_id)
);

create index challenge_results_player_idx on public.challenge_results(player_id, completed_at desc);
