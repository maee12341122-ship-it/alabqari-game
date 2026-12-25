-- AL ABQARI | Migration 0016
-- Add the arithmetic-input engine and ten new Math world stages (31-40).
-- Apply after 0015_matching_engine_levels.sql. Existing stage IDs and progress remain untouched.

begin;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('bf2d9db0-408e-5afd-9d2c-3310890a8d87'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,31,'الحساب الذهني 31','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('95d96710-94ab-586f-8e2b-f045d3184d7e'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,32,'الحساب الذهني 32','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('7d034f02-160d-5725-bc63-f2e0ca4d9e65'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,33,'الحساب الذهني 33','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('1b8fc2a2-5ec4-550b-b2c7-7b777a94b2ef'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,34,'الحساب الذهني 34','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('bcfb0065-ced5-570b-b8c1-de40f0ce09b9'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,35,'الحساب الذهني 35','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('fdc6184a-9c79-52ac-a11c-828d65064e3c'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,36,'الحساب الذهني 36','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('fb8ca89c-d3f8-5e5e-9c0c-475ee3b08e66'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,37,'الحساب الذهني 37','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('a9fe3f77-6df0-5c5d-90a4-fb09ebd299dd'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,38,'الحساب الذهني 38','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('1455b438-651c-5de7-9957-8b4354ae0389'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,39,'الحساب الذهني 39','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('6b6a4616-0127-5b38-9d3c-c338bd71ca3a'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,40,'الحساب الذهني 40','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"8 + 7","answer":"15","explanation_ar":"٨ + ٧ = ١٥.","world_slug":"math","level_number":31}'::jsonb,'[]'::jsonb,'67b0dee9a62feb948aff4a0a6ec7219b0f6802e5b07ebffe6be08cfe57d49ba4'
from public.game_levels where id='bf2d9db0-408e-5afd-9d2c-3310890a8d87'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=31
on conflict (level_id) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"24 - 9","answer":"15","explanation_ar":"٢٤ − ٩ = ١٥.","world_slug":"math","level_number":32}'::jsonb,'[]'::jsonb,'cc888c26e828107bb7014fa4e8719f98ac7ced146f1b6e95ee4ea5e4644c1235'
from public.game_levels where id='95d96710-94ab-586f-8e2b-f045d3184d7e'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=32
on conflict (level_id) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"6 * 4","answer":"24","explanation_ar":"٦ × ٤ = ٢٤.","world_slug":"math","level_number":33}'::jsonb,'[]'::jsonb,'bef646cea9eef47c46a6399ca4c4a57c023607b85e430f9319a94addbc5caf66'
from public.game_levels where id='7d034f02-160d-5725-bc63-f2e0ca4d9e65'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=33
on conflict (level_id) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"36 / 6","answer":"6","explanation_ar":"٣٦ ÷ ٦ = ٦.","world_slug":"math","level_number":34}'::jsonb,'[]'::jsonb,'2787a13c99c50fc8f505414ff3dd8224f035299bb0505eb39134ff89e86b14ff'
from public.game_levels where id='1b8fc2a2-5ec4-550b-b2c7-7b777a94b2ef'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=34
on conflict (level_id) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 5 * 2","answer":"22","explanation_ar":"نحسب ٥ × ٢ أولاً = ١٠، ثم ١٢ + ١٠ = ٢٢.","world_slug":"math","level_number":35}'::jsonb,'[]'::jsonb,'44095e0af8d88949db74752b9e8cdada7a2e902c1def4228e6e90ee37eaa7e1b'
from public.game_levels where id='bcfb0065-ced5-570b-b8c1-de40f0ce09b9'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=35
on conflict (level_id) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"(18 - 6) / 3","answer":"4","explanation_ar":"(١٨ − ٦) ÷ ٣ = ١٢ ÷ ٣ = ٤.","world_slug":"math","level_number":36}'::jsonb,'[]'::jsonb,'9abec14084a0395e777067789eb8ac3b59b665a221370f34990f9f4e17f3024b'
from public.game_levels where id='fdc6184a-9c79-52ac-a11c-828d65064e3c'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=36
on conflict (level_id) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"45 / 5 + 8","answer":"17","explanation_ar":"٤٥ ÷ ٥ = ٩، ثم ٩ + ٨ = ١٧.","world_slug":"math","level_number":37}'::jsonb,'[]'::jsonb,'23ad2b55ed2c2d66d04483f0450abdc3e02afe90da23e8cd8bf94e216292d82d'
from public.game_levels where id='fb8ca89c-d3f8-5e5e-9c0c-475ee3b08e66'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=37
on conflict (level_id) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"7 * (9 - 4) + 6","answer":"41","explanation_ar":"٩ − ٤ = ٥، ثم ٧ × ٥ = ٣٥، ثم ٣٥ + ٦ = ٤١.","world_slug":"math","level_number":38}'::jsonb,'[]'::jsonb,'699402bc7ccc12bc8bd5ecb4ff09a1cb6aaa285bd15a559f9343a3eb598d4ffa'
from public.game_levels where id='a9fe3f77-6df0-5c5d-90a4-fb09ebd299dd'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=38
on conflict (level_id) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"96 / (8 * 2) + 13","answer":"19","explanation_ar":"٨ × ٢ = ١٦، ثم ٩٦ ÷ ١٦ = ٦، ثم ٦ + ١٣ = ١٩.","world_slug":"math","level_number":39}'::jsonb,'[]'::jsonb,'0ceb309fa3efdb117f360a76ba68d11c458e1909dcf6f104716916140b22f710'
from public.game_levels where id='1455b438-651c-5de7-9957-8b4354ae0389'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=39
on conflict (level_id) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"(125 - 45) / 8 * 3","answer":"30","explanation_ar":"١٢٥ − ٤٥ = ٨٠، ثم ٨٠ ÷ ٨ = ١٠، ثم ١٠ × ٣ = ٣٠.","world_slug":"math","level_number":40}'::jsonb,'[]'::jsonb,'047e249719eb081d43183ce263c849f78d59c07f6045ded19b2db74023505271'
from public.game_levels where id='6b6a4616-0127-5b38-9d3c-c338bd71ca3a'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=40
on conflict (level_id) do nothing;

