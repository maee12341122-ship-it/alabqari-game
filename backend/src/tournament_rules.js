export function isRegistrationOpen(tournament, now = new Date()) {
  const instant = now instanceof Date ? now.getTime() : new Date(now).getTime();
  const opens = Date.parse(tournament?.registration_opens_at ?? '');
  const closes = Date.parse(tournament?.registration_closes_at ?? '');
  const ends = Date.parse(tournament?.ends_at ?? '');
  return Number.isFinite(instant) &&
    ['published', 'active'].includes(tournament?.status) &&
    Number.isFinite(opens) && Number.isFinite(closes) && Number.isFinite(ends) &&
    instant >= opens && instant < closes && instant < ends;
}

export function isTournamentRoundPlayable(round, tournament, now = new Date()) {
  const instant = now instanceof Date ? now.getTime() : new Date(now).getTime();
  const opens = Date.parse(round?.opens_at ?? '');
  const closes = Date.parse(round?.closes_at ?? '');
  const starts = Date.parse(tournament?.starts_at ?? '');
  const ends = Date.parse(tournament?.ends_at ?? '');
  return Number.isFinite(instant) &&
    round?.status === 'open' &&
    ['published', 'active'].includes(tournament?.status) &&
    Number.isFinite(opens) && Number.isFinite(closes) &&
    Number.isFinite(starts) && Number.isFinite(ends) &&
    instant >= opens && instant < closes && instant >= starts && instant < ends;
}

export function rankTournamentParticipants(rows = []) {
  return [...rows]
    .filter((row) => row?.status === 'active')
    .sort((a, b) =>
      Number(b.total_score ?? 0) - Number(a.total_score ?? 0) ||
      Number(b.rounds_completed ?? 0) - Number(a.rounds_completed ?? 0) ||
      Number(b.total_stars ?? 0) - Number(a.total_stars ?? 0) ||
      String(a.joined_at ?? '').localeCompare(String(b.joined_at ?? '')) ||
      String(a.player_id ?? '').localeCompare(String(b.player_id ?? '')),
    )
    .map((row, index) => ({
      rank: index + 1,
      playerId: row.player_id,
      score: Number(row.total_score ?? 0),
      roundsCompleted: Number(row.rounds_completed ?? 0),
      stars: Number(row.total_stars ?? 0),
    }));
}
