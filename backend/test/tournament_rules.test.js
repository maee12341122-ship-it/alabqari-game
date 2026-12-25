import test from 'node:test';
import assert from 'node:assert/strict';
import {
  isRegistrationOpen,
  isTournamentRoundPlayable,
  rankTournamentParticipants,
} from '../src/tournament_rules.js';

const tournament = {
  status: 'active',
  registration_opens_at: '2026-12-25T08:00:00.000Z',
  registration_closes_at: '2026-12-25T09:00:00.000Z',
  starts_at: '2026-12-25T09:00:00.000Z',
  ends_at: '2026-12-25T12:00:00.000Z',
};

test('registration window is inclusive at start and exclusive at close', () => {
  assert.equal(isRegistrationOpen(tournament, '2026-12-25T08:00:00.000Z'), true);
  assert.equal(isRegistrationOpen(tournament, '2026-12-25T08:59:59.999Z'), true);
  assert.equal(isRegistrationOpen(tournament, '2026-12-25T09:00:00.000Z'), false);
});

test('registration rejects draft, ended and invalid schedule', () => {
  assert.equal(isRegistrationOpen({ ...tournament, status: 'draft' }, '2026-12-25T08:30:00Z'), false);
  assert.equal(isRegistrationOpen({ ...tournament, registration_closes_at: 'bad' }, '2026-12-25T08:30:00Z'), false);
  assert.equal(isRegistrationOpen(tournament, '2026-12-25T13:00:00Z'), false);
});

test('a round can be played only while both round and tournament windows are open', () => {
  const round = { status: 'open', opens_at: '2026-12-25T09:00:00Z', closes_at: '2026-12-25T10:00:00Z' };
  assert.equal(isTournamentRoundPlayable(round, tournament, '2026-12-25T09:30:00Z'), true);
  assert.equal(isTournamentRoundPlayable(round, tournament, '2026-12-25T08:59:59Z'), false);
  assert.equal(isTournamentRoundPlayable(round, tournament, '2026-12-25T10:00:00Z'), false);
  assert.equal(isTournamentRoundPlayable({ ...round, status: 'scheduled' }, tournament, '2026-12-25T09:30:00Z'), false);
});

test('tournament leaderboard tie breaks are deterministic and omit inactive rows', () => {
  const rows = [
    { player_id: 'b', status: 'active', total_score: 100, rounds_completed: 2, total_stars: 4, joined_at: '2026-01-02' },
    { player_id: 'a', status: 'active', total_score: 100, rounds_completed: 2, total_stars: 4, joined_at: '2026-01-01' },
    { player_id: 'c', status: 'withdrawn', total_score: 999, rounds_completed: 9, total_stars: 9, joined_at: '2025-01-01' },
  ];
  assert.deepEqual(rankTournamentParticipants(rows).map((row) => [row.rank, row.playerId]), [[1, 'a'], [2, 'b']]);
});