-- Install arithmetic-specific hints without changing existing hint rows.
insert into public.level_hints(level_id,hint_one,hint_two,hint_three)
values
('bf2d9db0-408e-5afd-9d2c-3310890a8d87'::uuid,'ابدأ بجمع ٨ مع ٧.','٨ + ٧ = ١٥.','الناتج الصحيح: 15.'),
('95d96710-94ab-586f-8e2b-f045d3184d7e'::uuid,'اطرح ٩ من ٢٤.','٢٤ − ٩ = ١٥.','الناتج الصحيح: 15.'),
('7d034f02-160d-5725-bc63-f2e0ca4d9e65'::uuid,'اضرب ٦ في ٤.','٦ × ٤ = ٢٤.','الناتج الصحيح: 24.'),
('1b8fc2a2-5ec4-550b-b2c7-7b777a94b2ef'::uuid,'اقسم ٣٦ على ٦.','٣٦ ÷ ٦ = ٦.','الناتج الصحيح: 6.'),
('bcfb0065-ced5-570b-b8c1-de40f0ce09b9'::uuid,'تذكر أولوية الضرب قبل الجمع.','نحسب ٥ × ٢ أولاً = ١٠، ثم ١٢ + ١٠ = ٢٢.','الناتج الصحيح: 22.'),
('fdc6184a-9c79-52ac-a11c-828d65064e3c'::uuid,'ابدأ بما داخل القوسين.','(١٨ − ٦) ÷ ٣ = ١٢ ÷ ٣ = ٤.','الناتج الصحيح: 4.'),
('fb8ca89c-d3f8-5e5e-9c0c-475ee3b08e66'::uuid,'نفّذ القسمة قبل الجمع.','٤٥ ÷ ٥ = ٩، ثم ٩ + ٨ = ١٧.','الناتج الصحيح: 17.'),
('a9fe3f77-6df0-5c5d-90a4-fb09ebd299dd'::uuid,'احسب ما داخل القوسين أولاً، ثم الضرب، ثم الجمع.','٩ − ٤ = ٥، ثم ٧ × ٥ = ٣٥، ثم ٣٥ + ٦ = ٤١.','الناتج الصحيح: 41.'),
('1455b438-651c-5de7-9957-8b4354ae0389'::uuid,'احسب المقام داخل القوسين قبل القسمة.','٨ × ٢ = ١٦، ثم ٩٦ ÷ ١٦ = ٦، ثم ٦ + ١٣ = ١٩.','الناتج الصحيح: 19.'),
('6b6a4616-0127-5b38-9d3c-c338bd71ca3a'::uuid,'ابدأ بالقوسين، ثم نفّذ القسمة والضرب من اليسار إلى اليمين.','١٢٥ − ٤٥ = ٨٠، ثم ٨٠ ÷ ٨ = ١٠، ثم ١٠ × ٣ = ٣٠.','الناتج الصحيح: 30.')
on conflict (level_id) do update set
  hint_one=excluded.hint_one,
  hint_two=excluded.hint_two,
  hint_three=excluded.hint_three,
  updated_at=now();

commit;
