# Child-friendly stage progression rebalance

## Scope
- 10 worlds, 100 stages per world, 1,000 stages total.
- All 1,000 stable stage UUIDs are preserved.
- Puzzle prompts, answers, options, hints, clue sets, media references and engine types are preserved.
- Only the stage order, displayed stage number/title suffix, difficulty tier, and matching `world_slug`/`level_number` metadata are updated.

## Ordering method
Each stage receives a conservative relative complexity estimate based on the player's visible task:
- Choice: question length and whether the prompt involves a small calculation.
- Word: number of letter tiles and clue length.
- Memory: number of pairs and rounds.
- Matching and ordering: number of pairs/items and reverse-order instructions.
- Arithmetic: operation count, multiplication/division and parentheses.
- Sequences: sequence length.
- Spot-the-difference: grid size and number of differences.
- The current `code_breaker` client route renders the four-piece picture puzzle, so it is scored as that fixed four-piece interaction; its legacy numeric clue data is retained and still validated.
- Deduction and pattern: number of premises, grid size and symbol count.

Within each world, stages are sorted by that estimated complexity. A local re-spacing pass removes every adjacent repetition of the same game engine while keeping neighbouring complexity changes small. The selected stages remain within their original world.

## Difficulty labels
- Stages 1–25: easy.
- Stages 26–60: medium.
- Stages 61–100: hard.

There is no active `expert` or `master` band in the new player progression. “Hard” means a more involved child-friendly puzzle, not a timed or penalty-heavy mode.

## Progress safety
Progress and attempts are keyed by the unchanged stage UUIDs, not by stage number. No player-progress, attempt, reward, achievement, session or account rows are deleted, reset, copied or reassigned. The level selection screen keeps already-completed stages accessible after the reorder. Content versions remain unchanged because the player-facing puzzle itself is not altered.

The local published-catalog cache key is advanced so an older cached ordering cannot override the newly bundled catalog while offline. The same ordering and metadata are published to Supabase.
