-- AL ABQARI 0031: rebalance the last 20 stages in every world to tier five.
-- Stage UUIDs and player progress are intentionally unchanged.
begin;

update public.game_levels
set difficulty = 'master'::public.level_difficulty
where level_number between 81 and 100
  and difficulty <> 'master'::public.level_difficulty;

commit;
