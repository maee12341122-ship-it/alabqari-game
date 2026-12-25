-- AL ABQARI | Migration 0019
-- Add ten independent pattern-discovery grid puzzles (Logic world 91-100).
-- Apply after 0018_deduction_reasoning_levels.sql. Existing level IDs and player data remain unchanged.

begin;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('b4d61314-d988-5f18-b3c5-33566f306456'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,91,'اكتشاف الأنماط 91','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('dcc8b9c7-6d04-5358-b3e7-18e754d99f77'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,92,'اكتشاف الأنماط 92','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('5143a1af-eae2-52c9-89da-bdc6d0c30d99'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,93,'اكتشاف الأنماط 93','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('9adb7ea6-b1ff-5223-bc55-5e754a3ebabd'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,94,'اكتشاف الأنماط 94','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('447af794-e06f-5db6-b6b5-db5dd93925d5'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,95,'اكتشاف الأنماط 95','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('1d1bdb9b-f774-5361-81ec-14d5b49ee8bf'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,96,'اكتشاف الأنماط 96','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('2d97dbe0-1840-5205-be76-d5cfc94b0cd6'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,97,'اكتشاف الأنماط 97','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('749d1396-4027-5a01-9bfb-e4c65ac75f12'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,98,'اكتشاف الأنماط 98','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('87d63767-1a6e-5645-add6-dfe2d1901a91'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,99,'اكتشاف الأنماط 99','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('e4b8bec5-67c6-52b6-90b1-88bad8a8600e'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,100,'اكتشاف الأنماط 100','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"pattern","instruction_ar":"لاحظ النمط المتكرر في الصفوف والأعمدة، ثم اختر الرمز الذي يكمل الشبكة.","grid_size":3,"symbols":["🔴","🔷","⭐"],"grid":[["🔴","🔷","⭐"],["🔷","⭐","🔴"],["⭐","🔴",null]],"missing":{"row":2,"column":2},"row_step":1,"column_step":1,"offset":0,"options":["🔴","🔷","⭐","⬟"],"answer":"🔷","explanation_ar":"يتحرك ترتيب الرموز في كل صف بمقدار 1 خانة، وينتقل الصف التالي بمقدار 1 خانة؛ لذلك الرمز الناقص هو 🔷.","hints":["ابدأ بملاحظة كيف يتغير الرمز من خانة إلى الخانة التالية في الصف الواحد.","قارن أول صفين: يتقدم النمط 1 خانة أفقياً و1 خانة عند الانتقال إلى الصف التالي.","الرمز الذي يكمل النمط هو 🔷."],"world_slug":"logic","level_number":91}'::jsonb,'[]'::jsonb,'d51285c5cf89a9f5dc78af65c9f51bc1a78d26457bdb628cc2464abe6dd28a0b'
from public.game_levels where id='b4d61314-d988-5f18-b3c5-33566f306456'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=91
on conflict (level_id) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"pattern","instruction_ar":"لاحظ النمط المتكرر في الصفوف والأعمدة، ثم اختر الرمز الذي يكمل الشبكة.","grid_size":3,"symbols":["🍎","🍐","🍇"],"grid":[["🍐","🍎","🍇"],["🍇","🍐",null],["🍎","🍇","🍐"]],"missing":{"row":1,"column":2},"row_step":1,"column_step":2,"offset":1,"options":["🍐","🍇","🍊","🍎"],"answer":"🍎","explanation_ar":"يتحرك ترتيب الرموز في كل صف بمقدار 2 خانة، وينتقل الصف التالي بمقدار 1 خانة؛ لذلك الرمز الناقص هو 🍎.","hints":["ابدأ بملاحظة كيف يتغير الرمز من خانة إلى الخانة التالية في الصف الواحد.","قارن أول صفين: يتقدم النمط 2 خانة أفقياً و1 خانة عند الانتقال إلى الصف التالي.","الرمز الذي يكمل النمط هو 🍎."],"world_slug":"logic","level_number":92}'::jsonb,'[]'::jsonb,'1007b8369205c385b811bf81f03247c3976bcfc60bd294a167bd39278a1331f9'
from public.game_levels where id='dcc8b9c7-6d04-5358-b3e7-18e754d99f77'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=92
on conflict (level_id) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"pattern","instruction_ar":"لاحظ النمط المتكرر في الصفوف والأعمدة، ثم اختر الرمز الذي يكمل الشبكة.","grid_size":4,"symbols":["▲","●","■","◆"],"grid":[["▲","●","■","◆"],["●","■","◆","▲"],["■","◆","▲","●"],["◆","▲","●",null]],"missing":{"row":3,"column":3},"row_step":1,"column_step":1,"offset":0,"options":["■","◆","⬟","▲","●"],"answer":"■","explanation_ar":"يتحرك ترتيب الرموز في كل صف بمقدار 1 خانة، وينتقل الصف التالي بمقدار 1 خانة؛ لذلك الرمز الناقص هو ■.","hints":["ابدأ بملاحظة كيف يتغير الرمز من خانة إلى الخانة التالية في الصف الواحد.","قارن أول صفين: يتقدم النمط 1 خانة أفقياً و1 خانة عند الانتقال إلى الصف التالي.","الرمز الذي يكمل النمط هو ■."],"world_slug":"logic","level_number":93}'::jsonb,'[]'::jsonb,'abf198028c6c4e716e3afd2f09e3e6f5415424a6f239b5dea83f147fce639cd7'
from public.game_levels where id='5143a1af-eae2-52c9-89da-bdc6d0c30d99'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=93
on conflict (level_id) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"pattern","instruction_ar":"لاحظ النمط المتكرر في الصفوف والأعمدة، ثم اختر الرمز الذي يكمل الشبكة.","grid_size":3,"symbols":["🌙","☀️","⭐"],"grid":[["⭐",null,"☀️"],["☀️","⭐","🌙"],["🌙","☀️","⭐"]],"missing":{"row":0,"column":1},"row_step":2,"column_step":1,"offset":2,"options":["☁️","🌙","☀️","⭐"],"answer":"🌙","explanation_ar":"يتحرك ترتيب الرموز في كل صف بمقدار 1 خانة، وينتقل الصف التالي بمقدار 2 خانة؛ لذلك الرمز الناقص هو 🌙.","hints":["ابدأ بملاحظة كيف يتغير الرمز من خانة إلى الخانة التالية في الصف الواحد.","قارن أول صفين: يتقدم النمط 1 خانة أفقياً و2 خانة عند الانتقال إلى الصف التالي.","الرمز الذي يكمل النمط هو 🌙."],"world_slug":"logic","level_number":94}'::jsonb,'[]'::jsonb,'35fd00729d3ec37df130e426acf6dc84c46d3210c191e840be62cd5d43499852'
from public.game_levels where id='9adb7ea6-b1ff-5223-bc55-5e754a3ebabd'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=94
on conflict (level_id) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"pattern","instruction_ar":"لاحظ النمط المتكرر في الصفوف والأعمدة، ثم اختر الرمز الذي يكمل الشبكة.","grid_size":4,"symbols":["🔴","🔵","🟡","🟢"],"grid":[["🔵","🔴","🟢","🟡"],["🟡","🔵","🔴","🟢"],["🟢","🟡","🔵",null],["🔴","🟢","🟡","🔵"]],"missing":{"row":2,"column":3},"row_step":1,"column_step":3,"offset":1,"options":["🟣","🔴","🔵","🟡","🟢"],"answer":"🔴","explanation_ar":"يتحرك ترتيب الرموز في كل صف بمقدار 3 خانة، وينتقل الصف التالي بمقدار 1 خانة؛ لذلك الرمز الناقص هو 🔴.","hints":["ابدأ بملاحظة كيف يتغير الرمز من خانة إلى الخانة التالية في الصف الواحد.","قارن أول صفين: يتقدم النمط 3 خانة أفقياً و1 خانة عند الانتقال إلى الصف التالي.","الرمز الذي يكمل النمط هو 🔴."],"world_slug":"logic","level_number":95}'::jsonb,'[]'::jsonb,'08e876224daf5aadd917294d2ebdc057970dfd4ee1bb2cf1efc33b61682dc6c9'
from public.game_levels where id='447af794-e06f-5db6-b6b5-db5dd93925d5'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=95
on conflict (level_id) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"pattern","instruction_ar":"لاحظ النمط المتكرر في الصفوف والأعمدة، ثم اختر الرمز الذي يكمل الشبكة.","grid_size":4,"symbols":["🐱","🐶","🐰","🦊"],"grid":[["🐰","🦊","🐱","🐶"],["🐶","🐰",null,"🐱"],["🐱","🐶","🐰","🦊"],["🦊","🐱","🐶","🐰"]],"missing":{"row":1,"column":2},"row_step":3,"column_step":1,"offset":2,"options":["🐱","🐶","🐰","🦊","🐼"],"answer":"🦊","explanation_ar":"يتحرك ترتيب الرموز في كل صف بمقدار 1 خانة، وينتقل الصف التالي بمقدار 3 خانة؛ لذلك الرمز الناقص هو 🦊.","hints":["ابدأ بملاحظة كيف يتغير الرمز من خانة إلى الخانة التالية في الصف الواحد.","قارن أول صفين: يتقدم النمط 1 خانة أفقياً و3 خانة عند الانتقال إلى الصف التالي.","الرمز الذي يكمل النمط هو 🦊."],"world_slug":"logic","level_number":96}'::jsonb,'[]'::jsonb,'cdefe33d94e2c33ec03aeab1e5790e918054c73fd964e2c49c79186ce17011d7'
from public.game_levels where id='1d1bdb9b-f774-5361-81ec-14d5b49ee8bf'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=96
on conflict (level_id) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"pattern","instruction_ar":"لاحظ النمط المتكرر في الصفوف والأعمدة، ثم اختر الرمز الذي يكمل الشبكة.","grid_size":3,"symbols":["🟩","🟦","🟨"],"grid":[["🟩","🟨","🟦"],[null,"🟩","🟨"],["🟨","🟦","🟩"]],"missing":{"row":1,"column":0},"row_step":1,"column_step":2,"offset":0,"options":["🟨","🟥","🟩","🟦"],"answer":"🟦","explanation_ar":"يتحرك ترتيب الرموز في كل صف بمقدار 2 خانة، وينتقل الصف التالي بمقدار 1 خانة؛ لذلك الرمز الناقص هو 🟦.","hints":["ابدأ بملاحظة كيف يتغير الرمز من خانة إلى الخانة التالية في الصف الواحد.","قارن أول صفين: يتقدم النمط 2 خانة أفقياً و1 خانة عند الانتقال إلى الصف التالي.","الرمز الذي يكمل النمط هو 🟦."],"world_slug":"logic","level_number":97}'::jsonb,'[]'::jsonb,'83718e3e03e93d05f3566c8b5f01b2b4242773f95bf12dc48f73d0fb9e2009ba'
from public.game_levels where id='2d97dbe0-1840-5205-be76-d5cfc94b0cd6'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=97
on conflict (level_id) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"pattern","instruction_ar":"لاحظ النمط المتكرر في الصفوف والأعمدة، ثم اختر الرمز الذي يكمل الشبكة.","grid_size":4,"symbols":["🌸","🌼","🌺","🍀"],"grid":[["🌼","🌸","🍀","🌺"],["🌸","🍀","🌺","🌼"],["🍀",null,"🌼","🌸"],["🌺","🌼","🌸","🍀"]],"missing":{"row":2,"column":1},"row_step":3,"column_step":3,"offset":1,"options":["🌺","🍀","🌻","🌸","🌼"],"answer":"🌺","explanation_ar":"يتحرك ترتيب الرموز في كل صف بمقدار 3 خانة، وينتقل الصف التالي بمقدار 3 خانة؛ لذلك الرمز الناقص هو 🌺.","hints":["ابدأ بملاحظة كيف يتغير الرمز من خانة إلى الخانة التالية في الصف الواحد.","قارن أول صفين: يتقدم النمط 3 خانة أفقياً و3 خانة عند الانتقال إلى الصف التالي.","الرمز الذي يكمل النمط هو 🌺."],"world_slug":"logic","level_number":98}'::jsonb,'[]'::jsonb,'fb28b44d4cc4ac12d30e9b1decacc1c05273a22daea951c94a3ab22099d7cf6a'
from public.game_levels where id='749d1396-4027-5a01-9bfb-e4c65ac75f12'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=98
on conflict (level_id) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"pattern","instruction_ar":"لاحظ النمط المتكرر في الصفوف والأعمدة، ثم اختر الرمز الذي يكمل الشبكة.","grid_size":3,"symbols":["⚽","🏀","🎾"],"grid":[["🏀","🎾",null],["⚽","🏀","🎾"],["🎾","⚽","🏀"]],"missing":{"row":0,"column":2},"row_step":2,"column_step":1,"offset":1,"options":["⚽","🏀","🎾","🏐"],"answer":"⚽","explanation_ar":"يتحرك ترتيب الرموز في كل صف بمقدار 1 خانة، وينتقل الصف التالي بمقدار 2 خانة؛ لذلك الرمز الناقص هو ⚽.","hints":["ابدأ بملاحظة كيف يتغير الرمز من خانة إلى الخانة التالية في الصف الواحد.","قارن أول صفين: يتقدم النمط 1 خانة أفقياً و2 خانة عند الانتقال إلى الصف التالي.","الرمز الذي يكمل النمط هو ⚽."],"world_slug":"logic","level_number":99}'::jsonb,'[]'::jsonb,'22ea8eb638ec8bd546e59801daba54f6659c63445c3eeffe4e4541c5d2c71dda'
from public.game_levels where id='87d63767-1a6e-5645-add6-dfe2d1901a91'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=99
on conflict (level_id) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"pattern","instruction_ar":"لاحظ النمط المتكرر في الصفوف والأعمدة، ثم اختر الرمز الذي يكمل الشبكة.","grid_size":4,"symbols":["♠️","♥️","♦️","♣️"],"grid":[["♣️","♦️","♥️","♠️"],["♠️","♣️","♦️","♥️"],["♥️","♠️","♣️","♦️"],[null,"♥️","♠️","♣️"]],"missing":{"row":3,"column":0},"row_step":1,"column_step":3,"offset":3,"options":["🃏","♠️","♥️","♦️","♣️"],"answer":"♦️","explanation_ar":"يتحرك ترتيب الرموز في كل صف بمقدار 3 خانة، وينتقل الصف التالي بمقدار 1 خانة؛ لذلك الرمز الناقص هو ♦️.","hints":["ابدأ بملاحظة كيف يتغير الرمز من خانة إلى الخانة التالية في الصف الواحد.","قارن أول صفين: يتقدم النمط 3 خانة أفقياً و1 خانة عند الانتقال إلى الصف التالي.","الرمز الذي يكمل النمط هو ♦️."],"world_slug":"logic","level_number":100}'::jsonb,'[]'::jsonb,'3d4a852824dea13fdf8df6dabaf85eb53bffb4d0e1fe37acb09bf08ff3e4f27a'
from public.game_levels where id='e4b8bec5-67c6-52b6-90b1-88bad8a8600e'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=100
on conflict (level_id) do nothing;

