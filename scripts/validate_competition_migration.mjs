import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { fileURLToPath } from 'node:url';

const migrationUrl = new URL(
  '../supabase/migrations/0061_competition_league_progress_and_tournament_invites.sql',
  import.meta.url,
);
const sql = await readFile(fileURLToPath(migrationUrl), 'utf8');

const requiredFragments = [
  /^begin;$/im,
  /^commit;$/im,
  /create table if not exists public\.tournament_invite_codes/i,
  /alter table public\.tournament_invite_codes enable row level security/i,
  /revoke all on public\.tournament_invite_codes from public,\s*anon,\s*authenticated/i,
  /create trigger create_tournament_invite_code_after_insert\s+after insert on public\.tournaments/i,
  /p\.status\s*=\s*'active'/i,
  /t\.status in \('published','active'\)/i,
  /trim\(p_invite_code\) !~ '\^\[A-Fa-f0-9\]\{10\}\$'/i,
  /return public\.join_tournament\(v_parent,p_player_id,v_tournament_id\)/i,
  /public\.season_player_scores/i,
  /s\.completed_levels/i,
  /when v_completed >= 100 then 'diamond'/i,
  /when v_completed >= 50 then 'platinum'/i,
  /when v_completed >= 20 then 'gold'/i,
  /when v_completed >= 5 then 'silver'/i,
];

for (const pattern of requiredFragments) {
  assert.match(sql, pattern, `Migration contract missing: ${pattern}`);
}

for (const name of [
  'alabqari_get_tournament_invite_code',
  'alabqari_join_tournament_by_code',
  'alabqari_season_league_snapshot',
]) {
  const start = sql.indexOf(`create or replace function public.${name}`);
  assert.notEqual(start, -1, `Missing function: ${name}`);
  const nextFunction = sql.indexOf('create or replace function public.', start + 1);
  const body = sql.slice(start, nextFunction === -1 ? sql.length : nextFunction);
  assert.match(body, /security definer/i, `${name} must be SECURITY DEFINER`);
  assert.match(body, /set search_path\s*=\s*''/i, `${name} must pin an empty search_path`);
  assert.match(
    sql,
    new RegExp(`revoke all on function public\\.${name}\\(`, 'i'),
    `${name} must revoke default PUBLIC execution`,
  );
  assert.match(
    sql,
    new RegExp(`grant execute on function public\\.${name}\\([^;]+to authenticated`, 'is'),
    `${name} must be explicitly granted to authenticated users`,
  );
}

const codeGetter = sql.slice(
  sql.indexOf('create or replace function public.alabqari_get_tournament_invite_code'),
  sql.indexOf('create or replace function public.alabqari_join_tournament_by_code'),
);
assert.match(codeGetter, /join public\.tournament_participants/i);
assert.match(codeGetter, /p\.status\s*=\s*'active'/i);

const codeJoiner = sql.slice(
  sql.indexOf('create or replace function public.alabqari_join_tournament_by_code'),
  sql.indexOf('create or replace function public.alabqari_season_league_snapshot'),
);
assert.match(codeJoiner, /public\.alabqari_assert_owned_player/i);
assert.match(codeJoiner, /registration_opens_at/i);
assert.match(codeJoiner, /registration_closes_at/i);
assert.match(codeJoiner, /public\.join_tournament/i);

console.log('Competition season and tournament-invite migration contract: PASS');
