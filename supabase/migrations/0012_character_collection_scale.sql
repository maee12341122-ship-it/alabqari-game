-- AL ABQARI | Migration 0012
-- Expand the coin-based mascot collection without changing existing products or ownership.
-- Apply after 0011_engagement_competition_hints.sql.

begin;

insert into public.store_products(product_key, product_type, title_ar, description_ar, grants, is_active)
values
  ('cosmetic_robot_avatar', 'cosmetic', 'شخصية الروبوت', 'افتح شخصية الروبوت لملف اللاعب.', '{"coins_cost":220,"cosmetic_key":"robot_avatar"}'::jsonb, true),
  ('cosmetic_fox_avatar', 'cosmetic', 'شخصية الثعلب', 'افتح شخصية الثعلب لملف اللاعب.', '{"coins_cost":240,"cosmetic_key":"fox_avatar"}'::jsonb, true),
  ('cosmetic_bird_avatar', 'cosmetic', 'شخصية العصفور', 'افتح شخصية العصفور لملف اللاعب.', '{"coins_cost":200,"cosmetic_key":"bird_avatar"}'::jsonb, true)
on conflict (product_key) do nothing;

create index if not exists game_levels_published_mode_number_idx
  on public.game_levels(status, mode_id, level_number, id);

commit;