insert into public.level_hints(level_id,hint_one,hint_two,hint_three)
values
('b4d61314-d988-5f18-b3c5-33566f306456'::uuid,'ابدأ بملاحظة كيف يتغير الرمز من خانة إلى الخانة التالية في الصف الواحد.','قارن أول صفين: يتقدم النمط 1 خانة أفقياً و1 خانة عند الانتقال إلى الصف التالي.','الرمز الذي يكمل النمط هو 🔷.'),
('dcc8b9c7-6d04-5358-b3e7-18e754d99f77'::uuid,'ابدأ بملاحظة كيف يتغير الرمز من خانة إلى الخانة التالية في الصف الواحد.','قارن أول صفين: يتقدم النمط 2 خانة أفقياً و1 خانة عند الانتقال إلى الصف التالي.','الرمز الذي يكمل النمط هو 🍎.'),
('5143a1af-eae2-52c9-89da-bdc6d0c30d99'::uuid,'ابدأ بملاحظة كيف يتغير الرمز من خانة إلى الخانة التالية في الصف الواحد.','قارن أول صفين: يتقدم النمط 1 خانة أفقياً و1 خانة عند الانتقال إلى الصف التالي.','الرمز الذي يكمل النمط هو ■.'),
('9adb7ea6-b1ff-5223-bc55-5e754a3ebabd'::uuid,'ابدأ بملاحظة كيف يتغير الرمز من خانة إلى الخانة التالية في الصف الواحد.','قارن أول صفين: يتقدم النمط 1 خانة أفقياً و2 خانة عند الانتقال إلى الصف التالي.','الرمز الذي يكمل النمط هو 🌙.'),
('447af794-e06f-5db6-b6b5-db5dd93925d5'::uuid,'ابدأ بملاحظة كيف يتغير الرمز من خانة إلى الخانة التالية في الصف الواحد.','قارن أول صفين: يتقدم النمط 3 خانة أفقياً و1 خانة عند الانتقال إلى الصف التالي.','الرمز الذي يكمل النمط هو 🔴.'),
('1d1bdb9b-f774-5361-81ec-14d5b49ee8bf'::uuid,'ابدأ بملاحظة كيف يتغير الرمز من خانة إلى الخانة التالية في الصف الواحد.','قارن أول صفين: يتقدم النمط 1 خانة أفقياً و3 خانة عند الانتقال إلى الصف التالي.','الرمز الذي يكمل النمط هو 🦊.'),
('2d97dbe0-1840-5205-be76-d5cfc94b0cd6'::uuid,'ابدأ بملاحظة كيف يتغير الرمز من خانة إلى الخانة التالية في الصف الواحد.','قارن أول صفين: يتقدم النمط 2 خانة أفقياً و1 خانة عند الانتقال إلى الصف التالي.','الرمز الذي يكمل النمط هو 🟦.'),
('749d1396-4027-5a01-9bfb-e4c65ac75f12'::uuid,'ابدأ بملاحظة كيف يتغير الرمز من خانة إلى الخانة التالية في الصف الواحد.','قارن أول صفين: يتقدم النمط 3 خانة أفقياً و3 خانة عند الانتقال إلى الصف التالي.','الرمز الذي يكمل النمط هو 🌺.'),
('87d63767-1a6e-5645-add6-dfe2d1901a91'::uuid,'ابدأ بملاحظة كيف يتغير الرمز من خانة إلى الخانة التالية في الصف الواحد.','قارن أول صفين: يتقدم النمط 1 خانة أفقياً و2 خانة عند الانتقال إلى الصف التالي.','الرمز الذي يكمل النمط هو ⚽.'),
('e4b8bec5-67c6-52b6-90b1-88bad8a8600e'::uuid,'ابدأ بملاحظة كيف يتغير الرمز من خانة إلى الخانة التالية في الصف الواحد.','قارن أول صفين: يتقدم النمط 3 خانة أفقياً و1 خانة عند الانتقال إلى الصف التالي.','الرمز الذي يكمل النمط هو ♦️.')
on conflict (level_id) do update set
  hint_one=excluded.hint_one,
  hint_two=excluded.hint_two,
  hint_three=excluded.hint_three,
  updated_at=now();

commit;
