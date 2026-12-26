-- AL ABQARI 0030: add a fifth difficulty tier.
-- Keep this migration separate from data updates because PostgreSQL requires
-- a newly added enum value to be committed before it is used.
alter type public.level_difficulty add value if not exists 'master' after 'expert';
