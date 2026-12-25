-- AL ABQARI | Migration 0023 — Complete the ten-world, 1,000-stage release catalog.
-- Adds 490 new levels without changing any previously published level IDs or content.
-- Includes worlds 8–10 and fills worlds 1, 2 and 4 to 100 levels each.
-- Apply after 0022_vocabulary_world_levels.sql.
begin;

insert into public.game_worlds (id,slug,title_ar,title_en,description_ar,sort_order,status)
values ('2721f48b-da39-5c92-8038-ff86820f3ee9'::uuid,'shapes','عالم الأشكال','Shapes World','اكتشف الأشكال وتخيل تدويرها وتحويل مواقعها داخل الشبكات.',8,'published')
on conflict (slug) do update set title_ar=excluded.title_ar,title_en=excluded.title_en,description_ar=excluded.description_ar,sort_order=excluded.sort_order,status='published';

insert into public.game_modes (id,world_id,slug,mode_key,title_ar,title_en,engine_version,status,sort_order)
values ('276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,'2721f48b-da39-5c92-8038-ff86820f3ee9'::uuid,'shapes-spatial','spatial','تحديات الأشكال','Spatial Puzzles',1,'published',8)
on conflict (slug) do update set world_id=excluded.world_id,mode_key=excluded.mode_key,title_ar=excluded.title_ar,title_en=excluded.title_en,engine_version=excluded.engine_version,status='published',sort_order=excluded.sort_order;

insert into public.game_worlds (id,slug,title_ar,title_en,description_ar,sort_order,status)
values ('32f2b0c8-516d-5fad-a405-3c6f52ed4493'::uuid,'classification','عالم التصنيف','Classification World','صنّف الأشياء وطابق كل عنصر مع فئته الصحيحة.',9,'published')
on conflict (slug) do update set title_ar=excluded.title_ar,title_en=excluded.title_en,description_ar=excluded.description_ar,sort_order=excluded.sort_order,status='published';

insert into public.game_modes (id,world_id,slug,mode_key,title_ar,title_en,engine_version,status,sort_order)
values ('41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,'32f2b0c8-516d-5fad-a405-3c6f52ed4493'::uuid,'classification-matching','matching','تحديات التصنيف','Classification Puzzles',1,'published',9)
on conflict (slug) do update set world_id=excluded.world_id,mode_key=excluded.mode_key,title_ar=excluded.title_ar,title_en=excluded.title_en,engine_version=excluded.engine_version,status='published',sort_order=excluded.sort_order;

insert into public.game_worlds (id,slug,title_ar,title_en,description_ar,sort_order,status)
values ('3d50c603-452c-5e09-8fe9-7e45804df6bc'::uuid,'adventure','عالم المغامرات','Adventure World','رتّب خطوات الرحلات والعمليات والمواقف من بدايتها إلى نهايتها.',10,'published')
on conflict (slug) do update set title_ar=excluded.title_ar,title_en=excluded.title_en,description_ar=excluded.description_ar,sort_order=excluded.sort_order,status='published';

insert into public.game_modes (id,world_id,slug,mode_key,title_ar,title_en,engine_version,status,sort_order)
values ('76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,'3d50c603-452c-5e09-8fe9-7e45804df6bc'::uuid,'adventure-ordering','ordering','تحديات المغامرات','Adventure Puzzles',1,'published',10)
on conflict (slug) do update set world_id=excluded.world_id,mode_key=excluded.mode_key,title_ar=excluded.title_ar,title_en=excluded.title_en,engine_version=excluded.engine_version,status='published',sort_order=excluded.sort_order;

-- Keep the dedicated Focus world separate from the core Memory achievement scope.
update public.game_modes set mode_key='focus' where slug='focus-memory' and mode_key='memory';

-- Create each newly added stage using stable UUIDs and additive conflict handling.
insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('47dbed8a-d6c4-5877-98b5-2bfbd925bc91'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,31,'تحدي الذاكرة 31','medium',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 3 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🐦","🦦","🦄"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 3."],"explanation_ar":"أكمل مطابقة الأزواج 3 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":31}'::jsonb,'[]'::jsonb,'86beb1619348288eaf8c47423756d50f0b421b372ccb3d9a439ee55edc3838ef' from public.game_levels where id='47dbed8a-d6c4-5877-98b5-2bfbd925bc91'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=31
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('47dbed8a-d6c4-5877-98b5-2bfbd925bc91'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 3.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('82a4e844-4e3a-515d-894e-26fe04f147b1'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,32,'تحدي الذاكرة 32','medium',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 3 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["⛳","🐯","🐙"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 3."],"explanation_ar":"أكمل مطابقة الأزواج 3 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":32}'::jsonb,'[]'::jsonb,'0c5aebf0e8b5647863c0d3a94a8d518b08c69f26ce0b04b53d58e4876e82ce11' from public.game_levels where id='82a4e844-4e3a-515d-894e-26fe04f147b1'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=32
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('82a4e844-4e3a-515d-894e-26fe04f147b1'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 3.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('670c37dc-ee37-5e42-83b2-38c372964ebd'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,33,'تحدي الذاكرة 33','medium',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 3 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🍓","🥝","🐫"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 3."],"explanation_ar":"أكمل مطابقة الأزواج 3 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":33}'::jsonb,'[]'::jsonb,'e52fbb4439d7200de339df5300b04366e60445c12f0748fb3e566558d3728ecf' from public.game_levels where id='670c37dc-ee37-5e42-83b2-38c372964ebd'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=33
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('670c37dc-ee37-5e42-83b2-38c372964ebd'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 3.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('050a9f7f-e34e-5365-acef-4467b2306548'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,34,'تحدي الذاكرة 34','medium',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 3 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🦔","🥊","🐟"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 3."],"explanation_ar":"أكمل مطابقة الأزواج 3 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":34}'::jsonb,'[]'::jsonb,'cb366b40505ec502b082f38f84c8a1a30befb596c6c4d3dca4ec1b6dc669a080' from public.game_levels where id='050a9f7f-e34e-5365-acef-4467b2306548'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=34
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('050a9f7f-e34e-5365-acef-4467b2306548'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 3.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('139930eb-7d43-5576-9626-0fd0ce927d12'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,35,'تحدي الذاكرة 35','medium',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 3 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🍊","🐸","🐞"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 3."],"explanation_ar":"أكمل مطابقة الأزواج 3 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":35}'::jsonb,'[]'::jsonb,'72db0ef81356dfd06d9e2621c1b2940debc29da421cc4750edd89c43ce3153e9' from public.game_levels where id='139930eb-7d43-5576-9626-0fd0ce927d12'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=35
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('139930eb-7d43-5576-9626-0fd0ce927d12'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 3.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('8758c88c-617f-5a95-a161-0bfe7f28a231'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,36,'تحدي الذاكرة 36','medium',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 3 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🍌","🐱","🍑"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 3."],"explanation_ar":"أكمل مطابقة الأزواج 3 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":36}'::jsonb,'[]'::jsonb,'e9632d4a150191cfce8855facc3fc03ad48b05411ddbf294568b5a907fe0055e' from public.game_levels where id='8758c88c-617f-5a95-a161-0bfe7f28a231'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=36
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('8758c88c-617f-5a95-a161-0bfe7f28a231'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 3.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('a1940261-0c25-51de-a271-03aa528461d7'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,37,'تحدي الذاكرة 37','medium',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 3 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["📏","🦥","⚡"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 3."],"explanation_ar":"أكمل مطابقة الأزواج 3 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":37}'::jsonb,'[]'::jsonb,'d19c2f86f47b4da25723e6611163de9efc0b146c0bd1253cc8bf69ee6108ed33' from public.game_levels where id='a1940261-0c25-51de-a271-03aa528461d7'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=37
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('a1940261-0c25-51de-a271-03aa528461d7'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 3.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('61ab6526-9b8e-59e3-afea-6a732d289661'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,38,'تحدي الذاكرة 38','medium',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 3 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["☀️","🏉","☁️"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 3."],"explanation_ar":"أكمل مطابقة الأزواج 3 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":38}'::jsonb,'[]'::jsonb,'41b0695d87797a9da185dcadaaa05bc1e694050022e5b5772c5b27405bab4a7e' from public.game_levels where id='61ab6526-9b8e-59e3-afea-6a732d289661'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=38
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('61ab6526-9b8e-59e3-afea-6a732d289661'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 3.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('d023884d-aac2-5931-bb17-be25fdafa6b4'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,39,'تحدي الذاكرة 39','medium',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 3 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🍋","🌠","🍅"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 3."],"explanation_ar":"أكمل مطابقة الأزواج 3 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":39}'::jsonb,'[]'::jsonb,'33c1592923fa9acf563544764036f06eede3356698be472e1f998253a53b1a22' from public.game_levels where id='d023884d-aac2-5931-bb17-be25fdafa6b4'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=39
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('d023884d-aac2-5931-bb17-be25fdafa6b4'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 3.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('945355b5-163e-5c88-806b-919344d99b1b'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,40,'تحدي الذاكرة 40','medium',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 3 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🐮","🚎","🔒"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 3."],"explanation_ar":"أكمل مطابقة الأزواج 3 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":40}'::jsonb,'[]'::jsonb,'d038b7052eab96cd6fcdb23f609c63a10ec8022e1a25c813acbe0dad846d3087' from public.game_levels where id='945355b5-163e-5c88-806b-919344d99b1b'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=40
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('945355b5-163e-5c88-806b-919344d99b1b'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 3.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('30aca6a4-693d-51e2-baee-a542e5e169db'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,41,'تحدي الذاكرة 41','medium',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 4 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🏀","🐘","🏐","📱"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 4."],"explanation_ar":"أكمل مطابقة الأزواج 4 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":41}'::jsonb,'[]'::jsonb,'1e9e28b3ae79304ae8ff7d5532228e0a2283fe9df6372cc91c0eebce86876fa3' from public.game_levels where id='30aca6a4-693d-51e2-baee-a542e5e169db'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=41
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('30aca6a4-693d-51e2-baee-a542e5e169db'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 4.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('1b6b5e7e-8cf5-5af0-bf52-d009eecf8ae3'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,42,'تحدي الذاكرة 42','medium',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 4 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["💧","🎱","🌷","⌚"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 4."],"explanation_ar":"أكمل مطابقة الأزواج 4 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":42}'::jsonb,'[]'::jsonb,'e6007a7847e5ac4614406e2dbb4c000135b5d2da9a3f2b268f9a77d4df42c642' from public.game_levels where id='1b6b5e7e-8cf5-5af0-bf52-d009eecf8ae3'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=42
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('1b6b5e7e-8cf5-5af0-bf52-d009eecf8ae3'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 4.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('2cb37034-24e6-5e16-8a79-96d5133d8897'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,43,'تحدي الذاكرة 43','medium',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 4 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🦙","🐝","🦒","🍇"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 4."],"explanation_ar":"أكمل مطابقة الأزواج 4 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":43}'::jsonb,'[]'::jsonb,'81f640d0f18a390e28c2f67417692cea9df15d65729aa5b6fc6af959ef0a40d2' from public.game_levels where id='2cb37034-24e6-5e16-8a79-96d5133d8897'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=43
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('2cb37034-24e6-5e16-8a79-96d5133d8897'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 4.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('257f85f3-2642-5b57-9054-20f89284f45e'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,44,'تحدي الذاكرة 44','medium',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 4 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🐿️","🦎","🦊","🌵"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 4."],"explanation_ar":"أكمل مطابقة الأزواج 4 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":44}'::jsonb,'[]'::jsonb,'9dfd98de5f270183bd3846aaa15c17e25d1f358711cce4cfdfdcd16ab6a0bd55' from public.game_levels where id='257f85f3-2642-5b57-9054-20f89284f45e'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=44
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('257f85f3-2642-5b57-9054-20f89284f45e'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 4.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('13deade3-2dd1-5fc4-b311-cd4ca5ec3d3d'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,45,'تحدي الذاكرة 45','medium',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 4 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🎯","🦆","🦉","🐍"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 4."],"explanation_ar":"أكمل مطابقة الأزواج 4 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":45}'::jsonb,'[]'::jsonb,'6c9b1ff068952ffbaf71e73292ec3b1098bbe6874899df98a401b1288767b744' from public.game_levels where id='13deade3-2dd1-5fc4-b311-cd4ca5ec3d3d'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=45
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('13deade3-2dd1-5fc4-b311-cd4ca5ec3d3d'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 4.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('24d2f239-e773-5ac0-afea-7952a20308c2'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,46,'تحدي الذاكرة 46','medium',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 4 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🚀","🦚","✏️","🌊"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 4."],"explanation_ar":"أكمل مطابقة الأزواج 4 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":46}'::jsonb,'[]'::jsonb,'cd1129bff1e6f6368ef74eed517fbd7ea8ff2e53773129edaa8be79074342bdb' from public.game_levels where id='24d2f239-e773-5ac0-afea-7952a20308c2'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=46
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('24d2f239-e773-5ac0-afea-7952a20308c2'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 4.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('8a050fe4-8049-5174-a9f9-ec7c5e6c31f3'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,47,'تحدي الذاكرة 47','medium',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 4 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🏸","🥑","🔑","🐵"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 4."],"explanation_ar":"أكمل مطابقة الأزواج 4 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":47}'::jsonb,'[]'::jsonb,'48e05931a092fcf1ed1a33db4258f172dbb86c2118c2bab1273485592439d845' from public.game_levels where id='8a050fe4-8049-5174-a9f9-ec7c5e6c31f3'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=47
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('8a050fe4-8049-5174-a9f9-ec7c5e6c31f3'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 4.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('3513f3ba-df5e-5e6e-8279-f8730e5c8f66'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,48,'تحدي الذاكرة 48','medium',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 4 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🐠","🌈","🐳","🥭"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 4."],"explanation_ar":"أكمل مطابقة الأزواج 4 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":48}'::jsonb,'[]'::jsonb,'2b1a3fa31a1451dbf7ececf42d83cf623b453c6bf7e1f1ec5a3bd9fe30c7f2e5' from public.game_levels where id='3513f3ba-df5e-5e6e-8279-f8730e5c8f66'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=48
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('3513f3ba-df5e-5e6e-8279-f8730e5c8f66'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 4.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('419482b1-b5db-5fee-b9b0-2d523f54e61b'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,49,'تحدي الذاكرة 49','medium',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 4 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🦨","📎","🦓","🌼"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 4."],"explanation_ar":"أكمل مطابقة الأزواج 4 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":49}'::jsonb,'[]'::jsonb,'4d3e688cfedbd12a3ea4b72d4474ffa0fc98cad20c41350efae07bf619a2c692' from public.game_levels where id='419482b1-b5db-5fee-b9b0-2d523f54e61b'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=49
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('419482b1-b5db-5fee-b9b0-2d523f54e61b'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 4.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('10d26b18-f7ac-584f-9bd6-337bf0a6c50b'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,50,'تحدي الذاكرة 50','medium',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 4 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["📙","🦘","🐹","🎾"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 4."],"explanation_ar":"أكمل مطابقة الأزواج 4 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":50}'::jsonb,'[]'::jsonb,'bf05a81c38030277a650d8276133dd4506d705094ffd0acc5f2949d393f05a2d' from public.game_levels where id='10d26b18-f7ac-584f-9bd6-337bf0a6c50b'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=50
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('10d26b18-f7ac-584f-9bd6-337bf0a6c50b'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 4.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('85bd76f2-3b53-5daf-965b-23da156507f2'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,51,'تحدي الذاكرة 51','hard',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 5 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🚓","☘️","🐪","🦛","🦡"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 5."],"explanation_ar":"أكمل مطابقة الأزواج 5 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":51}'::jsonb,'[]'::jsonb,'6a535fdf59b8205b409f0405443e947b360951c3acad447a73d89dd73f19b8a8' from public.game_levels where id='85bd76f2-3b53-5daf-965b-23da156507f2'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=51
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('85bd76f2-3b53-5daf-965b-23da156507f2'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 5.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('90ce9ec8-737a-5391-9ff9-b10826087142'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,52,'تحدي الذاكرة 52','hard',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 5 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["⚾","🛵","🐶","🌲","🖊️"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 5."],"explanation_ar":"أكمل مطابقة الأزواج 5 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":52}'::jsonb,'[]'::jsonb,'0a22980262d248b18176f1fbacf4189786f145441f2042e046af3be859fc3420' from public.game_levels where id='90ce9ec8-737a-5391-9ff9-b10826087142'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=52
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('90ce9ec8-737a-5391-9ff9-b10826087142'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 5.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('a40307c0-e020-50c8-bf90-085f190975cf'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,53,'تحدي الذاكرة 53','hard',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 5 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["💡","🍄","🦈","🌳","🦇"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 5."],"explanation_ar":"أكمل مطابقة الأزواج 5 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":53}'::jsonb,'[]'::jsonb,'0266c9298911f5abe2b6ac3bab2c4a0f39ec847c89e609ba6ad3484791c5d894' from public.game_levels where id='a40307c0-e020-50c8-bf90-085f190975cf'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=53
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('a40307c0-e020-50c8-bf90-085f190975cf'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 5.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('0f6c4b63-d284-58d0-b888-aec612cdb730'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,54,'تحدي الذاكرة 54','hard',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 5 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🦁","⛳","🐯","🐙","🦣"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 5."],"explanation_ar":"أكمل مطابقة الأزواج 5 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":54}'::jsonb,'[]'::jsonb,'009f794ae3fc92c2c8b718147d16565caf59f98b5d68128ebec89aae17a3e866' from public.game_levels where id='0f6c4b63-d284-58d0-b888-aec612cdb730'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=54
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('0f6c4b63-d284-58d0-b888-aec612cdb730'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 5.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('61a78d8c-796e-5b6f-961c-574814952450'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,55,'تحدي الذاكرة 55','hard',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 5 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🐭","🍓","🥝","🐫","🌱"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 5."],"explanation_ar":"أكمل مطابقة الأزواج 5 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":55}'::jsonb,'[]'::jsonb,'15c08198ac89156f4f3d601fc50952c68eb13225fa27e526f1fed54b8ccaaed4' from public.game_levels where id='61a78d8c-796e-5b6f-961c-574814952450'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=55
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('61a78d8c-796e-5b6f-961c-574814952450'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 5.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('cec8c754-5f8b-5bcb-9c3f-fbc57e0baaf0'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,56,'تحدي الذاكرة 56','hard',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 5 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🐤","🦔","🥊","🐟","🐌"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 5."],"explanation_ar":"أكمل مطابقة الأزواج 5 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":56}'::jsonb,'[]'::jsonb,'803b5317e25bc1b549292fe43aacfc79c4b92cc740842ff524f90e7a3b158fe9' from public.game_levels where id='cec8c754-5f8b-5bcb-9c3f-fbc57e0baaf0'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=56
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('cec8c754-5f8b-5bcb-9c3f-fbc57e0baaf0'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 5.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('8fb537b2-338b-59c8-a12b-70645a2902b1'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,57,'تحدي الذاكرة 57','hard',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 5 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🍐","🍊","🐸","🐞","🍎"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 5."],"explanation_ar":"أكمل مطابقة الأزواج 5 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":57}'::jsonb,'[]'::jsonb,'c7f019607a0d6b69b3350dbccff171dbeadb58648db360c47d9915c1c7a55e42' from public.game_levels where id='8fb537b2-338b-59c8-a12b-70645a2902b1'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=57
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('8fb537b2-338b-59c8-a12b-70645a2902b1'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 5.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('2b3cbb39-488f-5046-b3de-bf051087b183'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,58,'تحدي الذاكرة 58','hard',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 5 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🏍️","🍌","🐱","🍑","🍍"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 5."],"explanation_ar":"أكمل مطابقة الأزواج 5 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":58}'::jsonb,'[]'::jsonb,'559846b4f8cbf53323c0e857e998b972c127e99ae15996a93a4a44efcda1c93f' from public.game_levels where id='2b3cbb39-488f-5046-b3de-bf051087b183'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=58
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('2b3cbb39-488f-5046-b3de-bf051087b183'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 5.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('d8d35a7f-ae7c-5c2c-ba75-06dba1678de6'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,59,'تحدي الذاكرة 59','hard',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 5 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🐴","📏","🦥","⚡","🖍️"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 5."],"explanation_ar":"أكمل مطابقة الأزواج 5 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":59}'::jsonb,'[]'::jsonb,'9695e7027a13965534d1087b65cb058e08e3cd64d943c26308b019397014228d' from public.game_levels where id='d8d35a7f-ae7c-5c2c-ba75-06dba1678de6'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=59
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('d8d35a7f-ae7c-5c2c-ba75-06dba1678de6'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 5.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('e87ded5b-aa15-5a7c-8f7b-0c27abe7c8f6'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,60,'تحدي الذاكرة 60','hard',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 5 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🦀","☀️","🏉","☁️","🔥"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 5."],"explanation_ar":"أكمل مطابقة الأزواج 5 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":60}'::jsonb,'[]'::jsonb,'3ab82e16969011917f917b2279672ee60a554429d498b8c798afdc17261c2c6a' from public.game_levels where id='e87ded5b-aa15-5a7c-8f7b-0c27abe7c8f6'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=60
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('e87ded5b-aa15-5a7c-8f7b-0c27abe7c8f6'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 5.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('53f0a0f8-f110-51f7-ba4f-1d191188dcd8'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,61,'تحدي الذاكرة 61','hard',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 6 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🍋","🌠","🍅","🚌","🚂","🐼"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 6."],"explanation_ar":"أكمل مطابقة الأزواج 6 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":61}'::jsonb,'[]'::jsonb,'63bc85191eead116fdf7e3051ce0a0260a3e52b269d667065a009f3dd9d02d91' from public.game_levels where id='53f0a0f8-f110-51f7-ba4f-1d191188dcd8'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=61
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('53f0a0f8-f110-51f7-ba4f-1d191188dcd8'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 6.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('e7f314a5-160b-5438-b77b-70f9ac665615'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,62,'تحدي الذاكرة 62','hard',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 6 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🐮","🚎","🔒","☄️","🐷","🚲"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 6."],"explanation_ar":"أكمل مطابقة الأزواج 6 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":62}'::jsonb,'[]'::jsonb,'2927de47302e8d33b853a0bc85697feef4c4f6b1f8610b63d5687637d550c88c' from public.game_levels where id='e7f314a5-160b-5438-b77b-70f9ac665615'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=62
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('e7f314a5-160b-5438-b77b-70f9ac665615'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 6.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('336893d0-f023-53c4-ad49-77d42177d116'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,63,'تحدي الذاكرة 63','hard',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 6 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🏀","🐘","🏐","📱","❄️","🌍"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 6."],"explanation_ar":"أكمل مطابقة الأزواج 6 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":63}'::jsonb,'[]'::jsonb,'88bd0adca18799c31109e463d6df75e35dd379dcc78750e4bf4733bb02b52d6a' from public.game_levels where id='336893d0-f023-53c4-ad49-77d42177d116'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=63
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('336893d0-f023-53c4-ad49-77d42177d116'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 6.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('525eaafb-a246-5207-ad8c-7c713c33e98a'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,64,'تحدي الذاكرة 64','hard',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 6 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["💧","🎱","🌷","⌚","🔔","🍉"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 6."],"explanation_ar":"أكمل مطابقة الأزواج 6 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":64}'::jsonb,'[]'::jsonb,'7fede83a110bdf7e979329d6861800179e1e8a039514d620fc3337c1a12a673f' from public.game_levels where id='525eaafb-a246-5207-ad8c-7c713c33e98a'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=64
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('525eaafb-a246-5207-ad8c-7c713c33e98a'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 6.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('edef3b1f-86f2-5c19-94d4-273f901c4815'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,65,'تحدي الذاكرة 65','hard',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 6 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🦙","🐝","🦒","🍇","📐","🪐"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 6."],"explanation_ar":"أكمل مطابقة الأزواج 6 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":65}'::jsonb,'[]'::jsonb,'6d722f70fa24d8668533b0c065b527e83ad4a36691dd0995a32357f6d8ea475c' from public.game_levels where id='edef3b1f-86f2-5c19-94d4-273f901c4815'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=65
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('edef3b1f-86f2-5c19-94d4-273f901c4815'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 6.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('730fafb8-d1c8-5674-8203-5faaf40d3ffa'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,66,'تحدي الذاكرة 66','hard',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 6 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🐿️","🦎","🦊","🌵","🥏","🌙"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 6."],"explanation_ar":"أكمل مطابقة الأزواج 6 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":66}'::jsonb,'[]'::jsonb,'de38a4bacc4dcc653c0745bff8abee4fc1e42f74374cbe2d7071e0f5f8948bc3' from public.game_levels where id='730fafb8-d1c8-5674-8203-5faaf40d3ffa'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=66
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('730fafb8-d1c8-5674-8203-5faaf40d3ffa'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 6.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('b3f3c989-6b4e-5f4f-bf92-7fc3cfb5f986'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,67,'تحدي الذاكرة 67','hard',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 6 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🎯","🦆","🦉","🐍","📗","🚕"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 6."],"explanation_ar":"أكمل مطابقة الأزواج 6 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":67}'::jsonb,'[]'::jsonb,'5b31ca4f8ec6ac6e9a657ff5f2df48cbd893222cd5f4f2dded13468c5b91377c' from public.game_levels where id='b3f3c989-6b4e-5f4f-bf92-7fc3cfb5f986'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=67
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('b3f3c989-6b4e-5f4f-bf92-7fc3cfb5f986'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 6.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('b113862c-04bb-5a4b-9200-4f3389e9142d'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,68,'تحدي الذاكرة 68','hard',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 6 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🚀","🦚","✏️","🌊","🐊","🐧"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 6."],"explanation_ar":"أكمل مطابقة الأزواج 6 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":68}'::jsonb,'[]'::jsonb,'1dcded6a07145ee0957d11b1b6b536a74d3d62d07256ebaf8dee7d8fdba8d5af' from public.game_levels where id='b113862c-04bb-5a4b-9200-4f3389e9142d'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=68
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('b113862c-04bb-5a4b-9200-4f3389e9142d'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 6.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('210cb798-31c1-5589-989f-53269a22e74a'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,69,'تحدي الذاكرة 69','hard',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 6 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🏸","🥑","🔑","🐵","🚒","🌴"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 6."],"explanation_ar":"أكمل مطابقة الأزواج 6 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":69}'::jsonb,'[]'::jsonb,'f91220d3bcb947cd461d7bcc10fa3e54952e7dc341ec48c93356e4ea1ed933c2' from public.game_levels where id='210cb798-31c1-5589-989f-53269a22e74a'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=69
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('210cb798-31c1-5589-989f-53269a22e74a'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 6.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('57bd3158-24dd-5007-8a00-b7b7dbf0a827'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,70,'تحدي الذاكرة 70','hard',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 6 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🐠","🌈","🐳","🥭","🐻","🥋"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 6."],"explanation_ar":"أكمل مطابقة الأزواج 6 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":70}'::jsonb,'[]'::jsonb,'7e804f0640a31244bc2dd7a3de4a7c607911afd96884daa9adc8afea16cb09c8' from public.game_levels where id='57bd3158-24dd-5007-8a00-b7b7dbf0a827'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=70
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('57bd3158-24dd-5007-8a00-b7b7dbf0a827'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 6.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('ba3a462c-5f6a-5584-9783-f234f301ea24'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,71,'تحدي الذاكرة 71','hard',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 7 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["📎","🦓","🌼","🎳","🌹","📘","📙"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 7."],"explanation_ar":"أكمل مطابقة الأزواج 7 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":71}'::jsonb,'[]'::jsonb,'9d6a894111d930a097ee54bf61ccd3282ae8e70bd7851978154b06e87d36c9e5' from public.game_levels where id='ba3a462c-5f6a-5584-9783-f234f301ea24'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=71
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('ba3a462c-5f6a-5584-9783-f234f301ea24'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 7.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('df17bfb4-6334-5164-8855-310ddda8792f'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,72,'تحدي الذاكرة 72','hard',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 7 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🦘","🐹","🎾","🦏","⚽","🫐","🚓"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 7."],"explanation_ar":"أكمل مطابقة الأزواج 7 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":72}'::jsonb,'[]'::jsonb,'c174f0528ffdae37ab57026047db0e7617f3904cf7c75d8ad338c57c51f24a81' from public.game_levels where id='df17bfb4-6334-5164-8855-310ddda8792f'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=72
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('df17bfb4-6334-5164-8855-310ddda8792f'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 7.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('22859cdd-3714-5360-931b-853710a19b48'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,73,'تحدي الذاكرة 73','hard',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 7 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["☘️","🐪","🦛","🦡","🐺","🚚","⚾"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 7."],"explanation_ar":"أكمل مطابقة الأزواج 7 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":73}'::jsonb,'[]'::jsonb,'a59348b59c86026bfb181d248921eb0b2924e4f51651a60cc743084a81158fca' from public.game_levels where id='22859cdd-3714-5360-931b-853710a19b48'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=73
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('22859cdd-3714-5360-931b-853710a19b48'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 7.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('ac3ccd8a-a413-547f-a211-b7fbff0bff11'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,74,'تحدي الذاكرة 74','hard',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 7 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🛵","🐶","🌲","🖊️","🍒","🦅","💡"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 7."],"explanation_ar":"أكمل مطابقة الأزواج 7 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":74}'::jsonb,'[]'::jsonb,'28239b8bfbd168181bff4e92c1dbd8659cda1d9cdf7a787990da9def824c6137' from public.game_levels where id='ac3ccd8a-a413-547f-a211-b7fbff0bff11'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=74
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('ac3ccd8a-a413-547f-a211-b7fbff0bff11'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 7.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('b2495cfb-80d0-5317-a759-ba2e389154f1'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,75,'تحدي الذاكرة 75','hard',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 7 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🦄","🪲","🏈","📕","🦁","⛳","🐯"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 7."],"explanation_ar":"أكمل مطابقة الأزواج 7 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":75}'::jsonb,'[]'::jsonb,'5df1dd95fca06637e6c263a243d52b89471378b213c9d0ed279a744a302f59ac' from public.game_levels where id='b2495cfb-80d0-5317-a759-ba2e389154f1'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=75
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('b2495cfb-80d0-5317-a759-ba2e389154f1'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 7.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('32ccb33f-3e77-57bd-b828-392ca736af95'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,76,'تحدي الذاكرة 76','expert',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 7 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🐙","🦣","🦬","🌸","🐭","🍓","🥝"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 7."],"explanation_ar":"أكمل مطابقة الأزواج 7 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":76}'::jsonb,'[]'::jsonb,'05e592bf161108c7d8bce7d24b57d77110dc38ade3dd4ac221719f68f19ab2d7' from public.game_levels where id='32ccb33f-3e77-57bd-b828-392ca736af95'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=76
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('32ccb33f-3e77-57bd-b828-392ca736af95'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 7.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('cda12953-9605-5887-8c5e-141541cfdbfe'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,77,'تحدي الذاكرة 77','expert',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 7 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🐫","🌱","✈️","🌻","🐤","🦔","🥊"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 7."],"explanation_ar":"أكمل مطابقة الأزواج 7 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":77}'::jsonb,'[]'::jsonb,'cf39f97e9972c2207e57bf68d190c85c081d21e6a701656d831d9bde873a4e5c' from public.game_levels where id='cda12953-9605-5887-8c5e-141541cfdbfe'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=77
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('cda12953-9605-5887-8c5e-141541cfdbfe'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 7.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('bb3d008a-5e2f-599d-97ea-a7cbe14c9de8'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,78,'تحدي الذاكرة 78','expert',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 7 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🐟","🐌","🚗","⛄","🍐","🍊","🐸"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 7."],"explanation_ar":"أكمل مطابقة الأزواج 7 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":78}'::jsonb,'[]'::jsonb,'e5ffd91ddd067e2c6f457c14ebc895577220db03534cc3fc7d5696819952b159' from public.game_levels where id='bb3d008a-5e2f-599d-97ea-a7cbe14c9de8'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=78
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('bb3d008a-5e2f-599d-97ea-a7cbe14c9de8'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 7.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('9fae0367-1858-5105-97ec-4b324bf087c3'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,79,'تحدي الذاكرة 79','expert',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 7 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🐞","🍎","🏓","🐗","🏍️","🍌","🐱"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 7."],"explanation_ar":"أكمل مطابقة الأزواج 7 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":79}'::jsonb,'[]'::jsonb,'a82529b0b094a1ea936955d1ad2df9b682f4a8724059be8db2b41a211151d8b1' from public.game_levels where id='9fae0367-1858-5105-97ec-4b324bf087c3'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=79
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('9fae0367-1858-5105-97ec-4b324bf087c3'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 7.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('93199df9-2222-5705-9a38-9e2c47958a32'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,80,'تحدي الذاكرة 80','expert',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 7 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🍑","🍍","🌾","🌿","🐴","📏","🦥"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 7."],"explanation_ar":"أكمل مطابقة الأزواج 7 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":80}'::jsonb,'[]'::jsonb,'ccb56aea393fccdc6401c69260f698ec749d99ad37b117bede386edbf8c5d114' from public.game_levels where id='93199df9-2222-5705-9a38-9e2c47958a32'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=80
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('93199df9-2222-5705-9a38-9e2c47958a32'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 7.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('6e899c6b-679e-51bc-9375-89ae8e5dc2bc'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,81,'تحدي الذاكرة 81','expert',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 8 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🐬","🌺","🦀","☀️","🏉","☁️","🔥","🐔"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 8."],"explanation_ar":"أكمل مطابقة الأزواج 8 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":81}'::jsonb,'[]'::jsonb,'a14413a69b1e010efd5b9ae66f78d2b404f09579777f95440f7627472edabb37' from public.game_levels where id='6e899c6b-679e-51bc-9375-89ae8e5dc2bc'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=81
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('6e899c6b-679e-51bc-9375-89ae8e5dc2bc'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 8.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('bf362e5d-4ccc-59f0-86a9-f9d43bb739f1'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,82,'تحدي الذاكرة 82','expert',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 8 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🐔","🦂","🐰","🍋","🌠","🍅","🚌","🚂"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 8."],"explanation_ar":"أكمل مطابقة الأزواج 8 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":82}'::jsonb,'[]'::jsonb,'c165276bb0e4e5d00bb91e33a75d90fef935bc6c85fed553733f8f41a45e9214' from public.game_levels where id='bf362e5d-4ccc-59f0-86a9-f9d43bb739f1'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=82
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('bf362e5d-4ccc-59f0-86a9-f9d43bb739f1'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 8.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('3a0a25cb-d318-57b7-8d8d-0c47704cde18'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,83,'تحدي الذاكرة 83','expert',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 8 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🚂","🐼","⭐","🐮","🚎","🔒","☄️","🐷"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 8."],"explanation_ar":"أكمل مطابقة الأزواج 8 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":83}'::jsonb,'[]'::jsonb,'5927d8e7e2f122eec310cd57ac2ef7773188753803c9e0cae2eee39bab09cf85' from public.game_levels where id='3a0a25cb-d318-57b7-8d8d-0c47704cde18'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=83
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('3a0a25cb-d318-57b7-8d8d-0c47704cde18'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 8.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('d405884a-50ca-54a6-994e-70be32566717'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,84,'تحدي الذاكرة 84','expert',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 8 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🐷","🚲","🚜","🏀","🐘","🏐","📱","❄️"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 8."],"explanation_ar":"أكمل مطابقة الأزواج 8 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":84}'::jsonb,'[]'::jsonb,'a4a7af802ae22a450581aa4c2146e3db28a999b6244a4c15a23333ca7bc7baa0' from public.game_levels where id='d405884a-50ca-54a6-994e-70be32566717'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=84
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('d405884a-50ca-54a6-994e-70be32566717'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 8.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('81e0b050-d96e-5692-924f-5c49e7a35973'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,85,'تحدي الذاكرة 85','expert',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 8 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["❄️","🌍","🦌","💧","🎱","🌷","⌚","🔔"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 8."],"explanation_ar":"أكمل مطابقة الأزواج 8 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":85}'::jsonb,'[]'::jsonb,'bee9fda77a1d9292fbfd7a7dffbb950f043b614516a7b507154bafafb8cf4ad4' from public.game_levels where id='81e0b050-d96e-5692-924f-5c49e7a35973'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=85
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('81e0b050-d96e-5692-924f-5c49e7a35973'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 8.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('3a20ba52-f98a-50fe-8633-3c7e5eb890b0'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,86,'تحدي الذاكرة 86','expert',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 8 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🔔","🍉","🐢","🦙","🐝","🦒","🍇","📐"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 8."],"explanation_ar":"أكمل مطابقة الأزواج 8 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":86}'::jsonb,'[]'::jsonb,'1e20f7fe237447e3977442674d279bcc5c957fddc30cff40754a22290ac9af83' from public.game_levels where id='3a20ba52-f98a-50fe-8633-3c7e5eb890b0'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=86
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('3a20ba52-f98a-50fe-8633-3c7e5eb890b0'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 8.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('ce3f6a5b-33ee-5179-8aad-60172e5dfc31'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,87,'تحدي الذاكرة 87','expert',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 8 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["📐","🪐","🍀","🐿️","🦎","🦊","🌵","🥏"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 8."],"explanation_ar":"أكمل مطابقة الأزواج 8 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":87}'::jsonb,'[]'::jsonb,'9e5aa97a72a925116bd140c36964d60118818cd9ab857b583e8603985944577a' from public.game_levels where id='ce3f6a5b-33ee-5179-8aad-60172e5dfc31'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=87
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('ce3f6a5b-33ee-5179-8aad-60172e5dfc31'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 8.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('28e3291a-c8c5-5cc5-b4c4-690b23f750b3'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,88,'تحدي الذاكرة 88','expert',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 8 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🥏","🌙","🌧️","🎯","🦆","🦉","🐍","📗"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 8."],"explanation_ar":"أكمل مطابقة الأزواج 8 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":88}'::jsonb,'[]'::jsonb,'f269f328c93bf156fabb59470e0dacf1e8cd04b8d559c95346ac30dec6d54e8e' from public.game_levels where id='28e3291a-c8c5-5cc5-b4c4-690b23f750b3'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=88
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('28e3291a-c8c5-5cc5-b4c4-690b23f750b3'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 8.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('5d06217a-acb6-5dbe-841d-25c4340b5c93'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,89,'تحدي الذاكرة 89','expert',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 8 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["📗","🚕","🚑","🚀","🦚","✏️","🌊","🐊"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 8."],"explanation_ar":"أكمل مطابقة الأزواج 8 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":89}'::jsonb,'[]'::jsonb,'d567545685bd085c313075dedaacf1bfd4b2b66a12c8695e873ca04586d1b535' from public.game_levels where id='5d06217a-acb6-5dbe-841d-25c4340b5c93'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=89
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('5d06217a-acb6-5dbe-841d-25c4340b5c93'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 8.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('433781c8-2aa0-5bd2-a89b-0cbb3baad8ac'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,90,'تحدي الذاكرة 90','expert',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 8 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🐊","🐧","🦑","🏸","🥑","🔑","🐵","🚒"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 8."],"explanation_ar":"أكمل مطابقة الأزواج 8 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":90}'::jsonb,'[]'::jsonb,'037e76f6bdc9acf1a44e501e4da44ee00024833f51f9a2c9e7f72ebfa35e5dde' from public.game_levels where id='433781c8-2aa0-5bd2-a89b-0cbb3baad8ac'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=90
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('433781c8-2aa0-5bd2-a89b-0cbb3baad8ac'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 8.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('07b713ab-d610-53d3-9ea2-948fb7c957da'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,91,'تحدي الذاكرة 91','expert',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 8 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🚒","🌴","🦋","🐠","🌈","🐳","🥭","🐻"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 8."],"explanation_ar":"أكمل مطابقة الأزواج 8 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":91}'::jsonb,'[]'::jsonb,'6a4fab3e49c1b54ffb24e7b40b9ed6c0a4ef9db9d9e5151278c96fc1093feffc' from public.game_levels where id='07b713ab-d610-53d3-9ea2-948fb7c957da'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=91
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('07b713ab-d610-53d3-9ea2-948fb7c957da'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 8.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('82acb3a0-abe4-50a9-ace9-f525c15aadaa'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,92,'تحدي الذاكرة 92','expert',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 8 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🐻","🥋","🐨","🦨","📎","🦓","🌼","🎳"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 8."],"explanation_ar":"أكمل مطابقة الأزواج 8 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":92}'::jsonb,'[]'::jsonb,'844168cbb84dce4a6580aeaac21ceb867721f99b12db7f3170f2ab4a73e6521a' from public.game_levels where id='82acb3a0-abe4-50a9-ace9-f525c15aadaa'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=92
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('82acb3a0-abe4-50a9-ace9-f525c15aadaa'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 8.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('cc21ef81-1cc7-5f29-8fb2-5a638fde8d0d'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,93,'تحدي الذاكرة 93','expert',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 8 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🎳","🌹","📘","📙","🦘","🐹","🎾","🦏"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 8."],"explanation_ar":"أكمل مطابقة الأزواج 8 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":93}'::jsonb,'[]'::jsonb,'8a26f428147f8d53fe256963fef1577ad4921f961f0511150775081c3dae564c' from public.game_levels where id='cc21ef81-1cc7-5f29-8fb2-5a638fde8d0d'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=93
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('cc21ef81-1cc7-5f29-8fb2-5a638fde8d0d'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 8.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('67df466d-5192-5749-bf94-f2b390f64f13'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,94,'تحدي الذاكرة 94','expert',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 8 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🦏","⚽","🫐","🚓","☘️","🐪","🦛","🦡"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 8."],"explanation_ar":"أكمل مطابقة الأزواج 8 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":94}'::jsonb,'[]'::jsonb,'8015219c112fe7196882b86ed9f7f94fa40849685d8d57ea0adb534c6ba84c4f' from public.game_levels where id='67df466d-5192-5749-bf94-f2b390f64f13'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=94
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('67df466d-5192-5749-bf94-f2b390f64f13'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 8.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('204f131a-2496-5e69-8b17-81cda46af0c3'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,95,'تحدي الذاكرة 95','expert',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 8 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🦡","🐺","🚚","⚾","🛵","🐶","🌲","🖊️"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 8."],"explanation_ar":"أكمل مطابقة الأزواج 8 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":95}'::jsonb,'[]'::jsonb,'ac290666b9cdc1f2f0278f305f16fe8e722e5fbe4ce680816f6ea346abe07e52' from public.game_levels where id='204f131a-2496-5e69-8b17-81cda46af0c3'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=95
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('204f131a-2496-5e69-8b17-81cda46af0c3'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 8.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('396eec4c-0d2f-5169-b687-7edf2683ef6e'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,96,'تحدي الذاكرة 96','expert',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 8 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🖊️","🍒","🦅","💡","🍄","🦈","🌳","🦇"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 8."],"explanation_ar":"أكمل مطابقة الأزواج 8 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":96}'::jsonb,'[]'::jsonb,'88ef223e7716d8997e388ab6dc3378439ab2cd66d0afdfc1e3d600efb53271ed' from public.game_levels where id='396eec4c-0d2f-5169-b687-7edf2683ef6e'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=96
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('396eec4c-0d2f-5169-b687-7edf2683ef6e'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 8.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('24432463-c1dd-510a-8f94-1f2bdd44d25d'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,97,'تحدي الذاكرة 97','expert',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 8 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🦁","⛳","🐯","🐙","🦣","🦬","🌸","🐭"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 8."],"explanation_ar":"أكمل مطابقة الأزواج 8 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":97}'::jsonb,'[]'::jsonb,'1340f74bfcd2ea34bf2e3523ae97fda043169c6affddc1dfa2aef28fca55a250' from public.game_levels where id='24432463-c1dd-510a-8f94-1f2bdd44d25d'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=97
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('24432463-c1dd-510a-8f94-1f2bdd44d25d'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 8.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('bb658200-9522-5bab-9b4b-a41a207e5e3a'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,98,'تحدي الذاكرة 98','expert',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 8 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🐭","🍓","🥝","🐫","🌱","✈️","🌻","🐤"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 8."],"explanation_ar":"أكمل مطابقة الأزواج 8 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":98}'::jsonb,'[]'::jsonb,'849495c4a6e6954cdc4311698d7162578dbdd136297deffac2f25b666811e0d7' from public.game_levels where id='bb658200-9522-5bab-9b4b-a41a207e5e3a'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=98
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('bb658200-9522-5bab-9b4b-a41a207e5e3a'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 8.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('e1689cbd-21b2-5357-8aa1-9c9c9e1b0a62'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,99,'تحدي الذاكرة 99','expert',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 8 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🐤","🦔","🥊","🐟","🐌","🚗","⛄","🍐"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 8."],"explanation_ar":"أكمل مطابقة الأزواج 8 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":99}'::jsonb,'[]'::jsonb,'aba3d999726c0880fed01760e3e3753f1b4f7ea0d737b6e789f2a6a1493cbfff' from public.game_levels where id='e1689cbd-21b2-5357-8aa1-9c9c9e1b0a62'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=99
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('e1689cbd-21b2-5357-8aa1-9c9c9e1b0a62'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 8.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('b52a3bb3-aa7d-547f-8293-dfbf32dcf317'::uuid,'75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid,100,'تحدي الذاكرة 100','expert',5,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"memory","instruction_ar":"احفظ مواقع 8 رموز، ثم اقلب البطاقات واعثر على كل زوج متطابق.","pairs":["🍐","🍊","🐸","🐞","🍎","🏓","🐗","🏍️"],"rounds":1,"hints":["تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.","ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.","عدد الأزواج المطلوب إيجادها هو 8."],"explanation_ar":"أكمل مطابقة الأزواج 8 دون ترك أي بطاقة غير مطابقة.","world_slug":"memory","level_number":100}'::jsonb,'[]'::jsonb,'2a572027384723f6d59ff21fa9ab63d4baeaeee7624c40e0ebb18290fb0a87c0' from public.game_levels where id='b52a3bb3-aa7d-547f-8293-dfbf32dcf317'::uuid and mode_id='75fa1ec4-4039-5b4c-b820-c36780b1072f'::uuid and level_number=100
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('b52a3bb3-aa7d-547f-8293-dfbf32dcf317'::uuid,'تذكر مواضع الرموز قبل أن تبدأ بالمطابقة.','ابحث عن الرموز التي تتذكر أنك رأيتها في المحاولات السابقة.','عدد الأزواج المطلوب إيجادها هو 8.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('980c99af-1ec6-526a-acbe-7fa01af3eae6'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,41,'الحساب الذهني 41','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 2 * 2","answer":"16","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ١٦."],"explanation_ar":"12 + 2 * 2 = ١٦. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":41}'::jsonb,'[]'::jsonb,'22b944100f31283942058b7505943d9285a1c2abd5d721e164c76848ac21d7cf' from public.game_levels where id='980c99af-1ec6-526a-acbe-7fa01af3eae6'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=41
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('980c99af-1ec6-526a-acbe-7fa01af3eae6'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ١٦.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('9ecafb89-e4b6-5cef-9331-a0f23d2d1c00'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,42,'الحساب الذهني 42','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 2 * 3","answer":"18","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ١٨."],"explanation_ar":"12 + 2 * 3 = ١٨. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":42}'::jsonb,'[]'::jsonb,'46f5be2bd28deff612afc32dc3dd0f2c6918820a8668ce291a08ac432e654bd5' from public.game_levels where id='9ecafb89-e4b6-5cef-9331-a0f23d2d1c00'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=42
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('9ecafb89-e4b6-5cef-9331-a0f23d2d1c00'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ١٨.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('be00ef50-d77a-5e0f-beca-e32df9a75b6b'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,43,'الحساب الذهني 43','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 2 * 4","answer":"20","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٢٠."],"explanation_ar":"12 + 2 * 4 = ٢٠. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":43}'::jsonb,'[]'::jsonb,'09de6968791b85f37cc3a652a884f1a5168b862752507d545f998f5d7326a09b' from public.game_levels where id='be00ef50-d77a-5e0f-beca-e32df9a75b6b'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=43
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('be00ef50-d77a-5e0f-beca-e32df9a75b6b'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٢٠.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('2c977fbb-2d36-5d04-a85d-a43b9b2c7cff'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,44,'الحساب الذهني 44','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 2 * 5","answer":"22","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٢٢."],"explanation_ar":"12 + 2 * 5 = ٢٢. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":44}'::jsonb,'[]'::jsonb,'7d22e8cf6f82345a87b377f393841e250c7fd28117332a070dc402c3604c617a' from public.game_levels where id='2c977fbb-2d36-5d04-a85d-a43b9b2c7cff'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=44
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('2c977fbb-2d36-5d04-a85d-a43b9b2c7cff'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٢٢.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('edc6a6ec-57d5-5d72-8049-3ab0368e7e46'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,45,'الحساب الذهني 45','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 2 * 6","answer":"24","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٢٤."],"explanation_ar":"12 + 2 * 6 = ٢٤. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":45}'::jsonb,'[]'::jsonb,'dc8a5bdc1f7de6824d5860c0129f655c335128b32320626400d088bfc8d8d34c' from public.game_levels where id='edc6a6ec-57d5-5d72-8049-3ab0368e7e46'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=45
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('edc6a6ec-57d5-5d72-8049-3ab0368e7e46'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٢٤.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('5bc296a0-10bd-510a-ac95-ba360aeafbc8'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,46,'الحساب الذهني 46','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 2 * 7","answer":"26","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٢٦."],"explanation_ar":"12 + 2 * 7 = ٢٦. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":46}'::jsonb,'[]'::jsonb,'b67cab77f1a29adea370d43f3bb35f7dd974af8c04a7e5c3953cd9dd669e2fec' from public.game_levels where id='5bc296a0-10bd-510a-ac95-ba360aeafbc8'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=46
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('5bc296a0-10bd-510a-ac95-ba360aeafbc8'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٢٦.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('2485a008-c7ba-53b1-8c5f-94f137575ec4'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,47,'الحساب الذهني 47','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 3 * 2","answer":"18","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ١٨."],"explanation_ar":"12 + 3 * 2 = ١٨. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":47}'::jsonb,'[]'::jsonb,'2dfdf827a4c92f2de6fec2db24d63ee71d738fedfdeaab08aace22a13bc0e92b' from public.game_levels where id='2485a008-c7ba-53b1-8c5f-94f137575ec4'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=47
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('2485a008-c7ba-53b1-8c5f-94f137575ec4'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ١٨.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('518d616b-8bdc-522e-9587-cf65b2b6aa97'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,48,'الحساب الذهني 48','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 3 * 3","answer":"21","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٢١."],"explanation_ar":"12 + 3 * 3 = ٢١. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":48}'::jsonb,'[]'::jsonb,'f75d0276382cbba329d1867ff3cb03adc929baa2c42dcadda3f45cb10739889a' from public.game_levels where id='518d616b-8bdc-522e-9587-cf65b2b6aa97'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=48
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('518d616b-8bdc-522e-9587-cf65b2b6aa97'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٢١.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('1fc70157-71d6-5608-9ef0-5785062f026c'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,49,'الحساب الذهني 49','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 3 * 4","answer":"24","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٢٤."],"explanation_ar":"12 + 3 * 4 = ٢٤. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":49}'::jsonb,'[]'::jsonb,'d9f5bff97157d6e7ca3af499c41bc815e1c39a8605b998eb7e8fff043d3acbd2' from public.game_levels where id='1fc70157-71d6-5608-9ef0-5785062f026c'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=49
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('1fc70157-71d6-5608-9ef0-5785062f026c'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٢٤.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('b8e22e3d-3bf9-5cd5-b8f7-66955e34104a'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,50,'الحساب الذهني 50','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 3 * 5","answer":"27","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٢٧."],"explanation_ar":"12 + 3 * 5 = ٢٧. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":50}'::jsonb,'[]'::jsonb,'7beeb271c7b64385661ba74d1132705dcf27a2393931671ca94068dd3ca79e1d' from public.game_levels where id='b8e22e3d-3bf9-5cd5-b8f7-66955e34104a'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=50
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('b8e22e3d-3bf9-5cd5-b8f7-66955e34104a'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٢٧.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('ce4fab89-a01f-5d03-8a13-eabb45edb63a'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,51,'الحساب الذهني 51','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 3 * 6","answer":"30","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٣٠."],"explanation_ar":"12 + 3 * 6 = ٣٠. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":51}'::jsonb,'[]'::jsonb,'b577cb167bebbd341585a0ee1a2d447ebca47fd98593b1cc1dbf2a322358a3a3' from public.game_levels where id='ce4fab89-a01f-5d03-8a13-eabb45edb63a'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=51
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('ce4fab89-a01f-5d03-8a13-eabb45edb63a'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٣٠.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('70ffabf7-9b33-576a-9cd6-4a473d0ea012'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,52,'الحساب الذهني 52','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 3 * 7","answer":"33","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٣٣."],"explanation_ar":"12 + 3 * 7 = ٣٣. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":52}'::jsonb,'[]'::jsonb,'c0f4daafaa3f8eae6e010238e96b012cfb9a0a13d1d4b69c30a5cba894312062' from public.game_levels where id='70ffabf7-9b33-576a-9cd6-4a473d0ea012'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=52
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('70ffabf7-9b33-576a-9cd6-4a473d0ea012'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٣٣.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('d562011a-75ec-5467-af36-fffb9e0af124'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,53,'الحساب الذهني 53','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 4 * 2","answer":"20","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٢٠."],"explanation_ar":"12 + 4 * 2 = ٢٠. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":53}'::jsonb,'[]'::jsonb,'ff435dbe4ec167db66f1d982a27edd099bdeaf47de140a1fd523bd23da94d5ca' from public.game_levels where id='d562011a-75ec-5467-af36-fffb9e0af124'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=53
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('d562011a-75ec-5467-af36-fffb9e0af124'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٢٠.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('a9939735-84cb-5a19-9982-b03f0b6f07a3'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,54,'الحساب الذهني 54','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 4 * 3","answer":"24","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٢٤."],"explanation_ar":"12 + 4 * 3 = ٢٤. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":54}'::jsonb,'[]'::jsonb,'43e2aded065a27404d4c083226d5485d51d6c045bc21beeaaf7934d64e4a000c' from public.game_levels where id='a9939735-84cb-5a19-9982-b03f0b6f07a3'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=54
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('a9939735-84cb-5a19-9982-b03f0b6f07a3'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٢٤.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('52dc7ecd-4e00-5b96-b788-8c607e2d6dba'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,55,'الحساب الذهني 55','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 4 * 4","answer":"28","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٢٨."],"explanation_ar":"12 + 4 * 4 = ٢٨. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":55}'::jsonb,'[]'::jsonb,'a9053a5ec0af980afc69a6fd0b9f1a50c1ce3b593184453cd799aa9c90face23' from public.game_levels where id='52dc7ecd-4e00-5b96-b788-8c607e2d6dba'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=55
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('52dc7ecd-4e00-5b96-b788-8c607e2d6dba'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٢٨.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('0333f027-3543-56d3-b8d2-a21b07385c9b'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,56,'الحساب الذهني 56','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 4 * 5","answer":"32","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٣٢."],"explanation_ar":"12 + 4 * 5 = ٣٢. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":56}'::jsonb,'[]'::jsonb,'7e55a1a9445dbbd458059fc82f1e71a7284acc71c15eda645591171d350a9a14' from public.game_levels where id='0333f027-3543-56d3-b8d2-a21b07385c9b'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=56
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('0333f027-3543-56d3-b8d2-a21b07385c9b'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٣٢.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('65677abb-4e9a-5bad-a163-eb09873c8f05'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,57,'الحساب الذهني 57','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 4 * 6","answer":"36","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٣٦."],"explanation_ar":"12 + 4 * 6 = ٣٦. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":57}'::jsonb,'[]'::jsonb,'019c1f612063e35c4ffdb2ccfb7bf1f06cc5bfccf41d5cff9119470f835b4b4b' from public.game_levels where id='65677abb-4e9a-5bad-a163-eb09873c8f05'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=57
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('65677abb-4e9a-5bad-a163-eb09873c8f05'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٣٦.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('1b3dc822-e63d-549a-8853-05f45b288cd8'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,58,'الحساب الذهني 58','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 4 * 7","answer":"40","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٤٠."],"explanation_ar":"12 + 4 * 7 = ٤٠. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":58}'::jsonb,'[]'::jsonb,'091a7773eedfd13a8a2e647c4b8cfef20b5a68e5a7b8995bcba3bbeb0a324ac8' from public.game_levels where id='1b3dc822-e63d-549a-8853-05f45b288cd8'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=58
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('1b3dc822-e63d-549a-8853-05f45b288cd8'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٤٠.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('57d59bf2-7520-59d8-9776-e7e5ba578a6f'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,59,'الحساب الذهني 59','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 5 * 2","answer":"22","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٢٢."],"explanation_ar":"12 + 5 * 2 = ٢٢. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":59}'::jsonb,'[]'::jsonb,'2f2002d751d9db76ec3f75ef620edea530c802e8be8abeaf4c8d935c956b8646' from public.game_levels where id='57d59bf2-7520-59d8-9776-e7e5ba578a6f'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=59
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('57d59bf2-7520-59d8-9776-e7e5ba578a6f'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٢٢.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('a22dd23a-af78-5535-b0a6-157f04b0a05c'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,60,'الحساب الذهني 60','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 5 * 3","answer":"27","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٢٧."],"explanation_ar":"12 + 5 * 3 = ٢٧. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":60}'::jsonb,'[]'::jsonb,'7aa8354a9fbfdf9dc16d5b68554e4964f36fd14445a41ef23eacebf44b780a5b' from public.game_levels where id='a22dd23a-af78-5535-b0a6-157f04b0a05c'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=60
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('a22dd23a-af78-5535-b0a6-157f04b0a05c'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٢٧.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('be860930-d367-5384-bec1-f714ac8897d8'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,61,'الحساب الذهني 61','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 5 * 4","answer":"32","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٣٢."],"explanation_ar":"12 + 5 * 4 = ٣٢. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":61}'::jsonb,'[]'::jsonb,'89acf1491f22594af6486f515eaa904d4fa5a4f17b3617a1cac947faff29ec1f' from public.game_levels where id='be860930-d367-5384-bec1-f714ac8897d8'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=61
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('be860930-d367-5384-bec1-f714ac8897d8'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٣٢.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('91631f2e-7c0f-52ad-a7b5-48cd01f2e4e0'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,62,'الحساب الذهني 62','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 5 * 5","answer":"37","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٣٧."],"explanation_ar":"12 + 5 * 5 = ٣٧. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":62}'::jsonb,'[]'::jsonb,'2002e851756a610fb63152db79c43185eee8ec835d14b3da1aae27e1955551dc' from public.game_levels where id='91631f2e-7c0f-52ad-a7b5-48cd01f2e4e0'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=62
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('91631f2e-7c0f-52ad-a7b5-48cd01f2e4e0'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٣٧.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('d43be81c-5458-5556-8b9e-bda65ad046f5'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,63,'الحساب الذهني 63','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 5 * 6","answer":"42","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٤٢."],"explanation_ar":"12 + 5 * 6 = ٤٢. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":63}'::jsonb,'[]'::jsonb,'1c378d36d790a4d09b07e5b23eef8d1d4c4fc4fc59e7a7520b34f831e0fb9e47' from public.game_levels where id='d43be81c-5458-5556-8b9e-bda65ad046f5'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=63
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('d43be81c-5458-5556-8b9e-bda65ad046f5'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٤٢.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('010bdcc1-e5bf-54d5-b454-d15b6088106d'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,64,'الحساب الذهني 64','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 5 * 7","answer":"47","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٤٧."],"explanation_ar":"12 + 5 * 7 = ٤٧. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":64}'::jsonb,'[]'::jsonb,'8704fb24efec24cbf1777ae2f1304151c11c28cba91bf044092458b10afc165e' from public.game_levels where id='010bdcc1-e5bf-54d5-b454-d15b6088106d'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=64
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('010bdcc1-e5bf-54d5-b454-d15b6088106d'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٤٧.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('43d6d6cc-b8a1-5c30-bcc0-a47d2e81cfcd'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,65,'الحساب الذهني 65','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 6 * 2","answer":"24","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٢٤."],"explanation_ar":"12 + 6 * 2 = ٢٤. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":65}'::jsonb,'[]'::jsonb,'2b6d65274ef7a0349c5334a9df7b214443f4dc4ad3ec72d74422dd42a6467c34' from public.game_levels where id='43d6d6cc-b8a1-5c30-bcc0-a47d2e81cfcd'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=65
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('43d6d6cc-b8a1-5c30-bcc0-a47d2e81cfcd'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٢٤.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('d789b02a-9457-5522-b888-effeec16b7ec'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,66,'الحساب الذهني 66','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 6 * 3","answer":"30","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٣٠."],"explanation_ar":"12 + 6 * 3 = ٣٠. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":66}'::jsonb,'[]'::jsonb,'7d411b1de7afc9f30020ac43c60c6b1f06f74fd640ff49cbffdb57e293ec7823' from public.game_levels where id='d789b02a-9457-5522-b888-effeec16b7ec'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=66
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('d789b02a-9457-5522-b888-effeec16b7ec'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٣٠.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('66b0570d-c5c1-5807-9c40-c915c341706d'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,67,'الحساب الذهني 67','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 6 * 4","answer":"36","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٣٦."],"explanation_ar":"12 + 6 * 4 = ٣٦. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":67}'::jsonb,'[]'::jsonb,'3b412f03dd137810a2f3c4e0345a0e4cf2d8b0ec43df2ba58885b34a2fd10470' from public.game_levels where id='66b0570d-c5c1-5807-9c40-c915c341706d'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=67
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('66b0570d-c5c1-5807-9c40-c915c341706d'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٣٦.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('4f67760d-9e90-5ea4-b6b2-e11edaadbb45'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,68,'الحساب الذهني 68','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 6 * 5","answer":"42","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٤٢."],"explanation_ar":"12 + 6 * 5 = ٤٢. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":68}'::jsonb,'[]'::jsonb,'8f2d949588d8a563495d635e4c1cda0e8e9beb821c145685facc016115a016e7' from public.game_levels where id='4f67760d-9e90-5ea4-b6b2-e11edaadbb45'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=68
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('4f67760d-9e90-5ea4-b6b2-e11edaadbb45'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٤٢.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('bbb709bf-9973-5e7a-bc51-aac99018795f'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,69,'الحساب الذهني 69','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 6 * 6","answer":"48","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٤٨."],"explanation_ar":"12 + 6 * 6 = ٤٨. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":69}'::jsonb,'[]'::jsonb,'159c76323b9975ce6e3c65b736e6696b7b66bfeea37d0005611980bd749cb66c' from public.game_levels where id='bbb709bf-9973-5e7a-bc51-aac99018795f'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=69
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('bbb709bf-9973-5e7a-bc51-aac99018795f'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٤٨.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('66244287-10a9-5e52-acc3-d5c233e3291b'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,70,'الحساب الذهني 70','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 6 * 7","answer":"54","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٥٤."],"explanation_ar":"12 + 6 * 7 = ٥٤. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":70}'::jsonb,'[]'::jsonb,'824b95ed0d42df8f8e7d73215432c7c0c1a0b8b3b4295c52409c6927c053b98a' from public.game_levels where id='66244287-10a9-5e52-acc3-d5c233e3291b'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=70
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('66244287-10a9-5e52-acc3-d5c233e3291b'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٥٤.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('a33e0314-83c9-524d-848d-837d10bae2e3'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,71,'الحساب الذهني 71','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 7 * 2","answer":"26","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٢٦."],"explanation_ar":"12 + 7 * 2 = ٢٦. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":71}'::jsonb,'[]'::jsonb,'68942167ec4513f22b3c9edca560d072c47af6fa8e84201f976fd3a0dc68294f' from public.game_levels where id='a33e0314-83c9-524d-848d-837d10bae2e3'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=71
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('a33e0314-83c9-524d-848d-837d10bae2e3'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٢٦.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('dd4c4905-4d8d-5fd3-ad9e-47ffb6963ca0'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,72,'الحساب الذهني 72','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 7 * 3","answer":"33","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٣٣."],"explanation_ar":"12 + 7 * 3 = ٣٣. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":72}'::jsonb,'[]'::jsonb,'cfc91dc693afb004f8220da76919eed383409dce9c5eb1d02ef8944600a401bc' from public.game_levels where id='dd4c4905-4d8d-5fd3-ad9e-47ffb6963ca0'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=72
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('dd4c4905-4d8d-5fd3-ad9e-47ffb6963ca0'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٣٣.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('0d76ca3a-f772-5958-9150-489e75647223'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,73,'الحساب الذهني 73','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 7 * 4","answer":"40","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٤٠."],"explanation_ar":"12 + 7 * 4 = ٤٠. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":73}'::jsonb,'[]'::jsonb,'98410ed202cdfd543810b0506e09171116d039f45db5ee524f1bad7dcd08b61c' from public.game_levels where id='0d76ca3a-f772-5958-9150-489e75647223'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=73
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('0d76ca3a-f772-5958-9150-489e75647223'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٤٠.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('83fcb32a-99d5-5cef-b841-7c2d2f29ae03'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,74,'الحساب الذهني 74','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 7 * 5","answer":"47","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٤٧."],"explanation_ar":"12 + 7 * 5 = ٤٧. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":74}'::jsonb,'[]'::jsonb,'b15cbc49b96a9049af96475b90982741c512d870e45f047e8b0c785c49df60ee' from public.game_levels where id='83fcb32a-99d5-5cef-b841-7c2d2f29ae03'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=74
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('83fcb32a-99d5-5cef-b841-7c2d2f29ae03'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٤٧.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('3bd5750e-7bb5-506e-b53a-24f95dae28f9'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,75,'الحساب الذهني 75','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 7 * 6","answer":"54","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٥٤."],"explanation_ar":"12 + 7 * 6 = ٥٤. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":75}'::jsonb,'[]'::jsonb,'8c6487019c57c7adcb7212ea165f889804eff611ff914c4d6ec367db21df4a51' from public.game_levels where id='3bd5750e-7bb5-506e-b53a-24f95dae28f9'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=75
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('3bd5750e-7bb5-506e-b53a-24f95dae28f9'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٥٤.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('8bd31919-0a7a-5569-8c86-cb6d13fac50b'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,76,'الحساب الذهني 76','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 7 * 7","answer":"61","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٦١."],"explanation_ar":"12 + 7 * 7 = ٦١. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":76}'::jsonb,'[]'::jsonb,'f7f52c5ceafc8709b2108d8a512ea8462378e23595f981b74dba12ac830a81ed' from public.game_levels where id='8bd31919-0a7a-5569-8c86-cb6d13fac50b'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=76
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('8bd31919-0a7a-5569-8c86-cb6d13fac50b'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٦١.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('14c7fe47-eff2-5b6f-a267-652b617afca4'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,77,'الحساب الذهني 77','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 8 * 2","answer":"28","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٢٨."],"explanation_ar":"12 + 8 * 2 = ٢٨. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":77}'::jsonb,'[]'::jsonb,'6fac5ca64f2e72d3f013ded23b1354b6b6d8e332b6ec51f2002d46b20e1df207' from public.game_levels where id='14c7fe47-eff2-5b6f-a267-652b617afca4'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=77
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('14c7fe47-eff2-5b6f-a267-652b617afca4'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٢٨.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('562e5d01-f5eb-56a8-a55e-bf82281c8ef9'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,78,'الحساب الذهني 78','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 8 * 3","answer":"36","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٣٦."],"explanation_ar":"12 + 8 * 3 = ٣٦. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":78}'::jsonb,'[]'::jsonb,'f4572e395c56f0c626948b1bc9d06855761e359e940be7cbad9c85e290b73cfd' from public.game_levels where id='562e5d01-f5eb-56a8-a55e-bf82281c8ef9'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=78
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('562e5d01-f5eb-56a8-a55e-bf82281c8ef9'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٣٦.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('3d6d1ff0-6b5c-50db-8530-82dc3b15c3ee'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,79,'الحساب الذهني 79','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 8 * 4","answer":"44","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٤٤."],"explanation_ar":"12 + 8 * 4 = ٤٤. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":79}'::jsonb,'[]'::jsonb,'10a76fae2086e5c29cea938e20369cc40206cdb3f7dba7f4e234e29da1d01bc1' from public.game_levels where id='3d6d1ff0-6b5c-50db-8530-82dc3b15c3ee'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=79
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('3d6d1ff0-6b5c-50db-8530-82dc3b15c3ee'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٤٤.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('c78b9301-b41d-5771-8796-1a416115a54c'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,80,'الحساب الذهني 80','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 8 * 5","answer":"52","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٥٢."],"explanation_ar":"12 + 8 * 5 = ٥٢. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":80}'::jsonb,'[]'::jsonb,'bf66d2441d024e6aaef99e31b3b9c4d158032c9677cd1c8c4b6c4d802acfff29' from public.game_levels where id='c78b9301-b41d-5771-8796-1a416115a54c'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=80
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('c78b9301-b41d-5771-8796-1a416115a54c'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٥٢.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('0744899a-b4d4-5a8d-afee-173b0b6ebb12'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,81,'الحساب الذهني 81','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 8 * 6","answer":"60","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٦٠."],"explanation_ar":"12 + 8 * 6 = ٦٠. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":81}'::jsonb,'[]'::jsonb,'ce869f0cfd2634667ee23fa06d393d15a6c2da72ef6fd38f4c56c2a1b1414088' from public.game_levels where id='0744899a-b4d4-5a8d-afee-173b0b6ebb12'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=81
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('0744899a-b4d4-5a8d-afee-173b0b6ebb12'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٦٠.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('3b97a8f9-4d24-54a3-8a33-742683e9fc68'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,82,'الحساب الذهني 82','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 8 * 7","answer":"68","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٦٨."],"explanation_ar":"12 + 8 * 7 = ٦٨. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":82}'::jsonb,'[]'::jsonb,'040e5c076131149cf4ed25b20607a7ff91075d4ca51ec500e90a4ddea9841120' from public.game_levels where id='3b97a8f9-4d24-54a3-8a33-742683e9fc68'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=82
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('3b97a8f9-4d24-54a3-8a33-742683e9fc68'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٦٨.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('ff5c0252-c028-59e4-badc-22918cbc13d7'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,83,'الحساب الذهني 83','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 9 * 2","answer":"30","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٣٠."],"explanation_ar":"12 + 9 * 2 = ٣٠. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":83}'::jsonb,'[]'::jsonb,'30f36f3a29593f39d5be6cf4ce5904a2cb457ba43224f430d4b40588526f1145' from public.game_levels where id='ff5c0252-c028-59e4-badc-22918cbc13d7'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=83
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('ff5c0252-c028-59e4-badc-22918cbc13d7'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٣٠.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('9ed05efa-ef3f-580f-b15c-d93488ac8bbd'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,84,'الحساب الذهني 84','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 9 * 3","answer":"39","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٣٩."],"explanation_ar":"12 + 9 * 3 = ٣٩. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":84}'::jsonb,'[]'::jsonb,'5149f33b92a09a1f6a0d71c2eb71826c1170eca86865ba24ade4f8420b172736' from public.game_levels where id='9ed05efa-ef3f-580f-b15c-d93488ac8bbd'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=84
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('9ed05efa-ef3f-580f-b15c-d93488ac8bbd'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٣٩.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('6c931fb0-c6f3-5d33-b012-90e58a94a024'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,85,'الحساب الذهني 85','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 9 * 4","answer":"48","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٤٨."],"explanation_ar":"12 + 9 * 4 = ٤٨. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":85}'::jsonb,'[]'::jsonb,'54538942762feca571b2d467aeceb86bc74c7dca63edc7b77008b60630e62095' from public.game_levels where id='6c931fb0-c6f3-5d33-b012-90e58a94a024'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=85
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('6c931fb0-c6f3-5d33-b012-90e58a94a024'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٤٨.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('1e2c536f-7b60-5f86-ad0f-aafa0a61e4cf'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,86,'الحساب الذهني 86','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 9 * 5","answer":"57","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٥٧."],"explanation_ar":"12 + 9 * 5 = ٥٧. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":86}'::jsonb,'[]'::jsonb,'ef963e4cda0dd6bf59ba7914c5b5a99812a0872d8231445739bf7c479adba6c3' from public.game_levels where id='1e2c536f-7b60-5f86-ad0f-aafa0a61e4cf'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=86
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('1e2c536f-7b60-5f86-ad0f-aafa0a61e4cf'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٥٧.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('f2193fcd-232d-5d2b-b6fd-d881e4b54cc1'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,87,'الحساب الذهني 87','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 9 * 6","answer":"66","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٦٦."],"explanation_ar":"12 + 9 * 6 = ٦٦. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":87}'::jsonb,'[]'::jsonb,'8dd3d52465a03d08a0c62b19d575f4c4bab020467f75081efaa85630cf224b0b' from public.game_levels where id='f2193fcd-232d-5d2b-b6fd-d881e4b54cc1'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=87
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('f2193fcd-232d-5d2b-b6fd-d881e4b54cc1'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٦٦.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('fb14a282-dbac-5d52-8953-def81c1ea3d7'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,88,'الحساب الذهني 88','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 9 * 7","answer":"75","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٧٥."],"explanation_ar":"12 + 9 * 7 = ٧٥. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":88}'::jsonb,'[]'::jsonb,'908d0267ce3b64958a238b52c092ae2ec45f5730fbbf23bc235a5d9a4360d7b2' from public.game_levels where id='fb14a282-dbac-5d52-8953-def81c1ea3d7'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=88
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('fb14a282-dbac-5d52-8953-def81c1ea3d7'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٧٥.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('5fe1f7fb-d739-5398-ad77-c0fb19bb9511'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,89,'الحساب الذهني 89','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 10 * 2","answer":"32","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٣٢."],"explanation_ar":"12 + 10 * 2 = ٣٢. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":89}'::jsonb,'[]'::jsonb,'e3d7b1ebf49e95035f9d8f74a4022a55069baa0f36bb28be1e60fb92cc5fd54d' from public.game_levels where id='5fe1f7fb-d739-5398-ad77-c0fb19bb9511'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=89
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('5fe1f7fb-d739-5398-ad77-c0fb19bb9511'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٣٢.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('741e1b1c-2997-5912-bbc7-1048c1f1812c'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,90,'الحساب الذهني 90','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 10 * 3","answer":"42","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٤٢."],"explanation_ar":"12 + 10 * 3 = ٤٢. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":90}'::jsonb,'[]'::jsonb,'8edb16e736939808b2ee0eead1bf9193e05be059498920bf20506de266ef15cc' from public.game_levels where id='741e1b1c-2997-5912-bbc7-1048c1f1812c'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=90
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('741e1b1c-2997-5912-bbc7-1048c1f1812c'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٤٢.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('79946d4f-6053-504b-8538-a65ecf0860f1'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,91,'الحساب الذهني 91','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 10 * 4","answer":"52","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٥٢."],"explanation_ar":"12 + 10 * 4 = ٥٢. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":91}'::jsonb,'[]'::jsonb,'5a851b8f4f57e47f2900eb8b6360737f9cc58e4d0d2502fff6a356a7a6f4d94f' from public.game_levels where id='79946d4f-6053-504b-8538-a65ecf0860f1'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=91
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('79946d4f-6053-504b-8538-a65ecf0860f1'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٥٢.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('52b3192b-8d4b-5508-9685-87d0c7f9183a'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,92,'الحساب الذهني 92','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 10 * 5","answer":"62","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٦٢."],"explanation_ar":"12 + 10 * 5 = ٦٢. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":92}'::jsonb,'[]'::jsonb,'298eb3e99bf384951876cb22fa050564b8c710c43c6851c412a464756a1e6c9a' from public.game_levels where id='52b3192b-8d4b-5508-9685-87d0c7f9183a'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=92
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('52b3192b-8d4b-5508-9685-87d0c7f9183a'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٦٢.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('0dbd83a7-3a26-563c-9d14-5be0a086aeeb'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,93,'الحساب الذهني 93','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 10 * 6","answer":"72","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٧٢."],"explanation_ar":"12 + 10 * 6 = ٧٢. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":93}'::jsonb,'[]'::jsonb,'59a8401fa7a8819282d7d6816f0eddb9b4ec55398d470f68eb3ebae7c6db88d5' from public.game_levels where id='0dbd83a7-3a26-563c-9d14-5be0a086aeeb'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=93
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('0dbd83a7-3a26-563c-9d14-5be0a086aeeb'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٧٢.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('6c55dd99-42ef-5a2a-be12-8967f748af4b'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,94,'الحساب الذهني 94','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 10 * 7","answer":"82","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٨٢."],"explanation_ar":"12 + 10 * 7 = ٨٢. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":94}'::jsonb,'[]'::jsonb,'422039c5a0d2ef37fe50dec2e3c680fdf1f8827ed373dd698f99da5017737d81' from public.game_levels where id='6c55dd99-42ef-5a2a-be12-8967f748af4b'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=94
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('6c55dd99-42ef-5a2a-be12-8967f748af4b'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٨٢.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('e70807ed-107f-5912-9665-145c148ce890'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,95,'الحساب الذهني 95','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 11 * 2","answer":"34","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٣٤."],"explanation_ar":"12 + 11 * 2 = ٣٤. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":95}'::jsonb,'[]'::jsonb,'5c96fd3ffeb1bf46ec8876caa79af17d1566d59465a85931b128d9a74d4995be' from public.game_levels where id='e70807ed-107f-5912-9665-145c148ce890'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=95
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('e70807ed-107f-5912-9665-145c148ce890'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٣٤.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('7bd0a2ff-6e75-5af0-ac20-0e4866627a06'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,96,'الحساب الذهني 96','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 11 * 3","answer":"45","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٤٥."],"explanation_ar":"12 + 11 * 3 = ٤٥. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":96}'::jsonb,'[]'::jsonb,'9bfae53d9f40e26181b0e16ad758bbbce00e850afdec2c6d8a5e069617664148' from public.game_levels where id='7bd0a2ff-6e75-5af0-ac20-0e4866627a06'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=96
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('7bd0a2ff-6e75-5af0-ac20-0e4866627a06'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٤٥.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('9c652f74-b97c-5bc3-8d6e-301cf3cffec1'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,97,'الحساب الذهني 97','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 11 * 4","answer":"56","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٥٦."],"explanation_ar":"12 + 11 * 4 = ٥٦. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":97}'::jsonb,'[]'::jsonb,'d6da33b104b0b55c0ded8780216dedf03d5ce793a5a0f678575f3993af64a038' from public.game_levels where id='9c652f74-b97c-5bc3-8d6e-301cf3cffec1'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=97
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('9c652f74-b97c-5bc3-8d6e-301cf3cffec1'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٥٦.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('342d327e-045c-567d-92ef-f76459ec7835'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,98,'الحساب الذهني 98','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 11 * 5","answer":"67","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٦٧."],"explanation_ar":"12 + 11 * 5 = ٦٧. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":98}'::jsonb,'[]'::jsonb,'2574311e86b09c5769dbb70c67403f2d23b7672397d23802261d431c21ceff0f' from public.game_levels where id='342d327e-045c-567d-92ef-f76459ec7835'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=98
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('342d327e-045c-567d-92ef-f76459ec7835'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٦٧.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('060e3604-f86e-5f13-aba2-79f6d34b5195'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,99,'الحساب الذهني 99','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 11 * 6","answer":"78","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٧٨."],"explanation_ar":"12 + 11 * 6 = ٧٨. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":99}'::jsonb,'[]'::jsonb,'b7e6e065c2e8e9e83e2b39ca79aa0ed01d319eb97d4b25619bdecf7e3855275a' from public.game_levels where id='060e3604-f86e-5f13-aba2-79f6d34b5195'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=99
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('060e3604-f86e-5f13-aba2-79f6d34b5195'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٧٨.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('d8b359b0-cdd5-5dbc-ac93-07aa176bc60d'::uuid,'1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid,100,'الحساب الذهني 100','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"arithmetic","instruction_ar":"احسب الناتج واكتب الإجابة بالأرقام.","expression":"12 + 11 * 7","answer":"89","hints":["انتبه إلى ترتيب العمليات الحسابية.","نجري الضرب أولاً ثم نجمع العدد المتبقي.","الناتج الصحيح هو ٨٩."],"explanation_ar":"12 + 11 * 7 = ٨٩. نجري الضرب أولاً ثم نجمع العدد المتبقي.","world_slug":"math","level_number":100}'::jsonb,'[]'::jsonb,'c8565ab349c80c5494743225937f0d5b7d6ded25934c31e95bebe80a79b8441b' from public.game_levels where id='d8b359b0-cdd5-5dbc-ac93-07aa176bc60d'::uuid and mode_id='1c6939a7-99b0-52f5-82d6-57c1891b9a0d'::uuid and level_number=100
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('d8b359b0-cdd5-5dbc-ac93-07aa176bc60d'::uuid,'انتبه إلى ترتيب العمليات الحسابية.','نجري الضرب أولاً ثم نجمع العدد المتبقي.','الناتج الصحيح هو ٨٩.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('f11bba97-5096-5d81-8e6a-ffbd88ff4f1b'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,41,'كلمات وصور 41','medium',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"أداة يدوية تستخدم لضرب المسامير وتثبيتها.","emoji":"🔨","letters":["ة","ر","ط","م","ق"],"answer":"مطرقة","hints":["فكر في المجال الذي ينتمي إليه الشيء.","أداة يدوية تستخدم لضرب المسامير وتثبيتها.","الكلمة المطلوبة هي: مطرقة."],"explanation_ar":"مطرقة: أداة يدوية تستخدم لضرب المسامير وتثبيتها.","world_slug":"words","level_number":41}'::jsonb,'[]'::jsonb,'d2da19e881ef51e7c5559d6ae5f8233371907d20062e954ff6c1100f0a1a0f83' from public.game_levels where id='f11bba97-5096-5d81-8e6a-ffbd88ff4f1b'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=41
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('f11bba97-5096-5d81-8e6a-ffbd88ff4f1b'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','أداة يدوية تستخدم لضرب المسامير وتثبيتها.','الكلمة المطلوبة هي: مطرقة.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('d1afb0ca-31a7-5087-9f31-c9c8f601a68c'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,42,'كلمات وصور 42','medium',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"أداة ذات شفرتين لقص الورق والقماش.","emoji":"✂️","letters":["ص","م","ق"],"answer":"مقص","hints":["فكر في المجال الذي ينتمي إليه الشيء.","أداة ذات شفرتين لقص الورق والقماش.","الكلمة المطلوبة هي: مقص."],"explanation_ar":"مقص: أداة ذات شفرتين لقص الورق والقماش.","world_slug":"words","level_number":42}'::jsonb,'[]'::jsonb,'bac86bf0a9910b20b59fb9726ff1b81f3b5850c22b6d24f0295048f0841931a5' from public.game_levels where id='d1afb0ca-31a7-5087-9f31-c9c8f601a68c'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=42
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('d1afb0ca-31a7-5087-9f31-c9c8f601a68c'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','أداة ذات شفرتين لقص الورق والقماش.','الكلمة المطلوبة هي: مقص.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('7a7de124-db03-553b-84e4-d47595bf1b18'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,43,'كلمات وصور 43','medium',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"أداة تزيل آثار قلم الرصاص.","emoji":"🧽","letters":["ح","ا","ة","م","م"],"answer":"ممحاة","hints":["فكر في المجال الذي ينتمي إليه الشيء.","أداة تزيل آثار قلم الرصاص.","الكلمة المطلوبة هي: ممحاة."],"explanation_ar":"ممحاة: أداة تزيل آثار قلم الرصاص.","world_slug":"words","level_number":43}'::jsonb,'[]'::jsonb,'46b9ae85e93b38595d5af9065edc27a256e39ce887e82b2622742f14ca6e35fd' from public.game_levels where id='7a7de124-db03-553b-84e4-d47595bf1b18'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=43
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('7a7de124-db03-553b-84e4-d47595bf1b18'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','أداة تزيل آثار قلم الرصاص.','الكلمة المطلوبة هي: ممحاة.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('b6b6fa76-928a-5007-9dc5-7d9553e583bd'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,44,'كلمات وصور 44','medium',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"أداة لقياس الأطوال ورسم الخطوط المستقيمة.","emoji":"📏","letters":["ط","ر","ة","س","م"],"answer":"مسطرة","hints":["فكر في المجال الذي ينتمي إليه الشيء.","أداة لقياس الأطوال ورسم الخطوط المستقيمة.","الكلمة المطلوبة هي: مسطرة."],"explanation_ar":"مسطرة: أداة لقياس الأطوال ورسم الخطوط المستقيمة.","world_slug":"words","level_number":44}'::jsonb,'[]'::jsonb,'48e06a17ae2a1f9e21b665d23e0a54f725aec69f31b709fa94f52dccab482130' from public.game_levels where id='b6b6fa76-928a-5007-9dc5-7d9553e583bd'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=44
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('b6b6fa76-928a-5007-9dc5-7d9553e583bd'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','أداة لقياس الأطوال ورسم الخطوط المستقيمة.','الكلمة المطلوبة هي: مسطرة.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('b4d9081a-7292-5be3-ac40-9224aa714a06'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,45,'كلمات وصور 45','medium',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"وعاء نحمل فيه الكتب أو الأغراض أثناء التنقل.","emoji":"🎒","letters":["ة","ي","ب","ح","ق"],"answer":"حقيبة","hints":["فكر في المجال الذي ينتمي إليه الشيء.","وعاء نحمل فيه الكتب أو الأغراض أثناء التنقل.","الكلمة المطلوبة هي: حقيبة."],"explanation_ar":"حقيبة: وعاء نحمل فيه الكتب أو الأغراض أثناء التنقل.","world_slug":"words","level_number":45}'::jsonb,'[]'::jsonb,'c322be2edbebb3aa67e810a251674c5c8d046165324f4774facf423aa97ad2a9' from public.game_levels where id='b4d9081a-7292-5be3-ac40-9224aa714a06'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=45
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('b4d9081a-7292-5be3-ac40-9224aa714a06'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','وعاء نحمل فيه الكتب أو الأغراض أثناء التنقل.','الكلمة المطلوبة هي: حقيبة.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('2be9050c-0ccd-548d-82b1-d57896ce0618'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,46,'كلمات وصور 46','medium',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"سطح يعكس صورة من يقف أمامه.","emoji":"🪞","letters":["ر","ة","م","آ"],"answer":"مرآة","hints":["فكر في المجال الذي ينتمي إليه الشيء.","سطح يعكس صورة من يقف أمامه.","الكلمة المطلوبة هي: مرآة."],"explanation_ar":"مرآة: سطح يعكس صورة من يقف أمامه.","world_slug":"words","level_number":46}'::jsonb,'[]'::jsonb,'f1abd4b6499022debb30b6615a50730b8a93c2594ce766926799b2589d1843a5' from public.game_levels where id='2be9050c-0ccd-548d-82b1-d57896ce0618'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=46
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('2be9050c-0ccd-548d-82b1-d57896ce0618'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','سطح يعكس صورة من يقف أمامه.','الكلمة المطلوبة هي: مرآة.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('70709345-61ac-5bcf-879f-b68b6f9e9568'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,47,'كلمات وصور 47','medium',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"قطعة لينة توضع تحت الرأس أثناء النوم.","emoji":"🛏️","letters":["س","ة","د","و","ا"],"answer":"وسادة","hints":["فكر في المجال الذي ينتمي إليه الشيء.","قطعة لينة توضع تحت الرأس أثناء النوم.","الكلمة المطلوبة هي: وسادة."],"explanation_ar":"وسادة: قطعة لينة توضع تحت الرأس أثناء النوم.","world_slug":"words","level_number":47}'::jsonb,'[]'::jsonb,'b14112ab7ffa87d14b401abde5529c9467d7e7d0ef1561d629cef2702cc9277f' from public.game_levels where id='70709345-61ac-5bcf-879f-b68b6f9e9568'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=47
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('70709345-61ac-5bcf-879f-b68b6f9e9568'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','قطعة لينة توضع تحت الرأس أثناء النوم.','الكلمة المطلوبة هي: وسادة.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('6ca449aa-b544-5160-b91e-cdf6a40fd15e'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,48,'كلمات وصور 48','medium',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"غطاء يوفر الدفء أثناء النوم.","emoji":"🧣","letters":["ن","ي","ا","ة","ب","ط"],"answer":"بطانية","hints":["فكر في المجال الذي ينتمي إليه الشيء.","غطاء يوفر الدفء أثناء النوم.","الكلمة المطلوبة هي: بطانية."],"explanation_ar":"بطانية: غطاء يوفر الدفء أثناء النوم.","world_slug":"words","level_number":48}'::jsonb,'[]'::jsonb,'1d26d35295160f93f4d88d6bda490e443e4c3da0633c5a6eb7e500436f013a3c' from public.game_levels where id='6ca449aa-b544-5160-b91e-cdf6a40fd15e'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=48
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('6ca449aa-b544-5160-b91e-cdf6a40fd15e'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','غطاء يوفر الدفء أثناء النوم.','الكلمة المطلوبة هي: بطانية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('06f3654a-e876-584b-b25a-c9acbeef79fc'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,49,'كلمات وصور 49','medium',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"غطاء يعلق على النافذة للتحكم بالضوء والخصوصية.","emoji":"🪟","letters":["ة","ت","ا","ر","س"],"answer":"ستارة","hints":["فكر في المجال الذي ينتمي إليه الشيء.","غطاء يعلق على النافذة للتحكم بالضوء والخصوصية.","الكلمة المطلوبة هي: ستارة."],"explanation_ar":"ستارة: غطاء يعلق على النافذة للتحكم بالضوء والخصوصية.","world_slug":"words","level_number":49}'::jsonb,'[]'::jsonb,'275e9726a8b91ac4d50f2101123c7571e6024f3f65dec8eafa1c4995a3b154f6' from public.game_levels where id='06f3654a-e876-584b-b25a-c9acbeef79fc'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=49
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('06f3654a-e876-584b-b25a-c9acbeef79fc'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','غطاء يعلق على النافذة للتحكم بالضوء والخصوصية.','الكلمة المطلوبة هي: ستارة.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('487bb9d4-e684-57e6-9acb-364fb5bc6997'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,50,'كلمات وصور 50','medium',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"جهاز يحفظ الطعام بارداً.","emoji":"🧊","letters":["ج","ة","ث","ا","ل"],"answer":"ثلاجة","hints":["فكر في المجال الذي ينتمي إليه الشيء.","جهاز يحفظ الطعام بارداً.","الكلمة المطلوبة هي: ثلاجة."],"explanation_ar":"ثلاجة: جهاز يحفظ الطعام بارداً.","world_slug":"words","level_number":50}'::jsonb,'[]'::jsonb,'3afbfa37a343616a5bbc842aa86a4eb4ac66ca8b958a95f0d7ed9a2427ef8316' from public.game_levels where id='487bb9d4-e684-57e6-9acb-364fb5bc6997'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=50
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('487bb9d4-e684-57e6-9acb-364fb5bc6997'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','جهاز يحفظ الطعام بارداً.','الكلمة المطلوبة هي: ثلاجة.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('6de406c3-5d47-5318-b147-48cfa31b61f3'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,51,'كلمات وصور 51','hard',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"جهاز يستخدم لخبز الطعام وتسخينه.","emoji":"♨️","letters":["ن","ف","ر"],"answer":"فرن","hints":["فكر في المجال الذي ينتمي إليه الشيء.","جهاز يستخدم لخبز الطعام وتسخينه.","الكلمة المطلوبة هي: فرن."],"explanation_ar":"فرن: جهاز يستخدم لخبز الطعام وتسخينه.","world_slug":"words","level_number":51}'::jsonb,'[]'::jsonb,'346be1480f219fa15209c2e308fc36bffca2ac230e206f7b84bfb5f36ce1a316' from public.game_levels where id='6de406c3-5d47-5318-b147-48cfa31b61f3'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=51
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('6de406c3-5d47-5318-b147-48cfa31b61f3'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','جهاز يستخدم لخبز الطعام وتسخينه.','الكلمة المطلوبة هي: فرن.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('4e533650-e5f9-572a-885b-47d25732bd05'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,52,'كلمات وصور 52','hard',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"جهاز ينظف الملابس بالماء والمنظف.","emoji":"🧺","letters":["ة","غ","ا","س","ل"],"answer":"غسالة","hints":["فكر في المجال الذي ينتمي إليه الشيء.","جهاز ينظف الملابس بالماء والمنظف.","الكلمة المطلوبة هي: غسالة."],"explanation_ar":"غسالة: جهاز ينظف الملابس بالماء والمنظف.","world_slug":"words","level_number":52}'::jsonb,'[]'::jsonb,'65d1b08a422b445874434cbd1319688267e5592ff3783207558087512e09e3cd' from public.game_levels where id='4e533650-e5f9-572a-885b-47d25732bd05'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=52
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('4e533650-e5f9-572a-885b-47d25732bd05'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','جهاز ينظف الملابس بالماء والمنظف.','الكلمة المطلوبة هي: غسالة.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('343d1216-f719-50b4-9a61-a81be5261afe'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,53,'كلمات وصور 53','hard',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"جهاز يحرك الهواء لتلطيف الجو.","emoji":"🪭","letters":["م","ة","و","ح","ر"],"answer":"مروحة","hints":["فكر في المجال الذي ينتمي إليه الشيء.","جهاز يحرك الهواء لتلطيف الجو.","الكلمة المطلوبة هي: مروحة."],"explanation_ar":"مروحة: جهاز يحرك الهواء لتلطيف الجو.","world_slug":"words","level_number":53}'::jsonb,'[]'::jsonb,'e37ddee7c0332f93243353c257592cede583604981ac15291760aec9efc5f976' from public.game_levels where id='343d1216-f719-50b4-9a61-a81be5261afe'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=53
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('343d1216-f719-50b4-9a61-a81be5261afe'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','جهاز يحرك الهواء لتلطيف الجو.','الكلمة المطلوبة هي: مروحة.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('639c3903-b715-5bc2-87bf-e1191e949e98'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,54,'كلمات وصور 54','hard',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"جهاز يبرد هواء الغرفة.","emoji":"❄️","letters":["م","ف","ي","ك"],"answer":"مكيف","hints":["فكر في المجال الذي ينتمي إليه الشيء.","جهاز يبرد هواء الغرفة.","الكلمة المطلوبة هي: مكيف."],"explanation_ar":"مكيف: جهاز يبرد هواء الغرفة.","world_slug":"words","level_number":54}'::jsonb,'[]'::jsonb,'b8faa20888b6bc08eef0e13483d765fa91e999ffe1d3e38fa636fe31234fff1b' from public.game_levels where id='639c3903-b715-5bc2-87bf-e1191e949e98'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=54
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('639c3903-b715-5bc2-87bf-e1191e949e98'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','جهاز يبرد هواء الغرفة.','الكلمة المطلوبة هي: مكيف.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('2c6bb796-13e3-5d76-9046-ea16e0847656'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,55,'كلمات وصور 55','hard',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"مكان يضم كتباً للقراءة والاستعارة.","emoji":"📚","letters":["ك","ة","م","ت","ب"],"answer":"مكتبة","hints":["فكر في المجال الذي ينتمي إليه الشيء.","مكان يضم كتباً للقراءة والاستعارة.","الكلمة المطلوبة هي: مكتبة."],"explanation_ar":"مكتبة: مكان يضم كتباً للقراءة والاستعارة.","world_slug":"words","level_number":55}'::jsonb,'[]'::jsonb,'7fe79da70903f02d5c5afe29c5050005ad151a962e795e9f794228d6d91863f3' from public.game_levels where id='2c6bb796-13e3-5d76-9046-ea16e0847656'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=55
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('2c6bb796-13e3-5d76-9046-ea16e0847656'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','مكان يضم كتباً للقراءة والاستعارة.','الكلمة المطلوبة هي: مكتبة.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('9c291a7c-52c8-5a35-a77d-e86efda8c818'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,56,'كلمات وصور 56','hard',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"مرفق يقدم الرعاية الطبية للمرضى.","emoji":"🏥","letters":["م","ف","س","ش","ى","ت"],"answer":"مستشفى","hints":["فكر في المجال الذي ينتمي إليه الشيء.","مرفق يقدم الرعاية الطبية للمرضى.","الكلمة المطلوبة هي: مستشفى."],"explanation_ar":"مستشفى: مرفق يقدم الرعاية الطبية للمرضى.","world_slug":"words","level_number":56}'::jsonb,'[]'::jsonb,'327177e54e4bd54b5d56dd464614c857bf9bfd068d49c283497f21bffbc213ae' from public.game_levels where id='9c291a7c-52c8-5a35-a77d-e86efda8c818'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=56
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('9c291a7c-52c8-5a35-a77d-e86efda8c818'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','مرفق يقدم الرعاية الطبية للمرضى.','الكلمة المطلوبة هي: مستشفى.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('463d90eb-2a59-5434-b5a2-1d92466d5980'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,57,'كلمات وصور 57','hard',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"مكان يعرض آثاراً ومقتنيات تاريخية أو فنية.","emoji":"🏛️","letters":["ف","ت","م","ح"],"answer":"متحف","hints":["فكر في المجال الذي ينتمي إليه الشيء.","مكان يعرض آثاراً ومقتنيات تاريخية أو فنية.","الكلمة المطلوبة هي: متحف."],"explanation_ar":"متحف: مكان يعرض آثاراً ومقتنيات تاريخية أو فنية.","world_slug":"words","level_number":57}'::jsonb,'[]'::jsonb,'56314eae62a9b090819f5b3970a9c4144168a1f2c9a886f71a444406652000d4' from public.game_levels where id='463d90eb-2a59-5434-b5a2-1d92466d5980'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=57
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('463d90eb-2a59-5434-b5a2-1d92466d5980'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','مكان يعرض آثاراً ومقتنيات تاريخية أو فنية.','الكلمة المطلوبة هي: متحف.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('f72cc590-2c39-55f9-bf41-45d0143ea647'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,58,'كلمات وصور 58','hard',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"مكان تقدم فيه العروض والتمثيل أمام الجمهور.","emoji":"🎭","letters":["ح","م","ر","س"],"answer":"مسرح","hints":["فكر في المجال الذي ينتمي إليه الشيء.","مكان تقدم فيه العروض والتمثيل أمام الجمهور.","الكلمة المطلوبة هي: مسرح."],"explanation_ar":"مسرح: مكان تقدم فيه العروض والتمثيل أمام الجمهور.","world_slug":"words","level_number":58}'::jsonb,'[]'::jsonb,'bde6f9367ce369b26a4c547c21e07c60d451632774519f9cb26715a4c105d27b' from public.game_levels where id='f72cc590-2c39-55f9-bf41-45d0143ea647'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=58
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('f72cc590-2c39-55f9-bf41-45d0143ea647'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','مكان تقدم فيه العروض والتمثيل أمام الجمهور.','الكلمة المطلوبة هي: مسرح.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('423a449b-f080-58e6-914f-b1ba43cacf56'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,59,'كلمات وصور 59','hard',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"مكان مخصص لممارسة الألعاب الرياضية.","emoji":"🏟️","letters":["ل","ب","ع","م"],"answer":"ملعب","hints":["فكر في المجال الذي ينتمي إليه الشيء.","مكان مخصص لممارسة الألعاب الرياضية.","الكلمة المطلوبة هي: ملعب."],"explanation_ar":"ملعب: مكان مخصص لممارسة الألعاب الرياضية.","world_slug":"words","level_number":59}'::jsonb,'[]'::jsonb,'6a292f31c02efcfd23ce8db6a4cbb0abe1fb152e6dcc1003ee5d4d387dcf9c20' from public.game_levels where id='423a449b-f080-58e6-914f-b1ba43cacf56'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=59
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('423a449b-f080-58e6-914f-b1ba43cacf56'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','مكان مخصص لممارسة الألعاب الرياضية.','الكلمة المطلوبة هي: ملعب.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('f67c86e0-59f8-54f8-9e6f-75bd3088a79d'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,60,'كلمات وصور 60','hard',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"أرض تحيط بها المياه من جميع الجهات.","emoji":"🏝️","letters":["ي","ة","ر","ز","ج"],"answer":"جزيرة","hints":["فكر في المجال الذي ينتمي إليه الشيء.","أرض تحيط بها المياه من جميع الجهات.","الكلمة المطلوبة هي: جزيرة."],"explanation_ar":"جزيرة: أرض تحيط بها المياه من جميع الجهات.","world_slug":"words","level_number":60}'::jsonb,'[]'::jsonb,'5fae78f0ba1c755d5c3b4dd14da917f7093a07e34758d03b03333830b150864d' from public.game_levels where id='f67c86e0-59f8-54f8-9e6f-75bd3088a79d'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=60
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('f67c86e0-59f8-54f8-9e6f-75bd3088a79d'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','أرض تحيط بها المياه من جميع الجهات.','الكلمة المطلوبة هي: جزيرة.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('cef63337-595f-54d6-8624-73c45f391158'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,61,'كلمات وصور 61','hard',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"منطقة خضراء في الصحراء يتوفر فيها الماء.","emoji":"🌴","letters":["ح","ا","ة","و"],"answer":"واحة","hints":["فكر في المجال الذي ينتمي إليه الشيء.","منطقة خضراء في الصحراء يتوفر فيها الماء.","الكلمة المطلوبة هي: واحة."],"explanation_ar":"واحة: منطقة خضراء في الصحراء يتوفر فيها الماء.","world_slug":"words","level_number":61}'::jsonb,'[]'::jsonb,'5300343b7ce18333a3c66527acab01727cf4aef23e45bd5eb182ce61c7ce2948' from public.game_levels where id='cef63337-595f-54d6-8624-73c45f391158'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=61
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('cef63337-595f-54d6-8624-73c45f391158'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','منطقة خضراء في الصحراء يتوفر فيها الماء.','الكلمة المطلوبة هي: واحة.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('328e19db-742b-56e4-8980-5c2656ca0b36'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,62,'كلمات وصور 62','hard',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"تجويف طبيعي داخل جبل أو صخر.","emoji":"🪨","letters":["ه","ك","ف"],"answer":"كهف","hints":["فكر في المجال الذي ينتمي إليه الشيء.","تجويف طبيعي داخل جبل أو صخر.","الكلمة المطلوبة هي: كهف."],"explanation_ar":"كهف: تجويف طبيعي داخل جبل أو صخر.","world_slug":"words","level_number":62}'::jsonb,'[]'::jsonb,'5dbe77422ece2f360ea19ac3d9adf1faa657aba8dc0a8a57eda92fce01f49a71' from public.game_levels where id='328e19db-742b-56e4-8980-5c2656ca0b36'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=62
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('328e19db-742b-56e4-8980-5c2656ca0b36'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','تجويف طبيعي داخل جبل أو صخر.','الكلمة المطلوبة هي: كهف.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('9a7e205e-c63a-5e9c-926b-80ec9c462221'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,63,'كلمات وصور 63','hard',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"منخفض بين الجبال تجري فيه السيول أحياناً.","emoji":"🏞️","letters":["ي","و","د","ا"],"answer":"وادي","hints":["فكر في المجال الذي ينتمي إليه الشيء.","منخفض بين الجبال تجري فيه السيول أحياناً.","الكلمة المطلوبة هي: وادي."],"explanation_ar":"وادي: منخفض بين الجبال تجري فيه السيول أحياناً.","world_slug":"words","level_number":63}'::jsonb,'[]'::jsonb,'a32e87a83063f97f58b580e2da0459e51f6c6c69217297326b73d9a762db0fdc' from public.game_levels where id='9a7e205e-c63a-5e9c-926b-80ec9c462221'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=63
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('9a7e205e-c63a-5e9c-926b-80ec9c462221'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','منخفض بين الجبال تجري فيه السيول أحياناً.','الكلمة المطلوبة هي: وادي.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('dd6f33d0-c933-51fd-9bdd-b2f271b16a0b'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,64,'كلمات وصور 64','hard',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"أرض مرتفعة سطحها واسع وشبه مستوٍ.","emoji":"⛰️","letters":["ة","ض","ه","ب"],"answer":"هضبة","hints":["فكر في المجال الذي ينتمي إليه الشيء.","أرض مرتفعة سطحها واسع وشبه مستوٍ.","الكلمة المطلوبة هي: هضبة."],"explanation_ar":"هضبة: أرض مرتفعة سطحها واسع وشبه مستوٍ.","world_slug":"words","level_number":64}'::jsonb,'[]'::jsonb,'63e8c9b0b8f427a63b56f015a3ed8bf59c608935fbc52d4061c120da4765da4f' from public.game_levels where id='dd6f33d0-c933-51fd-9bdd-b2f271b16a0b'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=64
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('dd6f33d0-c933-51fd-9bdd-b2f271b16a0b'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','أرض مرتفعة سطحها واسع وشبه مستوٍ.','الكلمة المطلوبة هي: هضبة.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('a64b1ffe-b7ca-5eac-b5fe-bdfbdd68b713'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,65,'كلمات وصور 65','hard',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"طائر لا يطير ويجيد السباحة في المياه الباردة.","emoji":"🐧","letters":["ب","ي","ط","ر","ق"],"answer":"بطريق","hints":["فكر في المجال الذي ينتمي إليه الشيء.","طائر لا يطير ويجيد السباحة في المياه الباردة.","الكلمة المطلوبة هي: بطريق."],"explanation_ar":"بطريق: طائر لا يطير ويجيد السباحة في المياه الباردة.","world_slug":"words","level_number":65}'::jsonb,'[]'::jsonb,'d54425210e839eed3e49d45907ec4300b02d373d756917e711e535f52eb4d3b6' from public.game_levels where id='a64b1ffe-b7ca-5eac-b5fe-bdfbdd68b713'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=65
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('a64b1ffe-b7ca-5eac-b5fe-bdfbdd68b713'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','طائر لا يطير ويجيد السباحة في المياه الباردة.','الكلمة المطلوبة هي: بطريق.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('dceaed0e-479e-5a26-8493-38966fc8243f'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,66,'كلمات وصور 66','hard',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"طائر ينشط غالباً في الليل وله عينان كبيرتان.","emoji":"🦉","letters":["م","ب","ة","و"],"answer":"بومة","hints":["فكر في المجال الذي ينتمي إليه الشيء.","طائر ينشط غالباً في الليل وله عينان كبيرتان.","الكلمة المطلوبة هي: بومة."],"explanation_ar":"بومة: طائر ينشط غالباً في الليل وله عينان كبيرتان.","world_slug":"words","level_number":66}'::jsonb,'[]'::jsonb,'ac556d690578632f3e0a51e77828a2b8835de27c726aba2f27d31c43b477f608' from public.game_levels where id='dceaed0e-479e-5a26-8493-38966fc8243f'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=66
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('dceaed0e-479e-5a26-8493-38966fc8243f'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','طائر ينشط غالباً في الليل وله عينان كبيرتان.','الكلمة المطلوبة هي: بومة.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('dd35e977-0a6d-5c11-a4ee-243d8bc3bc2d'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,67,'كلمات وصور 67','hard',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"حشرة تنتج العسل وتساعد في تلقيح الأزهار.","emoji":"🐝","letters":["ن","ح","ة","ل"],"answer":"نحلة","hints":["فكر في المجال الذي ينتمي إليه الشيء.","حشرة تنتج العسل وتساعد في تلقيح الأزهار.","الكلمة المطلوبة هي: نحلة."],"explanation_ar":"نحلة: حشرة تنتج العسل وتساعد في تلقيح الأزهار.","world_slug":"words","level_number":67}'::jsonb,'[]'::jsonb,'bf9e9f122bbf0462738a4f48d37dc3162181bbdb2ac5dad6f5c024d330d970d0' from public.game_levels where id='dd35e977-0a6d-5c11-a4ee-243d8bc3bc2d'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=67
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('dd35e977-0a6d-5c11-a4ee-243d8bc3bc2d'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','حشرة تنتج العسل وتساعد في تلقيح الأزهار.','الكلمة المطلوبة هي: نحلة.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('b748c9c1-f17c-506e-a80a-fa4c0a636b47'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,68,'كلمات وصور 68','hard',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"جرم سماوي يدور حول نجم.","emoji":"🪐","letters":["و","ك","ب","ك"],"answer":"كوكب","hints":["فكر في المجال الذي ينتمي إليه الشيء.","جرم سماوي يدور حول نجم.","الكلمة المطلوبة هي: كوكب."],"explanation_ar":"كوكب: جرم سماوي يدور حول نجم.","world_slug":"words","level_number":68}'::jsonb,'[]'::jsonb,'d3d4a7f2ba5f319e707899bb3e140a2933a77b3fd0053c416e722494b21597c5' from public.game_levels where id='b748c9c1-f17c-506e-a80a-fa4c0a636b47'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=68
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('b748c9c1-f17c-506e-a80a-fa4c0a636b47'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','جرم سماوي يدور حول نجم.','الكلمة المطلوبة هي: كوكب.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('1a925675-2732-5cf5-80f4-b9ab43203007'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,69,'كلمات وصور 69','hard',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"جرم جليدي يظهر له ذيل مضيء عند اقترابه من الشمس.","emoji":"☄️","letters":["م","ب","ن","ذ"],"answer":"مذنب","hints":["فكر في المجال الذي ينتمي إليه الشيء.","جرم جليدي يظهر له ذيل مضيء عند اقترابه من الشمس.","الكلمة المطلوبة هي: مذنب."],"explanation_ar":"مذنب: جرم جليدي يظهر له ذيل مضيء عند اقترابه من الشمس.","world_slug":"words","level_number":69}'::jsonb,'[]'::jsonb,'ee740fb5494b3b1dc7888068e2fce71e67b292529c1498929b1910ad0206f8ca' from public.game_levels where id='1a925675-2732-5cf5-80f4-b9ab43203007'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=69
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('1a925675-2732-5cf5-80f4-b9ab43203007'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','جرم جليدي يظهر له ذيل مضيء عند اقترابه من الشمس.','الكلمة المطلوبة هي: مذنب.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('793a1b37-9cb4-549e-8b5d-356dec07bc49'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,70,'كلمات وصور 70','hard',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"تجمع هائل من النجوم والغاز والغبار الكوني.","emoji":"🌌","letters":["ة","ر","م","ج"],"answer":"مجرة","hints":["فكر في المجال الذي ينتمي إليه الشيء.","تجمع هائل من النجوم والغاز والغبار الكوني.","الكلمة المطلوبة هي: مجرة."],"explanation_ar":"مجرة: تجمع هائل من النجوم والغاز والغبار الكوني.","world_slug":"words","level_number":70}'::jsonb,'[]'::jsonb,'6545761fd8373af6b9b313748e70ee3f3dc6564eca7e2ba0e1a138a5fa514643' from public.game_levels where id='793a1b37-9cb4-549e-8b5d-356dec07bc49'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=70
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('793a1b37-9cb4-549e-8b5d-356dec07bc49'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','تجمع هائل من النجوم والغاز والغبار الكوني.','الكلمة المطلوبة هي: مجرة.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('a55da2aa-0180-5b78-89c7-ffdbc4f428ed'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,71,'كلمات وصور 71','hard',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"جسم صخري يصل إلى سطح الأرض من الفضاء.","emoji":"🌠","letters":["ي","ز","ك","ن"],"answer":"نيزك","hints":["فكر في المجال الذي ينتمي إليه الشيء.","جسم صخري يصل إلى سطح الأرض من الفضاء.","الكلمة المطلوبة هي: نيزك."],"explanation_ar":"نيزك: جسم صخري يصل إلى سطح الأرض من الفضاء.","world_slug":"words","level_number":71}'::jsonb,'[]'::jsonb,'69b3ae5c7b46f29416f74b2f822fa076e44ce4d2db644e8ac8b9fa1ec61d6e0d' from public.game_levels where id='a55da2aa-0180-5b78-89c7-ffdbc4f428ed'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=71
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('a55da2aa-0180-5b78-89c7-ffdbc4f428ed'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','جسم صخري يصل إلى سطح الأرض من الفضاء.','الكلمة المطلوبة هي: نيزك.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('9df033ba-3eec-54a7-9042-7c2bc09a42af'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,72,'كلمات وصور 72','hard',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"مسار جسم حول جسم آخر بفعل الجاذبية.","emoji":"🛰️","letters":["د","ر","م","ا"],"answer":"مدار","hints":["فكر في المجال الذي ينتمي إليه الشيء.","مسار جسم حول جسم آخر بفعل الجاذبية.","الكلمة المطلوبة هي: مدار."],"explanation_ar":"مدار: مسار جسم حول جسم آخر بفعل الجاذبية.","world_slug":"words","level_number":72}'::jsonb,'[]'::jsonb,'155cb58d72a7256a00e39133cee88c2f477fbc82875f0410417bfaffb4a70b8f' from public.game_levels where id='9df033ba-3eec-54a7-9042-7c2bc09a42af'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=72
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('9df033ba-3eec-54a7-9042-7c2bc09a42af'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','مسار جسم حول جسم آخر بفعل الجاذبية.','الكلمة المطلوبة هي: مدار.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('688e69f8-0687-5592-873f-b7921d93aa56'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,73,'كلمات وصور 73','hard',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"حيوان بحري هلامي قد يمتلك لوامس لاسعة.","emoji":"🪼","letters":["د","ي","ن","ق","ل"],"answer":"قنديل","hints":["فكر في المجال الذي ينتمي إليه الشيء.","حيوان بحري هلامي قد يمتلك لوامس لاسعة.","الكلمة المطلوبة هي: قنديل."],"explanation_ar":"قنديل: حيوان بحري هلامي قد يمتلك لوامس لاسعة.","world_slug":"words","level_number":73}'::jsonb,'[]'::jsonb,'940491f2b7b6721a8a4c8f17b81d42e782b16f051c188f572e9064b6ec445275' from public.game_levels where id='688e69f8-0687-5592-873f-b7921d93aa56'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=73
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('688e69f8-0687-5592-873f-b7921d93aa56'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','حيوان بحري هلامي قد يمتلك لوامس لاسعة.','الكلمة المطلوبة هي: قنديل.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('cc39ed2f-e4b8-59de-b768-a1cb323f2060'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,74,'كلمات وصور 74','hard',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"كائن بحري يبني هياكل صلبة تشكل الشعاب.","emoji":"🪸","letters":["ج","م","ا","ن","ر"],"answer":"مرجان","hints":["فكر في المجال الذي ينتمي إليه الشيء.","كائن بحري يبني هياكل صلبة تشكل الشعاب.","الكلمة المطلوبة هي: مرجان."],"explanation_ar":"مرجان: كائن بحري يبني هياكل صلبة تشكل الشعاب.","world_slug":"words","level_number":74}'::jsonb,'[]'::jsonb,'1021727f6ca93513145c0cbc0cda63ca87bdb866f819bbfdf54ff97085006d72' from public.game_levels where id='cc39ed2f-e4b8-59de-b768-a1cb323f2060'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=74
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('cc39ed2f-e4b8-59de-b768-a1cb323f2060'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','كائن بحري يبني هياكل صلبة تشكل الشعاب.','الكلمة المطلوبة هي: مرجان.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('0181f13a-cb00-599c-955f-1ddee4208f3e'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,75,'كلمات وصور 75','hard',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"صدفة بحرية صلبة تحمي حيواناً رخواً.","emoji":"🐚","letters":["ا","ة","ح","ر","م"],"answer":"محارة","hints":["فكر في المجال الذي ينتمي إليه الشيء.","صدفة بحرية صلبة تحمي حيواناً رخواً.","الكلمة المطلوبة هي: محارة."],"explanation_ar":"محارة: صدفة بحرية صلبة تحمي حيواناً رخواً.","world_slug":"words","level_number":75}'::jsonb,'[]'::jsonb,'bc9d7f2226f20dbd9b8cc1fa7c3341600efa2e0eda9aac3adbf934419427e338' from public.game_levels where id='0181f13a-cb00-599c-955f-1ddee4208f3e'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=75
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('0181f13a-cb00-599c-955f-1ddee4208f3e'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','صدفة بحرية صلبة تحمي حيواناً رخواً.','الكلمة المطلوبة هي: محارة.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('bfff6d83-834d-59aa-b1d6-1ca53f63cc84'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,76,'كلمات وصور 76','expert',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"حيوان بحري له ثمانية أذرع.","emoji":"🐙","letters":["ط","و","ط","خ","ب","أ"],"answer":"أخطبوط","hints":["فكر في المجال الذي ينتمي إليه الشيء.","حيوان بحري له ثمانية أذرع.","الكلمة المطلوبة هي: أخطبوط."],"explanation_ar":"أخطبوط: حيوان بحري له ثمانية أذرع.","world_slug":"words","level_number":76}'::jsonb,'[]'::jsonb,'6304d42c65829a56f2c3895b49a6a36431ee5c2d502788e3b6efce60d0933507' from public.game_levels where id='bfff6d83-834d-59aa-b1d6-1ca53f63cc84'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=76
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('bfff6d83-834d-59aa-b1d6-1ca53f63cc84'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','حيوان بحري له ثمانية أذرع.','الكلمة المطلوبة هي: أخطبوط.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('eb173d33-4feb-5361-8424-99bfa0edd04a'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,77,'كلمات وصور 77','expert',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"حيوان قشري له كماشتان ويمشي جانبياً.","emoji":"🦀","letters":["و","ن","س","ط","ل","ع"],"answer":"سلطعون","hints":["فكر في المجال الذي ينتمي إليه الشيء.","حيوان قشري له كماشتان ويمشي جانبياً.","الكلمة المطلوبة هي: سلطعون."],"explanation_ar":"سلطعون: حيوان قشري له كماشتان ويمشي جانبياً.","world_slug":"words","level_number":77}'::jsonb,'[]'::jsonb,'2fc14b10bfe08ef217e77f3ad6a7b0cb8f86f0acc922d17d7cc0ea98fa5530bd' from public.game_levels where id='eb173d33-4feb-5361-8424-99bfa0edd04a'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=77
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('eb173d33-4feb-5361-8424-99bfa0edd04a'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','حيوان قشري له كماشتان ويمشي جانبياً.','الكلمة المطلوبة هي: سلطعون.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('7d602760-1c4a-594e-90b2-3d18df1bea5f'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,78,'كلمات وصور 78','expert',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"مكان تصنع فيه أنواع الخبز والمعجنات.","emoji":"🥖","letters":["خ","ب","م","ز"],"answer":"مخبز","hints":["فكر في المجال الذي ينتمي إليه الشيء.","مكان تصنع فيه أنواع الخبز والمعجنات.","الكلمة المطلوبة هي: مخبز."],"explanation_ar":"مخبز: مكان تصنع فيه أنواع الخبز والمعجنات.","world_slug":"words","level_number":78}'::jsonb,'[]'::jsonb,'9635b6c08c283bc02dfd655b227d77cdd56f76faded36ae8fd118e02f0a04725' from public.game_levels where id='7d602760-1c4a-594e-90b2-3d18df1bea5f'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=78
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('7d602760-1c4a-594e-90b2-3d18df1bea5f'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','مكان تصنع فيه أنواع الخبز والمعجنات.','الكلمة المطلوبة هي: مخبز.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('55cfeac6-b01a-57f3-ad0d-ff7fbab3071d'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,79,'كلمات وصور 79','expert',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"أرض تزرع فيها المحاصيل أو تربى الحيوانات.","emoji":"🚜","letters":["ر","ع","ة","م","ز"],"answer":"مزرعة","hints":["فكر في المجال الذي ينتمي إليه الشيء.","أرض تزرع فيها المحاصيل أو تربى الحيوانات.","الكلمة المطلوبة هي: مزرعة."],"explanation_ar":"مزرعة: أرض تزرع فيها المحاصيل أو تربى الحيوانات.","world_slug":"words","level_number":79}'::jsonb,'[]'::jsonb,'0f63140c6f3647e0860d753c0d60a2570067ff974f8685c616fdeebc1b8a6951' from public.game_levels where id='55cfeac6-b01a-57f3-ad0d-ff7fbab3071d'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=79
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('55cfeac6-b01a-57f3-ad0d-ff7fbab3071d'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','أرض تزرع فيها المحاصيل أو تربى الحيوانات.','الكلمة المطلوبة هي: مزرعة.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('3f61de72-5e85-5289-87df-79d650d16472'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,80,'كلمات وصور 80','expert',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"مكان يعمل فيه الحرفيون على إصلاح الأشياء وصنعها.","emoji":"🛠️","letters":["ش","ر","و","ة"],"answer":"ورشة","hints":["فكر في المجال الذي ينتمي إليه الشيء.","مكان يعمل فيه الحرفيون على إصلاح الأشياء وصنعها.","الكلمة المطلوبة هي: ورشة."],"explanation_ar":"ورشة: مكان يعمل فيه الحرفيون على إصلاح الأشياء وصنعها.","world_slug":"words","level_number":80}'::jsonb,'[]'::jsonb,'4eaf4bbb7ff126c01c59a77f7015f59b8be670506a6f583c6cb3f80d939cc8dc' from public.game_levels where id='3f61de72-5e85-5289-87df-79d650d16472'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=80
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('3f61de72-5e85-5289-87df-79d650d16472'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','مكان يعمل فيه الحرفيون على إصلاح الأشياء وصنعها.','الكلمة المطلوبة هي: ورشة.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('2dd5a8c0-641f-518a-afa5-e1f439c90406'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,81,'كلمات وصور 81','expert',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"مكان مخصص لوقوف وسيلة نقل أو تزويدها بالخدمة.","emoji":"🚉","letters":["ح","ط","ة","م"],"answer":"محطة","hints":["فكر في المجال الذي ينتمي إليه الشيء.","مكان مخصص لوقوف وسيلة نقل أو تزويدها بالخدمة.","الكلمة المطلوبة هي: محطة."],"explanation_ar":"محطة: مكان مخصص لوقوف وسيلة نقل أو تزويدها بالخدمة.","world_slug":"words","level_number":81}'::jsonb,'[]'::jsonb,'344aa07346f01703eb8a33a7eefa2e37d4ff78dba7f7ec768861327a9a25d137' from public.game_levels where id='2dd5a8c0-641f-518a-afa5-e1f439c90406'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=81
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('2dd5a8c0-641f-518a-afa5-e1f439c90406'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','مكان مخصص لوقوف وسيلة نقل أو تزويدها بالخدمة.','الكلمة المطلوبة هي: محطة.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('42f84936-2d55-5615-99c7-015a774516f2'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,82,'كلمات وصور 82','expert',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"برج ضوئي يرشد السفن قرب السواحل.","emoji":"🗼","letters":["ن","ر","م","ا","ة"],"answer":"منارة","hints":["فكر في المجال الذي ينتمي إليه الشيء.","برج ضوئي يرشد السفن قرب السواحل.","الكلمة المطلوبة هي: منارة."],"explanation_ar":"منارة: برج ضوئي يرشد السفن قرب السواحل.","world_slug":"words","level_number":82}'::jsonb,'[]'::jsonb,'75eb109cb34d58877d340982c824533b2ee14ee6dc2109a5cce98711b2fb4a4f' from public.game_levels where id='42f84936-2d55-5615-99c7-015a774516f2'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=82
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('42f84936-2d55-5615-99c7-015a774516f2'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','برج ضوئي يرشد السفن قرب السواحل.','الكلمة المطلوبة هي: منارة.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('7c15654e-a99c-5932-bd0c-e4a34793ea40'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,83,'كلمات وصور 83','expert',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"قطعة شفافة تكسر الضوء وتساعد على تكبير الصورة.","emoji":"🔎","letters":["ة","د","س","ع"],"answer":"عدسة","hints":["فكر في المجال الذي ينتمي إليه الشيء.","قطعة شفافة تكسر الضوء وتساعد على تكبير الصورة.","الكلمة المطلوبة هي: عدسة."],"explanation_ar":"عدسة: قطعة شفافة تكسر الضوء وتساعد على تكبير الصورة.","world_slug":"words","level_number":83}'::jsonb,'[]'::jsonb,'a501bc90ad3a8c0580fffaaadef1c76a3691236a3886fb51cb229b833800c26d' from public.game_levels where id='7c15654e-a99c-5932-bd0c-e4a34793ea40'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=83
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('7c15654e-a99c-5932-bd0c-e4a34793ea40'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','قطعة شفافة تكسر الضوء وتساعد على تكبير الصورة.','الكلمة المطلوبة هي: عدسة.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('d427afd0-e0f0-5802-ad2c-a9c701566b2e'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,84,'كلمات وصور 84','expert',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"جسم يجذب الحديد وبعض المعادن.","emoji":"🧲","letters":["ط","غ","م","ن","س","ي","ا"],"answer":"مغناطيس","hints":["فكر في المجال الذي ينتمي إليه الشيء.","جسم يجذب الحديد وبعض المعادن.","الكلمة المطلوبة هي: مغناطيس."],"explanation_ar":"مغناطيس: جسم يجذب الحديد وبعض المعادن.","world_slug":"words","level_number":84}'::jsonb,'[]'::jsonb,'cbad1dc4cbc14d4207dfb50f34eecb8411398fbf95bf40fad90adcf8b87fca2f' from public.game_levels where id='d427afd0-e0f0-5802-ad2c-a9c701566b2e'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=84
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('d427afd0-e0f0-5802-ad2c-a9c701566b2e'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','جسم يجذب الحديد وبعض المعادن.','الكلمة المطلوبة هي: مغناطيس.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('7125c8bb-3345-5305-b3be-4c85e0d9c262'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,85,'كلمات وصور 85','expert',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"أداة تحدد الاتجاهات باستخدام الإبرة المغناطيسية.","emoji":"🧭","letters":["ة","ص","و","ل","ب"],"answer":"بوصلة","hints":["فكر في المجال الذي ينتمي إليه الشيء.","أداة تحدد الاتجاهات باستخدام الإبرة المغناطيسية.","الكلمة المطلوبة هي: بوصلة."],"explanation_ar":"بوصلة: أداة تحدد الاتجاهات باستخدام الإبرة المغناطيسية.","world_slug":"words","level_number":85}'::jsonb,'[]'::jsonb,'cafe41ba5eaf6e2633ffcaab6ae06459244503a22021d5d2e5088ecc9b441cd5' from public.game_levels where id='7125c8bb-3345-5305-b3be-4c85e0d9c262'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=85
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('7125c8bb-3345-5305-b3be-4c85e0d9c262'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','أداة تحدد الاتجاهات باستخدام الإبرة المغناطيسية.','الكلمة المطلوبة هي: بوصلة.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('db350e44-aac9-51ef-8e57-509589acba41'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,86,'كلمات وصور 86','expert',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"أداة تقيس الكتلة أو الوزن.","emoji":"⚖️","letters":["ي","ز","ا","ن","م"],"answer":"ميزان","hints":["فكر في المجال الذي ينتمي إليه الشيء.","أداة تقيس الكتلة أو الوزن.","الكلمة المطلوبة هي: ميزان."],"explanation_ar":"ميزان: أداة تقيس الكتلة أو الوزن.","world_slug":"words","level_number":86}'::jsonb,'[]'::jsonb,'17c22e329c0b0905c9ee9ff45a80431c64ea64a0692076646a1873df9398e9ed' from public.game_levels where id='db350e44-aac9-51ef-8e57-509589acba41'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=86
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('db350e44-aac9-51ef-8e57-509589acba41'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','أداة تقيس الكتلة أو الوزن.','الكلمة المطلوبة هي: ميزان.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('e47b9499-2320-5e0a-9c32-883eaa0496ea'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,87,'كلمات وصور 87','expert',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"جهاز يكبر الأجسام الدقيقة لرؤيتها.","emoji":"🔬","letters":["ه","ر","م","ج"],"answer":"مجهر","hints":["فكر في المجال الذي ينتمي إليه الشيء.","جهاز يكبر الأجسام الدقيقة لرؤيتها.","الكلمة المطلوبة هي: مجهر."],"explanation_ar":"مجهر: جهاز يكبر الأجسام الدقيقة لرؤيتها.","world_slug":"words","level_number":87}'::jsonb,'[]'::jsonb,'f56f4e0b92cbc1691fcb98b63338b82d3e57797dcefd08dd6490de3498c93471' from public.game_levels where id='e47b9499-2320-5e0a-9c32-883eaa0496ea'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=87
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('e47b9499-2320-5e0a-9c32-883eaa0496ea'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','جهاز يكبر الأجسام الدقيقة لرؤيتها.','الكلمة المطلوبة هي: مجهر.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('2309aca2-8065-551a-b2a5-72e6ed9eabde'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,88,'كلمات وصور 88','expert',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"وعاء ذو جوانب يستخدم لحفظ الأشياء.","emoji":"📦","letters":["د","ص","و","ق","ن"],"answer":"صندوق","hints":["فكر في المجال الذي ينتمي إليه الشيء.","وعاء ذو جوانب يستخدم لحفظ الأشياء.","الكلمة المطلوبة هي: صندوق."],"explanation_ar":"صندوق: وعاء ذو جوانب يستخدم لحفظ الأشياء.","world_slug":"words","level_number":88}'::jsonb,'[]'::jsonb,'640a028c755aa156f4ef83ff4298d32ff2c5955d065e26553af9d1c9d6a5d447' from public.game_levels where id='2309aca2-8065-551a-b2a5-72e6ed9eabde'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=88
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('2309aca2-8065-551a-b2a5-72e6ed9eabde'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','وعاء ذو جوانب يستخدم لحفظ الأشياء.','الكلمة المطلوبة هي: صندوق.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('2451923d-d464-5800-9a50-605635f64453'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,89,'كلمات وصور 89','expert',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"وعاء ضيق الفوهة لحفظ السوائل.","emoji":"🍼","letters":["ز","ج","ة","ج","ا"],"answer":"زجاجة","hints":["فكر في المجال الذي ينتمي إليه الشيء.","وعاء ضيق الفوهة لحفظ السوائل.","الكلمة المطلوبة هي: زجاجة."],"explanation_ar":"زجاجة: وعاء ضيق الفوهة لحفظ السوائل.","world_slug":"words","level_number":89}'::jsonb,'[]'::jsonb,'4437de76402fb32acd1a9a1ee4e387a4713d3da87c11bd61df69ba8ac403a796' from public.game_levels where id='2451923d-d464-5800-9a50-605635f64453'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=89
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('2451923d-d464-5800-9a50-605635f64453'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','وعاء ضيق الفوهة لحفظ السوائل.','الكلمة المطلوبة هي: زجاجة.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('701a7db1-f8e4-5c2b-a29b-06abce1a4676'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,90,'كلمات وصور 90','expert',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"وعاء صغير لحفظ الماء أو العطر.","emoji":"🧴","letters":["ي","ق","ة","ن","ن"],"answer":"قنينة","hints":["فكر في المجال الذي ينتمي إليه الشيء.","وعاء صغير لحفظ الماء أو العطر.","الكلمة المطلوبة هي: قنينة."],"explanation_ar":"قنينة: وعاء صغير لحفظ الماء أو العطر.","world_slug":"words","level_number":90}'::jsonb,'[]'::jsonb,'92bb3ab10d1f946d71f95d916b43090a82094e352dc06f5094cb3e7417f4f302' from public.game_levels where id='701a7db1-f8e4-5c2b-a29b-06abce1a4676'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=90
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('701a7db1-f8e4-5c2b-a29b-06abce1a4676'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','وعاء صغير لحفظ الماء أو العطر.','الكلمة المطلوبة هي: قنينة.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('48d330ce-940a-50b9-ac15-b71867bcf131'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,91,'كلمات وصور 91','expert',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"أداة تحمينا من المطر أو أشعة الشمس.","emoji":"☂️","letters":["ظ","م","ة","ل"],"answer":"مظلة","hints":["فكر في المجال الذي ينتمي إليه الشيء.","أداة تحمينا من المطر أو أشعة الشمس.","الكلمة المطلوبة هي: مظلة."],"explanation_ar":"مظلة: أداة تحمينا من المطر أو أشعة الشمس.","world_slug":"words","level_number":91}'::jsonb,'[]'::jsonb,'56f0a0af9dd16671f3a482b08c559ad7e992e83394ea235889ea89af9e778c14' from public.game_levels where id='48d330ce-940a-50b9-ac15-b71867bcf131'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=91
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('48d330ce-940a-50b9-ac15-b71867bcf131'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','أداة تحمينا من المطر أو أشعة الشمس.','الكلمة المطلوبة هي: مظلة.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('5593ec48-351a-5fad-b51e-e92f788a255f'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,92,'كلمات وصور 92','expert',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"غطاء واقٍ للرأس يستخدم في العمل والرياضة.","emoji":"⛑️","letters":["ة","ذ","و","خ"],"answer":"خوذة","hints":["فكر في المجال الذي ينتمي إليه الشيء.","غطاء واقٍ للرأس يستخدم في العمل والرياضة.","الكلمة المطلوبة هي: خوذة."],"explanation_ar":"خوذة: غطاء واقٍ للرأس يستخدم في العمل والرياضة.","world_slug":"words","level_number":92}'::jsonb,'[]'::jsonb,'8d58738b664c5fa2434ac8c43232343c7e7ec8453c0792da523be554e09d4715' from public.game_levels where id='5593ec48-351a-5fad-b51e-e92f788a255f'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=92
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('5593ec48-351a-5fad-b51e-e92f788a255f'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','غطاء واقٍ للرأس يستخدم في العمل والرياضة.','الكلمة المطلوبة هي: خوذة.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('030dcedb-4d9d-5124-983d-7aad2dcd1f21'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,93,'كلمات وصور 93','expert',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"طائر جارح سريع النظر والطيران.","emoji":"🦅","letters":["ق","ص","ر"],"answer":"صقر","hints":["فكر في المجال الذي ينتمي إليه الشيء.","طائر جارح سريع النظر والطيران.","الكلمة المطلوبة هي: صقر."],"explanation_ar":"صقر: طائر جارح سريع النظر والطيران.","world_slug":"words","level_number":93}'::jsonb,'[]'::jsonb,'8a27e362d9521dfecff0c83716e275eda34a2bb6e147ada99b8a44afcdbb11af' from public.game_levels where id='030dcedb-4d9d-5124-983d-7aad2dcd1f21'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=93
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('030dcedb-4d9d-5124-983d-7aad2dcd1f21'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','طائر جارح سريع النظر والطيران.','الكلمة المطلوبة هي: صقر.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('4647e3c4-286e-502f-a5d9-fcbe73cbfb91'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,94,'كلمات وصور 94','expert',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"طائر أسود معروف بذكائه وصوته المميز.","emoji":"🐦","letters":["ر","ب","غ","ا"],"answer":"غراب","hints":["فكر في المجال الذي ينتمي إليه الشيء.","طائر أسود معروف بذكائه وصوته المميز.","الكلمة المطلوبة هي: غراب."],"explanation_ar":"غراب: طائر أسود معروف بذكائه وصوته المميز.","world_slug":"words","level_number":94}'::jsonb,'[]'::jsonb,'a39ef7e0059d53ddb1b3d610e31081fafa62f33bafc3df08888088bb86a822f0' from public.game_levels where id='4647e3c4-286e-502f-a5d9-fcbe73cbfb91'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=94
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('4647e3c4-286e-502f-a5d9-fcbe73cbfb91'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','طائر أسود معروف بذكائه وصوته المميز.','الكلمة المطلوبة هي: غراب.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('b93f004a-33e3-511d-9864-69cf2bf578c0'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,95,'كلمات وصور 95','expert',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"طائر أليف يرمز أحياناً إلى السلام.","emoji":"🕊️","letters":["ح","م","ة","م","ا"],"answer":"حمامة","hints":["فكر في المجال الذي ينتمي إليه الشيء.","طائر أليف يرمز أحياناً إلى السلام.","الكلمة المطلوبة هي: حمامة."],"explanation_ar":"حمامة: طائر أليف يرمز أحياناً إلى السلام.","world_slug":"words","level_number":95}'::jsonb,'[]'::jsonb,'c59bce6c5b319c1d3a9ef5a21743db28f4c7e3984bb74ea22a8a4ca33c5e5cbf' from public.game_levels where id='b93f004a-33e3-511d-9864-69cf2bf578c0'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=95
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('b93f004a-33e3-511d-9864-69cf2bf578c0'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','طائر أليف يرمز أحياناً إلى السلام.','الكلمة المطلوبة هي: حمامة.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('2ded5d28-3572-58b7-b860-47d333f68c63'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,96,'كلمات وصور 96','expert',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"طائر مائي كبير له عنق طويل.","emoji":"🦢","letters":["ج","ة","ب","ع"],"answer":"بجعة","hints":["فكر في المجال الذي ينتمي إليه الشيء.","طائر مائي كبير له عنق طويل.","الكلمة المطلوبة هي: بجعة."],"explanation_ar":"بجعة: طائر مائي كبير له عنق طويل.","world_slug":"words","level_number":96}'::jsonb,'[]'::jsonb,'59bd10abc791746e4a9e469cd637f88b7d1b5487149548f09c274cb9759f70b5' from public.game_levels where id='2ded5d28-3572-58b7-b860-47d333f68c63'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=96
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('2ded5d28-3572-58b7-b860-47d333f68c63'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','طائر مائي كبير له عنق طويل.','الكلمة المطلوبة هي: بجعة.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('0d3fb06f-2ab2-5d8c-a93f-aec6e30b3451'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,97,'كلمات وصور 97','expert',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"طائر يعرض ريش ذيله الملون على شكل مروحة.","emoji":"🦚","letters":["ا","و","س","ط","و"],"answer":"طاووس","hints":["فكر في المجال الذي ينتمي إليه الشيء.","طائر يعرض ريش ذيله الملون على شكل مروحة.","الكلمة المطلوبة هي: طاووس."],"explanation_ar":"طاووس: طائر يعرض ريش ذيله الملون على شكل مروحة.","world_slug":"words","level_number":97}'::jsonb,'[]'::jsonb,'9636bc6571a0bd0cb91cec44025a7fee864b0b4544c45b756dbb09ecca1598bf' from public.game_levels where id='0d3fb06f-2ab2-5d8c-a93f-aec6e30b3451'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=97
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('0d3fb06f-2ab2-5d8c-a93f-aec6e30b3451'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','طائر يعرض ريش ذيله الملون على شكل مروحة.','الكلمة المطلوبة هي: طاووس.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('7e7351c8-2fa0-5df0-b765-4b95bb1aef50'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,98,'كلمات وصور 98','expert',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"طريق ضيق يصل بين غرف أو أماكن.","emoji":"🚪","letters":["م","ر","م"],"answer":"ممر","hints":["فكر في المجال الذي ينتمي إليه الشيء.","طريق ضيق يصل بين غرف أو أماكن.","الكلمة المطلوبة هي: ممر."],"explanation_ar":"ممر: طريق ضيق يصل بين غرف أو أماكن.","world_slug":"words","level_number":98}'::jsonb,'[]'::jsonb,'1c1d48b5bd282a78c21c836bb1f83aa2354afbf966a310f4b8509888b4c28499' from public.game_levels where id='7e7351c8-2fa0-5df0-b765-4b95bb1aef50'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=98
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('7e7351c8-2fa0-5df0-b765-4b95bb1aef50'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','طريق ضيق يصل بين غرف أو أماكن.','الكلمة المطلوبة هي: ممر.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('fa9ce402-c358-515b-984d-145e2a607373'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,99,'كلمات وصور 99','expert',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"جزء مرتفع بجانب الطريق يسير عليه المشاة.","emoji":"🚶","letters":["ر","ص","ف","ي"],"answer":"رصيف","hints":["فكر في المجال الذي ينتمي إليه الشيء.","جزء مرتفع بجانب الطريق يسير عليه المشاة.","الكلمة المطلوبة هي: رصيف."],"explanation_ar":"رصيف: جزء مرتفع بجانب الطريق يسير عليه المشاة.","world_slug":"words","level_number":99}'::jsonb,'[]'::jsonb,'b0c50762addf256d295c9ae84fd2bd2499f5b38af0e7cd4b09462bb7a3f73e68' from public.game_levels where id='fa9ce402-c358-515b-984d-145e2a607373'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=99
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('fa9ce402-c358-515b-984d-145e2a607373'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','جزء مرتفع بجانب الطريق يسير عليه المشاة.','الكلمة المطلوبة هي: رصيف.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('ecc28bc6-2842-51ac-94d4-934f05a7c828'::uuid,'499681db-7271-5699-b92b-d388e40ebaaa'::uuid,100,'كلمات وصور 100','expert',7,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"word","instruction_ar":"اقرأ الوصف، ثم اضغط الحروف بالترتيب لتكوين الكلمة الصحيحة.","clue_ar":"ممر محفور تحت الأرض أو الجبل.","emoji":"🚇","letters":["ف","ق","ن"],"answer":"نفق","hints":["فكر في المجال الذي ينتمي إليه الشيء.","ممر محفور تحت الأرض أو الجبل.","الكلمة المطلوبة هي: نفق."],"explanation_ar":"نفق: ممر محفور تحت الأرض أو الجبل.","world_slug":"words","level_number":100}'::jsonb,'[]'::jsonb,'9cdd0d573103ca0ad96b7980247a5fd648349ff17d185b25d894996a0d0eabf5' from public.game_levels where id='ecc28bc6-2842-51ac-94d4-934f05a7c828'::uuid and mode_id='499681db-7271-5699-b92b-d388e40ebaaa'::uuid and level_number=100
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('ecc28bc6-2842-51ac-94d4-934f05a7c828'::uuid,'فكر في المجال الذي ينتمي إليه الشيء.','ممر محفور تحت الأرض أو الجبل.','الكلمة المطلوبة هي: نفق.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('061082c6-aa15-5e82-bc5a-bf4ad8ad5ed3'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,1,'تحدي الأشكال 1','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 90 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":3,"source_cells":[0,1,5],"rotation_steps":1,"options":[{"key":"أ","cells":[4,5,6]},{"key":"ب","cells":[2,5,7]},{"key":"ج","cells":[1,4,8]},{"key":"د","cells":[2,4,6]}],"answer":"ب","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 1 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار ب.","world_slug":"shapes","level_number":1}'::jsonb,'[]'::jsonb,'508c4f7cb469683a5002efd68ce22583d6a58103380652c28e42cfd3a4d11884' from public.game_levels where id='061082c6-aa15-5e82-bc5a-bf4ad8ad5ed3'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=1
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('061082c6-aa15-5e82-bc5a-bf4ad8ad5ed3'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('d7b9e4fa-7770-509d-b35c-640236028a0d'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,2,'تحدي الأشكال 2','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 180 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":3,"source_cells":[0,2,6],"rotation_steps":2,"options":[{"key":"أ","cells":[0,3,5]},{"key":"ب","cells":[4,7,8]},{"key":"ج","cells":[2,6,8]},{"key":"د","cells":[0,2,5]}],"answer":"ج","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 2 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار ج.","world_slug":"shapes","level_number":2}'::jsonb,'[]'::jsonb,'02b16f5895bea9ca5cbfd78bb8384d119c12a4f2ddc3b7aab6c2a1a9164e403c' from public.game_levels where id='d7b9e4fa-7770-509d-b35c-640236028a0d'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=2
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('d7b9e4fa-7770-509d-b35c-640236028a0d'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('0c3e0328-f5c6-54c4-a887-9e6c031724c8'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,3,'تحدي الأشكال 3','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 270 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":3,"source_cells":[0,1,7],"rotation_steps":3,"options":[{"key":"أ","cells":[2,5,8]},{"key":"ب","cells":[3,6,7]},{"key":"ج","cells":[4,7,8]},{"key":"د","cells":[3,5,6]}],"answer":"د","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 3 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار د.","world_slug":"shapes","level_number":3}'::jsonb,'[]'::jsonb,'9a4745a6a5f2d2ea7cf3870619aa8442748d47a16f0a7c1887b316701bac1f1e' from public.game_levels where id='0c3e0328-f5c6-54c4-a887-9e6c031724c8'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=3
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('0c3e0328-f5c6-54c4-a887-9e6c031724c8'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('3a15bde6-0769-527c-8561-23ac61b21665'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,4,'تحدي الأشكال 4','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 90 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":3,"source_cells":[0,3,6],"rotation_steps":1,"options":[{"key":"أ","cells":[0,1,2]},{"key":"ب","cells":[3,6,7]},{"key":"ج","cells":[1,6,7]},{"key":"د","cells":[4,7,8]}],"answer":"أ","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 1 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار أ.","world_slug":"shapes","level_number":4}'::jsonb,'[]'::jsonb,'5c846fead54709fb352e6d6e37ebfffd21f9b3536d6d47d918dac09206136c87' from public.game_levels where id='3a15bde6-0769-527c-8561-23ac61b21665'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=4
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('3a15bde6-0769-527c-8561-23ac61b21665'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('4c9625b1-8c55-5b13-81a7-6824291ccc28'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,5,'تحدي الأشكال 5','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 180 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":3,"source_cells":[4,6,7],"rotation_steps":2,"options":[{"key":"أ","cells":[1,7,8]},{"key":"ب","cells":[2,3,5]},{"key":"ج","cells":[0,5,8]},{"key":"د","cells":[1,2,4]}],"answer":"د","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 2 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار د.","world_slug":"shapes","level_number":5}'::jsonb,'[]'::jsonb,'1a576bc226aba39bb500b9766ede79fa5efdba6a9569edec84e7c8408d6bea3f' from public.game_levels where id='4c9625b1-8c55-5b13-81a7-6824291ccc28'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=5
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('4c9625b1-8c55-5b13-81a7-6824291ccc28'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('da51cf03-1331-59b0-bbd7-b150d699b094'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,6,'تحدي الأشكال 6','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 270 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":3,"source_cells":[1,4,8],"rotation_steps":3,"options":[{"key":"أ","cells":[2,3,4]},{"key":"ب","cells":[1,2,8]},{"key":"ج","cells":[0,4,8]},{"key":"د","cells":[0,5,7]}],"answer":"أ","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 3 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار أ.","world_slug":"shapes","level_number":6}'::jsonb,'[]'::jsonb,'4355c5d1deaec4b26aa2c2e3d15c13bcd16d4b4baf448b7e5dde393662807b02' from public.game_levels where id='da51cf03-1331-59b0-bbd7-b150d699b094'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=6
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('da51cf03-1331-59b0-bbd7-b150d699b094'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('d99ba47c-2144-591d-bc82-770de56678c1'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,7,'تحدي الأشكال 7','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 90 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":3,"source_cells":[4,5,8],"rotation_steps":1,"options":[{"key":"أ","cells":[1,2,6]},{"key":"ب","cells":[1,4,8]},{"key":"ج","cells":[1,3,7]},{"key":"د","cells":[4,6,7]}],"answer":"د","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 1 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار د.","world_slug":"shapes","level_number":7}'::jsonb,'[]'::jsonb,'aab77a64a2ebd7907777f4fb45eb82000a65b6fc5b548923853cd72efb6818ac' from public.game_levels where id='d99ba47c-2144-591d-bc82-770de56678c1'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=7
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('d99ba47c-2144-591d-bc82-770de56678c1'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('91f33acc-c4ec-5cab-ab46-dda30cf180b0'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,8,'تحدي الأشكال 8','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 180 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":3,"source_cells":[0,3,4],"rotation_steps":2,"options":[{"key":"أ","cells":[3,5,7]},{"key":"ب","cells":[2,4,6]},{"key":"ج","cells":[4,5,8]},{"key":"د","cells":[1,3,6]}],"answer":"ج","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 2 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار ج.","world_slug":"shapes","level_number":8}'::jsonb,'[]'::jsonb,'7479975492cb1beac1968b9c46e7be7ccc372a1e1b4b4e31d906f63d49e4c6b9' from public.game_levels where id='91f33acc-c4ec-5cab-ab46-dda30cf180b0'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=8
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('91f33acc-c4ec-5cab-ab46-dda30cf180b0'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('2c734e87-9de0-538e-8df4-4a08607c5c08'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,9,'تحدي الأشكال 9','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 270 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":3,"source_cells":[1,2,3],"rotation_steps":3,"options":[{"key":"أ","cells":[0,3,4]},{"key":"ب","cells":[0,7,8]},{"key":"ج","cells":[0,1,6]},{"key":"د","cells":[0,3,7]}],"answer":"د","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 3 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار د.","world_slug":"shapes","level_number":9}'::jsonb,'[]'::jsonb,'65cccd6a4c1f6876eb77a586962db0b58147bf4d779361d10fdacf8c3b824ee8' from public.game_levels where id='2c734e87-9de0-538e-8df4-4a08607c5c08'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=9
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('2c734e87-9de0-538e-8df4-4a08607c5c08'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('1278bb97-9727-56d9-8495-890ef5891edb'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,10,'تحدي الأشكال 10','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 90 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":3,"source_cells":[1,4,8],"rotation_steps":1,"options":[{"key":"أ","cells":[5,6,7]},{"key":"ب","cells":[3,5,6]},{"key":"ج","cells":[4,5,6]},{"key":"د","cells":[0,3,4]}],"answer":"ج","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 1 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار ج.","world_slug":"shapes","level_number":10}'::jsonb,'[]'::jsonb,'8a0dccba4c41a0db9206a83bb30d47353278a322ffd2e38a8da9e05b3a39868d' from public.game_levels where id='1278bb97-9727-56d9-8495-890ef5891edb'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=10
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('1278bb97-9727-56d9-8495-890ef5891edb'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('7da15156-bce4-5ada-a320-1857bbd9fbfa'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,11,'تحدي الأشكال 11','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 180 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":3,"source_cells":[0,1,3],"rotation_steps":2,"options":[{"key":"أ","cells":[6,7,8]},{"key":"ب","cells":[5,7,8]},{"key":"ج","cells":[3,4,6]},{"key":"د","cells":[0,4,7]}],"answer":"ب","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 2 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار ب.","world_slug":"shapes","level_number":11}'::jsonb,'[]'::jsonb,'32b0d9826ce006a46464030a71094a4e4d4e76732c42b25aaf30ef7ad9cbbf2a' from public.game_levels where id='7da15156-bce4-5ada-a320-1857bbd9fbfa'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=11
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('7da15156-bce4-5ada-a320-1857bbd9fbfa'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('61415d86-5c6a-5622-8edf-84097f911e12'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,12,'تحدي الأشكال 12','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 270 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":3,"source_cells":[2,3,8],"rotation_steps":3,"options":[{"key":"أ","cells":[0,2,7]},{"key":"ب","cells":[0,2,4]},{"key":"ج","cells":[4,5,7]},{"key":"د","cells":[1,2,8]}],"answer":"أ","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 3 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار أ.","world_slug":"shapes","level_number":12}'::jsonb,'[]'::jsonb,'74b5e3ec067be492aaac0a0c6d0d03a19e4ec260a905af877e957bb2062a06ad' from public.game_levels where id='61415d86-5c6a-5622-8edf-84097f911e12'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=12
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('61415d86-5c6a-5622-8edf-84097f911e12'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('0465203f-e919-5f94-8118-7790a849abe5'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,13,'تحدي الأشكال 13','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 90 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":3,"source_cells":[0,2,5],"rotation_steps":1,"options":[{"key":"أ","cells":[1,6,8]},{"key":"ب","cells":[2,7,8]},{"key":"ج","cells":[1,4,6]},{"key":"د","cells":[4,6,8]}],"answer":"ب","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 1 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار ب.","world_slug":"shapes","level_number":13}'::jsonb,'[]'::jsonb,'299d7dcb1a57c63f7b1d4c90166300cd908a71cf3a0e51a8c8c6ad1b653ba590' from public.game_levels where id='0465203f-e919-5f94-8118-7790a849abe5'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=13
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('0465203f-e919-5f94-8118-7790a849abe5'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('fbe74563-e8e6-5f7f-9bb0-991027f6db0e'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,14,'تحدي الأشكال 14','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 180 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":3,"source_cells":[2,4,7],"rotation_steps":2,"options":[{"key":"أ","cells":[1,4,5]},{"key":"ب","cells":[0,1,7]},{"key":"ج","cells":[0,2,4]},{"key":"د","cells":[1,4,6]}],"answer":"د","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 2 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار د.","world_slug":"shapes","level_number":14}'::jsonb,'[]'::jsonb,'45bb1cd10c94db9687b9a77dce4ae18a79c7b7ec4a44a103192a514125eb9322' from public.game_levels where id='fbe74563-e8e6-5f7f-9bb0-991027f6db0e'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=14
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('fbe74563-e8e6-5f7f-9bb0-991027f6db0e'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('eb3b06b4-52e7-557b-8747-7000e4e7fc27'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,15,'تحدي الأشكال 15','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 270 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":3,"source_cells":[0,5,6],"rotation_steps":3,"options":[{"key":"أ","cells":[1,6,8]},{"key":"ب","cells":[0,5,7]},{"key":"ج","cells":[2,3,6]},{"key":"د","cells":[2,7,8]}],"answer":"أ","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 3 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار أ.","world_slug":"shapes","level_number":15}'::jsonb,'[]'::jsonb,'470902b7db43ab2074860dab086edc7608792c0b681f7cbe01e905c8b24bc3b1' from public.game_levels where id='eb3b06b4-52e7-557b-8747-7000e4e7fc27'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=15
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('eb3b06b4-52e7-557b-8747-7000e4e7fc27'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('30912f1a-6274-5993-b73b-52ebfd654140'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,16,'تحدي الأشكال 16','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 90 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":3,"source_cells":[4,5,7],"rotation_steps":1,"options":[{"key":"أ","cells":[1,7,8]},{"key":"ب","cells":[0,5,6]},{"key":"ج","cells":[3,4,7]},{"key":"د","cells":[2,5,8]}],"answer":"ج","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 1 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار ج.","world_slug":"shapes","level_number":16}'::jsonb,'[]'::jsonb,'09d8f3b5617890314f46166b2d0ed056cf7c0dc624881a9e5fd61ef6cb27f1cf' from public.game_levels where id='30912f1a-6274-5993-b73b-52ebfd654140'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=16
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('30912f1a-6274-5993-b73b-52ebfd654140'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('e0d3e842-e9d1-57bd-8095-3d4e3a398dea'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,17,'تحدي الأشكال 17','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 180 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":3,"source_cells":[3,6,7],"rotation_steps":2,"options":[{"key":"أ","cells":[0,5,8]},{"key":"ب","cells":[1,2,5]},{"key":"ج","cells":[0,4,8]},{"key":"د","cells":[0,3,4]}],"answer":"ب","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 2 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار ب.","world_slug":"shapes","level_number":17}'::jsonb,'[]'::jsonb,'17c0516b59376dfabab8aed223bccae9646bdc5c2a376a4474934d2a685f1065' from public.game_levels where id='e0d3e842-e9d1-57bd-8095-3d4e3a398dea'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=17
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('e0d3e842-e9d1-57bd-8095-3d4e3a398dea'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('5653c6e3-0d72-5220-ad3e-12e64c05197b'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,18,'تحدي الأشكال 18','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 270 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":3,"source_cells":[5,6,8],"rotation_steps":3,"options":[{"key":"أ","cells":[1,2,8]},{"key":"ب","cells":[1,5,6]},{"key":"ج","cells":[1,2,3]},{"key":"د","cells":[2,5,8]}],"answer":"أ","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 3 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار أ.","world_slug":"shapes","level_number":18}'::jsonb,'[]'::jsonb,'d94570463566a83f849b61e4964efb107b3b626a6488730eb8314d8bb1ba8de6' from public.game_levels where id='5653c6e3-0d72-5220-ad3e-12e64c05197b'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=18
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('5653c6e3-0d72-5220-ad3e-12e64c05197b'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('c85c428b-9532-56ac-a239-db4e60822eba'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,19,'تحدي الأشكال 19','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 90 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":3,"source_cells":[2,3,5],"rotation_steps":1,"options":[{"key":"أ","cells":[1,7,8]},{"key":"ب","cells":[0,7,8]},{"key":"ج","cells":[1,2,8]},{"key":"د","cells":[0,1,7]}],"answer":"أ","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 1 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار أ.","world_slug":"shapes","level_number":19}'::jsonb,'[]'::jsonb,'1ebfb35924ac178923ed32b63d7bb133e0cd8a166ae4c6cf541d6afc7d43c135' from public.game_levels where id='c85c428b-9532-56ac-a239-db4e60822eba'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=19
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('c85c428b-9532-56ac-a239-db4e60822eba'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('8ab8c383-2d58-5174-a330-629115eb6a03'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,20,'تحدي الأشكال 20','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 180 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":3,"source_cells":[1,4,6],"rotation_steps":2,"options":[{"key":"أ","cells":[1,3,6]},{"key":"ب","cells":[1,4,5]},{"key":"ج","cells":[0,1,7]},{"key":"د","cells":[2,4,7]}],"answer":"د","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 2 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار د.","world_slug":"shapes","level_number":20}'::jsonb,'[]'::jsonb,'ed7223e775be7f62c67bd3afae3de2367a3e47ee99bead2f0bc5758cc6c21760' from public.game_levels where id='8ab8c383-2d58-5174-a330-629115eb6a03'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=20
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('8ab8c383-2d58-5174-a330-629115eb6a03'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('0f3b7ad1-050f-5c37-a46c-3e00a2385bd5'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,21,'تحدي الأشكال 21','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 270 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":3,"source_cells":[0,5,6,7],"rotation_steps":3,"options":[{"key":"أ","cells":[1,2,3,6]},{"key":"ب","cells":[3,4,5,6]},{"key":"ج","cells":[1,5,6,8]},{"key":"د","cells":[0,3,7,8]}],"answer":"ج","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 3 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار ج.","world_slug":"shapes","level_number":21}'::jsonb,'[]'::jsonb,'cac3397763e920397ea644e54600fc8db9a73b6c721388a4a5609bfcf2be84fe' from public.game_levels where id='0f3b7ad1-050f-5c37-a46c-3e00a2385bd5'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=21
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('0f3b7ad1-050f-5c37-a46c-3e00a2385bd5'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('5902a07c-1e2c-503c-a7c5-74ef295eda1e'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,22,'تحدي الأشكال 22','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 90 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":3,"source_cells":[1,5,6,7],"rotation_steps":1,"options":[{"key":"أ","cells":[0,1,4,8]},{"key":"ب","cells":[0,3,5,7]},{"key":"ج","cells":[5,6,7,8]},{"key":"د","cells":[2,5,6,8]}],"answer":"ب","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 1 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار ب.","world_slug":"shapes","level_number":22}'::jsonb,'[]'::jsonb,'9b574a99ab7c29a27f41f85c80f95ee5d1aac2cbfc0a172873597e85c6e13d88' from public.game_levels where id='5902a07c-1e2c-503c-a7c5-74ef295eda1e'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=22
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('5902a07c-1e2c-503c-a7c5-74ef295eda1e'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('fb9faef6-61e3-5f0a-91bd-6ad5e16f06e1'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,23,'تحدي الأشكال 23','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 180 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":3,"source_cells":[2,3,5,7],"rotation_steps":2,"options":[{"key":"أ","cells":[2,3,4,8]},{"key":"ب","cells":[1,2,4,8]},{"key":"ج","cells":[0,2,4,6]},{"key":"د","cells":[1,3,5,6]}],"answer":"د","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 2 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار د.","world_slug":"shapes","level_number":23}'::jsonb,'[]'::jsonb,'cef403587615ba9d770cd71e5cdb3b07c59ea90ab77476df04b1c9b29744c3fb' from public.game_levels where id='fb9faef6-61e3-5f0a-91bd-6ad5e16f06e1'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=23
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('fb9faef6-61e3-5f0a-91bd-6ad5e16f06e1'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('41c2ce8b-724d-5d34-912d-da26d3321f57'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,24,'تحدي الأشكال 24','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 270 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":3,"source_cells":[1,5,6,8],"rotation_steps":3,"options":[{"key":"أ","cells":[3,5,6,8]},{"key":"ب","cells":[0,3,5,8]},{"key":"ج","cells":[1,2,3,8]},{"key":"د","cells":[2,3,5,8]}],"answer":"ج","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 3 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار ج.","world_slug":"shapes","level_number":24}'::jsonb,'[]'::jsonb,'5d29f55a31bb0074dcfb88199c12dd7ba6581b31fddbe47e6d0678ef781288b5' from public.game_levels where id='41c2ce8b-724d-5d34-912d-da26d3321f57'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=24
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('41c2ce8b-724d-5d34-912d-da26d3321f57'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('23f397ce-57ba-58d4-b226-272de9031359'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,25,'تحدي الأشكال 25','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 90 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":3,"source_cells":[1,2,4,8],"rotation_steps":1,"options":[{"key":"أ","cells":[4,5,6,8]},{"key":"ب","cells":[4,5,6,7]},{"key":"ج","cells":[0,3,4,6]},{"key":"د","cells":[0,2,6,7]}],"answer":"أ","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 1 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار أ.","world_slug":"shapes","level_number":25}'::jsonb,'[]'::jsonb,'812a98393e4d3e6d7d7838f71507e0cc549475b29adc4d3ef73fbd9cad35f97f' from public.game_levels where id='23f397ce-57ba-58d4-b226-272de9031359'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=25
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('23f397ce-57ba-58d4-b226-272de9031359'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('8e01a2ff-ee4d-5bf2-970c-6519373c5fbf'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,26,'تحدي الأشكال 26','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 180 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":3,"source_cells":[0,4,5,7],"rotation_steps":2,"options":[{"key":"أ","cells":[0,3,6,8]},{"key":"ب","cells":[1,2,6,8]},{"key":"ج","cells":[1,2,3,4]},{"key":"د","cells":[1,3,4,8]}],"answer":"د","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 2 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار د.","world_slug":"shapes","level_number":26}'::jsonb,'[]'::jsonb,'c21146a08a0ec1fce90b9b5a0020ee44b8fb1eeb912340caff9bd5a9b996a9b0' from public.game_levels where id='8e01a2ff-ee4d-5bf2-970c-6519373c5fbf'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=26
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('8e01a2ff-ee4d-5bf2-970c-6519373c5fbf'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('a12891b6-9e6f-5f73-9620-85dd24e7a72c'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,27,'تحدي الأشكال 27','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 270 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":3,"source_cells":[0,1,4,5],"rotation_steps":3,"options":[{"key":"أ","cells":[0,3,4,6]},{"key":"ب","cells":[1,2,3,5]},{"key":"ج","cells":[0,1,4,7]},{"key":"د","cells":[1,3,4,6]}],"answer":"د","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 3 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار د.","world_slug":"shapes","level_number":27}'::jsonb,'[]'::jsonb,'0da6b8ac4467700165ef45051c34b4b66e938ea9f84045683b8fb71f322523b2' from public.game_levels where id='a12891b6-9e6f-5f73-9620-85dd24e7a72c'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=27
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('a12891b6-9e6f-5f73-9620-85dd24e7a72c'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('0700ec35-e97f-589a-a6a8-6c81d6a4ba3e'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,28,'تحدي الأشكال 28','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 90 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":3,"source_cells":[3,4,5,7],"rotation_steps":1,"options":[{"key":"أ","cells":[0,2,5,8]},{"key":"ب","cells":[1,3,4,7]},{"key":"ج","cells":[0,2,6,7]},{"key":"د","cells":[0,1,4,8]}],"answer":"ب","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 1 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار ب.","world_slug":"shapes","level_number":28}'::jsonb,'[]'::jsonb,'1e9255c1dff3092264a535f8aedf438c798dfc6fe9591a0485d331871070fbe3' from public.game_levels where id='0700ec35-e97f-589a-a6a8-6c81d6a4ba3e'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=28
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('0700ec35-e97f-589a-a6a8-6c81d6a4ba3e'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('1201ce73-f4ab-589a-9237-256a2519238d'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,29,'تحدي الأشكال 29','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 180 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":3,"source_cells":[0,5,6,8],"rotation_steps":2,"options":[{"key":"أ","cells":[0,2,3,5]},{"key":"ب","cells":[4,5,6,8]},{"key":"ج","cells":[0,2,3,8]},{"key":"د","cells":[0,2,6,7]}],"answer":"ج","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 2 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار ج.","world_slug":"shapes","level_number":29}'::jsonb,'[]'::jsonb,'05e538c878ebb8844632e1c3f8f2274d5a8c5bc5bd244c6e3375f643b1eab232' from public.game_levels where id='1201ce73-f4ab-589a-9237-256a2519238d'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=29
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('1201ce73-f4ab-589a-9237-256a2519238d'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('2d5cf42f-3141-5630-8d2d-9a9ce67b0d16'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,30,'تحدي الأشكال 30','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 270 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":3,"source_cells":[0,1,4,5],"rotation_steps":3,"options":[{"key":"أ","cells":[2,3,4,5]},{"key":"ب","cells":[1,4,5,6]},{"key":"ج","cells":[1,2,4,5]},{"key":"د","cells":[1,3,4,6]}],"answer":"د","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 3 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار د.","world_slug":"shapes","level_number":30}'::jsonb,'[]'::jsonb,'92874b02ebed5c51c07c3c266243ad24d56c28b6f4e345aae5796063e4378e16' from public.game_levels where id='2d5cf42f-3141-5630-8d2d-9a9ce67b0d16'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=30
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('2d5cf42f-3141-5630-8d2d-9a9ce67b0d16'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('1dfd0f92-17d9-5f9a-84ab-29f22907afb9'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,31,'تحدي الأشكال 31','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 90 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":3,"source_cells":[1,2,5,6],"rotation_steps":1,"options":[{"key":"أ","cells":[3,4,5,8]},{"key":"ب","cells":[1,4,5,8]},{"key":"ج","cells":[0,5,7,8]},{"key":"د","cells":[0,1,3,4]}],"answer":"ج","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 1 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار ج.","world_slug":"shapes","level_number":31}'::jsonb,'[]'::jsonb,'d68898a9f51c730ad9e9b1a13586270948ceaf240d759fd830c44ec37712ab5b' from public.game_levels where id='1dfd0f92-17d9-5f9a-84ab-29f22907afb9'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=31
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('1dfd0f92-17d9-5f9a-84ab-29f22907afb9'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('179bc0f1-0269-5f8e-9743-fa15da127276'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,32,'تحدي الأشكال 32','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 180 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":3,"source_cells":[1,3,4,8],"rotation_steps":2,"options":[{"key":"أ","cells":[1,2,7,8]},{"key":"ب","cells":[0,4,5,7]},{"key":"ج","cells":[4,5,6,7]},{"key":"د","cells":[0,2,3,5]}],"answer":"ب","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 2 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار ب.","world_slug":"shapes","level_number":32}'::jsonb,'[]'::jsonb,'927f866af62dde39485d125968cedde304b8d724a793131096a28c828de51495' from public.game_levels where id='179bc0f1-0269-5f8e-9743-fa15da127276'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=32
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('179bc0f1-0269-5f8e-9743-fa15da127276'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('f810c2c9-ac61-5f1f-857b-9a3cc0dc32dc'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,33,'تحدي الأشكال 33','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 270 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":3,"source_cells":[0,4,5,6],"rotation_steps":3,"options":[{"key":"أ","cells":[1,4,6,8]},{"key":"ب","cells":[1,2,6,8]},{"key":"ج","cells":[2,6,7,8]},{"key":"د","cells":[4,5,6,8]}],"answer":"أ","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 3 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار أ.","world_slug":"shapes","level_number":33}'::jsonb,'[]'::jsonb,'2a9d2926ce3aad6ab33d49db16546267e437d0923608560371d058b8dfb6ca6a' from public.game_levels where id='f810c2c9-ac61-5f1f-857b-9a3cc0dc32dc'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=33
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('f810c2c9-ac61-5f1f-857b-9a3cc0dc32dc'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('d8830d8f-1d24-5896-8907-b0f301d7ef61'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,34,'تحدي الأشكال 34','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 90 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":3,"source_cells":[0,5,6,7],"rotation_steps":1,"options":[{"key":"أ","cells":[1,4,5,7]},{"key":"ب","cells":[0,2,3,7]},{"key":"ج","cells":[0,3,5,7]},{"key":"د","cells":[0,4,7,8]}],"answer":"ب","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 1 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار ب.","world_slug":"shapes","level_number":34}'::jsonb,'[]'::jsonb,'506fd7cd999fe04307b518df125bb87de50452717235be34e4144e2db388870d' from public.game_levels where id='d8830d8f-1d24-5896-8907-b0f301d7ef61'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=34
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('d8830d8f-1d24-5896-8907-b0f301d7ef61'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('f450e5a7-d143-520c-94a8-f647bf16ec26'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,35,'تحدي الأشكال 35','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 180 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":3,"source_cells":[1,2,7,8],"rotation_steps":2,"options":[{"key":"أ","cells":[0,3,4,7]},{"key":"ب","cells":[0,1,6,7]},{"key":"ج","cells":[1,4,6,7]},{"key":"د","cells":[0,2,5,6]}],"answer":"ب","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 2 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار ب.","world_slug":"shapes","level_number":35}'::jsonb,'[]'::jsonb,'a78dbca6ddf93d06d6bddddd33359d6d23bd86cd6b794e821618ce8657903d34' from public.game_levels where id='f450e5a7-d143-520c-94a8-f647bf16ec26'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=35
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('f450e5a7-d143-520c-94a8-f647bf16ec26'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('258c55c4-5f8b-5966-886a-1e404bf17c82'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,36,'تحدي الأشكال 36','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 270 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":3,"source_cells":[0,3,6,8],"rotation_steps":3,"options":[{"key":"أ","cells":[2,3,4,7]},{"key":"ب","cells":[2,6,7,8]},{"key":"ج","cells":[1,2,5,8]},{"key":"د","cells":[0,2,3,6]}],"answer":"ب","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 3 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار ب.","world_slug":"shapes","level_number":36}'::jsonb,'[]'::jsonb,'6f6d4e9126d0a12a900319140955e26995915f83736bba8020ab7dbe4f90378e' from public.game_levels where id='258c55c4-5f8b-5966-886a-1e404bf17c82'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=36
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('258c55c4-5f8b-5966-886a-1e404bf17c82'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('588702b4-3d33-58e2-b982-5737d23f21b1'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,37,'تحدي الأشكال 37','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 90 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":3,"source_cells":[0,2,5,8],"rotation_steps":1,"options":[{"key":"أ","cells":[1,3,6,7]},{"key":"ب","cells":[2,6,7,8]},{"key":"ج","cells":[1,2,5,7]},{"key":"د","cells":[0,1,5,7]}],"answer":"ب","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 1 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار ب.","world_slug":"shapes","level_number":37}'::jsonb,'[]'::jsonb,'7993821a3c239addcb6afb2f9c039d6d9af4c38a6502d1381841a2f104c923a6' from public.game_levels where id='588702b4-3d33-58e2-b982-5737d23f21b1'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=37
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('588702b4-3d33-58e2-b982-5737d23f21b1'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('d43ce394-9795-51b9-98e8-cda2365126ee'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,38,'تحدي الأشكال 38','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 180 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":3,"source_cells":[2,4,6,7],"rotation_steps":2,"options":[{"key":"أ","cells":[0,2,7,8]},{"key":"ب","cells":[1,2,4,6]},{"key":"ج","cells":[1,3,6,8]},{"key":"د","cells":[0,5,6,7]}],"answer":"ب","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 2 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار ب.","world_slug":"shapes","level_number":38}'::jsonb,'[]'::jsonb,'3aa1ebddd3f767f034b112931f1fe8db1a8d28effc47312946f03fd8c66f4999' from public.game_levels where id='d43ce394-9795-51b9-98e8-cda2365126ee'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=38
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('d43ce394-9795-51b9-98e8-cda2365126ee'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('6649c284-3803-5af1-ac0c-b1b3e9f73cda'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,39,'تحدي الأشكال 39','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 270 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":3,"source_cells":[1,4,5,7],"rotation_steps":3,"options":[{"key":"أ","cells":[0,2,3,8]},{"key":"ب","cells":[1,2,3,4]},{"key":"ج","cells":[1,3,4,5]},{"key":"د","cells":[0,3,7,8]}],"answer":"ج","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 3 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار ج.","world_slug":"shapes","level_number":39}'::jsonb,'[]'::jsonb,'6bb8c79856c45f92471cd688b6b8ae2c31012a5f0f6cd540032fee5b0ce585cc' from public.game_levels where id='6649c284-3803-5af1-ac0c-b1b3e9f73cda'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=39
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('6649c284-3803-5af1-ac0c-b1b3e9f73cda'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('eb383e07-7e6b-5e9b-9e2f-491b9c0c5c47'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,40,'تحدي الأشكال 40','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 90 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":3,"source_cells":[1,2,3,7],"rotation_steps":1,"options":[{"key":"أ","cells":[3,5,6,7]},{"key":"ب","cells":[3,4,7,8]},{"key":"ج","cells":[1,3,5,8]},{"key":"د","cells":[0,2,6,8]}],"answer":"ج","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 1 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار ج.","world_slug":"shapes","level_number":40}'::jsonb,'[]'::jsonb,'aa9e40a861a17c22ba5bd5ee4611f920558d7a43c2ee6c59d5762960d4de803b' from public.game_levels where id='eb383e07-7e6b-5e9b-9e2f-491b9c0c5c47'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=40
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('eb383e07-7e6b-5e9b-9e2f-491b9c0c5c47'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('d6634cd7-8525-599c-b926-b5dd60e47a8a'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,41,'تحدي الأشكال 41','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 180 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":3,"source_cells":[1,2,3,4,6],"rotation_steps":2,"options":[{"key":"أ","cells":[1,2,3,5,6]},{"key":"ب","cells":[2,3,4,6,8]},{"key":"ج","cells":[1,2,3,4,8]},{"key":"د","cells":[2,4,5,6,7]}],"answer":"د","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 2 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار د.","world_slug":"shapes","level_number":41}'::jsonb,'[]'::jsonb,'458ee054bf23531797a57a21f7c605852bd7abf2e301f357ec18a82185f65d98' from public.game_levels where id='d6634cd7-8525-599c-b926-b5dd60e47a8a'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=41
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('d6634cd7-8525-599c-b926-b5dd60e47a8a'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('9c7f8788-3b3b-535f-9c1e-eb152ee6ab5d'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,42,'تحدي الأشكال 42','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 270 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":3,"source_cells":[2,3,4,5,6],"rotation_steps":3,"options":[{"key":"أ","cells":[0,1,5,6,7]},{"key":"ب","cells":[0,1,4,7,8]},{"key":"ج","cells":[0,1,3,4,8]},{"key":"د","cells":[0,1,2,5,8]}],"answer":"ب","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 3 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار ب.","world_slug":"shapes","level_number":42}'::jsonb,'[]'::jsonb,'1bc3528afdd0cc507d033f4b43d57cb6dd18ba12da831ee49200b2a51c6e40e6' from public.game_levels where id='9c7f8788-3b3b-535f-9c1e-eb152ee6ab5d'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=42
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('9c7f8788-3b3b-535f-9c1e-eb152ee6ab5d'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('14115071-c4ce-50bf-b20e-70e314917fe8'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,43,'تحدي الأشكال 43','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 90 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":3,"source_cells":[2,4,5,6,7],"rotation_steps":1,"options":[{"key":"أ","cells":[0,3,4,7,8]},{"key":"ب","cells":[2,3,4,6,7]},{"key":"ج","cells":[0,1,2,3,7]},{"key":"د","cells":[2,3,6,7,8]}],"answer":"أ","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 1 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار أ.","world_slug":"shapes","level_number":43}'::jsonb,'[]'::jsonb,'890fc653ba83fd798d005bf58be90317599aa4845b75d550a2d4f0dd455d92a8' from public.game_levels where id='14115071-c4ce-50bf-b20e-70e314917fe8'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=43
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('14115071-c4ce-50bf-b20e-70e314917fe8'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('2045785d-0e6f-50d6-af0c-e070ce6cb5d6'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,44,'تحدي الأشكال 44','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 180 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":3,"source_cells":[0,1,2,3,4],"rotation_steps":2,"options":[{"key":"أ","cells":[2,3,4,5,6]},{"key":"ب","cells":[4,5,6,7,8]},{"key":"ج","cells":[1,3,4,6,8]},{"key":"د","cells":[0,2,3,7,8]}],"answer":"ب","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 2 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار ب.","world_slug":"shapes","level_number":44}'::jsonb,'[]'::jsonb,'c9dc88d82c02f0c333091630e0b7fe3c72716693bc4fca067e72b4bc6031a01e' from public.game_levels where id='2045785d-0e6f-50d6-af0c-e070ce6cb5d6'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=44
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('2045785d-0e6f-50d6-af0c-e070ce6cb5d6'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('4fdd8f44-2ffe-5b86-a8c7-cc99da3c2798'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,45,'تحدي الأشكال 45','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 270 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":3,"source_cells":[0,2,3,5,6],"rotation_steps":3,"options":[{"key":"أ","cells":[0,3,4,7,8]},{"key":"ب","cells":[0,1,6,7,8]},{"key":"ج","cells":[0,1,2,6,7]},{"key":"د","cells":[0,4,5,7,8]}],"answer":"ب","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 3 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار ب.","world_slug":"shapes","level_number":45}'::jsonb,'[]'::jsonb,'bc1525cac0bf1a81895775a36387ddfba2abc77896da21ca5bd5bb1d1b16b63a' from public.game_levels where id='4fdd8f44-2ffe-5b86-a8c7-cc99da3c2798'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=45
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('4fdd8f44-2ffe-5b86-a8c7-cc99da3c2798'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('88e2eac6-5011-5ee8-a54d-be517fd4a22d'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,46,'تحدي الأشكال 46','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 90 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":3,"source_cells":[0,2,6,7,8],"rotation_steps":1,"options":[{"key":"أ","cells":[0,2,4,7,8]},{"key":"ب","cells":[0,1,4,5,6]},{"key":"ج","cells":[0,2,3,6,8]},{"key":"د","cells":[0,2,4,6,8]}],"answer":"ج","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 1 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار ج.","world_slug":"shapes","level_number":46}'::jsonb,'[]'::jsonb,'8b4fd899c8d91371f08aa3357bf9a2c1c7be1deaa1c071bcd73176c330eedfec' from public.game_levels where id='88e2eac6-5011-5ee8-a54d-be517fd4a22d'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=46
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('88e2eac6-5011-5ee8-a54d-be517fd4a22d'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('33c9cdf3-a93e-56eb-80a7-dd386aeffae7'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,47,'تحدي الأشكال 47','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 180 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":3,"source_cells":[0,1,4,6,8],"rotation_steps":2,"options":[{"key":"أ","cells":[0,2,4,7,8]},{"key":"ب","cells":[0,2,4,5,6]},{"key":"ج","cells":[0,1,2,6,7]},{"key":"د","cells":[1,3,4,5,7]}],"answer":"أ","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 2 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار أ.","world_slug":"shapes","level_number":47}'::jsonb,'[]'::jsonb,'6237bd54b35b8955bfaa285b96ba38c0fff890592b14220de0e555607d8ff0a8' from public.game_levels where id='33c9cdf3-a93e-56eb-80a7-dd386aeffae7'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=47
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('33c9cdf3-a93e-56eb-80a7-dd386aeffae7'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('daa908f1-64de-5609-9276-41e783e8b7c6'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,48,'تحدي الأشكال 48','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 270 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":3,"source_cells":[0,1,3,6,8],"rotation_steps":3,"options":[{"key":"أ","cells":[2,3,6,7,8]},{"key":"ب","cells":[1,2,3,5,6]},{"key":"ج","cells":[0,3,5,6,8]},{"key":"د","cells":[2,4,5,7,8]}],"answer":"أ","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 3 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار أ.","world_slug":"shapes","level_number":48}'::jsonb,'[]'::jsonb,'ea30d874acf02b72b27f2f218daa15bf851d8907d2e979a8bdf57d0659421926' from public.game_levels where id='daa908f1-64de-5609-9276-41e783e8b7c6'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=48
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('daa908f1-64de-5609-9276-41e783e8b7c6'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('9aa7d2f5-8e25-5209-bd21-0261744f6d68'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,49,'تحدي الأشكال 49','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 90 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":3,"source_cells":[0,1,4,6,8],"rotation_steps":1,"options":[{"key":"أ","cells":[0,2,4,5,6]},{"key":"ب","cells":[0,1,3,4,8]},{"key":"ج","cells":[0,2,3,5,8]},{"key":"د","cells":[0,1,2,3,4]}],"answer":"أ","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 1 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار أ.","world_slug":"shapes","level_number":49}'::jsonb,'[]'::jsonb,'88653861483967f6ee104f9f37867ff60b4e13d7c68903fe6c3429aef6b03f72' from public.game_levels where id='9aa7d2f5-8e25-5209-bd21-0261744f6d68'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=49
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('9aa7d2f5-8e25-5209-bd21-0261744f6d68'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('63e681f9-c529-59ae-9348-4bd82ea362e2'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,50,'تحدي الأشكال 50','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 180 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":3,"source_cells":[0,1,2,5,8],"rotation_steps":2,"options":[{"key":"أ","cells":[0,1,3,4,7]},{"key":"ب","cells":[0,3,6,7,8]},{"key":"ج","cells":[1,2,3,4,5]},{"key":"د","cells":[0,1,5,6,8]}],"answer":"ب","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 2 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار ب.","world_slug":"shapes","level_number":50}'::jsonb,'[]'::jsonb,'d586c6465e21083985fea5f2cbf79dd50820f07ab352901ce9b321b6c862b98b' from public.game_levels where id='63e681f9-c529-59ae-9348-4bd82ea362e2'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=50
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('63e681f9-c529-59ae-9348-4bd82ea362e2'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('a62953c2-5fd9-5623-a772-3a7ed6465508'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,51,'تحدي الأشكال 51','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 270 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":4,"source_cells":[0,11,12,13,15],"rotation_steps":3,"options":[{"key":"أ","cells":[2,8,11,12,13]},{"key":"ب","cells":[0,1,4,8,10]},{"key":"ج","cells":[5,6,8,11,14]},{"key":"د","cells":[2,3,11,12,15]}],"answer":"د","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 3 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار د.","world_slug":"shapes","level_number":51}'::jsonb,'[]'::jsonb,'f73863b7cd511a30feb51b2345683ec1ba29edc3c8f02941a16ea4f7a9d11871' from public.game_levels where id='a62953c2-5fd9-5623-a772-3a7ed6465508'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=51
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('a62953c2-5fd9-5623-a772-3a7ed6465508'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('a62d3a9b-4651-51a3-bc86-ed213d9c26df'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,52,'تحدي الأشكال 52','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 90 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":4,"source_cells":[4,5,12,13,15],"rotation_steps":1,"options":[{"key":"أ","cells":[1,4,8,13,14]},{"key":"ب","cells":[0,2,4,6,12]},{"key":"ج","cells":[1,5,6,9,11]},{"key":"د","cells":[0,4,5,12,14]}],"answer":"ب","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 1 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار ب.","world_slug":"shapes","level_number":52}'::jsonb,'[]'::jsonb,'c6a09ebc9871e46ffb5636fb16dbc270a6e5688629beadaa484d6d013c61d8bb' from public.game_levels where id='a62d3a9b-4651-51a3-bc86-ed213d9c26df'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=52
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('a62d3a9b-4651-51a3-bc86-ed213d9c26df'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('33c24c95-efe1-522a-b7b1-95396f9c06d9'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,53,'تحدي الأشكال 53','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 180 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":4,"source_cells":[0,1,5,9,15],"rotation_steps":2,"options":[{"key":"أ","cells":[0,1,7,8,15]},{"key":"ب","cells":[3,6,7,13,14]},{"key":"ج","cells":[0,6,10,14,15]},{"key":"د","cells":[0,3,8,9,12]}],"answer":"ج","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 2 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار ج.","world_slug":"shapes","level_number":53}'::jsonb,'[]'::jsonb,'ae6279c83dd1318079e7457c1bbce635b3ad8ca75e5e8086a2b676e7d89d18bf' from public.game_levels where id='33c24c95-efe1-522a-b7b1-95396f9c06d9'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=53
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('33c24c95-efe1-522a-b7b1-95396f9c06d9'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('4498064f-f541-5c92-a062-0c18e42dc5fa'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,54,'تحدي الأشكال 54','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 270 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":4,"source_cells":[0,4,6,8,9],"rotation_steps":3,"options":[{"key":"أ","cells":[4,7,10,14,15]},{"key":"ب","cells":[5,10,12,13,14]},{"key":"ج","cells":[5,6,9,11,12]},{"key":"د","cells":[3,7,12,13,14]}],"answer":"ب","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 3 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار ب.","world_slug":"shapes","level_number":54}'::jsonb,'[]'::jsonb,'79bb8d7f0cc7d4a55ca8dd648ec136815a0015659f7c3bbd73c893095ab28b0c' from public.game_levels where id='4498064f-f541-5c92-a062-0c18e42dc5fa'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=54
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('4498064f-f541-5c92-a062-0c18e42dc5fa'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('4a58b1de-151f-5d4c-b163-dd7848060d87'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,55,'تحدي الأشكال 55','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 90 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":4,"source_cells":[1,4,5,6,12],"rotation_steps":1,"options":[{"key":"أ","cells":[0,2,5,8,9]},{"key":"ب","cells":[4,9,13,14,15]},{"key":"ج","cells":[0,2,6,7,10]},{"key":"د","cells":[2,3,8,13,15]}],"answer":"ج","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 1 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار ج.","world_slug":"shapes","level_number":55}'::jsonb,'[]'::jsonb,'7ba706904064efbad209983ae23749b7f60c4bfb9fea5775035a258aaf2e8941' from public.game_levels where id='4a58b1de-151f-5d4c-b163-dd7848060d87'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=55
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('4a58b1de-151f-5d4c-b163-dd7848060d87'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('6c3658eb-b2a2-5ebe-bae6-4bdd46e9e331'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,56,'تحدي الأشكال 56','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 180 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":4,"source_cells":[2,3,6,12,15],"rotation_steps":2,"options":[{"key":"أ","cells":[2,6,7,11,13]},{"key":"ب","cells":[4,6,10,11,13]},{"key":"ج","cells":[0,3,9,12,13]},{"key":"د","cells":[1,5,6,12,14]}],"answer":"ج","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 2 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار ج.","world_slug":"shapes","level_number":56}'::jsonb,'[]'::jsonb,'ffd721d258716c5c9b1a835eb4f9abb1d754c66ef6c406facdd0e194221ac57a' from public.game_levels where id='6c3658eb-b2a2-5ebe-bae6-4bdd46e9e331'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=56
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('6c3658eb-b2a2-5ebe-bae6-4bdd46e9e331'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('e369eec5-046b-5f0f-bfa7-2ec5e66980f0'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,57,'تحدي الأشكال 57','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 270 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":4,"source_cells":[2,3,4,7,12],"rotation_steps":3,"options":[{"key":"أ","cells":[0,3,4,8,10]},{"key":"ب","cells":[1,3,7,10,13]},{"key":"ج","cells":[0,1,4,13,15]},{"key":"د","cells":[1,2,5,14,15]}],"answer":"ج","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 3 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار ج.","world_slug":"shapes","level_number":57}'::jsonb,'[]'::jsonb,'a444c70438337f95a3bb5bebf27c04b039a17bbab18b2264719d09b33ccda600' from public.game_levels where id='e369eec5-046b-5f0f-bfa7-2ec5e66980f0'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=57
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('e369eec5-046b-5f0f-bfa7-2ec5e66980f0'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('c5d1b544-05e0-5a12-95a7-21e11c7e96de'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,58,'تحدي الأشكال 58','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 90 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":4,"source_cells":[0,1,2,4,7],"rotation_steps":1,"options":[{"key":"أ","cells":[0,6,8,10,13]},{"key":"ب","cells":[3,7,12,14,15]},{"key":"ج","cells":[3,5,10,11,14]},{"key":"د","cells":[2,3,7,11,14]}],"answer":"د","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 1 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار د.","world_slug":"shapes","level_number":58}'::jsonb,'[]'::jsonb,'9e839b20b2b0d0e94a2f9f0a42e2e24e2d1a98193eb58f31e709b2cc5db7db1a' from public.game_levels where id='c5d1b544-05e0-5a12-95a7-21e11c7e96de'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=58
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('c5d1b544-05e0-5a12-95a7-21e11c7e96de'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('f5712eb3-f7ac-50f8-ac9a-12f115629a1c'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,59,'تحدي الأشكال 59','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 180 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":4,"source_cells":[1,6,8,11,14],"rotation_steps":2,"options":[{"key":"أ","cells":[1,2,3,8,9]},{"key":"ب","cells":[3,4,6,10,13]},{"key":"ج","cells":[1,4,7,9,14]},{"key":"د","cells":[3,4,7,8,11]}],"answer":"ج","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 2 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار ج.","world_slug":"shapes","level_number":59}'::jsonb,'[]'::jsonb,'46db5636894a0a2790db74dc4169293645631d7eefeabbfa79442019789d2ee8' from public.game_levels where id='f5712eb3-f7ac-50f8-ac9a-12f115629a1c'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=59
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('f5712eb3-f7ac-50f8-ac9a-12f115629a1c'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('6d3606ca-6df6-57cd-a148-d457a8ee5ef0'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,60,'تحدي الأشكال 60','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 270 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":4,"source_cells":[1,3,5,10,14],"rotation_steps":3,"options":[{"key":"أ","cells":[0,6,9,11,14]},{"key":"ب","cells":[6,8,9,10,12]},{"key":"ج","cells":[0,6,7,8,9]},{"key":"د","cells":[0,1,8,9,13]}],"answer":"ج","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 3 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار ج.","world_slug":"shapes","level_number":60}'::jsonb,'[]'::jsonb,'1392fdd009bbb39ce06b622b810ad27e17470bc9dbddce298d530825fe4471da' from public.game_levels where id='6d3606ca-6df6-57cd-a148-d457a8ee5ef0'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=60
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('6d3606ca-6df6-57cd-a148-d457a8ee5ef0'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('226c3948-f36e-5744-9ba8-113f29902e87'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,61,'تحدي الأشكال 61','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 90 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":4,"source_cells":[1,2,8,9,12,13],"rotation_steps":1,"options":[{"key":"أ","cells":[0,2,5,12,14,15]},{"key":"ب","cells":[0,1,4,5,7,11]},{"key":"ج","cells":[3,4,6,11,12,15]},{"key":"د","cells":[3,4,5,6,9,13]}],"answer":"ب","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 1 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار ب.","world_slug":"shapes","level_number":61}'::jsonb,'[]'::jsonb,'0641f8d08e0314d1ee3c50a83c15ecd3c2e004f6ec7cbd6ec8abdeeeee851e31' from public.game_levels where id='226c3948-f36e-5744-9ba8-113f29902e87'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=61
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('226c3948-f36e-5744-9ba8-113f29902e87'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('6767d772-c00c-5330-87f3-9aa361f0985d'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,62,'تحدي الأشكال 62','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 180 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":4,"source_cells":[3,7,8,11,13,15],"rotation_steps":2,"options":[{"key":"أ","cells":[0,2,4,7,8,12]},{"key":"ب","cells":[4,5,9,10,11,14]},{"key":"ج","cells":[0,2,3,7,13,14]},{"key":"د","cells":[1,3,4,8,9,10]}],"answer":"أ","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 2 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار أ.","world_slug":"shapes","level_number":62}'::jsonb,'[]'::jsonb,'fc997c094ca1f3b5c7d61d44889d5fb7ec1777b91d20eacff7f1cefe1a1275e7' from public.game_levels where id='6767d772-c00c-5330-87f3-9aa361f0985d'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=62
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('6767d772-c00c-5330-87f3-9aa361f0985d'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('c8147061-0f3f-5b6f-8ac4-b144cc40fff9'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,63,'تحدي الأشكال 63','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 270 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":4,"source_cells":[1,6,7,9,11,15],"rotation_steps":3,"options":[{"key":"أ","cells":[1,2,3,5,8,10]},{"key":"ب","cells":[0,7,9,12,13,14]},{"key":"ج","cells":[0,1,4,10,12,14]},{"key":"د","cells":[2,5,8,10,13,14]}],"answer":"أ","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 3 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار أ.","world_slug":"shapes","level_number":63}'::jsonb,'[]'::jsonb,'a900a6d0ede33f57f8512e2c75828234b3e097883ff0e725058fe5826d97f001' from public.game_levels where id='c8147061-0f3f-5b6f-8ac4-b144cc40fff9'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=63
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('c8147061-0f3f-5b6f-8ac4-b144cc40fff9'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('03dabbf0-ecfb-5eec-bd7f-54155ecdd042'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,64,'تحدي الأشكال 64','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 90 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":4,"source_cells":[1,8,10,13,14,15],"rotation_steps":1,"options":[{"key":"أ","cells":[1,4,7,8,9,12]},{"key":"ب","cells":[2,4,5,8,9,12]},{"key":"ج","cells":[5,8,10,11,14,15]},{"key":"د","cells":[1,6,9,10,11,12]}],"answer":"أ","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 1 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار أ.","world_slug":"shapes","level_number":64}'::jsonb,'[]'::jsonb,'ed9fc18b996e9b6fb9091661256ac4f1b067d2d4131e2fac3f356b2d0a3fb0d1' from public.game_levels where id='03dabbf0-ecfb-5eec-bd7f-54155ecdd042'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=64
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('03dabbf0-ecfb-5eec-bd7f-54155ecdd042'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('63bb4c99-eb36-56da-8a48-350ee996cb42'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,65,'تحدي الأشكال 65','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 180 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":4,"source_cells":[1,5,10,11,12,15],"rotation_steps":2,"options":[{"key":"أ","cells":[0,3,5,8,12,15]},{"key":"ب","cells":[1,3,9,10,11,12]},{"key":"ج","cells":[0,3,4,5,10,14]},{"key":"د","cells":[5,6,7,8,10,13]}],"answer":"ج","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 2 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار ج.","world_slug":"shapes","level_number":65}'::jsonb,'[]'::jsonb,'d6af5a094bef3560f87a6b7a74202626833456559a62804b9efe6bcedef0c154' from public.game_levels where id='63bb4c99-eb36-56da-8a48-350ee996cb42'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=65
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('63bb4c99-eb36-56da-8a48-350ee996cb42'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('c98ee8bf-af25-59a4-afdc-187e9b2f2fe1'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,66,'تحدي الأشكال 66','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 270 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":4,"source_cells":[1,2,3,7,11,14],"rotation_steps":3,"options":[{"key":"أ","cells":[0,3,4,6,8,11]},{"key":"ب","cells":[0,1,2,4,7,8]},{"key":"ج","cells":[1,3,10,11,13,14]},{"key":"د","cells":[0,2,8,9,14,15]}],"answer":"ب","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 3 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار ب.","world_slug":"shapes","level_number":66}'::jsonb,'[]'::jsonb,'fd4286424623d7b08273319179eb0089a54938105e7a2c8c01e4cca32faa2b0f' from public.game_levels where id='c98ee8bf-af25-59a4-afdc-187e9b2f2fe1'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=66
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('c98ee8bf-af25-59a4-afdc-187e9b2f2fe1'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('2373d93f-51b4-5fa3-b3a8-473cdfef0ac9'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,67,'تحدي الأشكال 67','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 90 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":4,"source_cells":[0,3,8,9,12,13],"rotation_steps":1,"options":[{"key":"أ","cells":[0,2,7,9,12,13]},{"key":"ب","cells":[3,4,7,11,12,14]},{"key":"ج","cells":[3,4,6,8,10,12]},{"key":"د","cells":[0,1,3,4,5,15]}],"answer":"د","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 1 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار د.","world_slug":"shapes","level_number":67}'::jsonb,'[]'::jsonb,'34431541374125d54ed8c82f24fc261ef9a8dd309e07d4b36d1671a8068dd9a3' from public.game_levels where id='2373d93f-51b4-5fa3-b3a8-473cdfef0ac9'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=67
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('2373d93f-51b4-5fa3-b3a8-473cdfef0ac9'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('a93c13c3-be79-5b15-a490-ac6b3261ca31'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,68,'تحدي الأشكال 68','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 180 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":4,"source_cells":[0,1,6,7,8,11],"rotation_steps":2,"options":[{"key":"أ","cells":[3,5,7,10,12,14]},{"key":"ب","cells":[1,3,5,10,13,14]},{"key":"ج","cells":[4,7,8,9,14,15]},{"key":"د","cells":[1,5,8,12,13,15]}],"answer":"ج","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 2 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار ج.","world_slug":"shapes","level_number":68}'::jsonb,'[]'::jsonb,'8a9cb2b3e928416d791be08fc9bb914c6297f2c2c18cdf7421645305de2dd49f' from public.game_levels where id='a93c13c3-be79-5b15-a490-ac6b3261ca31'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=68
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('a93c13c3-be79-5b15-a490-ac6b3261ca31'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('72bc0337-0a8d-5b9f-b0a1-da16b4cedc70'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,69,'تحدي الأشكال 69','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 270 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":4,"source_cells":[1,3,4,6,10,14],"rotation_steps":3,"options":[{"key":"أ","cells":[2,3,6,10,13,15]},{"key":"ب","cells":[3,5,6,9,13,14]},{"key":"ج","cells":[2,5,8,10,13,14]},{"key":"د","cells":[0,5,6,7,8,13]}],"answer":"د","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 3 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار د.","world_slug":"shapes","level_number":69}'::jsonb,'[]'::jsonb,'886eb33361b0032ad29e6fa32b2e1a85dfaebd026d4ee47532a9b1c6362ed9e9' from public.game_levels where id='72bc0337-0a8d-5b9f-b0a1-da16b4cedc70'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=69
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('72bc0337-0a8d-5b9f-b0a1-da16b4cedc70'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('4a9759f6-7269-5db5-9aa6-d4fdf3c11327'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,70,'تحدي الأشكال 70','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 90 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":4,"source_cells":[0,9,11,12,14,15],"rotation_steps":1,"options":[{"key":"أ","cells":[0,3,5,8,12,13]},{"key":"ب","cells":[2,4,7,10,11,15]},{"key":"ج","cells":[4,5,6,7,13,14]},{"key":"د","cells":[0,2,8,10,11,13]}],"answer":"أ","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 1 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار أ.","world_slug":"shapes","level_number":70}'::jsonb,'[]'::jsonb,'c12606cc61f230a87554b79f080103f2ee7ac85ba96c4dc791a8886b2daa9ab1' from public.game_levels where id='4a9759f6-7269-5db5-9aa6-d4fdf3c11327'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=70
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('4a9759f6-7269-5db5-9aa6-d4fdf3c11327'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('b8384611-ad8d-5795-8a7e-c44e3909512c'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,71,'تحدي الأشكال 71','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 180 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":4,"source_cells":[1,3,8,11,12,13],"rotation_steps":2,"options":[{"key":"أ","cells":[3,5,10,12,14,15]},{"key":"ب","cells":[0,3,6,13,14,15]},{"key":"ج","cells":[2,3,4,7,12,14]},{"key":"د","cells":[1,3,9,10,11,13]}],"answer":"ج","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 2 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار ج.","world_slug":"shapes","level_number":71}'::jsonb,'[]'::jsonb,'ba74993edd6c126aa2bbdc0c33978190f177f33eedfd7f91619775184e6df982' from public.game_levels where id='b8384611-ad8d-5795-8a7e-c44e3909512c'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=71
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('b8384611-ad8d-5795-8a7e-c44e3909512c'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('711eab05-312e-5e51-bf20-b37fbfc741ce'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,72,'تحدي الأشكال 72','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 270 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":4,"source_cells":[1,4,5,7,12,14],"rotation_steps":3,"options":[{"key":"أ","cells":[1,3,5,6,8,12]},{"key":"ب","cells":[1,7,8,9,13,15]},{"key":"ج","cells":[0,3,10,12,14,15]},{"key":"د","cells":[0,9,10,11,12,15]}],"answer":"ب","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 3 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار ب.","world_slug":"shapes","level_number":72}'::jsonb,'[]'::jsonb,'152802e0e4050e4cdcb442da7f93c59a585e4c801b535bc1f074c9fa9259cbe6' from public.game_levels where id='711eab05-312e-5e51-bf20-b37fbfc741ce'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=72
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('711eab05-312e-5e51-bf20-b37fbfc741ce'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('fa38e562-dc33-51f7-80eb-448707b6ea04'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,73,'تحدي الأشكال 73','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 90 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":4,"source_cells":[0,1,2,6,7,10],"rotation_steps":1,"options":[{"key":"أ","cells":[3,7,9,10,11,14]},{"key":"ب","cells":[2,4,5,6,9,10]},{"key":"ج","cells":[0,1,4,7,11,13]},{"key":"د","cells":[1,2,5,6,8,12]}],"answer":"أ","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 1 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار أ.","world_slug":"shapes","level_number":73}'::jsonb,'[]'::jsonb,'b9a99822abe520a1be03a6146e72939c5dabff9f68fb15b1bf10c168bcd14439' from public.game_levels where id='fa38e562-dc33-51f7-80eb-448707b6ea04'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=73
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('fa38e562-dc33-51f7-80eb-448707b6ea04'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('fe353afd-fc95-5081-97e6-b6cbe985e59a'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,74,'تحدي الأشكال 74','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 180 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":4,"source_cells":[2,3,6,12,13,14],"rotation_steps":2,"options":[{"key":"أ","cells":[1,2,3,9,12,13]},{"key":"ب","cells":[2,5,7,8,11,15]},{"key":"ج","cells":[1,6,9,10,12,13]},{"key":"د","cells":[1,3,4,9,14,15]}],"answer":"أ","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 2 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار أ.","world_slug":"shapes","level_number":74}'::jsonb,'[]'::jsonb,'570b08dac64bb5621438d7c5946ecd5082f2f40dbd3361f09271dc4870a5b4d5' from public.game_levels where id='fe353afd-fc95-5081-97e6-b6cbe985e59a'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=74
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('fe353afd-fc95-5081-97e6-b6cbe985e59a'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('a5ada8b4-0331-5f74-ac64-e5e54a2551f9'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,75,'تحدي الأشكال 75','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 270 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":4,"source_cells":[0,3,4,11,12,13],"rotation_steps":3,"options":[{"key":"أ","cells":[0,2,11,12,13,15]},{"key":"ب","cells":[4,7,9,12,14,15]},{"key":"ج","cells":[2,5,7,9,12,13]},{"key":"د","cells":[0,2,3,10,12,13]}],"answer":"أ","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 3 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار أ.","world_slug":"shapes","level_number":75}'::jsonb,'[]'::jsonb,'6b6713e0c957240af63ecc2f3d13bb22f12d6b0f433ff7baf7c44ba598e703fe' from public.game_levels where id='a5ada8b4-0331-5f74-ac64-e5e54a2551f9'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=75
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('a5ada8b4-0331-5f74-ac64-e5e54a2551f9'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('67f64936-26d5-5d08-85f9-31486312617f'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,76,'تحدي الأشكال 76','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 90 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":4,"source_cells":[0,3,7,9,10,11],"rotation_steps":1,"options":[{"key":"أ","cells":[5,7,9,10,12,15]},{"key":"ب","cells":[2,3,4,5,8,15]},{"key":"ج","cells":[3,5,9,13,14,15]},{"key":"د","cells":[1,3,6,12,13,15]}],"answer":"ج","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 1 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار ج.","world_slug":"shapes","level_number":76}'::jsonb,'[]'::jsonb,'1e1423b94df588b5adaf1d7c10c952983aaa6c8f3623c958adde3054a9f86f8a' from public.game_levels where id='67f64936-26d5-5d08-85f9-31486312617f'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=76
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('67f64936-26d5-5d08-85f9-31486312617f'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('e94e8995-3285-5759-8d97-76eac2dbef88'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,77,'تحدي الأشكال 77','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 180 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":4,"source_cells":[1,2,4,5,10,15],"rotation_steps":2,"options":[{"key":"أ","cells":[1,2,3,8,9,13]},{"key":"ب","cells":[0,5,10,11,13,14]},{"key":"ج","cells":[1,5,6,10,13,14]},{"key":"د","cells":[2,3,5,7,8,9]}],"answer":"ب","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 2 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار ب.","world_slug":"shapes","level_number":77}'::jsonb,'[]'::jsonb,'fa8f8a320d48550a5adcaf1c59265e607ba3b2a2ee4af3c33aa40c89a190b883' from public.game_levels where id='e94e8995-3285-5759-8d97-76eac2dbef88'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=77
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('e94e8995-3285-5759-8d97-76eac2dbef88'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('91c20919-5fa0-5e1d-886a-7fb7314ce683'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,78,'تحدي الأشكال 78','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 270 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":4,"source_cells":[0,2,4,8,10,12],"rotation_steps":3,"options":[{"key":"أ","cells":[1,2,9,10,13,15]},{"key":"ب","cells":[4,6,12,13,14,15]},{"key":"ج","cells":[0,1,2,9,13,15]},{"key":"د","cells":[0,1,4,5,6,13]}],"answer":"ب","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 3 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار ب.","world_slug":"shapes","level_number":78}'::jsonb,'[]'::jsonb,'8a90fb7f368c4c145a4478fef8335d8d6669b557c11aa37ed58bb25a6bed95e6' from public.game_levels where id='91c20919-5fa0-5e1d-886a-7fb7314ce683'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=78
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('91c20919-5fa0-5e1d-886a-7fb7314ce683'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('9de561c4-4c1d-5f52-86bd-e65ab4b7ca1f'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,79,'تحدي الأشكال 79','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 90 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":4,"source_cells":[1,2,6,11,13,14],"rotation_steps":1,"options":[{"key":"أ","cells":[2,3,6,8,11,13]},{"key":"ب","cells":[3,5,7,10,14,15]},{"key":"ج","cells":[0,3,9,10,11,12]},{"key":"د","cells":[4,7,8,10,11,13]}],"answer":"د","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 1 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار د.","world_slug":"shapes","level_number":79}'::jsonb,'[]'::jsonb,'b4cd599cdec0b4dbd2452ff26ca69175da27e0d91af08b4d25f1a18556af4a42' from public.game_levels where id='9de561c4-4c1d-5f52-86bd-e65ab4b7ca1f'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=79
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('9de561c4-4c1d-5f52-86bd-e65ab4b7ca1f'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('72948636-76b3-5376-af64-c24c44b36682'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,80,'تحدي الأشكال 80','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 180 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":4,"source_cells":[0,2,3,9,11,14],"rotation_steps":2,"options":[{"key":"أ","cells":[1,4,6,12,13,15]},{"key":"ب","cells":[2,5,7,10,13,14]},{"key":"ج","cells":[2,6,8,9,14,15]},{"key":"د","cells":[0,6,7,9,13,14]}],"answer":"أ","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 2 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار أ.","world_slug":"shapes","level_number":80}'::jsonb,'[]'::jsonb,'05949c850affb12b05f8e39a0b9223cff6e42a769e958315d82047818a413410' from public.game_levels where id='72948636-76b3-5376-af64-c24c44b36682'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=80
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('72948636-76b3-5376-af64-c24c44b36682'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('574fda42-2850-5d8b-bfcc-a03e857933c6'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,81,'تحدي الأشكال 81','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 270 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":4,"source_cells":[2,4,7,8,10,14,15],"rotation_steps":3,"options":[{"key":"أ","cells":[1,2,5,7,9,11,13]},{"key":"ب","cells":[0,1,2,3,7,14,15]},{"key":"ج","cells":[0,5,6,7,8,9,15]},{"key":"د","cells":[1,3,4,6,7,13,14]}],"answer":"د","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 3 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار د.","world_slug":"shapes","level_number":81}'::jsonb,'[]'::jsonb,'7b5fda65afdf2417936c21430693852d8864ded1c59ff76b645b98d67b865dc3' from public.game_levels where id='574fda42-2850-5d8b-bfcc-a03e857933c6'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=81
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('574fda42-2850-5d8b-bfcc-a03e857933c6'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('387ecf61-86f2-52b7-82b2-492d7e6b77b9'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,82,'تحدي الأشكال 82','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 90 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":4,"source_cells":[1,3,6,9,12,13,15],"rotation_steps":1,"options":[{"key":"أ","cells":[0,4,5,7,10,12,15]},{"key":"ب","cells":[0,3,5,8,10,11,15]},{"key":"ج","cells":[4,8,10,11,12,13,14]},{"key":"د","cells":[0,4,5,7,8,9,11]}],"answer":"أ","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 1 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار أ.","world_slug":"shapes","level_number":82}'::jsonb,'[]'::jsonb,'40c5f75205e2c70a3b081d9b6d7380869b87aa6833ee49153c1a0baa15281827' from public.game_levels where id='387ecf61-86f2-52b7-82b2-492d7e6b77b9'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=82
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('387ecf61-86f2-52b7-82b2-492d7e6b77b9'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('55b7c54a-e148-55f3-944d-b79e1cf639a7'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,83,'تحدي الأشكال 83','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 180 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":4,"source_cells":[0,2,4,9,13,14,15],"rotation_steps":2,"options":[{"key":"أ","cells":[0,3,5,6,8,10,15]},{"key":"ب","cells":[0,1,4,8,9,10,15]},{"key":"ج","cells":[0,1,2,6,11,13,15]},{"key":"د","cells":[1,2,4,5,11,12,15]}],"answer":"ج","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 2 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار ج.","world_slug":"shapes","level_number":83}'::jsonb,'[]'::jsonb,'4596421690e6ba890efe7a49f24aa166d7b89255643daca38148f8c03e5fcd8b' from public.game_levels where id='55b7c54a-e148-55f3-944d-b79e1cf639a7'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=83
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('55b7c54a-e148-55f3-944d-b79e1cf639a7'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('c833e16e-8d5f-5cdc-b05c-d469d26bbc11'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,84,'تحدي الأشكال 84','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 270 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":4,"source_cells":[1,4,7,9,10,11,15],"rotation_steps":3,"options":[{"key":"أ","cells":[2,3,4,8,11,13,14]},{"key":"ب","cells":[1,2,3,6,8,10,13]},{"key":"ج","cells":[0,2,7,8,9,10,14]},{"key":"د","cells":[0,1,2,6,8,9,12]}],"answer":"ب","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 3 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار ب.","world_slug":"shapes","level_number":84}'::jsonb,'[]'::jsonb,'6d0605b87a3ffe29c1bcd6d1e499885735350df2cadb7fd1be609c3dd9e68133' from public.game_levels where id='c833e16e-8d5f-5cdc-b05c-d469d26bbc11'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=84
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('c833e16e-8d5f-5cdc-b05c-d469d26bbc11'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('8263f795-0eb5-57c3-b69d-3998f623c704'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,85,'تحدي الأشكال 85','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 90 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":4,"source_cells":[1,2,3,4,8,10,11],"rotation_steps":1,"options":[{"key":"أ","cells":[0,1,6,8,13,14,15]},{"key":"ب","cells":[1,2,4,6,12,14,15]},{"key":"ج","cells":[1,2,7,9,11,13,15]},{"key":"د","cells":[2,3,7,9,10,11,14]}],"answer":"ج","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 1 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار ج.","world_slug":"shapes","level_number":85}'::jsonb,'[]'::jsonb,'a2e021b29d3e4f3a4692aaa9d540f570911e9b74189b778045f3f21a8b09caa5' from public.game_levels where id='8263f795-0eb5-57c3-b69d-3998f623c704'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=85
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('8263f795-0eb5-57c3-b69d-3998f623c704'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('a429de23-a1d1-5de1-bf7a-c6e301cb698a'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,86,'تحدي الأشكال 86','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 180 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":4,"source_cells":[4,5,8,10,11,13,14],"rotation_steps":2,"options":[{"key":"أ","cells":[1,2,4,5,7,10,11]},{"key":"ب","cells":[5,7,8,10,11,13,14]},{"key":"ج","cells":[1,2,4,8,9,13,15]},{"key":"د","cells":[2,4,7,8,9,10,12]}],"answer":"أ","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 2 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار أ.","world_slug":"shapes","level_number":86}'::jsonb,'[]'::jsonb,'8ad9f5ec6ceb5e364dccfe7dddd00f9ed948d891fd397c9d32f65fb6a3560c95' from public.game_levels where id='a429de23-a1d1-5de1-bf7a-c6e301cb698a'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=86
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('a429de23-a1d1-5de1-bf7a-c6e301cb698a'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('a29c06b2-24e7-5ecb-8ec7-72c6df12fb06'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,87,'تحدي الأشكال 87','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 270 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":4,"source_cells":[0,1,3,7,8,9,13],"rotation_steps":3,"options":[{"key":"أ","cells":[0,1,8,10,11,12,14]},{"key":"ب","cells":[0,2,5,6,9,10,12]},{"key":"ج","cells":[4,6,8,9,12,13,15]},{"key":"د","cells":[3,5,8,10,11,12,15]}],"answer":"أ","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 3 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار أ.","world_slug":"shapes","level_number":87}'::jsonb,'[]'::jsonb,'a35497b479317bffd0561de0ad69dd25b4963b1308b452854a6c57f753b64789' from public.game_levels where id='a29c06b2-24e7-5ecb-8ec7-72c6df12fb06'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=87
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('a29c06b2-24e7-5ecb-8ec7-72c6df12fb06'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('637aaff8-fff9-574a-a086-9510e48c782c'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,88,'تحدي الأشكال 88','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 90 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":4,"source_cells":[2,6,7,9,11,12,15],"rotation_steps":1,"options":[{"key":"أ","cells":[2,3,5,7,8,10,14]},{"key":"ب","cells":[1,5,6,9,10,14,15]},{"key":"ج","cells":[0,1,4,7,9,11,12]},{"key":"د","cells":[0,5,10,11,12,13,14]}],"answer":"د","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 1 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار د.","world_slug":"shapes","level_number":88}'::jsonb,'[]'::jsonb,'c1725dc223ac7d73b35a488618cc1f7ae884c2f327fa3cc9e0dfda7f3ba870f6' from public.game_levels where id='637aaff8-fff9-574a-a086-9510e48c782c'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=88
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('637aaff8-fff9-574a-a086-9510e48c782c'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('1907cf58-9598-52dd-b5cf-480bf210368b'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,89,'تحدي الأشكال 89','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 180 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":4,"source_cells":[0,3,4,7,9,10,14],"rotation_steps":2,"options":[{"key":"أ","cells":[3,4,7,9,10,11,14]},{"key":"ب","cells":[4,5,7,8,11,13,14]},{"key":"ج","cells":[1,5,6,8,11,12,15]},{"key":"د","cells":[1,2,4,5,7,11,12]}],"answer":"ج","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 2 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار ج.","world_slug":"shapes","level_number":89}'::jsonb,'[]'::jsonb,'dedc3797151b3b20e28d2d60ad974caea6df61266699d82bbc91c27d4d489cf1' from public.game_levels where id='1907cf58-9598-52dd-b5cf-480bf210368b'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=89
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('1907cf58-9598-52dd-b5cf-480bf210368b'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('7fd595d5-8ed6-50b9-ae44-8fa65dc88017'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,90,'تحدي الأشكال 90','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 270 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":4,"source_cells":[2,5,7,10,11,12,13],"rotation_steps":3,"options":[{"key":"أ","cells":[0,1,4,5,10,12,15]},{"key":"ب","cells":[1,2,3,8,10,12,15]},{"key":"ج","cells":[0,1,2,9,10,11,14]},{"key":"د","cells":[1,2,4,6,9,11,15]}],"answer":"د","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 3 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار د.","world_slug":"shapes","level_number":90}'::jsonb,'[]'::jsonb,'be37ff878b660eeb92eef7afbbc5154216a563f5abacc60b305275dd93454b57' from public.game_levels where id='7fd595d5-8ed6-50b9-ae44-8fa65dc88017'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=90
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('7fd595d5-8ed6-50b9-ae44-8fa65dc88017'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('fd24a8a3-0911-5dfa-b3c5-4e3bc3e1387e'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,91,'تحدي الأشكال 91','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 90 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":4,"source_cells":[0,2,3,4,7,9,12],"rotation_steps":1,"options":[{"key":"أ","cells":[3,5,9,10,12,13,15]},{"key":"ب","cells":[0,1,3,6,8,12,13]},{"key":"ج","cells":[0,2,3,5,11,14,15]},{"key":"د","cells":[0,2,5,6,9,11,15]}],"answer":"ج","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 1 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار ج.","world_slug":"shapes","level_number":91}'::jsonb,'[]'::jsonb,'e346327cd72cfd30d454a8eee1376aa36042f09106e634e99a5898afd92c2b5d' from public.game_levels where id='fd24a8a3-0911-5dfa-b3c5-4e3bc3e1387e'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=91
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('fd24a8a3-0911-5dfa-b3c5-4e3bc3e1387e'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('9bf2a0f2-7190-5e04-bd0c-53ad9baa2dfa'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,92,'تحدي الأشكال 92','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 180 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":4,"source_cells":[1,8,9,11,12,13,15],"rotation_steps":2,"options":[{"key":"أ","cells":[6,8,9,10,11,13,15]},{"key":"ب","cells":[0,2,3,4,6,7,14]},{"key":"ج","cells":[4,5,6,9,12,13,14]},{"key":"د","cells":[1,4,6,7,12,13,15]}],"answer":"ب","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 2 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار ب.","world_slug":"shapes","level_number":92}'::jsonb,'[]'::jsonb,'f80d403e07fe0ee84e200fd500a156e025022611e6588cdf618a3ac2f9451415' from public.game_levels where id='9bf2a0f2-7190-5e04-bd0c-53ad9baa2dfa'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=92
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('9bf2a0f2-7190-5e04-bd0c-53ad9baa2dfa'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('af3e7953-3255-5363-b522-2bcbd4b01685'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,93,'تحدي الأشكال 93','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 270 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":4,"source_cells":[2,3,5,7,8,10,12],"rotation_steps":3,"options":[{"key":"أ","cells":[2,3,6,8,10,13,14]},{"key":"ب","cells":[0,1,2,3,4,8,10]},{"key":"ج","cells":[0,2,4,5,6,10,15]},{"key":"د","cells":[0,1,4,6,9,14,15]}],"answer":"د","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 3 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار د.","world_slug":"shapes","level_number":93}'::jsonb,'[]'::jsonb,'bd819ad8873639557e79faa5e64ff909c3b4f4b5482f701616ff04318801bee8' from public.game_levels where id='af3e7953-3255-5363-b522-2bcbd4b01685'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=93
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('af3e7953-3255-5363-b522-2bcbd4b01685'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('0016f0d8-23bf-5211-8a93-9acccaffd124'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,94,'تحدي الأشكال 94','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 90 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":4,"source_cells":[0,5,6,8,11,12,13],"rotation_steps":1,"options":[{"key":"أ","cells":[0,3,4,5,9,14,15]},{"key":"ب","cells":[1,2,4,5,10,11,14]},{"key":"ج","cells":[2,4,6,9,10,12,13]},{"key":"د","cells":[0,1,3,4,6,10,13]}],"answer":"د","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 1 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار د.","world_slug":"shapes","level_number":94}'::jsonb,'[]'::jsonb,'a3d4612e557766748c670a4194202c4f4b47ca1abaaa52d2554fd50248b51d3f' from public.game_levels where id='0016f0d8-23bf-5211-8a93-9acccaffd124'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=94
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('0016f0d8-23bf-5211-8a93-9acccaffd124'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('5b9ac822-fd27-5423-9a21-5b3edfd00672'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,95,'تحدي الأشكال 95','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 180 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":4,"source_cells":[0,2,3,5,6,8,11],"rotation_steps":2,"options":[{"key":"أ","cells":[2,3,5,6,7,9,11]},{"key":"ب","cells":[4,7,9,10,12,13,15]},{"key":"ج","cells":[0,1,2,4,11,12,15]},{"key":"د","cells":[1,6,10,11,13,14,15]}],"answer":"ب","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 2 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار ب.","world_slug":"shapes","level_number":95}'::jsonb,'[]'::jsonb,'4469d6ce59fb45f2e152de74ce440c76bc13d7834eb7557328caec65da8d0cdc' from public.game_levels where id='5b9ac822-fd27-5423-9a21-5b3edfd00672'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=95
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('5b9ac822-fd27-5423-9a21-5b3edfd00672'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('21683e77-9d91-57ba-8141-65fbd34c7b8a'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,96,'تحدي الأشكال 96','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 270 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":4,"source_cells":[0,4,6,9,11,13,15],"rotation_steps":3,"options":[{"key":"أ","cells":[1,4,5,6,7,8,10]},{"key":"ب","cells":[2,3,4,6,8,9,12]},{"key":"ج","cells":[2,3,5,10,11,12,13]},{"key":"د","cells":[0,2,3,5,7,10,11]}],"answer":"ج","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 3 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار ج.","world_slug":"shapes","level_number":96}'::jsonb,'[]'::jsonb,'91f65e102e32d781979c062703085fd474d194c38a0447ee4110e8135070cad4' from public.game_levels where id='21683e77-9d91-57ba-8141-65fbd34c7b8a'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=96
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('21683e77-9d91-57ba-8141-65fbd34c7b8a'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('4d42d82c-9af0-50dc-98c3-1a90141da8c9'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,97,'تحدي الأشكال 97','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 90 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":4,"source_cells":[0,1,5,8,9,11,14],"rotation_steps":1,"options":[{"key":"أ","cells":[5,7,8,9,11,12,15]},{"key":"ب","cells":[1,2,3,7,10,12,14]},{"key":"ج","cells":[0,1,2,3,4,6,13]},{"key":"د","cells":[1,3,5,6,7,8,13]}],"answer":"د","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 1 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار د.","world_slug":"shapes","level_number":97}'::jsonb,'[]'::jsonb,'38d9e4d7a90f0432c2c11738132e4382a6cce960abd27d7272476ef371ff6226' from public.game_levels where id='4d42d82c-9af0-50dc-98c3-1a90141da8c9'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=97
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('4d42d82c-9af0-50dc-98c3-1a90141da8c9'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('f5a7aaab-36e3-5a28-a767-4c193ff932d8'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,98,'تحدي الأشكال 98','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 180 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":4,"source_cells":[3,5,7,9,10,11,14],"rotation_steps":2,"options":[{"key":"أ","cells":[3,4,6,10,11,14,15]},{"key":"ب","cells":[1,3,4,5,6,7,9]},{"key":"ج","cells":[4,5,8,11,12,14,15]},{"key":"د","cells":[1,4,5,6,8,10,12]}],"answer":"د","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 2 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار د.","world_slug":"shapes","level_number":98}'::jsonb,'[]'::jsonb,'8099920a6268c7140b0c40e6a22626c17dc68a6a6da2fea46d24157bb1fddb81' from public.game_levels where id='f5a7aaab-36e3-5a28-a767-4c193ff932d8'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=98
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('f5a7aaab-36e3-5a28-a767-4c193ff932d8'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('4907eaaf-fec7-5bf9-9207-249d86a941c6'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,99,'تحدي الأشكال 99','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 270 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":4,"source_cells":[6,7,10,11,12,14,15],"rotation_steps":3,"options":[{"key":"أ","cells":[0,2,8,9,11,13,15]},{"key":"ب","cells":[1,2,3,5,6,7,15]},{"key":"ج","cells":[0,1,3,4,8,11,15]},{"key":"د","cells":[0,2,3,5,6,7,13]}],"answer":"ب","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 3 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار ب.","world_slug":"shapes","level_number":99}'::jsonb,'[]'::jsonb,'c503d29612a52d47e26ea95af295885f4bd81b989b95c3710d50173711bcac5c' from public.game_levels where id='4907eaaf-fec7-5bf9-9207-249d86a941c6'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=99
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('4907eaaf-fec7-5bf9-9207-249d86a941c6'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('92670815-3fd6-5156-a787-63630545171c'::uuid,'276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid,100,'تحدي الأشكال 100','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"تخيل تدوير الشكل 90 درجة باتجاه عقارب الساعة، ثم اختر مواضع الخلايا الصحيحة.","grid_size":4,"source_cells":[1,2,3,5,13,14,15],"rotation_steps":1,"options":[{"key":"أ","cells":[3,8,9,11,13,14,15]},{"key":"ب","cells":[4,6,7,8,11,12,15]},{"key":"ج","cells":[0,1,4,8,10,12,14]},{"key":"د","cells":[3,5,6,8,10,11,13]}],"answer":"ب","hints":["ركز على انتقال الزوايا أولاً.","في كل ربع دورة ينتقل الصف إلى عمود جديد.","الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير."],"explanation_ar":"بعد تدوير الشبكة 1 ربع دورة، تنتقل كل خلية إلى موضعها الجديد؛ الإجابة هي الخيار ب.","world_slug":"shapes","level_number":100}'::jsonb,'[]'::jsonb,'890de20a5cc7babe0f7019f8fcf142802098e30f10a6e08ba0418e445a25738e' from public.game_levels where id='92670815-3fd6-5156-a787-63630545171c'::uuid and mode_id='276ac324-494c-5dfb-944e-49a1d9a0c2c3'::uuid and level_number=100
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('92670815-3fd6-5156-a787-63630545171c'::uuid,'ركز على انتقال الزوايا أولاً.','في كل ربع دورة ينتقل الصف إلى عمود جديد.','الخيار الصحيح هو الذي يطابق مواضع الخلايا بعد التدوير.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('861b734f-2252-5d72-a5a4-a6470df64389'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,1,'تصنيف الحيوانات 1','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الحيوانات، وطابقه مع الفئة المناسبة.","pairs":[{"left":"أسد","right":"ثدييات"},{"left":"صقر","right":"طيور"},{"left":"سلمون","right":"أسماك"},{"left":"سلحفاة","right":"زواحف"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الحيوانات.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":1}'::jsonb,'[]'::jsonb,'33c29e7e47f0229b490ef1d5f4f8ba42a75bf9d8c78fd04f45eb259a40b11dd9' from public.game_levels where id='861b734f-2252-5d72-a5a4-a6470df64389'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=1
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('861b734f-2252-5d72-a5a4-a6470df64389'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الحيوانات.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('b924455e-a251-5cee-8df9-b00a582f296b'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,2,'تصنيف الحيوانات 2','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الحيوانات، وطابقه مع الفئة المناسبة.","pairs":[{"left":"فيل","right":"ثدييات"},{"left":"حمامة","right":"طيور"},{"left":"تونة","right":"أسماك"},{"left":"سحلية","right":"زواحف"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الحيوانات.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":2}'::jsonb,'[]'::jsonb,'3380a85d15293a801ed1c6964f02de1449bc1d15897348f7b912997cd741b57f' from public.game_levels where id='b924455e-a251-5cee-8df9-b00a582f296b'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=2
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('b924455e-a251-5cee-8df9-b00a582f296b'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الحيوانات.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('47d0d1e8-a874-51b0-a6fa-56e31148d4bf'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,3,'تصنيف الحيوانات 3','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الحيوانات، وطابقه مع الفئة المناسبة.","pairs":[{"left":"حصان","right":"ثدييات"},{"left":"بطريق","right":"طيور"},{"left":"بلطي","right":"أسماك"},{"left":"أبو بريص","right":"زواحف"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الحيوانات.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":3}'::jsonb,'[]'::jsonb,'6c7e9ba16f13ef980f0ddbe5504ce55b0ff5c48de5a5c2e4fc76de8328d35965' from public.game_levels where id='47d0d1e8-a874-51b0-a6fa-56e31148d4bf'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=3
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('47d0d1e8-a874-51b0-a6fa-56e31148d4bf'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الحيوانات.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('39105990-513e-5d8d-a8a2-88112f3f3cab'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,4,'تصنيف الحيوانات 4','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الحيوانات، وطابقه مع الفئة المناسبة.","pairs":[{"left":"دلفين","right":"ثدييات"},{"left":"عصفور","right":"طيور"},{"left":"سمك الشبوط","right":"أسماك"},{"left":"تمساح","right":"زواحف"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الحيوانات.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":4}'::jsonb,'[]'::jsonb,'4bcd004dcd633467e34f385625641299b2444af3ad555adba2a55eb75749c863' from public.game_levels where id='39105990-513e-5d8d-a8a2-88112f3f3cab'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=4
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('39105990-513e-5d8d-a8a2-88112f3f3cab'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الحيوانات.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('115f1a25-3f5b-562c-a733-fd261215e224'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,5,'تصنيف الحيوانات 5','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الحيوانات، وطابقه مع الفئة المناسبة.","pairs":[{"left":"جمل","right":"ثدييات"},{"left":"بجعة","right":"طيور"},{"left":"قرش","right":"أسماك"},{"left":"حرباء","right":"زواحف"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الحيوانات.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":5}'::jsonb,'[]'::jsonb,'c0b81aca8f74a21c4886604ff5392fa3a46c05ab21e97d9fa6b5b74548c192c9' from public.game_levels where id='115f1a25-3f5b-562c-a733-fd261215e224'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=5
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('115f1a25-3f5b-562c-a733-fd261215e224'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الحيوانات.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('67a212dd-3fc6-5f4a-8df1-bd0e950cee28'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,6,'تصنيف الحيوانات 6','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الحيوانات، وطابقه مع الفئة المناسبة.","pairs":[{"left":"قرد","right":"ثدييات"},{"left":"طاووس","right":"طيور"},{"left":"سردين","right":"أسماك"},{"left":"أفعى","right":"زواحف"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الحيوانات.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":6}'::jsonb,'[]'::jsonb,'6dc415b5cc91ba71911053f65b728ea15ef1c83b2004fa4b297c1a11e9870f72' from public.game_levels where id='67a212dd-3fc6-5f4a-8df1-bd0e950cee28'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=6
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('67a212dd-3fc6-5f4a-8df1-bd0e950cee28'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الحيوانات.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('69ede508-5304-54e6-9386-6549c242cc69'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,7,'تصنيف الحيوانات 7','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الحيوانات، وطابقه مع الفئة المناسبة.","pairs":[{"left":"أرنب","right":"ثدييات"},{"left":"حمامة","right":"طيور"},{"left":"هامور","right":"أسماك"},{"left":"ثعبان","right":"زواحف"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الحيوانات.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":7}'::jsonb,'[]'::jsonb,'a66eb3cc9cb0f02e33ca4cd38b8c841748898ad4e815a729eb84ecd2948d71c8' from public.game_levels where id='69ede508-5304-54e6-9386-6549c242cc69'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=7
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('69ede508-5304-54e6-9386-6549c242cc69'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الحيوانات.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('d406a7cd-1821-5d49-8d05-343da49e8929'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,8,'تصنيف الحيوانات 8','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الحيوانات، وطابقه مع الفئة المناسبة.","pairs":[{"left":"زرافة","right":"ثدييات"},{"left":"بومة","right":"طيور"},{"left":"سمكة المهرج","right":"أسماك"},{"left":"إغوانا","right":"زواحف"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الحيوانات.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":8}'::jsonb,'[]'::jsonb,'80a043961b73a61071c3a36d9e149f4de11085885691298f7d7bfd871fde2825' from public.game_levels where id='d406a7cd-1821-5d49-8d05-343da49e8929'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=8
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('d406a7cd-1821-5d49-8d05-343da49e8929'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الحيوانات.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('f8f4556f-8091-5436-8ec8-864143e2d212'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,9,'تصنيف الحيوانات 9','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الحيوانات، وطابقه مع الفئة المناسبة.","pairs":[{"left":"أسد","right":"ثدييات"},{"left":"عصفور","right":"طيور"},{"left":"تونة","right":"أسماك"},{"left":"تمساح","right":"زواحف"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الحيوانات.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":9}'::jsonb,'[]'::jsonb,'c407f77f84b3cf48bb6a0edacb46cda1c534a5537bebea1571fafe9340d61f10' from public.game_levels where id='f8f4556f-8091-5436-8ec8-864143e2d212'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=9
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('f8f4556f-8091-5436-8ec8-864143e2d212'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الحيوانات.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('3587d6a4-d608-593c-b98c-e5f5ae59363c'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,10,'تصنيف الحيوانات 10','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الحيوانات، وطابقه مع الفئة المناسبة.","pairs":[{"left":"فيل","right":"ثدييات"},{"left":"نسر","right":"طيور"},{"left":"بلطي","right":"أسماك"},{"left":"حرباء","right":"زواحف"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الحيوانات.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":10}'::jsonb,'[]'::jsonb,'38ffc23d1445f7cfbd82ef8efcfee46528bc6db0b596495331d0203402128e42' from public.game_levels where id='3587d6a4-d608-593c-b98c-e5f5ae59363c'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=10
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('3587d6a4-d608-593c-b98c-e5f5ae59363c'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الحيوانات.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('d0807733-f9a0-56ee-a8ae-d9361285f49b'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,11,'تصنيف الحيوانات 11','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الحيوانات، وطابقه مع الفئة المناسبة.","pairs":[{"left":"حصان","right":"ثدييات"},{"left":"طاووس","right":"طيور"},{"left":"سمك الشبوط","right":"أسماك"},{"left":"أفعى","right":"زواحف"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الحيوانات.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":11}'::jsonb,'[]'::jsonb,'6b692bdf88d2c25e527698a5d4cc64bd5a8a2bbd84948b6d90ce85b4b303fe72' from public.game_levels where id='d0807733-f9a0-56ee-a8ae-d9361285f49b'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=11
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('d0807733-f9a0-56ee-a8ae-d9361285f49b'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الحيوانات.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('991af78e-82e0-5ff2-90f1-b1d6252d489d'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,12,'تصنيف الحيوانات 12','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الحيوانات، وطابقه مع الفئة المناسبة.","pairs":[{"left":"دلفين","right":"ثدييات"},{"left":"صقر","right":"طيور"},{"left":"سلمون","right":"أسماك"},{"left":"ثعبان","right":"زواحف"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الحيوانات.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":12}'::jsonb,'[]'::jsonb,'e4c0ff89f178c0d719777a56056c36444b6a3a1c4bea4965e6a9c247184a0ea0' from public.game_levels where id='991af78e-82e0-5ff2-90f1-b1d6252d489d'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=12
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('991af78e-82e0-5ff2-90f1-b1d6252d489d'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الحيوانات.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('29ef8573-f2bf-5da7-a23e-487752867071'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,13,'تصنيف الحيوانات 13','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الحيوانات، وطابقه مع الفئة المناسبة.","pairs":[{"left":"جمل","right":"ثدييات"},{"left":"بومة","right":"طيور"},{"left":"سردين","right":"أسماك"},{"left":"إغوانا","right":"زواحف"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الحيوانات.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":13}'::jsonb,'[]'::jsonb,'56ed3f8a3456888d4c21dd10f2557b3591004bab3402da33566fb2b82d392d37' from public.game_levels where id='29ef8573-f2bf-5da7-a23e-487752867071'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=13
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('29ef8573-f2bf-5da7-a23e-487752867071'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الحيوانات.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('5973e9e1-8371-577d-84c8-448b1d43f046'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,14,'تصنيف الحيوانات 14','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الحيوانات، وطابقه مع الفئة المناسبة.","pairs":[{"left":"قرد","right":"ثدييات"},{"left":"بطريق","right":"طيور"},{"left":"هامور","right":"أسماك"},{"left":"سلحفاة","right":"زواحف"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الحيوانات.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":14}'::jsonb,'[]'::jsonb,'909108b19bcd9d78502c6a22b8d05eaedc2e31efaa8b08fcf19c2a1089d6a9b6' from public.game_levels where id='5973e9e1-8371-577d-84c8-448b1d43f046'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=14
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('5973e9e1-8371-577d-84c8-448b1d43f046'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الحيوانات.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('9310f5c7-adfa-5b37-98d7-2bd2cb256802'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,15,'تصنيف الحيوانات 15','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الحيوانات، وطابقه مع الفئة المناسبة.","pairs":[{"left":"أرنب","right":"ثدييات"},{"left":"نسر","right":"طيور"},{"left":"سمكة المهرج","right":"أسماك"},{"left":"سحلية","right":"زواحف"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الحيوانات.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":15}'::jsonb,'[]'::jsonb,'564516ce6b6825338564759d2b84da41adc460e3ae08a8fc3d1552f897f10a75' from public.game_levels where id='9310f5c7-adfa-5b37-98d7-2bd2cb256802'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=15
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('9310f5c7-adfa-5b37-98d7-2bd2cb256802'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الحيوانات.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('5673701b-c965-5157-8bca-b82d5a90af31'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,16,'تصنيف الحيوانات 16','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الحيوانات، وطابقه مع الفئة المناسبة.","pairs":[{"left":"زرافة","right":"ثدييات"},{"left":"بجعة","right":"طيور"},{"left":"قرش","right":"أسماك"},{"left":"أبو بريص","right":"زواحف"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الحيوانات.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":16}'::jsonb,'[]'::jsonb,'6dbbb65d2890562508f63abd74d3c46b0bd89458b1a646d0bf051fb53887f7e9' from public.game_levels where id='5673701b-c965-5157-8bca-b82d5a90af31'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=16
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('5673701b-c965-5157-8bca-b82d5a90af31'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الحيوانات.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('deabd064-afc8-5a9b-86a4-97c59088e9d9'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,17,'تصنيف الحيوانات 17','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الحيوانات، وطابقه مع الفئة المناسبة.","pairs":[{"left":"أسد","right":"ثدييات"},{"left":"صقر","right":"طيور"},{"left":"بلطي","right":"أسماك"},{"left":"ثعبان","right":"زواحف"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الحيوانات.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":17}'::jsonb,'[]'::jsonb,'60ce87efafeac5c0e163b98d4c0f408e158dda35bc5da8f712b3005bb86d13b6' from public.game_levels where id='deabd064-afc8-5a9b-86a4-97c59088e9d9'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=17
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('deabd064-afc8-5a9b-86a4-97c59088e9d9'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الحيوانات.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('9677e219-cda9-5c9c-8578-ee7b8b6cf836'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,18,'تصنيف الحيوانات 18','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الحيوانات، وطابقه مع الفئة المناسبة.","pairs":[{"left":"فيل","right":"ثدييات"},{"left":"حمامة","right":"طيور"},{"left":"سمك الشبوط","right":"أسماك"},{"left":"إغوانا","right":"زواحف"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الحيوانات.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":18}'::jsonb,'[]'::jsonb,'2a1d6c22594a843cc7e70844551cb49e180ea8fa7f9b21c8657c929d8f9af19e' from public.game_levels where id='9677e219-cda9-5c9c-8578-ee7b8b6cf836'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=18
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('9677e219-cda9-5c9c-8578-ee7b8b6cf836'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الحيوانات.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('a5189879-a0c8-5a3f-805b-0b1b25202055'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,19,'تصنيف الحيوانات 19','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الحيوانات، وطابقه مع الفئة المناسبة.","pairs":[{"left":"حصان","right":"ثدييات"},{"left":"بطريق","right":"طيور"},{"left":"سلمون","right":"أسماك"},{"left":"سلحفاة","right":"زواحف"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الحيوانات.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":19}'::jsonb,'[]'::jsonb,'c04c1d261f724844c17ad69d171c00a25214ad74a89f6fb83e1e10699be38293' from public.game_levels where id='a5189879-a0c8-5a3f-805b-0b1b25202055'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=19
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('a5189879-a0c8-5a3f-805b-0b1b25202055'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الحيوانات.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('18eb7d4b-aa05-577c-8166-de166bdd2dd8'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,20,'تصنيف الحيوانات 20','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الحيوانات، وطابقه مع الفئة المناسبة.","pairs":[{"left":"دلفين","right":"ثدييات"},{"left":"عصفور","right":"طيور"},{"left":"تونة","right":"أسماك"},{"left":"سحلية","right":"زواحف"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الحيوانات.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":20}'::jsonb,'[]'::jsonb,'9f86dce495b22606698b3763b039d67884f34f60249ca95ace0f02653d31178f' from public.game_levels where id='18eb7d4b-aa05-577c-8166-de166bdd2dd8'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=20
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('18eb7d4b-aa05-577c-8166-de166bdd2dd8'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الحيوانات.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('908a1de9-6361-5b4a-b12c-210720a4f85e'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,21,'تصنيف الحيوانات 21','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الحيوانات، وطابقه مع الفئة المناسبة.","pairs":[{"left":"جمل","right":"ثدييات"},{"left":"بجعة","right":"طيور"},{"left":"هامور","right":"أسماك"},{"left":"أبو بريص","right":"زواحف"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الحيوانات.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":21}'::jsonb,'[]'::jsonb,'71cbab9ed0349b82ab286f9b303eac54805fd7813fe27592fa66cc611370fb41' from public.game_levels where id='908a1de9-6361-5b4a-b12c-210720a4f85e'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=21
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('908a1de9-6361-5b4a-b12c-210720a4f85e'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الحيوانات.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('32725f7f-b2b5-56cc-8d3f-3a9253267ef1'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,22,'تصنيف الحيوانات 22','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الحيوانات، وطابقه مع الفئة المناسبة.","pairs":[{"left":"قرد","right":"ثدييات"},{"left":"طاووس","right":"طيور"},{"left":"سمكة المهرج","right":"أسماك"},{"left":"تمساح","right":"زواحف"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الحيوانات.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":22}'::jsonb,'[]'::jsonb,'cfa5ed3f1723721d92d4c6aab9094430682145e7dcdc944243f3c4c29c7d3dee' from public.game_levels where id='32725f7f-b2b5-56cc-8d3f-3a9253267ef1'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=22
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('32725f7f-b2b5-56cc-8d3f-3a9253267ef1'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الحيوانات.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('bfd48d1a-5c8d-52f6-a8a5-d289f1328b8f'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,23,'تصنيف الحيوانات 23','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الحيوانات، وطابقه مع الفئة المناسبة.","pairs":[{"left":"أرنب","right":"ثدييات"},{"left":"حمامة","right":"طيور"},{"left":"قرش","right":"أسماك"},{"left":"حرباء","right":"زواحف"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الحيوانات.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":23}'::jsonb,'[]'::jsonb,'c116ce995d654a61650d11c48e226e0bb0e0264c52a9cb2d5c54fb52b3c3bb05' from public.game_levels where id='bfd48d1a-5c8d-52f6-a8a5-d289f1328b8f'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=23
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('bfd48d1a-5c8d-52f6-a8a5-d289f1328b8f'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الحيوانات.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('dbed7280-ee85-5263-924a-3fd76f1a3482'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,24,'تصنيف الحيوانات 24','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الحيوانات، وطابقه مع الفئة المناسبة.","pairs":[{"left":"زرافة","right":"ثدييات"},{"left":"بومة","right":"طيور"},{"left":"سردين","right":"أسماك"},{"left":"أفعى","right":"زواحف"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الحيوانات.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":24}'::jsonb,'[]'::jsonb,'bd63cb1df9c90f6d8885f50e071da39278391045bb3e9bcd4db0fa533d5adc7f' from public.game_levels where id='dbed7280-ee85-5263-924a-3fd76f1a3482'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=24
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('dbed7280-ee85-5263-924a-3fd76f1a3482'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الحيوانات.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('060d0bfb-283b-5c65-af31-356f51f1cbc7'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,25,'تصنيف الحيوانات 25','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الحيوانات، وطابقه مع الفئة المناسبة.","pairs":[{"left":"أسد","right":"ثدييات"},{"left":"عصفور","right":"طيور"},{"left":"سمك الشبوط","right":"أسماك"},{"left":"سحلية","right":"زواحف"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الحيوانات.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":25}'::jsonb,'[]'::jsonb,'e715d5861168b267ee04207359324c8795602364edff95b6c84871f641809287' from public.game_levels where id='060d0bfb-283b-5c65-af31-356f51f1cbc7'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=25
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('060d0bfb-283b-5c65-af31-356f51f1cbc7'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الحيوانات.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('751ab46e-a757-5695-b9d5-03b2ed4f896e'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,26,'تصنيف الغذاء 1','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الغذاء، وطابقه مع الفئة المناسبة.","pairs":[{"left":"عنب","right":"فواكه"},{"left":"بطاطس","right":"خضروات"},{"left":"شعير","right":"حبوب"},{"left":"زبادي","right":"ألبان"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الغذاء.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":26}'::jsonb,'[]'::jsonb,'ec41024e95f37e3d297395949e27831d0399b21b3dd7cffe7b0cd283b5a820f0' from public.game_levels where id='751ab46e-a757-5695-b9d5-03b2ed4f896e'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=26
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('751ab46e-a757-5695-b9d5-03b2ed4f896e'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الغذاء.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('a504a56d-54b8-521e-b345-aea349cd11af'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,27,'تصنيف الغذاء 2','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الغذاء، وطابقه مع الفئة المناسبة.","pairs":[{"left":"برتقال","right":"فواكه"},{"left":"بصل","right":"خضروات"},{"left":"شوفان","right":"حبوب"},{"left":"زبدة","right":"ألبان"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الغذاء.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":27}'::jsonb,'[]'::jsonb,'c5c6ae3380dd66351a9bc249a214064d0c4bfd7dde3cc4524f3dd178a254080a' from public.game_levels where id='a504a56d-54b8-521e-b345-aea349cd11af'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=27
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('a504a56d-54b8-521e-b345-aea349cd11af'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الغذاء.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('64709bac-4173-5fa7-ba47-49fe05e4b9cd'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,28,'تصنيف الغذاء 3','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الغذاء، وطابقه مع الفئة المناسبة.","pairs":[{"left":"كمثرى","right":"فواكه"},{"left":"خس","right":"خضروات"},{"left":"سمسم","right":"حبوب"},{"left":"حليب","right":"ألبان"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الغذاء.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":28}'::jsonb,'[]'::jsonb,'8131c4f3ed08cfa25d869a4d7d4a518eee08fa3aa118820e1b2982bbaf14633b' from public.game_levels where id='64709bac-4173-5fa7-ba47-49fe05e4b9cd'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=28
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('64709bac-4173-5fa7-ba47-49fe05e4b9cd'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الغذاء.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('5c5b310a-d2cc-56a4-a1c9-7be157dae85b'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,29,'تصنيف الغذاء 4','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الغذاء، وطابقه مع الفئة المناسبة.","pairs":[{"left":"مانجو","right":"فواكه"},{"left":"فلفل","right":"خضروات"},{"left":"قمح","right":"حبوب"},{"left":"جبن","right":"ألبان"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الغذاء.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":29}'::jsonb,'[]'::jsonb,'7b3eb60f47e871587d425adff0b8240aa7a13749c36e00ef712c479182854c6d' from public.game_levels where id='5c5b310a-d2cc-56a4-a1c9-7be157dae85b'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=29
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('5c5b310a-d2cc-56a4-a1c9-7be157dae85b'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الغذاء.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('18fdb133-0c09-5c1c-8a77-86470a2f9729'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,30,'تصنيف الغذاء 5','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الغذاء، وطابقه مع الفئة المناسبة.","pairs":[{"left":"خوخ","right":"فواكه"},{"left":"خيار","right":"خضروات"},{"left":"ذرة","right":"حبوب"},{"left":"لبنة","right":"ألبان"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الغذاء.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":30}'::jsonb,'[]'::jsonb,'a025c71d73986993f4b1376e91b2cb29af1459184e181ebfec8f8c68e41fe605' from public.game_levels where id='18fdb133-0c09-5c1c-8a77-86470a2f9729'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=30
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('18fdb133-0c09-5c1c-8a77-86470a2f9729'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الغذاء.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('3b0587da-c033-5909-9b15-1fb5204c2185'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,31,'تصنيف الغذاء 6','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الغذاء، وطابقه مع الفئة المناسبة.","pairs":[{"left":"كيوي","right":"فواكه"},{"left":"جزر","right":"خضروات"},{"left":"دخن","right":"حبوب"},{"left":"لبن","right":"ألبان"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الغذاء.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":31}'::jsonb,'[]'::jsonb,'746a141f8c0ece28437849278f118432c12a51d3b34ff83d43e8cf5c9c1abb3d' from public.game_levels where id='3b0587da-c033-5909-9b15-1fb5204c2185'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=31
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('3b0587da-c033-5909-9b15-1fb5204c2185'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الغذاء.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('773ae080-351f-580d-8f48-e2a1743df431'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,32,'تصنيف الغذاء 7','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الغذاء، وطابقه مع الفئة المناسبة.","pairs":[{"left":"تفاح","right":"فواكه"},{"left":"بصل","right":"خضروات"},{"left":"عدس","right":"حبوب"},{"left":"قشطة","right":"ألبان"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الغذاء.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":32}'::jsonb,'[]'::jsonb,'0f817487916472d6ab536fdd182a4e0a69244846f80929b76ab1cbe0a9876f48' from public.game_levels where id='773ae080-351f-580d-8f48-e2a1743df431'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=32
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('773ae080-351f-580d-8f48-e2a1743df431'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الغذاء.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('64ae0697-e889-561d-9711-605dff8a2e1f'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,33,'تصنيف الغذاء 8','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الغذاء، وطابقه مع الفئة المناسبة.","pairs":[{"left":"موز","right":"فواكه"},{"left":"طماطم","right":"خضروات"},{"left":"أرز","right":"حبوب"},{"left":"كريمة","right":"ألبان"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الغذاء.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":33}'::jsonb,'[]'::jsonb,'9011ef38a4ba2b341d05cf93b315ee3a443dc5e8c99ec5b2395566401166754b' from public.game_levels where id='64ae0697-e889-561d-9711-605dff8a2e1f'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=33
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('64ae0697-e889-561d-9711-605dff8a2e1f'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الغذاء.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('038e5b0e-0122-5a17-803c-4d8fb7b17239'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,34,'تصنيف الغذاء 9','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الغذاء، وطابقه مع الفئة المناسبة.","pairs":[{"left":"عنب","right":"فواكه"},{"left":"فلفل","right":"خضروات"},{"left":"شوفان","right":"حبوب"},{"left":"جبن","right":"ألبان"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الغذاء.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":34}'::jsonb,'[]'::jsonb,'584a3db4c1f84c388e3dc01156f7c42024f2a652f0671615a94f1ab9f0ab99f7' from public.game_levels where id='038e5b0e-0122-5a17-803c-4d8fb7b17239'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=34
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('038e5b0e-0122-5a17-803c-4d8fb7b17239'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الغذاء.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('e3722a4e-f985-5944-b72d-b46377745c9d'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,35,'تصنيف الغذاء 10','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الغذاء، وطابقه مع الفئة المناسبة.","pairs":[{"left":"برتقال","right":"فواكه"},{"left":"قرع","right":"خضروات"},{"left":"سمسم","right":"حبوب"},{"left":"لبنة","right":"ألبان"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الغذاء.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":35}'::jsonb,'[]'::jsonb,'a41c926c013a2553524cf62ac05b666aa0396edf033dadf4f1f4556ef07b178a' from public.game_levels where id='e3722a4e-f985-5944-b72d-b46377745c9d'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=35
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('e3722a4e-f985-5944-b72d-b46377745c9d'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الغذاء.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('fa028a9c-b42f-50b9-9b6b-fca0e23e1326'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,36,'تصنيف الغذاء 11','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الغذاء، وطابقه مع الفئة المناسبة.","pairs":[{"left":"كمثرى","right":"فواكه"},{"left":"جزر","right":"خضروات"},{"left":"قمح","right":"حبوب"},{"left":"لبن","right":"ألبان"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الغذاء.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":36}'::jsonb,'[]'::jsonb,'d757f077ab198cc446760da2e1ffac563b2c6b5367a51617c01848afaff145d7' from public.game_levels where id='fa028a9c-b42f-50b9-9b6b-fca0e23e1326'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=36
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('fa028a9c-b42f-50b9-9b6b-fca0e23e1326'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الغذاء.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('51dad446-1f40-524d-b3c9-94ed07c1328b'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,37,'تصنيف الغذاء 12','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الغذاء، وطابقه مع الفئة المناسبة.","pairs":[{"left":"مانجو","right":"فواكه"},{"left":"بطاطس","right":"خضروات"},{"left":"شعير","right":"حبوب"},{"left":"قشطة","right":"ألبان"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الغذاء.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":37}'::jsonb,'[]'::jsonb,'b21736ec89a4851b1f3888d1203d5a980679ac5df1869d7b3eda43ffc12866a1' from public.game_levels where id='51dad446-1f40-524d-b3c9-94ed07c1328b'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=37
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('51dad446-1f40-524d-b3c9-94ed07c1328b'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الغذاء.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('8653f597-8911-5593-bdf6-ca3d9b1c7d6e'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,38,'تصنيف الغذاء 13','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الغذاء، وطابقه مع الفئة المناسبة.","pairs":[{"left":"خوخ","right":"فواكه"},{"left":"طماطم","right":"خضروات"},{"left":"دخن","right":"حبوب"},{"left":"كريمة","right":"ألبان"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الغذاء.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":38}'::jsonb,'[]'::jsonb,'a715ff63b678895c99c64890bca034ab0fc2d52de03961d22734e06a1b8eb3ef' from public.game_levels where id='8653f597-8911-5593-bdf6-ca3d9b1c7d6e'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=38
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('8653f597-8911-5593-bdf6-ca3d9b1c7d6e'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الغذاء.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('8b7c3f81-5ba1-5d4f-a974-b98dccb84fce'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,39,'تصنيف الغذاء 14','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الغذاء، وطابقه مع الفئة المناسبة.","pairs":[{"left":"كيوي","right":"فواكه"},{"left":"خس","right":"خضروات"},{"left":"عدس","right":"حبوب"},{"left":"زبادي","right":"ألبان"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الغذاء.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":39}'::jsonb,'[]'::jsonb,'a23f14d84bbf11bd18c65b5e8b90659e7053730ba8a8f28639b47e532a2bfaf0' from public.game_levels where id='8b7c3f81-5ba1-5d4f-a974-b98dccb84fce'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=39
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('8b7c3f81-5ba1-5d4f-a974-b98dccb84fce'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الغذاء.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('d32d2b2c-c8ab-5d80-b6b5-94a30f569a53'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,40,'تصنيف الغذاء 15','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الغذاء، وطابقه مع الفئة المناسبة.","pairs":[{"left":"تفاح","right":"فواكه"},{"left":"قرع","right":"خضروات"},{"left":"أرز","right":"حبوب"},{"left":"زبدة","right":"ألبان"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الغذاء.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":40}'::jsonb,'[]'::jsonb,'309c0556ca15ddbe9022b17052fcf67990aa2b2afb697f57c153fff85b3e9bce' from public.game_levels where id='d32d2b2c-c8ab-5d80-b6b5-94a30f569a53'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=40
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('d32d2b2c-c8ab-5d80-b6b5-94a30f569a53'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الغذاء.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('dc1e20c3-d4aa-5027-9be4-6e5e27713178'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,41,'تصنيف الغذاء 16','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الغذاء، وطابقه مع الفئة المناسبة.","pairs":[{"left":"موز","right":"فواكه"},{"left":"خيار","right":"خضروات"},{"left":"ذرة","right":"حبوب"},{"left":"حليب","right":"ألبان"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الغذاء.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":41}'::jsonb,'[]'::jsonb,'46627099a57c4cd7ea48f4c8068ca8673454164328b19b721034150a7f21359c' from public.game_levels where id='dc1e20c3-d4aa-5027-9be4-6e5e27713178'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=41
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('dc1e20c3-d4aa-5027-9be4-6e5e27713178'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الغذاء.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('69671f9a-4e78-5686-9d4f-5aed47f55c6a'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,42,'تصنيف الغذاء 17','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الغذاء، وطابقه مع الفئة المناسبة.","pairs":[{"left":"عنب","right":"فواكه"},{"left":"بطاطس","right":"خضروات"},{"left":"سمسم","right":"حبوب"},{"left":"قشطة","right":"ألبان"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الغذاء.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":42}'::jsonb,'[]'::jsonb,'e6b14695cd3e1451b3740375695fc4fee0e4a4b315583914c9669e6c11469039' from public.game_levels where id='69671f9a-4e78-5686-9d4f-5aed47f55c6a'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=42
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('69671f9a-4e78-5686-9d4f-5aed47f55c6a'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الغذاء.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('3f18a910-83d8-590b-91fb-6f76e2796b77'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,43,'تصنيف الغذاء 18','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الغذاء، وطابقه مع الفئة المناسبة.","pairs":[{"left":"برتقال","right":"فواكه"},{"left":"بصل","right":"خضروات"},{"left":"قمح","right":"حبوب"},{"left":"كريمة","right":"ألبان"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الغذاء.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":43}'::jsonb,'[]'::jsonb,'d1227a4d3c648e5faa956cecd9a0f33bba031c7e34e7d0f35b048147dfb62b3d' from public.game_levels where id='3f18a910-83d8-590b-91fb-6f76e2796b77'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=43
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('3f18a910-83d8-590b-91fb-6f76e2796b77'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الغذاء.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('2d51fe5b-be59-5ff2-a614-ba96c809cabe'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,44,'تصنيف الغذاء 19','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الغذاء، وطابقه مع الفئة المناسبة.","pairs":[{"left":"كمثرى","right":"فواكه"},{"left":"خس","right":"خضروات"},{"left":"شعير","right":"حبوب"},{"left":"زبادي","right":"ألبان"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الغذاء.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":44}'::jsonb,'[]'::jsonb,'e29660ea2ed28d0566451a5e5904c9b0f94efef816b679ddcdeb4f6190a944f1' from public.game_levels where id='2d51fe5b-be59-5ff2-a614-ba96c809cabe'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=44
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('2d51fe5b-be59-5ff2-a614-ba96c809cabe'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الغذاء.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('d80dc9bf-a2af-53f6-9070-30b89faa2476'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,45,'تصنيف الغذاء 20','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الغذاء، وطابقه مع الفئة المناسبة.","pairs":[{"left":"مانجو","right":"فواكه"},{"left":"فلفل","right":"خضروات"},{"left":"شوفان","right":"حبوب"},{"left":"زبدة","right":"ألبان"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الغذاء.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":45}'::jsonb,'[]'::jsonb,'39db3ea3cfc9ae94d4e63daddac0eef26997de10678857592824579ef0de206a' from public.game_levels where id='d80dc9bf-a2af-53f6-9070-30b89faa2476'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=45
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('d80dc9bf-a2af-53f6-9070-30b89faa2476'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الغذاء.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('ea4ded85-57c8-573f-8a9c-34422d994777'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,46,'تصنيف الغذاء 21','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الغذاء، وطابقه مع الفئة المناسبة.","pairs":[{"left":"خوخ","right":"فواكه"},{"left":"خيار","right":"خضروات"},{"left":"عدس","right":"حبوب"},{"left":"حليب","right":"ألبان"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الغذاء.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":46}'::jsonb,'[]'::jsonb,'0d22102c69b19205f947e921dfbd8c7454712197b0fa22b1b303367e4beb5e0a' from public.game_levels where id='ea4ded85-57c8-573f-8a9c-34422d994777'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=46
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('ea4ded85-57c8-573f-8a9c-34422d994777'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الغذاء.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('87ae1595-8729-5d17-81a5-bf436503c796'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,47,'تصنيف الغذاء 22','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الغذاء، وطابقه مع الفئة المناسبة.","pairs":[{"left":"كيوي","right":"فواكه"},{"left":"جزر","right":"خضروات"},{"left":"أرز","right":"حبوب"},{"left":"جبن","right":"ألبان"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الغذاء.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":47}'::jsonb,'[]'::jsonb,'06cfe683c1c25cc60dbb558fe76f11fd8187c07c5e32b0d9604b13e4e2591528' from public.game_levels where id='87ae1595-8729-5d17-81a5-bf436503c796'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=47
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('87ae1595-8729-5d17-81a5-bf436503c796'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الغذاء.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('f9360189-874b-5f1b-9eb8-7ec6390f3b9f'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,48,'تصنيف الغذاء 23','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الغذاء، وطابقه مع الفئة المناسبة.","pairs":[{"left":"تفاح","right":"فواكه"},{"left":"بصل","right":"خضروات"},{"left":"ذرة","right":"حبوب"},{"left":"لبنة","right":"ألبان"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الغذاء.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":48}'::jsonb,'[]'::jsonb,'a50f7f7af363b2b0c689a1e37ad37cbf7cbfe4cd26492eabc898879a58a12855' from public.game_levels where id='f9360189-874b-5f1b-9eb8-7ec6390f3b9f'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=48
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('f9360189-874b-5f1b-9eb8-7ec6390f3b9f'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الغذاء.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('8cfd6f88-6fe6-5065-9819-e8ccb422b73c'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,49,'تصنيف الغذاء 24','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الغذاء، وطابقه مع الفئة المناسبة.","pairs":[{"left":"موز","right":"فواكه"},{"left":"طماطم","right":"خضروات"},{"left":"دخن","right":"حبوب"},{"left":"لبن","right":"ألبان"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الغذاء.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":49}'::jsonb,'[]'::jsonb,'c3a53186f098a6d9ba5e0f99f01b89b4e9819cb42e99e403e2173a47a6b5488b' from public.game_levels where id='8cfd6f88-6fe6-5065-9819-e8ccb422b73c'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=49
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('8cfd6f88-6fe6-5065-9819-e8ccb422b73c'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الغذاء.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('3a043228-4005-5904-9dac-0e64271907e7'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,50,'تصنيف الغذاء 25','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الغذاء، وطابقه مع الفئة المناسبة.","pairs":[{"left":"عنب","right":"فواكه"},{"left":"فلفل","right":"خضروات"},{"left":"قمح","right":"حبوب"},{"left":"زبدة","right":"ألبان"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الغذاء.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":50}'::jsonb,'[]'::jsonb,'bbbef90899c2c837294d6b65461b3a9ba06766fda424ab9bd0c81d1c18372e2d' from public.game_levels where id='3a043228-4005-5904-9dac-0e64271907e7'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=50
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('3a043228-4005-5904-9dac-0e64271907e7'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الغذاء.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('d8bfc36c-5ace-58c6-9be0-d66577c1a855'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,51,'تصنيف وسائل النقل 1','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف وسائل النقل، وطابقه مع الفئة المناسبة.","pairs":[{"left":"دراجة نارية","right":"برية"},{"left":"طائرة شحن","right":"جوية"},{"left":"زورق","right":"بحرية"},{"left":"قطار شحن","right":"سكك حديدية"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف وسائل النقل.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":51}'::jsonb,'[]'::jsonb,'16f28368bb238588c36bcf5401773134501121bdc070829e59d928685c85ab28' from public.game_levels where id='d8bfc36c-5ace-58c6-9be0-d66577c1a855'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=51
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('d8bfc36c-5ace-58c6-9be0-d66577c1a855'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف وسائل النقل.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('4c3802d9-9b96-57c3-aed1-346320b64222'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,52,'تصنيف وسائل النقل 2','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف وسائل النقل، وطابقه مع الفئة المناسبة.","pairs":[{"left":"جرار","right":"برية"},{"left":"مقاتلة","right":"جوية"},{"left":"ناقلة نفط","right":"بحرية"},{"left":"قطار كهربائي","right":"سكك حديدية"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف وسائل النقل.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":52}'::jsonb,'[]'::jsonb,'2b097d3bff09dc98127a8e64b7368a0ca1f5f85d93c322a1d2013ebb4a6e70a6' from public.game_levels where id='4c3802d9-9b96-57c3-aed1-346320b64222'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=52
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('4c3802d9-9b96-57c3-aed1-346320b64222'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف وسائل النقل.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('df894d93-5b64-5f37-b862-2b91114466d9'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,53,'تصنيف وسائل النقل 3','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف وسائل النقل، وطابقه مع الفئة المناسبة.","pairs":[{"left":"سيارة إسعاف","right":"برية"},{"left":"طائرة ورقية","right":"جوية"},{"left":"سفينة","right":"بحرية"},{"left":"ترام","right":"سكك حديدية"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف وسائل النقل.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":53}'::jsonb,'[]'::jsonb,'4162c5d782ed803359dc3d413bba90e15cdf3a02cf226c120aee909e5f8eaeae' from public.game_levels where id='df894d93-5b64-5f37-b862-2b91114466d9'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=53
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('df894d93-5b64-5f37-b862-2b91114466d9'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف وسائل النقل.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('8c55faee-2c34-5c62-82df-2a11d1c4f146'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,54,'تصنيف وسائل النقل 4','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف وسائل النقل، وطابقه مع الفئة المناسبة.","pairs":[{"left":"سيارة شرطة","right":"برية"},{"left":"طائرة","right":"جوية"},{"left":"عبارة","right":"بحرية"},{"left":"قطار جبلي","right":"سكك حديدية"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف وسائل النقل.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":54}'::jsonb,'[]'::jsonb,'f81115cce7a6da5a226da8e40f93e651e2f3278b50de6799828ae96d57dab31b' from public.game_levels where id='8c55faee-2c34-5c62-82df-2a11d1c4f146'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=54
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('8c55faee-2c34-5c62-82df-2a11d1c4f146'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف وسائل النقل.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('0ae566ae-453d-5ffb-a8ad-afffd344ff8b'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,55,'تصنيف وسائل النقل 5','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف وسائل النقل، وطابقه مع الفئة المناسبة.","pairs":[{"left":"سيارة","right":"برية"},{"left":"منطاد","right":"جوية"},{"left":"يخت","right":"بحرية"},{"left":"قطار","right":"سكك حديدية"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف وسائل النقل.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":55}'::jsonb,'[]'::jsonb,'6bfd66b640a1c8de0c59ba683b1234e85904d939282efc90918f6996d2ba722e' from public.game_levels where id='0ae566ae-453d-5ffb-a8ad-afffd344ff8b'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=55
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('0ae566ae-453d-5ffb-a8ad-afffd344ff8b'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف وسائل النقل.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('9c578d99-046b-51fa-9443-2dcfb85b2e8d'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,56,'تصنيف وسائل النقل 6','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف وسائل النقل، وطابقه مع الفئة المناسبة.","pairs":[{"left":"حافلة","right":"برية"},{"left":"طائرة شراعية","right":"جوية"},{"left":"قارب شراعي","right":"بحرية"},{"left":"قطار سريع","right":"سكك حديدية"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف وسائل النقل.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":56}'::jsonb,'[]'::jsonb,'98e93e85c689b991b361afda0f8d97cf80afe15597a9a3256bea106fb8ddeff2' from public.game_levels where id='9c578d99-046b-51fa-9443-2dcfb85b2e8d'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=56
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('9c578d99-046b-51fa-9443-2dcfb85b2e8d'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف وسائل النقل.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('6e597c9e-0fe4-5ccd-85ef-0dd9742fbd07'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,57,'تصنيف وسائل النقل 7','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف وسائل النقل، وطابقه مع الفئة المناسبة.","pairs":[{"left":"شاحنة","right":"برية"},{"left":"مقاتلة","right":"جوية"},{"left":"قارب","right":"بحرية"},{"left":"قطار بخاري","right":"سكك حديدية"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف وسائل النقل.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":57}'::jsonb,'[]'::jsonb,'8da2fced7aba2c12be526e39fe5fa2d495e4f5966b073f4378cfb4df9845f34b' from public.game_levels where id='6e597c9e-0fe4-5ccd-85ef-0dd9742fbd07'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=57
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('6e597c9e-0fe4-5ccd-85ef-0dd9742fbd07'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف وسائل النقل.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('41904803-2c73-5512-9910-7cecbfba6598'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,58,'تصنيف وسائل النقل 8','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف وسائل النقل، وطابقه مع الفئة المناسبة.","pairs":[{"left":"دراجة","right":"برية"},{"left":"مكوك فضائي","right":"جوية"},{"left":"غواصة","right":"بحرية"},{"left":"مترو","right":"سكك حديدية"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف وسائل النقل.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":58}'::jsonb,'[]'::jsonb,'6075173571390310cc9b9b6684d85867ec0f0bec950aef9acf855b0fb6dfedc5' from public.game_levels where id='41904803-2c73-5512-9910-7cecbfba6598'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=58
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('41904803-2c73-5512-9910-7cecbfba6598'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف وسائل النقل.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('c9b54a81-d8e9-5562-a27c-741a59049d5b'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,59,'تصنيف وسائل النقل 9','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف وسائل النقل، وطابقه مع الفئة المناسبة.","pairs":[{"left":"دراجة نارية","right":"برية"},{"left":"طائرة","right":"جوية"},{"left":"ناقلة نفط","right":"بحرية"},{"left":"قطار جبلي","right":"سكك حديدية"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف وسائل النقل.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":59}'::jsonb,'[]'::jsonb,'9a11b12eb1e88bd27b7682e89feaa80f520db4b7031f037e95d75ec28d52eaa1' from public.game_levels where id='c9b54a81-d8e9-5562-a27c-741a59049d5b'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=59
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('c9b54a81-d8e9-5562-a27c-741a59049d5b'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف وسائل النقل.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('8e4b5166-8811-5aac-aa1b-dd44d35e27ce'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,60,'تصنيف وسائل النقل 10','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف وسائل النقل، وطابقه مع الفئة المناسبة.","pairs":[{"left":"جرار","right":"برية"},{"left":"مروحية","right":"جوية"},{"left":"سفينة","right":"بحرية"},{"left":"قطار","right":"سكك حديدية"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف وسائل النقل.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":60}'::jsonb,'[]'::jsonb,'62509670d04ebe56ea1a4b0830ca7b23339e8160dafd27d62bb77038852fcc04' from public.game_levels where id='8e4b5166-8811-5aac-aa1b-dd44d35e27ce'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=60
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('8e4b5166-8811-5aac-aa1b-dd44d35e27ce'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف وسائل النقل.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('f4f6a74a-a5e1-5743-9970-556a65c56be2'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,61,'تصنيف وسائل النقل 11','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف وسائل النقل، وطابقه مع الفئة المناسبة.","pairs":[{"left":"سيارة إسعاف","right":"برية"},{"left":"طائرة شراعية","right":"جوية"},{"left":"عبارة","right":"بحرية"},{"left":"قطار سريع","right":"سكك حديدية"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف وسائل النقل.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":61}'::jsonb,'[]'::jsonb,'956cda9c15f0767cf0439ed1dff8619097a7b09ff6bb9071c6fca811b9f866be' from public.game_levels where id='f4f6a74a-a5e1-5743-9970-556a65c56be2'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=61
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('f4f6a74a-a5e1-5743-9970-556a65c56be2'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف وسائل النقل.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('d0d25e78-891f-53f2-9d45-35a9959d6fff'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,62,'تصنيف وسائل النقل 12','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف وسائل النقل، وطابقه مع الفئة المناسبة.","pairs":[{"left":"سيارة شرطة","right":"برية"},{"left":"طائرة شحن","right":"جوية"},{"left":"زورق","right":"بحرية"},{"left":"قطار بخاري","right":"سكك حديدية"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف وسائل النقل.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":62}'::jsonb,'[]'::jsonb,'0f06ca625970774477558def0bcee0203c62afaaf1ddac421c3db59158e696c9' from public.game_levels where id='d0d25e78-891f-53f2-9d45-35a9959d6fff'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=62
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('d0d25e78-891f-53f2-9d45-35a9959d6fff'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف وسائل النقل.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('2f5110d5-a586-5004-b64f-84eab5705ef1'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,63,'تصنيف وسائل النقل 13','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف وسائل النقل، وطابقه مع الفئة المناسبة.","pairs":[{"left":"سيارة","right":"برية"},{"left":"مكوك فضائي","right":"جوية"},{"left":"قارب شراعي","right":"بحرية"},{"left":"مترو","right":"سكك حديدية"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف وسائل النقل.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":63}'::jsonb,'[]'::jsonb,'921a98cd5b242516f3c7999367df2a0928ce46bb577977021bf4fa75588e3849' from public.game_levels where id='2f5110d5-a586-5004-b64f-84eab5705ef1'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=63
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('2f5110d5-a586-5004-b64f-84eab5705ef1'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف وسائل النقل.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('55bbf9eb-8db3-519b-80eb-f6628524f273'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,64,'تصنيف وسائل النقل 14','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف وسائل النقل، وطابقه مع الفئة المناسبة.","pairs":[{"left":"حافلة","right":"برية"},{"left":"طائرة ورقية","right":"جوية"},{"left":"قارب","right":"بحرية"},{"left":"قطار شحن","right":"سكك حديدية"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف وسائل النقل.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":64}'::jsonb,'[]'::jsonb,'96d4c4cc6d38a79ebb2a87970844f7a69d7994396c32149c5ae83e4c205ebd86' from public.game_levels where id='55bbf9eb-8db3-519b-80eb-f6628524f273'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=64
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('55bbf9eb-8db3-519b-80eb-f6628524f273'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف وسائل النقل.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('c476ab34-9869-55a9-9bfd-3c3f593b1a20'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,65,'تصنيف وسائل النقل 15','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف وسائل النقل، وطابقه مع الفئة المناسبة.","pairs":[{"left":"شاحنة","right":"برية"},{"left":"مروحية","right":"جوية"},{"left":"غواصة","right":"بحرية"},{"left":"قطار كهربائي","right":"سكك حديدية"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف وسائل النقل.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":65}'::jsonb,'[]'::jsonb,'3eac5f0c19c38f30c2cba62102a947eb461cc8d522ad20a1723162662faeeb4a' from public.game_levels where id='c476ab34-9869-55a9-9bfd-3c3f593b1a20'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=65
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('c476ab34-9869-55a9-9bfd-3c3f593b1a20'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف وسائل النقل.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('82605174-cac4-5808-80a6-15796c1f0ebf'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,66,'تصنيف وسائل النقل 16','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف وسائل النقل، وطابقه مع الفئة المناسبة.","pairs":[{"left":"دراجة","right":"برية"},{"left":"منطاد","right":"جوية"},{"left":"يخت","right":"بحرية"},{"left":"ترام","right":"سكك حديدية"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف وسائل النقل.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":66}'::jsonb,'[]'::jsonb,'ebe5fe2fb8acfe0dcde6b5b389b9dd13c94572d5630967064b37c5ded0a7ce90' from public.game_levels where id='82605174-cac4-5808-80a6-15796c1f0ebf'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=66
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('82605174-cac4-5808-80a6-15796c1f0ebf'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف وسائل النقل.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('93aae315-e4a6-50f5-88a0-05f757883c6b'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,67,'تصنيف وسائل النقل 17','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف وسائل النقل، وطابقه مع الفئة المناسبة.","pairs":[{"left":"دراجة نارية","right":"برية"},{"left":"طائرة شحن","right":"جوية"},{"left":"سفينة","right":"بحرية"},{"left":"قطار بخاري","right":"سكك حديدية"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف وسائل النقل.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":67}'::jsonb,'[]'::jsonb,'6348e5209c0c16893049f91ca6af87613f088548c2c4647492533a8ef9a0ab05' from public.game_levels where id='93aae315-e4a6-50f5-88a0-05f757883c6b'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=67
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('93aae315-e4a6-50f5-88a0-05f757883c6b'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف وسائل النقل.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('ce71544a-4b45-533d-87aa-562305e4fd2a'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,68,'تصنيف وسائل النقل 18','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف وسائل النقل، وطابقه مع الفئة المناسبة.","pairs":[{"left":"جرار","right":"برية"},{"left":"مقاتلة","right":"جوية"},{"left":"عبارة","right":"بحرية"},{"left":"مترو","right":"سكك حديدية"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف وسائل النقل.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":68}'::jsonb,'[]'::jsonb,'7ab6df2af1325a6eeac8661bb58f0d9868b321067dd0a7323c3e3b1c5fe5f856' from public.game_levels where id='ce71544a-4b45-533d-87aa-562305e4fd2a'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=68
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('ce71544a-4b45-533d-87aa-562305e4fd2a'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف وسائل النقل.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('7a672ecb-ba03-568f-98fb-55a8d89d5918'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,69,'تصنيف وسائل النقل 19','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف وسائل النقل، وطابقه مع الفئة المناسبة.","pairs":[{"left":"سيارة إسعاف","right":"برية"},{"left":"طائرة ورقية","right":"جوية"},{"left":"زورق","right":"بحرية"},{"left":"قطار شحن","right":"سكك حديدية"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف وسائل النقل.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":69}'::jsonb,'[]'::jsonb,'9d51c25d37c56cf67ae377884351632ba57eb77ac10a26152afb691003ccf0c3' from public.game_levels where id='7a672ecb-ba03-568f-98fb-55a8d89d5918'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=69
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('7a672ecb-ba03-568f-98fb-55a8d89d5918'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف وسائل النقل.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('82c9d043-6d5b-5044-ab7e-90acc74b5074'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,70,'تصنيف وسائل النقل 20','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف وسائل النقل، وطابقه مع الفئة المناسبة.","pairs":[{"left":"سيارة شرطة","right":"برية"},{"left":"طائرة","right":"جوية"},{"left":"ناقلة نفط","right":"بحرية"},{"left":"قطار كهربائي","right":"سكك حديدية"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف وسائل النقل.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":70}'::jsonb,'[]'::jsonb,'d46e51696c29573828fe2a33e7df21330c93944f6e42355204274062d7a24237' from public.game_levels where id='82c9d043-6d5b-5044-ab7e-90acc74b5074'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=70
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('82c9d043-6d5b-5044-ab7e-90acc74b5074'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف وسائل النقل.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('b88cef99-5d5f-57b1-8a29-430869a242ab'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,71,'تصنيف وسائل النقل 21','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف وسائل النقل، وطابقه مع الفئة المناسبة.","pairs":[{"left":"سيارة","right":"برية"},{"left":"منطاد","right":"جوية"},{"left":"قارب","right":"بحرية"},{"left":"ترام","right":"سكك حديدية"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف وسائل النقل.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":71}'::jsonb,'[]'::jsonb,'a997431c4b0cde411d6a1f413f1425453abed34cb748be8377b24cb3ec8ea39a' from public.game_levels where id='b88cef99-5d5f-57b1-8a29-430869a242ab'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=71
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('b88cef99-5d5f-57b1-8a29-430869a242ab'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف وسائل النقل.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('49d3906d-df9f-55a0-9bfa-2a19176401bf'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,72,'تصنيف وسائل النقل 22','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف وسائل النقل، وطابقه مع الفئة المناسبة.","pairs":[{"left":"حافلة","right":"برية"},{"left":"طائرة شراعية","right":"جوية"},{"left":"غواصة","right":"بحرية"},{"left":"قطار جبلي","right":"سكك حديدية"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف وسائل النقل.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":72}'::jsonb,'[]'::jsonb,'82df9661399b925f009aca2805f33a255286d864a0bd5718b0e2f91ef6c10df1' from public.game_levels where id='49d3906d-df9f-55a0-9bfa-2a19176401bf'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=72
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('49d3906d-df9f-55a0-9bfa-2a19176401bf'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف وسائل النقل.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('5f5b8207-0c57-5b28-8be1-850bd68ce51f'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,73,'تصنيف وسائل النقل 23','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف وسائل النقل، وطابقه مع الفئة المناسبة.","pairs":[{"left":"شاحنة","right":"برية"},{"left":"مقاتلة","right":"جوية"},{"left":"يخت","right":"بحرية"},{"left":"قطار","right":"سكك حديدية"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف وسائل النقل.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":73}'::jsonb,'[]'::jsonb,'0d2527aa065fd61f3f80f80f764f41ab24a0a2744ddf8d00be09a9c4b458feef' from public.game_levels where id='5f5b8207-0c57-5b28-8be1-850bd68ce51f'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=73
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('5f5b8207-0c57-5b28-8be1-850bd68ce51f'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف وسائل النقل.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('76110c58-755e-59e3-86ff-e8864f444c4f'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,74,'تصنيف وسائل النقل 24','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف وسائل النقل، وطابقه مع الفئة المناسبة.","pairs":[{"left":"دراجة","right":"برية"},{"left":"مكوك فضائي","right":"جوية"},{"left":"قارب شراعي","right":"بحرية"},{"left":"قطار سريع","right":"سكك حديدية"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف وسائل النقل.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":74}'::jsonb,'[]'::jsonb,'b0d4ffca57d1cf00c367afe849a3190fe9b11d228697d54948d171daf7c85f50' from public.game_levels where id='76110c58-755e-59e3-86ff-e8864f444c4f'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=74
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('76110c58-755e-59e3-86ff-e8864f444c4f'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف وسائل النقل.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('bd0a120e-d99a-58dc-b810-e61ef837c7f1'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,75,'تصنيف وسائل النقل 25','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف وسائل النقل، وطابقه مع الفئة المناسبة.","pairs":[{"left":"دراجة نارية","right":"برية"},{"left":"طائرة","right":"جوية"},{"left":"عبارة","right":"بحرية"},{"left":"قطار كهربائي","right":"سكك حديدية"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف وسائل النقل.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":75}'::jsonb,'[]'::jsonb,'db3f7ce222e955d860cdf55f4cfb2e89f42af98e610a2bbb55544191d191fe68' from public.game_levels where id='bd0a120e-d99a-58dc-b810-e61ef837c7f1'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=75
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('bd0a120e-d99a-58dc-b810-e61ef837c7f1'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف وسائل النقل.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('f297d7b7-27ff-54cb-9894-0be77f822f6c'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,76,'تصنيف الأدوات 1','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الأدوات، وطابقه مع الفئة المناسبة.","pairs":[{"left":"قلم تحديد","right":"كتابة"},{"left":"مقياس ضغط","right":"قياس"},{"left":"كماشة قص","right":"قطع"},{"left":"مصباح مكتب","right":"إضاءة"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الأدوات.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":76}'::jsonb,'[]'::jsonb,'798f628e9caa59fbf2d8fea8c85ebdc0cae367d6c9f62a1efcc78967da41e013' from public.game_levels where id='f297d7b7-27ff-54cb-9894-0be77f822f6c'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=76
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('f297d7b7-27ff-54cb-9894-0be77f822f6c'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الأدوات.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('215b6f4d-ebf8-5c5e-81a9-66c9a15ab054'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,77,'تصنيف الأدوات 2','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الأدوات، وطابقه مع الفئة المناسبة.","pairs":[{"left":"ريشة كتابة","right":"كتابة"},{"left":"مقياس سرعة","right":"قياس"},{"left":"مقص","right":"قطع"},{"left":"شمعة","right":"إضاءة"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الأدوات.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":77}'::jsonb,'[]'::jsonb,'2e54a1ca3dc92e38e928c98092184b5e0242648428b0fde0e3da68d58f73dd8a' from public.game_levels where id='215b6f4d-ebf8-5c5e-81a9-66c9a15ab054'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=77
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('215b6f4d-ebf8-5c5e-81a9-66c9a15ab054'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الأدوات.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('0208a5b9-3f9d-5bf6-b574-5585ef44794e'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,78,'تصنيف الأدوات 3','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الأدوات، وطابقه مع الفئة المناسبة.","pairs":[{"left":"قلم","right":"كتابة"},{"left":"شريط قياس","right":"قياس"},{"left":"سكين","right":"قطع"},{"left":"مصباح يدوي","right":"إضاءة"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الأدوات.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":78}'::jsonb,'[]'::jsonb,'02ca753bb89399797f92f3f910f27fc34176daf8230a33894bd208abff29b973' from public.game_levels where id='0208a5b9-3f9d-5bf6-b574-5585ef44794e'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=78
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('0208a5b9-3f9d-5bf6-b574-5585ef44794e'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الأدوات.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('cf755ffb-9ce0-5551-b1c7-1c99a3d233fa'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,79,'تصنيف الأدوات 4','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الأدوات، وطابقه مع الفئة المناسبة.","pairs":[{"left":"قلم رصاص","right":"كتابة"},{"left":"ميزان","right":"قياس"},{"left":"مشرط","right":"قطع"},{"left":"مصباح شارع","right":"إضاءة"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الأدوات.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":79}'::jsonb,'[]'::jsonb,'4d159ab37caf34c7b4e8b7beeb67e569ea434a541a6356888634fa20827c9f35' from public.game_levels where id='cf755ffb-9ce0-5551-b1c7-1c99a3d233fa'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=79
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('cf755ffb-9ce0-5551-b1c7-1c99a3d233fa'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الأدوات.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('5d742915-d4df-5d72-81fb-9cbc12fe82f8'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,80,'تصنيف الأدوات 5','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الأدوات، وطابقه مع الفئة المناسبة.","pairs":[{"left":"طبشور","right":"كتابة"},{"left":"ترمومتر","right":"قياس"},{"left":"شفرة","right":"قطع"},{"left":"كشاف","right":"إضاءة"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الأدوات.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":80}'::jsonb,'[]'::jsonb,'94fafe67f2779b7696badcbd5af603c5ff569b39549bd03b05f48fdb099e7deb' from public.game_levels where id='5d742915-d4df-5d72-81fb-9cbc12fe82f8'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=80
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('5d742915-d4df-5d72-81fb-9cbc12fe82f8'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الأدوات.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('2e017dce-390d-5d36-9365-33830d48a3b9'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,81,'تصنيف الأدوات 6','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الأدوات، وطابقه مع الفئة المناسبة.","pairs":[{"left":"فرشاة","right":"كتابة"},{"left":"منقلة","right":"قياس"},{"left":"منشار","right":"قطع"},{"left":"مصباح سقف","right":"إضاءة"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الأدوات.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":81}'::jsonb,'[]'::jsonb,'784f53504dea4ed7ca867a91cf6f11debaff6775c817fc1987a3898c4fe101ed' from public.game_levels where id='2e017dce-390d-5d36-9365-33830d48a3b9'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=81
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('2e017dce-390d-5d36-9365-33830d48a3b9'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الأدوات.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('7d5cd850-5bff-55c2-8695-4e3e280f32c2'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,82,'تصنيف الأدوات 7','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الأدوات، وطابقه مع الفئة المناسبة.","pairs":[{"left":"قلم حبر","right":"كتابة"},{"left":"مقياس سرعة","right":"قياس"},{"left":"فأس","right":"قطع"},{"left":"مصباح","right":"إضاءة"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الأدوات.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":82}'::jsonb,'[]'::jsonb,'8f60cf512dd3ed9c264cb4cd01e765505cd5e0c868e9523b27bb6dc43d15d638' from public.game_levels where id='7d5cd850-5bff-55c2-8695-4e3e280f32c2'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=82
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('7d5cd850-5bff-55c2-8695-4e3e280f32c2'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الأدوات.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('658d92c7-7279-556f-afba-3e8bb4cb26ff'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,83,'تصنيف الأدوات 8','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الأدوات، وطابقه مع الفئة المناسبة.","pairs":[{"left":"قلم تلوين","right":"كتابة"},{"left":"مسطرة","right":"قياس"},{"left":"قاطع ورق","right":"قطع"},{"left":"فانوس","right":"إضاءة"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الأدوات.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":83}'::jsonb,'[]'::jsonb,'fb83ecca3251c0fab7290cd667580221d906fa61de4c830e893aa42f5d0377df' from public.game_levels where id='658d92c7-7279-556f-afba-3e8bb4cb26ff'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=83
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('658d92c7-7279-556f-afba-3e8bb4cb26ff'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الأدوات.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('634a0a05-aa2d-538e-870c-911ef4a2973c'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,84,'تصنيف الأدوات 9','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الأدوات، وطابقه مع الفئة المناسبة.","pairs":[{"left":"قلم تحديد","right":"كتابة"},{"left":"ميزان","right":"قياس"},{"left":"مقص","right":"قطع"},{"left":"مصباح شارع","right":"إضاءة"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الأدوات.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":84}'::jsonb,'[]'::jsonb,'edf197b00eaa5fabba2db09b5bb4f9787da274629f5864da304e948bca392d44' from public.game_levels where id='634a0a05-aa2d-538e-870c-911ef4a2973c'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=84
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('634a0a05-aa2d-538e-870c-911ef4a2973c'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الأدوات.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('5105b61b-046e-5e42-8eef-147e2e91a881'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,85,'تصنيف الأدوات 10','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الأدوات، وطابقه مع الفئة المناسبة.","pairs":[{"left":"ريشة كتابة","right":"كتابة"},{"left":"ساعة إيقاف","right":"قياس"},{"left":"سكين","right":"قطع"},{"left":"كشاف","right":"إضاءة"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الأدوات.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":85}'::jsonb,'[]'::jsonb,'a10ce3ea58b50f2d54275e994b6f8db49bb65c9298fd43837da97531b14990ab' from public.game_levels where id='5105b61b-046e-5e42-8eef-147e2e91a881'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=85
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('5105b61b-046e-5e42-8eef-147e2e91a881'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الأدوات.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('cdd66064-b06f-5593-a09a-6b667c91e7d6'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,86,'تصنيف الأدوات 11','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الأدوات، وطابقه مع الفئة المناسبة.","pairs":[{"left":"قلم","right":"كتابة"},{"left":"منقلة","right":"قياس"},{"left":"مشرط","right":"قطع"},{"left":"مصباح سقف","right":"إضاءة"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الأدوات.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":86}'::jsonb,'[]'::jsonb,'4bfb32c14e2487daa95d8046155149f56a5a9ffe2c976b491ea584ab9460389f' from public.game_levels where id='cdd66064-b06f-5593-a09a-6b667c91e7d6'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=86
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('cdd66064-b06f-5593-a09a-6b667c91e7d6'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الأدوات.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('32fb9a10-8c86-56cc-8c0c-5d5e7a7ee5e0'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,87,'تصنيف الأدوات 12','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الأدوات، وطابقه مع الفئة المناسبة.","pairs":[{"left":"قلم رصاص","right":"كتابة"},{"left":"مقياس ضغط","right":"قياس"},{"left":"كماشة قص","right":"قطع"},{"left":"مصباح","right":"إضاءة"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الأدوات.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":87}'::jsonb,'[]'::jsonb,'94b0a3adc2e4ed0a2176267b20fa5d1760f60b0210a94b081578177936d4526b' from public.game_levels where id='32fb9a10-8c86-56cc-8c0c-5d5e7a7ee5e0'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=87
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('32fb9a10-8c86-56cc-8c0c-5d5e7a7ee5e0'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الأدوات.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('f4cb4b1f-9e5a-54ca-b11e-a6164648a084'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,88,'تصنيف الأدوات 13','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الأدوات، وطابقه مع الفئة المناسبة.","pairs":[{"left":"طبشور","right":"كتابة"},{"left":"مسطرة","right":"قياس"},{"left":"منشار","right":"قطع"},{"left":"فانوس","right":"إضاءة"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الأدوات.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":88}'::jsonb,'[]'::jsonb,'4e423953b5bf68a25b0e6902d050004fff08643a0fa2cbea863aadb734ac548c' from public.game_levels where id='f4cb4b1f-9e5a-54ca-b11e-a6164648a084'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=88
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('f4cb4b1f-9e5a-54ca-b11e-a6164648a084'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الأدوات.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('61a18168-65ac-5aba-bba5-6a471ddc55a2'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,89,'تصنيف الأدوات 14','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الأدوات، وطابقه مع الفئة المناسبة.","pairs":[{"left":"فرشاة","right":"كتابة"},{"left":"شريط قياس","right":"قياس"},{"left":"فأس","right":"قطع"},{"left":"مصباح مكتب","right":"إضاءة"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الأدوات.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":89}'::jsonb,'[]'::jsonb,'5ff08d0b522d28ceba3865f5bf12bf7142b344a3b0836ac554baa464338297c2' from public.game_levels where id='61a18168-65ac-5aba-bba5-6a471ddc55a2'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=89
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('61a18168-65ac-5aba-bba5-6a471ddc55a2'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الأدوات.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('d6b92a7e-71d4-5585-a0ef-6ffecec57421'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,90,'تصنيف الأدوات 15','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الأدوات، وطابقه مع الفئة المناسبة.","pairs":[{"left":"قلم حبر","right":"كتابة"},{"left":"ساعة إيقاف","right":"قياس"},{"left":"قاطع ورق","right":"قطع"},{"left":"شمعة","right":"إضاءة"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الأدوات.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":90}'::jsonb,'[]'::jsonb,'858c668032c6a0ae190c2059edbcffc6c9e7785fdb83de4974d31e9e13fb0bbc' from public.game_levels where id='d6b92a7e-71d4-5585-a0ef-6ffecec57421'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=90
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('d6b92a7e-71d4-5585-a0ef-6ffecec57421'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الأدوات.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('f31cc74c-4527-5053-a747-25dbe7d9bbdb'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,91,'تصنيف الأدوات 16','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الأدوات، وطابقه مع الفئة المناسبة.","pairs":[{"left":"قلم تلوين","right":"كتابة"},{"left":"ترمومتر","right":"قياس"},{"left":"شفرة","right":"قطع"},{"left":"مصباح يدوي","right":"إضاءة"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الأدوات.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":91}'::jsonb,'[]'::jsonb,'5175bfcb30b137ddd550426f9ba4765b8f6eadb74cb397f38180ee3747939e54' from public.game_levels where id='f31cc74c-4527-5053-a747-25dbe7d9bbdb'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=91
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('f31cc74c-4527-5053-a747-25dbe7d9bbdb'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الأدوات.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('7c2e4e1f-c76e-5be8-b984-45bb078766ad'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,92,'تصنيف الأدوات 17','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الأدوات، وطابقه مع الفئة المناسبة.","pairs":[{"left":"قلم تحديد","right":"كتابة"},{"left":"مقياس ضغط","right":"قياس"},{"left":"سكين","right":"قطع"},{"left":"مصباح","right":"إضاءة"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الأدوات.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":92}'::jsonb,'[]'::jsonb,'1128ca11c53a857de5a9392832aed37dcbf05f954560c10f55d449c627c472c8' from public.game_levels where id='7c2e4e1f-c76e-5be8-b984-45bb078766ad'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=92
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('7c2e4e1f-c76e-5be8-b984-45bb078766ad'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الأدوات.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('491f9328-418d-501f-ab0a-9bb27b26f596'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,93,'تصنيف الأدوات 18','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الأدوات، وطابقه مع الفئة المناسبة.","pairs":[{"left":"ريشة كتابة","right":"كتابة"},{"left":"مقياس سرعة","right":"قياس"},{"left":"مشرط","right":"قطع"},{"left":"فانوس","right":"إضاءة"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الأدوات.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":93}'::jsonb,'[]'::jsonb,'e5628b0913709a28c0c44e158b6ef05cf14f9ec1c04487a8d3aa67383b3a7ad4' from public.game_levels where id='491f9328-418d-501f-ab0a-9bb27b26f596'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=93
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('491f9328-418d-501f-ab0a-9bb27b26f596'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الأدوات.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('bb4132d4-da26-5ea8-b445-85a5e49280ea'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,94,'تصنيف الأدوات 19','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الأدوات، وطابقه مع الفئة المناسبة.","pairs":[{"left":"قلم","right":"كتابة"},{"left":"شريط قياس","right":"قياس"},{"left":"كماشة قص","right":"قطع"},{"left":"مصباح مكتب","right":"إضاءة"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الأدوات.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":94}'::jsonb,'[]'::jsonb,'1812e70a6ffd32de6b65ec480955db6569c0fa4457cacdab818b1f6cd3c49e40' from public.game_levels where id='bb4132d4-da26-5ea8-b445-85a5e49280ea'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=94
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('bb4132d4-da26-5ea8-b445-85a5e49280ea'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الأدوات.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('4ef90f66-f2c6-5e9e-bf36-373a954c0dbf'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,95,'تصنيف الأدوات 20','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الأدوات، وطابقه مع الفئة المناسبة.","pairs":[{"left":"قلم رصاص","right":"كتابة"},{"left":"ميزان","right":"قياس"},{"left":"مقص","right":"قطع"},{"left":"شمعة","right":"إضاءة"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الأدوات.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":95}'::jsonb,'[]'::jsonb,'2aeb536d1647ff377e6e96b0b7328c1614b961715dd6a653f59071633437b53d' from public.game_levels where id='4ef90f66-f2c6-5e9e-bf36-373a954c0dbf'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=95
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('4ef90f66-f2c6-5e9e-bf36-373a954c0dbf'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الأدوات.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('2d855218-3e76-5209-b480-88925bb52486'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,96,'تصنيف الأدوات 21','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الأدوات، وطابقه مع الفئة المناسبة.","pairs":[{"left":"طبشور","right":"كتابة"},{"left":"ترمومتر","right":"قياس"},{"left":"فأس","right":"قطع"},{"left":"مصباح يدوي","right":"إضاءة"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الأدوات.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":96}'::jsonb,'[]'::jsonb,'ae72e341a9f42ce13da4c3c92b7bed3eb06b3b8682e3c1c1a781a2a5891bdedd' from public.game_levels where id='2d855218-3e76-5209-b480-88925bb52486'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=96
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('2d855218-3e76-5209-b480-88925bb52486'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الأدوات.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('b723a532-7f32-5618-9934-bc52c210983a'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,97,'تصنيف الأدوات 22','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الأدوات، وطابقه مع الفئة المناسبة.","pairs":[{"left":"فرشاة","right":"كتابة"},{"left":"منقلة","right":"قياس"},{"left":"قاطع ورق","right":"قطع"},{"left":"مصباح شارع","right":"إضاءة"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الأدوات.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":97}'::jsonb,'[]'::jsonb,'d801cafdb4d054343d72132162f27a18c6859475be056fa43da04bd7d7cfc6d5' from public.game_levels where id='b723a532-7f32-5618-9934-bc52c210983a'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=97
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('b723a532-7f32-5618-9934-bc52c210983a'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الأدوات.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('2c0d3c09-61fe-5429-b634-51d0ecd4192f'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,98,'تصنيف الأدوات 23','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الأدوات، وطابقه مع الفئة المناسبة.","pairs":[{"left":"قلم حبر","right":"كتابة"},{"left":"مقياس سرعة","right":"قياس"},{"left":"شفرة","right":"قطع"},{"left":"كشاف","right":"إضاءة"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الأدوات.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":98}'::jsonb,'[]'::jsonb,'d3225b2e9a00b24743cfa24e4dd8e1ad1048c4b6a1bd76ca7746fd9ecca4203b' from public.game_levels where id='2c0d3c09-61fe-5429-b634-51d0ecd4192f'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=98
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('2c0d3c09-61fe-5429-b634-51d0ecd4192f'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الأدوات.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('abe881c1-3a53-54f7-b39c-7c33262e94a0'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,99,'تصنيف الأدوات 24','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الأدوات، وطابقه مع الفئة المناسبة.","pairs":[{"left":"قلم تلوين","right":"كتابة"},{"left":"مسطرة","right":"قياس"},{"left":"منشار","right":"قطع"},{"left":"مصباح سقف","right":"إضاءة"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الأدوات.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":99}'::jsonb,'[]'::jsonb,'5a5210ab0137c08765d03410bfb5228e044d74cb047b41fc047d2d078fc7fe60' from public.game_levels where id='abe881c1-3a53-54f7-b39c-7c33262e94a0'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=99
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('abe881c1-3a53-54f7-b39c-7c33262e94a0'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الأدوات.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('7f70e573-e171-54cf-8162-aee8753dacf8'::uuid,'41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid,100,'تصنيف الأدوات 25','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صنّف كل عنصر في مكانه الصحيح ضمن تصنيف الأدوات، وطابقه مع الفئة المناسبة.","pairs":[{"left":"قلم تحديد","right":"كتابة"},{"left":"ميزان","right":"قياس"},{"left":"مشرط","right":"قطع"},{"left":"شمعة","right":"إضاءة"}],"hints":["كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الأدوات.","ابدأ بالعنصر الذي تعرف صفته بوضوح.","راجع الفئات الأربع قبل اعتماد جميع المطابقات."],"explanation_ar":"كل عنصر يقابل فئته الصحيحة، واحرص على استخدام كل فئة مرة واحدة.","world_slug":"classification","level_number":100}'::jsonb,'[]'::jsonb,'22f8369db829a6ca3c25956a0861800eec3dc9e888f8de64d442ea0116920f5b' from public.game_levels where id='7f70e573-e171-54cf-8162-aee8753dacf8'::uuid and mode_id='41d603a7-4513-5f6a-931e-8cdb59f61ca5'::uuid and level_number=100
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('7f70e573-e171-54cf-8162-aee8753dacf8'::uuid,'كل عنصر ينتمي إلى فئة واحدة من فئات تصنيف الأدوات.','ابدأ بالعنصر الذي تعرف صفته بوضوح.','راجع الفئات الأربع قبل اعتماد جميع المطابقات.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('8d54c1af-b4a0-5c37-a2f3-94c2715f7182'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,1,'مغامرة الترتيب 1','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات دورة الماء من البداية إلى النهاية.","items":["تكاثف البخار","جريان الماء","تبخر الماء","هطول المطر","تكوّن السحب"],"answer":["تبخر الماء","تكاثف البخار","تكوّن السحب","هطول المطر","جريان الماء"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات دورة الماء.","world_slug":"adventure","level_number":1}'::jsonb,'[]'::jsonb,'39d99f60f9493898c2d1d83eda49081c69ee5a1701e2860dce4f12f10b139616' from public.game_levels where id='8d54c1af-b4a0-5c37-a2f3-94c2715f7182'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=1
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('8d54c1af-b4a0-5c37-a2f3-94c2715f7182'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('18871e86-95fb-5f4b-9244-3d6763c2c781'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,2,'مغامرة الترتيب 2','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات دورة الماء من البداية إلى النهاية.","items":["جريان الماء","تكاثف البخار","هطول المطر","تكوّن السحب","تجمع الماء"],"answer":["تكاثف البخار","تكوّن السحب","هطول المطر","جريان الماء","تجمع الماء"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات دورة الماء.","world_slug":"adventure","level_number":2}'::jsonb,'[]'::jsonb,'58aed8e0551afef0cbced887bbcc13c30513178b5709aa2611eec45dbadcfc51' from public.game_levels where id='18871e86-95fb-5f4b-9244-3d6763c2c781'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=2
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('18871e86-95fb-5f4b-9244-3d6763c2c781'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('32fce4d2-cd1a-508a-afb5-fe0c3fc23043'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,3,'مغامرة الترتيب 3','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات دورة الماء من البداية إلى النهاية.","items":["تكوّن السحب","هطول المطر","تكاثف البخار","جريان الماء","تبخر الماء","تجمع الماء"],"answer":["تبخر الماء","تكاثف البخار","تكوّن السحب","هطول المطر","جريان الماء","تجمع الماء"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات دورة الماء.","world_slug":"adventure","level_number":3}'::jsonb,'[]'::jsonb,'b2505acdcb04f12092e81b6ddfe7eb8eedf2eeecf61d2b114c7314bb63ace493' from public.game_levels where id='32fce4d2-cd1a-508a-afb5-fe0c3fc23043'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=3
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('32fce4d2-cd1a-508a-afb5-fe0c3fc23043'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('bf6f4e8c-8aca-5d78-9277-b7a8512740e6'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,4,'مغامرة الترتيب 4','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات دورة الماء من النهاية إلى البداية.","items":["جريان الماء","تبخر الماء","تكوّن السحب","تجمع الماء","تكاثف البخار","هطول المطر"],"answer":["تجمع الماء","جريان الماء","هطول المطر","تكوّن السحب","تكاثف البخار","تبخر الماء"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات دورة الماء.","world_slug":"adventure","level_number":4}'::jsonb,'[]'::jsonb,'7bdf3db74a2435922aeaf2e70669d5ea856336038acb738a7a0cc24341c792c9' from public.game_levels where id='bf6f4e8c-8aca-5d78-9277-b7a8512740e6'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=4
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('bf6f4e8c-8aca-5d78-9277-b7a8512740e6'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('151797e6-785f-5b0c-9a71-37dbb23aac50'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,5,'مغامرة الترتيب 5','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات نمو النبات من البداية إلى النهاية.","items":["ظهور الجذر","بذرة","إنبات","ظهور الساق","نمو الأوراق"],"answer":["بذرة","إنبات","ظهور الجذر","ظهور الساق","نمو الأوراق"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات نمو النبات.","world_slug":"adventure","level_number":5}'::jsonb,'[]'::jsonb,'6091843df34d85be22203ee98877bd57f69abc42d3b3f61e8862418cc780e79a' from public.game_levels where id='151797e6-785f-5b0c-9a71-37dbb23aac50'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=5
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('151797e6-785f-5b0c-9a71-37dbb23aac50'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('d06fc94f-4308-5892-890e-2383c8d51f40'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,6,'مغامرة الترتيب 6','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات نمو النبات من البداية إلى النهاية.","items":["ظهور الساق","نمو الأوراق","الإزهار","ظهور الجذر","إنبات"],"answer":["إنبات","ظهور الجذر","ظهور الساق","نمو الأوراق","الإزهار"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات نمو النبات.","world_slug":"adventure","level_number":6}'::jsonb,'[]'::jsonb,'e21b9a047421e1df46568f18b5efb8f4899865fbc8295f9b2f177e5f74a68ea9' from public.game_levels where id='d06fc94f-4308-5892-890e-2383c8d51f40'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=6
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('d06fc94f-4308-5892-890e-2383c8d51f40'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('20d8c4e3-084d-513f-94e0-5f17a595835c'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,7,'مغامرة الترتيب 7','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات نمو النبات من البداية إلى النهاية.","items":["إنبات","ظهور الساق","نمو الأوراق","ظهور الجذر","بذرة","الإزهار"],"answer":["بذرة","إنبات","ظهور الجذر","ظهور الساق","نمو الأوراق","الإزهار"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات نمو النبات.","world_slug":"adventure","level_number":7}'::jsonb,'[]'::jsonb,'985cf655398c00434e4244986c933280226cfe0b6d7e3b2ddcfaaf55e4b3ce83' from public.game_levels where id='20d8c4e3-084d-513f-94e0-5f17a595835c'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=7
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('20d8c4e3-084d-513f-94e0-5f17a595835c'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('5f5b1309-12c3-50f1-9c1c-b32fcabcc4de'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,8,'مغامرة الترتيب 8','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات نمو النبات من النهاية إلى البداية.","items":["إنبات","بذرة","الإزهار","ظهور الجذر","ظهور الساق","نمو الأوراق"],"answer":["الإزهار","نمو الأوراق","ظهور الساق","ظهور الجذر","إنبات","بذرة"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات نمو النبات.","world_slug":"adventure","level_number":8}'::jsonb,'[]'::jsonb,'4be267130ef1820614971b009df9fc649fc30b8fe6d977ca93ca6cdc7405ea97' from public.game_levels where id='5f5b1309-12c3-50f1-9c1c-b32fcabcc4de'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=8
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('5f5b1309-12c3-50f1-9c1c-b32fcabcc4de'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('2cf3cc4f-c253-52fe-a393-5564e06854c6'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,9,'مغامرة الترتيب 9','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات دورة حياة الفراشة من البداية إلى النهاية.","items":["وضع البيض","يرقة","فراشة بالغة","بيضة","شرنقة"],"answer":["بيضة","يرقة","شرنقة","فراشة بالغة","وضع البيض"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات دورة حياة الفراشة.","world_slug":"adventure","level_number":9}'::jsonb,'[]'::jsonb,'0bf9bc45e828f0a7b0a6c1d3c6be9bb044ccb796323fb0c6450d1b25be5e67bb' from public.game_levels where id='2cf3cc4f-c253-52fe-a393-5564e06854c6'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=9
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('2cf3cc4f-c253-52fe-a393-5564e06854c6'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('e1d92fc2-fea7-539f-a349-3536b1bb3506'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,10,'مغامرة الترتيب 10','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات دورة حياة الفراشة من البداية إلى النهاية.","items":["فقس البيض","فراشة بالغة","وضع البيض","يرقة","شرنقة"],"answer":["يرقة","شرنقة","فراشة بالغة","وضع البيض","فقس البيض"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات دورة حياة الفراشة.","world_slug":"adventure","level_number":10}'::jsonb,'[]'::jsonb,'209953cbecdd0daad2b658dd81eb7e8bed74ded42cc32a201dd9bc719f770926' from public.game_levels where id='e1d92fc2-fea7-539f-a349-3536b1bb3506'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=10
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('e1d92fc2-fea7-539f-a349-3536b1bb3506'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('dd58564e-7c83-5c2e-a22e-ced28a17a730'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,11,'مغامرة الترتيب 11','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات دورة حياة الفراشة من البداية إلى النهاية.","items":["شرنقة","فقس البيض","فراشة بالغة","يرقة","بيضة","وضع البيض"],"answer":["بيضة","يرقة","شرنقة","فراشة بالغة","وضع البيض","فقس البيض"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات دورة حياة الفراشة.","world_slug":"adventure","level_number":11}'::jsonb,'[]'::jsonb,'4ff813514baa5d7d8d9934dcd1e68f281723f22efc531c66add4539217adc813' from public.game_levels where id='dd58564e-7c83-5c2e-a22e-ced28a17a730'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=11
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('dd58564e-7c83-5c2e-a22e-ced28a17a730'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('fab27f40-bb4d-56de-8b69-6a7319824847'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,12,'مغامرة الترتيب 12','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات دورة حياة الفراشة من النهاية إلى البداية.","items":["بيضة","فراشة بالغة","فقس البيض","شرنقة","وضع البيض","يرقة"],"answer":["فقس البيض","وضع البيض","فراشة بالغة","شرنقة","يرقة","بيضة"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات دورة حياة الفراشة.","world_slug":"adventure","level_number":12}'::jsonb,'[]'::jsonb,'cd92e167f84ab5fa6e7f34a9033f9ec5951c1991dd3c855a88bd075de051a651' from public.game_levels where id='fab27f40-bb4d-56de-8b69-6a7319824847'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=12
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('fab27f40-bb4d-56de-8b69-6a7319824847'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('b7777189-5223-5dd5-bad4-b7a1ba07eac6'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,13,'مغامرة الترتيب 13','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات صناعة الخبز من البداية إلى النهاية.","items":["تشكيل الأرغفة","طحن الحبوب","حصاد القمح","عجن الدقيق","تخمير العجين"],"answer":["حصاد القمح","طحن الحبوب","عجن الدقيق","تخمير العجين","تشكيل الأرغفة"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات صناعة الخبز.","world_slug":"adventure","level_number":13}'::jsonb,'[]'::jsonb,'7cafabf0c1ba80b689b6f0a02013d05870555b7a318b24e66cc665a7f12063e6' from public.game_levels where id='b7777189-5223-5dd5-bad4-b7a1ba07eac6'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=13
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('b7777189-5223-5dd5-bad4-b7a1ba07eac6'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('7aae6710-a762-5903-89a6-2867e308ce55'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,14,'مغامرة الترتيب 14','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات صناعة الخبز من البداية إلى النهاية.","items":["خبز الأرغفة","تخمير العجين","عجن الدقيق","تشكيل الأرغفة","طحن الحبوب"],"answer":["طحن الحبوب","عجن الدقيق","تخمير العجين","تشكيل الأرغفة","خبز الأرغفة"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات صناعة الخبز.","world_slug":"adventure","level_number":14}'::jsonb,'[]'::jsonb,'b34609cc3ac329a0bbd802abf84e01aafc390c3785de8c86ca585feef7de0c98' from public.game_levels where id='7aae6710-a762-5903-89a6-2867e308ce55'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=14
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('7aae6710-a762-5903-89a6-2867e308ce55'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('63bed5ed-c2bc-57a0-b37b-e06177345bdf'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,15,'مغامرة الترتيب 15','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات صناعة الخبز من البداية إلى النهاية.","items":["خبز الأرغفة","عجن الدقيق","تشكيل الأرغفة","طحن الحبوب","حصاد القمح","تخمير العجين"],"answer":["حصاد القمح","طحن الحبوب","عجن الدقيق","تخمير العجين","تشكيل الأرغفة","خبز الأرغفة"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات صناعة الخبز.","world_slug":"adventure","level_number":15}'::jsonb,'[]'::jsonb,'37462f32b0d53d31c96f52c04ea5f601225b077477c688513a8ad3964fc83f70' from public.game_levels where id='63bed5ed-c2bc-57a0-b37b-e06177345bdf'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=15
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('63bed5ed-c2bc-57a0-b37b-e06177345bdf'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('0757b48b-dc72-5724-ac30-ce1a02109fb5'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,16,'مغامرة الترتيب 16','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات صناعة الخبز من النهاية إلى البداية.","items":["عجن الدقيق","حصاد القمح","تخمير العجين","تشكيل الأرغفة","خبز الأرغفة","طحن الحبوب"],"answer":["خبز الأرغفة","تشكيل الأرغفة","تخمير العجين","عجن الدقيق","طحن الحبوب","حصاد القمح"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات صناعة الخبز.","world_slug":"adventure","level_number":16}'::jsonb,'[]'::jsonb,'7cbb141599f46d94deae3a5e0e9fecc67c5a04b927109c062c7fbbbeac2e9de1' from public.game_levels where id='0757b48b-dc72-5724-ac30-ce1a02109fb5'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=16
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('0757b48b-dc72-5724-ac30-ce1a02109fb5'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('7a2c4e74-7546-562f-bf08-ff042bd0fbde'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,17,'مغامرة الترتيب 17','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات تحضير الشاي من البداية إلى النهاية.","items":["تركه لينقع","تسخين الماء","وضع أوراق الشاي","صب الماء الساخن","إضافة ما تفضله"],"answer":["تسخين الماء","وضع أوراق الشاي","صب الماء الساخن","تركه لينقع","إضافة ما تفضله"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات تحضير الشاي.","world_slug":"adventure","level_number":17}'::jsonb,'[]'::jsonb,'b04f2df21568374fc35068a26a6b5bf2c73355b6a94130f79824b03279afc1d4' from public.game_levels where id='7a2c4e74-7546-562f-bf08-ff042bd0fbde'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=17
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('7a2c4e74-7546-562f-bf08-ff042bd0fbde'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('41a3f47e-996d-5708-bbeb-4508c7aa28a9'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,18,'مغامرة الترتيب 18','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات تحضير الشاي من البداية إلى النهاية.","items":["صب الماء الساخن","وضع أوراق الشاي","تركه لينقع","إضافة ما تفضله","تقديم الشاي"],"answer":["وضع أوراق الشاي","صب الماء الساخن","تركه لينقع","إضافة ما تفضله","تقديم الشاي"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات تحضير الشاي.","world_slug":"adventure","level_number":18}'::jsonb,'[]'::jsonb,'5631bbd3d837cfca31060f6a7e9f2807ecdc61874fa4d8fe732480772b8dd3d9' from public.game_levels where id='41a3f47e-996d-5708-bbeb-4508c7aa28a9'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=18
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('41a3f47e-996d-5708-bbeb-4508c7aa28a9'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('30645973-7fb1-580d-9ff5-861312e7f805'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,19,'مغامرة الترتيب 19','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات تحضير الشاي من البداية إلى النهاية.","items":["وضع أوراق الشاي","إضافة ما تفضله","تقديم الشاي","تركه لينقع","صب الماء الساخن","تسخين الماء"],"answer":["تسخين الماء","وضع أوراق الشاي","صب الماء الساخن","تركه لينقع","إضافة ما تفضله","تقديم الشاي"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات تحضير الشاي.","world_slug":"adventure","level_number":19}'::jsonb,'[]'::jsonb,'c1c8b6349fc8b65771b4cc63babfdecb9ccaa2573c98b6b7ea1bcab984d738f6' from public.game_levels where id='30645973-7fb1-580d-9ff5-861312e7f805'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=19
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('30645973-7fb1-580d-9ff5-861312e7f805'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('cef8b0a7-5668-5b07-b4c9-218afc1ca916'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,20,'مغامرة الترتيب 20','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات تحضير الشاي من النهاية إلى البداية.","items":["صب الماء الساخن","إضافة ما تفضله","تسخين الماء","تقديم الشاي","وضع أوراق الشاي","تركه لينقع"],"answer":["تقديم الشاي","إضافة ما تفضله","تركه لينقع","صب الماء الساخن","وضع أوراق الشاي","تسخين الماء"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات تحضير الشاي.","world_slug":"adventure","level_number":20}'::jsonb,'[]'::jsonb,'90706ebb609b12f3cb1d801c6112a3b2f57cf3392a7449f67a76d77cb81808dd' from public.game_levels where id='cef8b0a7-5668-5b07-b4c9-218afc1ca916'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=20
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('cef8b0a7-5668-5b07-b4c9-218afc1ca916'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('9e6cc6d5-ce25-5c2c-9e7f-85024590a128'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,21,'مغامرة الترتيب 21','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات زراعة محصول من البداية إلى النهاية.","items":["نمو النبات","بذر الحبوب","اختيار البذور","تجهيز التربة","الري المنتظم"],"answer":["اختيار البذور","تجهيز التربة","بذر الحبوب","الري المنتظم","نمو النبات"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات زراعة محصول.","world_slug":"adventure","level_number":21}'::jsonb,'[]'::jsonb,'26556b4e0509e81add4504a6198850961744fba5fb808f3acb3a19ea77978af7' from public.game_levels where id='9e6cc6d5-ce25-5c2c-9e7f-85024590a128'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=21
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('9e6cc6d5-ce25-5c2c-9e7f-85024590a128'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('0e312112-bca1-580d-a716-0c98029fb13c'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,22,'مغامرة الترتيب 22','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات زراعة محصول من البداية إلى النهاية.","items":["بذر الحبوب","حصاد المحصول","الري المنتظم","تجهيز التربة","نمو النبات"],"answer":["تجهيز التربة","بذر الحبوب","الري المنتظم","نمو النبات","حصاد المحصول"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات زراعة محصول.","world_slug":"adventure","level_number":22}'::jsonb,'[]'::jsonb,'d83035a72f3bcd2811cd053f83ac944d294df11752f38630eea1c3fe13547908' from public.game_levels where id='0e312112-bca1-580d-a716-0c98029fb13c'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=22
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('0e312112-bca1-580d-a716-0c98029fb13c'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('2208e353-ce46-5cd3-ba0b-3c2d885f729d'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,23,'مغامرة الترتيب 23','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات زراعة محصول من البداية إلى النهاية.","items":["بذر الحبوب","حصاد المحصول","اختيار البذور","تجهيز التربة","الري المنتظم","نمو النبات"],"answer":["اختيار البذور","تجهيز التربة","بذر الحبوب","الري المنتظم","نمو النبات","حصاد المحصول"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات زراعة محصول.","world_slug":"adventure","level_number":23}'::jsonb,'[]'::jsonb,'87dd9be42874fc725cd852f2511ac71c001524dd6fc5e2142f09abc086dcf8f7' from public.game_levels where id='2208e353-ce46-5cd3-ba0b-3c2d885f729d'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=23
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('2208e353-ce46-5cd3-ba0b-3c2d885f729d'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('b03b2e9f-7beb-5f3b-b7ff-72964887e59b'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,24,'مغامرة الترتيب 24','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات زراعة محصول من النهاية إلى البداية.","items":["اختيار البذور","حصاد المحصول","بذر الحبوب","نمو النبات","تجهيز التربة","الري المنتظم"],"answer":["حصاد المحصول","نمو النبات","الري المنتظم","بذر الحبوب","تجهيز التربة","اختيار البذور"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات زراعة محصول.","world_slug":"adventure","level_number":24}'::jsonb,'[]'::jsonb,'40500c9cb44fb7c85915ed847d094f75e2edab96911f7d2b7701919ea2278701' from public.game_levels where id='b03b2e9f-7beb-5f3b-b7ff-72964887e59b'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=24
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('b03b2e9f-7beb-5f3b-b7ff-72964887e59b'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('5f60a8c7-62f6-5a5b-9273-4665b563f9a5'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,25,'مغامرة الترتيب 25','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات إرسال رسالة من البداية إلى النهاية.","items":["إلصاق الطابع","وضعها في الظرف","كتابة الرسالة","كتابة العنوان","تسليمها للبريد"],"answer":["كتابة الرسالة","وضعها في الظرف","كتابة العنوان","إلصاق الطابع","تسليمها للبريد"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات إرسال رسالة.","world_slug":"adventure","level_number":25}'::jsonb,'[]'::jsonb,'60a7b7f187e4e826a23aef41fb044ea3feccc297b5653d2d8e6b0f35f2a5036c' from public.game_levels where id='5f60a8c7-62f6-5a5b-9273-4665b563f9a5'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=25
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('5f60a8c7-62f6-5a5b-9273-4665b563f9a5'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('f1227966-6c5f-5271-98ad-f8925ff44af3'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,26,'مغامرة الترتيب 26','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات إرسال رسالة من البداية إلى النهاية.","items":["وصولها للمستلم","إلصاق الطابع","وضعها في الظرف","كتابة العنوان","تسليمها للبريد"],"answer":["وضعها في الظرف","كتابة العنوان","إلصاق الطابع","تسليمها للبريد","وصولها للمستلم"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات إرسال رسالة.","world_slug":"adventure","level_number":26}'::jsonb,'[]'::jsonb,'c04da03b0d2429b34cb2d70c7f86795cab18a4710d4b51c39c77d1cc4b18b262' from public.game_levels where id='f1227966-6c5f-5271-98ad-f8925ff44af3'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=26
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('f1227966-6c5f-5271-98ad-f8925ff44af3'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('d482ffd3-f296-55fc-bf00-0f74e2d3ef68'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,27,'مغامرة الترتيب 27','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات إرسال رسالة من البداية إلى النهاية.","items":["إلصاق الطابع","كتابة الرسالة","كتابة العنوان","وصولها للمستلم","تسليمها للبريد","وضعها في الظرف"],"answer":["كتابة الرسالة","وضعها في الظرف","كتابة العنوان","إلصاق الطابع","تسليمها للبريد","وصولها للمستلم"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات إرسال رسالة.","world_slug":"adventure","level_number":27}'::jsonb,'[]'::jsonb,'62b5d30dbf0742e4a60e1cc36244aeb4f2bdab79543a544704897b151b8932a4' from public.game_levels where id='d482ffd3-f296-55fc-bf00-0f74e2d3ef68'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=27
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('d482ffd3-f296-55fc-bf00-0f74e2d3ef68'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('91bcf2e6-b91e-57b4-9937-7e2593bb7f61'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,28,'مغامرة الترتيب 28','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات إرسال رسالة من النهاية إلى البداية.","items":["وصولها للمستلم","كتابة العنوان","إلصاق الطابع","تسليمها للبريد","وضعها في الظرف","كتابة الرسالة"],"answer":["وصولها للمستلم","تسليمها للبريد","إلصاق الطابع","كتابة العنوان","وضعها في الظرف","كتابة الرسالة"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات إرسال رسالة.","world_slug":"adventure","level_number":28}'::jsonb,'[]'::jsonb,'b9c3aea8dfed9770cd545d320f1bcbcd5e8fa0ba91c83cbc6b7da43ed00b2add' from public.game_levels where id='91bcf2e6-b91e-57b4-9937-7e2593bb7f61'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=28
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('91bcf2e6-b91e-57b4-9937-7e2593bb7f61'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('545c0a85-6ed1-55a3-92e9-e8c58fa8e381'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,29,'مغامرة الترتيب 29','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات بناء منزل من البداية إلى النهاية.","items":["وضع الأساس","بناء الجدران","إعداد المخطط","تركيب السقف","تجهيز الموقع"],"answer":["إعداد المخطط","تجهيز الموقع","وضع الأساس","بناء الجدران","تركيب السقف"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات بناء منزل.","world_slug":"adventure","level_number":29}'::jsonb,'[]'::jsonb,'c902755d2979c6df19d8689e28f4ba02b413be2bcfd1fac48e8b5519dd1403dd' from public.game_levels where id='545c0a85-6ed1-55a3-92e9-e8c58fa8e381'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=29
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('545c0a85-6ed1-55a3-92e9-e8c58fa8e381'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('2ffc4755-a834-5bb5-9434-b8eed556f025'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,30,'مغامرة الترتيب 30','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات بناء منزل من البداية إلى النهاية.","items":["التشطيبات","وضع الأساس","تركيب السقف","بناء الجدران","تجهيز الموقع"],"answer":["تجهيز الموقع","وضع الأساس","بناء الجدران","تركيب السقف","التشطيبات"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات بناء منزل.","world_slug":"adventure","level_number":30}'::jsonb,'[]'::jsonb,'f7ae21ca4be9710a6964ec2420559bc3fae90e0dbef7e7a03f515b1a96edaacf' from public.game_levels where id='2ffc4755-a834-5bb5-9434-b8eed556f025'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=30
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('2ffc4755-a834-5bb5-9434-b8eed556f025'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('5592ddf1-ca13-52ee-a4b6-914fe3a147ce'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,31,'مغامرة الترتيب 31','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات بناء منزل من البداية إلى النهاية.","items":["بناء الجدران","وضع الأساس","إعداد المخطط","تركيب السقف","التشطيبات","تجهيز الموقع"],"answer":["إعداد المخطط","تجهيز الموقع","وضع الأساس","بناء الجدران","تركيب السقف","التشطيبات"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات بناء منزل.","world_slug":"adventure","level_number":31}'::jsonb,'[]'::jsonb,'28d231737b884536585cd501f4bd28a2c01b6ffc54efe356bd7902e90c72bd09' from public.game_levels where id='5592ddf1-ca13-52ee-a4b6-914fe3a147ce'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=31
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('5592ddf1-ca13-52ee-a4b6-914fe3a147ce'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('6ec7d90a-6ac3-530e-ad6d-c61f23e32ae3'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,32,'مغامرة الترتيب 32','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات بناء منزل من النهاية إلى البداية.","items":["إعداد المخطط","التشطيبات","بناء الجدران","تركيب السقف","تجهيز الموقع","وضع الأساس"],"answer":["التشطيبات","تركيب السقف","بناء الجدران","وضع الأساس","تجهيز الموقع","إعداد المخطط"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات بناء منزل.","world_slug":"adventure","level_number":32}'::jsonb,'[]'::jsonb,'67d282f6888cbe84343454a76f38c773b910c4f865af34d59fd5b19ba0fedf37' from public.game_levels where id='6ec7d90a-6ac3-530e-ad6d-c61f23e32ae3'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=32
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('6ec7d90a-6ac3-530e-ad6d-c61f23e32ae3'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('e8990e36-b4db-567e-ba62-7c16bb4869ee'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,33,'مغامرة الترتيب 33','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات رحلة بالقطار من البداية إلى النهاية.","items":["الصعود إلى القطار","شراء التذكرة","بدء الرحلة","التحقق من الرصيف","الوصول للمحطة"],"answer":["شراء التذكرة","الوصول للمحطة","التحقق من الرصيف","الصعود إلى القطار","بدء الرحلة"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات رحلة بالقطار.","world_slug":"adventure","level_number":33}'::jsonb,'[]'::jsonb,'b6f7dc9231f3f396162a22f7616f430834c3d0c0ead74d63e4bf5b6d336b068f' from public.game_levels where id='e8990e36-b4db-567e-ba62-7c16bb4869ee'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=33
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('e8990e36-b4db-567e-ba62-7c16bb4869ee'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('a4862b3f-b451-5d23-b014-273580b13d52'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,34,'مغامرة الترتيب 34','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات رحلة بالقطار من البداية إلى النهاية.","items":["بدء الرحلة","الوصول للمحطة","الصعود إلى القطار","التحقق من الرصيف","النزول في الوجهة"],"answer":["الوصول للمحطة","التحقق من الرصيف","الصعود إلى القطار","بدء الرحلة","النزول في الوجهة"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات رحلة بالقطار.","world_slug":"adventure","level_number":34}'::jsonb,'[]'::jsonb,'19d6ce693cf1ae1bbfb6b56ae8f87937134dd62f69381e0b1ca414213a88b316' from public.game_levels where id='a4862b3f-b451-5d23-b014-273580b13d52'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=34
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('a4862b3f-b451-5d23-b014-273580b13d52'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('6b654b74-a17d-58df-ab57-d94a47a40f13'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,35,'مغامرة الترتيب 35','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات رحلة بالقطار من البداية إلى النهاية.","items":["التحقق من الرصيف","الوصول للمحطة","النزول في الوجهة","بدء الرحلة","شراء التذكرة","الصعود إلى القطار"],"answer":["شراء التذكرة","الوصول للمحطة","التحقق من الرصيف","الصعود إلى القطار","بدء الرحلة","النزول في الوجهة"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات رحلة بالقطار.","world_slug":"adventure","level_number":35}'::jsonb,'[]'::jsonb,'69c0d332f08a830c145f8b92e89244a63dfb368bfacb0b2396096bc2454e55da' from public.game_levels where id='6b654b74-a17d-58df-ab57-d94a47a40f13'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=35
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('6b654b74-a17d-58df-ab57-d94a47a40f13'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('149b9542-d101-5045-bf8b-3822bfb3720a'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,36,'مغامرة الترتيب 36','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات رحلة بالقطار من النهاية إلى البداية.","items":["النزول في الوجهة","التحقق من الرصيف","الصعود إلى القطار","شراء التذكرة","الوصول للمحطة","بدء الرحلة"],"answer":["النزول في الوجهة","بدء الرحلة","الصعود إلى القطار","التحقق من الرصيف","الوصول للمحطة","شراء التذكرة"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات رحلة بالقطار.","world_slug":"adventure","level_number":36}'::jsonb,'[]'::jsonb,'42034503080351619f7ac571ec79f88ba02630b3a6162d02bea2a5ec26edada5' from public.game_levels where id='149b9542-d101-5045-bf8b-3822bfb3720a'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=36
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('149b9542-d101-5045-bf8b-3822bfb3720a'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('e31e867e-a789-54b5-83c1-703425da06e2'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,37,'مغامرة الترتيب 37','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات إعادة التدوير من البداية إلى النهاية.","items":["جمع المواد","معالجتها","تنظيف القابل للتدوير","فرز المواد","نقلها للمصنع"],"answer":["جمع المواد","فرز المواد","تنظيف القابل للتدوير","نقلها للمصنع","معالجتها"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات إعادة التدوير.","world_slug":"adventure","level_number":37}'::jsonb,'[]'::jsonb,'3da13a426e74e956c40f7cdabf25b57a6af015e8dd3608dfb84431532e6833c8' from public.game_levels where id='e31e867e-a789-54b5-83c1-703425da06e2'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=37
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('e31e867e-a789-54b5-83c1-703425da06e2'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('da7638bc-5ca3-53d1-908d-aa508902c67b'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,38,'مغامرة الترتيب 38','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات إعادة التدوير من البداية إلى النهاية.","items":["معالجتها","تنظيف القابل للتدوير","صناعة منتج جديد","نقلها للمصنع","فرز المواد"],"answer":["فرز المواد","تنظيف القابل للتدوير","نقلها للمصنع","معالجتها","صناعة منتج جديد"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات إعادة التدوير.","world_slug":"adventure","level_number":38}'::jsonb,'[]'::jsonb,'4b15a716ba8ef43e858088db796734f5b68afb02bddc11b0675ae344c45db554' from public.game_levels where id='da7638bc-5ca3-53d1-908d-aa508902c67b'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=38
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('da7638bc-5ca3-53d1-908d-aa508902c67b'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('b938fcba-3f9c-59f2-a0f8-d578f658ae7f'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,39,'مغامرة الترتيب 39','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات إعادة التدوير من البداية إلى النهاية.","items":["صناعة منتج جديد","معالجتها","نقلها للمصنع","تنظيف القابل للتدوير","فرز المواد","جمع المواد"],"answer":["جمع المواد","فرز المواد","تنظيف القابل للتدوير","نقلها للمصنع","معالجتها","صناعة منتج جديد"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات إعادة التدوير.","world_slug":"adventure","level_number":39}'::jsonb,'[]'::jsonb,'6cc1daeaaff5973464790202557c9800a9c07a473c83a1f09633f1b54b06b929' from public.game_levels where id='b938fcba-3f9c-59f2-a0f8-d578f658ae7f'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=39
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('b938fcba-3f9c-59f2-a0f8-d578f658ae7f'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('9e531575-8b89-56da-9d62-6f77ed6d5e4d'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,40,'مغامرة الترتيب 40','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات إعادة التدوير من النهاية إلى البداية.","items":["صناعة منتج جديد","تنظيف القابل للتدوير","معالجتها","فرز المواد","جمع المواد","نقلها للمصنع"],"answer":["صناعة منتج جديد","معالجتها","نقلها للمصنع","تنظيف القابل للتدوير","فرز المواد","جمع المواد"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات إعادة التدوير.","world_slug":"adventure","level_number":40}'::jsonb,'[]'::jsonb,'3e548d03d4bd6c2c1a85497053e36a519d896f37a447de88159f6a3aaa5828aa' from public.game_levels where id='9e531575-8b89-56da-9d62-6f77ed6d5e4d'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=40
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('9e531575-8b89-56da-9d62-6f77ed6d5e4d'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('37e19c14-521e-5321-bf33-49915375c559'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,41,'مغامرة الترتيب 41','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات غسل اليدين من البداية إلى النهاية.","items":["شطف اليدين","فرك الكفين","فرك بين الأصابع","وضع الصابون","تبليل اليدين"],"answer":["تبليل اليدين","وضع الصابون","فرك الكفين","فرك بين الأصابع","شطف اليدين"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات غسل اليدين.","world_slug":"adventure","level_number":41}'::jsonb,'[]'::jsonb,'34e5e02a7a9768cc66e04f75189fdcad8da3b74c5e33efad42fe9cba994952a2' from public.game_levels where id='37e19c14-521e-5321-bf33-49915375c559'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=41
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('37e19c14-521e-5321-bf33-49915375c559'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('792c2d90-46f8-5b5c-b3fd-b21eb92b1840'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,42,'مغامرة الترتيب 42','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات غسل اليدين من البداية إلى النهاية.","items":["فرك الكفين","وضع الصابون","تجفيف اليدين","فرك بين الأصابع","شطف اليدين"],"answer":["وضع الصابون","فرك الكفين","فرك بين الأصابع","شطف اليدين","تجفيف اليدين"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات غسل اليدين.","world_slug":"adventure","level_number":42}'::jsonb,'[]'::jsonb,'89ecd6a4dda533570d0937cb1fe90c1a65a0e645d48ba6fd041cd81e00287ada' from public.game_levels where id='792c2d90-46f8-5b5c-b3fd-b21eb92b1840'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=42
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('792c2d90-46f8-5b5c-b3fd-b21eb92b1840'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('50405718-ced0-5be3-bc20-dc5413086c85'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,43,'مغامرة الترتيب 43','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات غسل اليدين من البداية إلى النهاية.","items":["شطف اليدين","فرك الكفين","تبليل اليدين","وضع الصابون","فرك بين الأصابع","تجفيف اليدين"],"answer":["تبليل اليدين","وضع الصابون","فرك الكفين","فرك بين الأصابع","شطف اليدين","تجفيف اليدين"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات غسل اليدين.","world_slug":"adventure","level_number":43}'::jsonb,'[]'::jsonb,'d1f353014e1c3e5840bf6833298c6c2ded676ecb71f0f55a8594c95887130b36' from public.game_levels where id='50405718-ced0-5be3-bc20-dc5413086c85'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=43
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('50405718-ced0-5be3-bc20-dc5413086c85'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('9cdaba83-9374-57ce-9606-602ec394cc8e'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,44,'مغامرة الترتيب 44','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات غسل اليدين من النهاية إلى البداية.","items":["فرك الكفين","تبليل اليدين","تجفيف اليدين","وضع الصابون","شطف اليدين","فرك بين الأصابع"],"answer":["تجفيف اليدين","شطف اليدين","فرك بين الأصابع","فرك الكفين","وضع الصابون","تبليل اليدين"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات غسل اليدين.","world_slug":"adventure","level_number":44}'::jsonb,'[]'::jsonb,'c4f3cf9958b8b5921b438a783198e5139f0ba209471cf804c123bb5e22018c13' from public.game_levels where id='9cdaba83-9374-57ce-9606-602ec394cc8e'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=44
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('9cdaba83-9374-57ce-9606-602ec394cc8e'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('4272bf38-a555-5619-90b6-28c9d53eb74e'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,45,'مغامرة الترتيب 45','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات إعداد الأرز من البداية إلى النهاية.","items":["غسل الحبوب","قياس الأرز","إضافة الأرز","غلي الماء","تجهيز الماء"],"answer":["قياس الأرز","غسل الحبوب","تجهيز الماء","غلي الماء","إضافة الأرز"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات إعداد الأرز.","world_slug":"adventure","level_number":45}'::jsonb,'[]'::jsonb,'339f293f4ff7dacfb694744ac95e982306ea5a26498da6172840c0bd9997a1ad' from public.game_levels where id='4272bf38-a555-5619-90b6-28c9d53eb74e'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=45
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('4272bf38-a555-5619-90b6-28c9d53eb74e'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('903a48d1-d829-5691-a0b3-92c04505f5b5'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,46,'مغامرة الترتيب 46','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات إعداد الأرز من البداية إلى النهاية.","items":["إضافة الأرز","تركه حتى ينضج","غسل الحبوب","غلي الماء","تجهيز الماء"],"answer":["غسل الحبوب","تجهيز الماء","غلي الماء","إضافة الأرز","تركه حتى ينضج"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات إعداد الأرز.","world_slug":"adventure","level_number":46}'::jsonb,'[]'::jsonb,'d17f3093dafebb24bc503c104a1eeac05b1ecf4e6461f1277fdc251834cd36a6' from public.game_levels where id='903a48d1-d829-5691-a0b3-92c04505f5b5'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=46
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('903a48d1-d829-5691-a0b3-92c04505f5b5'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('5ac38343-957c-5171-8f5c-585f57373f88'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,47,'مغامرة الترتيب 47','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات إعداد الأرز من البداية إلى النهاية.","items":["تركه حتى ينضج","تجهيز الماء","قياس الأرز","غسل الحبوب","إضافة الأرز","غلي الماء"],"answer":["قياس الأرز","غسل الحبوب","تجهيز الماء","غلي الماء","إضافة الأرز","تركه حتى ينضج"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات إعداد الأرز.","world_slug":"adventure","level_number":47}'::jsonb,'[]'::jsonb,'642ea32e7dca01472facd053a2f373ac27736ee657efe1c92d5793133c065a69' from public.game_levels where id='5ac38343-957c-5171-8f5c-585f57373f88'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=47
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('5ac38343-957c-5171-8f5c-585f57373f88'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('976aeb68-b6ad-5d74-ad96-637d1cd54c26'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,48,'مغامرة الترتيب 48','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات إعداد الأرز من النهاية إلى البداية.","items":["تركه حتى ينضج","غسل الحبوب","تجهيز الماء","قياس الأرز","إضافة الأرز","غلي الماء"],"answer":["تركه حتى ينضج","إضافة الأرز","غلي الماء","تجهيز الماء","غسل الحبوب","قياس الأرز"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات إعداد الأرز.","world_slug":"adventure","level_number":48}'::jsonb,'[]'::jsonb,'06442798e5758d2b4210a8006ebea7b1b6ad6559ac4ef17feec06ae11931f432' from public.game_levels where id='976aeb68-b6ad-5d74-ad96-637d1cd54c26'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=48
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('976aeb68-b6ad-5d74-ad96-637d1cd54c26'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('d728515f-c2da-5515-911f-e45cc004bfc4'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,49,'مغامرة الترتيب 49','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات صناعة الفخار من البداية إلى النهاية.","items":["تجفيفها","عجن الطين","جمع الطين","تنقية الطين","تشكيل القطعة"],"answer":["جمع الطين","تنقية الطين","عجن الطين","تشكيل القطعة","تجفيفها"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات صناعة الفخار.","world_slug":"adventure","level_number":49}'::jsonb,'[]'::jsonb,'a3d803775f7cbc4486764bf80fa11a5dd30449bceeb3471f20ddc3cee1f14167' from public.game_levels where id='d728515f-c2da-5515-911f-e45cc004bfc4'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=49
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('d728515f-c2da-5515-911f-e45cc004bfc4'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('419084da-4ab7-5feb-9f9b-d3d6b6aa7a45'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,50,'مغامرة الترتيب 50','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات صناعة الفخار من البداية إلى النهاية.","items":["تنقية الطين","عجن الطين","حرقها في الفرن","تجفيفها","تشكيل القطعة"],"answer":["تنقية الطين","عجن الطين","تشكيل القطعة","تجفيفها","حرقها في الفرن"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات صناعة الفخار.","world_slug":"adventure","level_number":50}'::jsonb,'[]'::jsonb,'e9321afcddc04ea54971067ab2a92c47d1f526ec0920f2bcce5db208e6be9a4a' from public.game_levels where id='419084da-4ab7-5feb-9f9b-d3d6b6aa7a45'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=50
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('419084da-4ab7-5feb-9f9b-d3d6b6aa7a45'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('89c7f833-41eb-5099-ab88-2649d4a243f4'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,51,'مغامرة الترتيب 51','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات صناعة الفخار من البداية إلى النهاية.","items":["تجفيفها","تشكيل القطعة","جمع الطين","تنقية الطين","عجن الطين","حرقها في الفرن"],"answer":["جمع الطين","تنقية الطين","عجن الطين","تشكيل القطعة","تجفيفها","حرقها في الفرن"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات صناعة الفخار.","world_slug":"adventure","level_number":51}'::jsonb,'[]'::jsonb,'9d982a4426d37d1ec42c583c5030a551a32a2a717595820ac0a4ecc2d13068e7' from public.game_levels where id='89c7f833-41eb-5099-ab88-2649d4a243f4'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=51
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('89c7f833-41eb-5099-ab88-2649d4a243f4'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('e7b617b8-c42d-5a7f-9644-84655036d82c'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,52,'مغامرة الترتيب 52','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات صناعة الفخار من النهاية إلى البداية.","items":["جمع الطين","عجن الطين","تنقية الطين","تشكيل القطعة","حرقها في الفرن","تجفيفها"],"answer":["حرقها في الفرن","تجفيفها","تشكيل القطعة","عجن الطين","تنقية الطين","جمع الطين"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات صناعة الفخار.","world_slug":"adventure","level_number":52}'::jsonb,'[]'::jsonb,'1597dbf492af35e8cc88fa9b14dbeaecb57d5f18e63c24c0635b4cd19f9030fd' from public.game_levels where id='e7b617b8-c42d-5a7f-9644-84655036d82c'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=52
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('e7b617b8-c42d-5a7f-9644-84655036d82c'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('64652ae7-0512-58a7-843b-fd4caed0ca31'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,53,'مغامرة الترتيب 53','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات تصنيع الورق من البداية إلى النهاية.","items":["تجفيف الورقة","جمع الألياف","تنقية اللب","فرد اللب على شبكة","تحويلها إلى لب"],"answer":["جمع الألياف","تحويلها إلى لب","تنقية اللب","فرد اللب على شبكة","تجفيف الورقة"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات تصنيع الورق.","world_slug":"adventure","level_number":53}'::jsonb,'[]'::jsonb,'ed6e4e7bd506986b4e3537da58413a497d37918e8a20707e65ac8df5fcc87ce2' from public.game_levels where id='64652ae7-0512-58a7-843b-fd4caed0ca31'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=53
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('64652ae7-0512-58a7-843b-fd4caed0ca31'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('9ff6946e-a7f7-5758-a1dc-36d92b42ffac'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,54,'مغامرة الترتيب 54','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات تصنيع الورق من البداية إلى النهاية.","items":["قص الورق","تحويلها إلى لب","فرد اللب على شبكة","تجفيف الورقة","تنقية اللب"],"answer":["تحويلها إلى لب","تنقية اللب","فرد اللب على شبكة","تجفيف الورقة","قص الورق"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات تصنيع الورق.","world_slug":"adventure","level_number":54}'::jsonb,'[]'::jsonb,'93fc12d5cf044cd8d559c4094ce3b3c5ebdc9089011d4f4a8eb1eb3b444576a9' from public.game_levels where id='9ff6946e-a7f7-5758-a1dc-36d92b42ffac'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=54
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('9ff6946e-a7f7-5758-a1dc-36d92b42ffac'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('9b8dc832-aa79-5fd2-a3d6-c5a06d8825b5'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,55,'مغامرة الترتيب 55','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات تصنيع الورق من البداية إلى النهاية.","items":["تحويلها إلى لب","تنقية اللب","جمع الألياف","فرد اللب على شبكة","قص الورق","تجفيف الورقة"],"answer":["جمع الألياف","تحويلها إلى لب","تنقية اللب","فرد اللب على شبكة","تجفيف الورقة","قص الورق"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات تصنيع الورق.","world_slug":"adventure","level_number":55}'::jsonb,'[]'::jsonb,'84c6dedab55bc1ea3ffa7b8bb1d6cd17e13d04ad947e5bf5d880064a9ae543ea' from public.game_levels where id='9b8dc832-aa79-5fd2-a3d6-c5a06d8825b5'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=55
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('9b8dc832-aa79-5fd2-a3d6-c5a06d8825b5'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('951f2983-3f89-5084-8df4-12aeb952ced3'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,56,'مغامرة الترتيب 56','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات تصنيع الورق من النهاية إلى البداية.","items":["تحويلها إلى لب","تنقية اللب","تجفيف الورقة","جمع الألياف","قص الورق","فرد اللب على شبكة"],"answer":["قص الورق","تجفيف الورقة","فرد اللب على شبكة","تنقية اللب","تحويلها إلى لب","جمع الألياف"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات تصنيع الورق.","world_slug":"adventure","level_number":56}'::jsonb,'[]'::jsonb,'71c4308588b8c3e9d72febe4d9da2c23ace95690ae260225086f12aa1a71625b' from public.game_levels where id='951f2983-3f89-5084-8df4-12aeb952ced3'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=56
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('951f2983-3f89-5084-8df4-12aeb952ced3'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('5e465086-ecc8-5dfe-af9a-f16f1f54c1ef'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,57,'مغامرة الترتيب 57','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات رحلة استكشاف من البداية إلى النهاية.","items":["تجهيز الحقيبة","دراسة الخريطة","الوصول للموقع","الانطلاق","تحديد الوجهة"],"answer":["تحديد الوجهة","دراسة الخريطة","تجهيز الحقيبة","الانطلاق","الوصول للموقع"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات رحلة استكشاف.","world_slug":"adventure","level_number":57}'::jsonb,'[]'::jsonb,'0fcb35162ebc44cad5886dd737bd845852651b070604960186d70c05c6cf7e71' from public.game_levels where id='5e465086-ecc8-5dfe-af9a-f16f1f54c1ef'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=57
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('5e465086-ecc8-5dfe-af9a-f16f1f54c1ef'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('53d264e9-67c2-5be3-a7cc-8090fbb6578e'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,58,'مغامرة الترتيب 58','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات رحلة استكشاف من البداية إلى النهاية.","items":["تسجيل الملاحظات","دراسة الخريطة","الانطلاق","تجهيز الحقيبة","الوصول للموقع"],"answer":["دراسة الخريطة","تجهيز الحقيبة","الانطلاق","الوصول للموقع","تسجيل الملاحظات"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات رحلة استكشاف.","world_slug":"adventure","level_number":58}'::jsonb,'[]'::jsonb,'1feb5a6893705a2e7d2e2adfa72531244289adb00f3ff32bfe6d18631dfc7224' from public.game_levels where id='53d264e9-67c2-5be3-a7cc-8090fbb6578e'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=58
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('53d264e9-67c2-5be3-a7cc-8090fbb6578e'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('01f32b2b-82dd-5762-ade9-68148af7dc17'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,59,'مغامرة الترتيب 59','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات رحلة استكشاف من البداية إلى النهاية.","items":["الوصول للموقع","دراسة الخريطة","الانطلاق","تحديد الوجهة","تسجيل الملاحظات","تجهيز الحقيبة"],"answer":["تحديد الوجهة","دراسة الخريطة","تجهيز الحقيبة","الانطلاق","الوصول للموقع","تسجيل الملاحظات"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات رحلة استكشاف.","world_slug":"adventure","level_number":59}'::jsonb,'[]'::jsonb,'72186a633c540768107facc1a3f58b95b24fa0581a32a0f5caeb079d81ce16dc' from public.game_levels where id='01f32b2b-82dd-5762-ade9-68148af7dc17'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=59
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('01f32b2b-82dd-5762-ade9-68148af7dc17'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('860fe33c-fcb4-58b7-af5d-889672a1db14'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,60,'مغامرة الترتيب 60','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات رحلة استكشاف من النهاية إلى البداية.","items":["دراسة الخريطة","تسجيل الملاحظات","تجهيز الحقيبة","الانطلاق","الوصول للموقع","تحديد الوجهة"],"answer":["تسجيل الملاحظات","الوصول للموقع","الانطلاق","تجهيز الحقيبة","دراسة الخريطة","تحديد الوجهة"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات رحلة استكشاف.","world_slug":"adventure","level_number":60}'::jsonb,'[]'::jsonb,'e538489adaa947d907f562a1682708c44dd35041dc49ef901081ede4ac6c8dd9' from public.game_levels where id='860fe33c-fcb4-58b7-af5d-889672a1db14'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=60
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('860fe33c-fcb4-58b7-af5d-889672a1db14'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('edd483b3-2c8d-5775-9434-b6889ae280ed'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,61,'مغامرة الترتيب 61','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات دورة حياة النحلة من البداية إلى النهاية.","items":["عذراء","نحلة بالغة","جمع الرحيق","بيضة","يرقة"],"answer":["بيضة","يرقة","عذراء","نحلة بالغة","جمع الرحيق"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات دورة حياة النحلة.","world_slug":"adventure","level_number":61}'::jsonb,'[]'::jsonb,'c4e986cc129a30c30e896361c9e706edfea6ea487d6692fbb16e123e2a332555' from public.game_levels where id='edd483b3-2c8d-5775-9434-b6889ae280ed'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=61
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('edd483b3-2c8d-5775-9434-b6889ae280ed'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('5c690fe7-8051-53a4-8839-67978d44a977'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,62,'مغامرة الترتيب 62','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات دورة حياة النحلة من البداية إلى النهاية.","items":["يرقة","نحلة بالغة","عذراء","إنتاج العسل","جمع الرحيق"],"answer":["يرقة","عذراء","نحلة بالغة","جمع الرحيق","إنتاج العسل"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات دورة حياة النحلة.","world_slug":"adventure","level_number":62}'::jsonb,'[]'::jsonb,'6a6198b1b5be9f70b7b2e3b63ae35dbf3727fd2d6f712df64fc188092f7d596d' from public.game_levels where id='5c690fe7-8051-53a4-8839-67978d44a977'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=62
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('5c690fe7-8051-53a4-8839-67978d44a977'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('123b91a8-6007-5dfb-9d2d-4db7d908b7ee'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,63,'مغامرة الترتيب 63','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات دورة حياة النحلة من البداية إلى النهاية.","items":["عذراء","يرقة","إنتاج العسل","نحلة بالغة","جمع الرحيق","بيضة"],"answer":["بيضة","يرقة","عذراء","نحلة بالغة","جمع الرحيق","إنتاج العسل"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات دورة حياة النحلة.","world_slug":"adventure","level_number":63}'::jsonb,'[]'::jsonb,'3baec44a876e6ad50b340ec93c05cf91cbb758492c39d4ffbe568e582e2a7a90' from public.game_levels where id='123b91a8-6007-5dfb-9d2d-4db7d908b7ee'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=63
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('123b91a8-6007-5dfb-9d2d-4db7d908b7ee'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('2580149a-f752-5d8d-8db0-235f0b9ef926'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,64,'مغامرة الترتيب 64','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات دورة حياة النحلة من النهاية إلى البداية.","items":["بيضة","يرقة","إنتاج العسل","عذراء","جمع الرحيق","نحلة بالغة"],"answer":["إنتاج العسل","جمع الرحيق","نحلة بالغة","عذراء","يرقة","بيضة"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات دورة حياة النحلة.","world_slug":"adventure","level_number":64}'::jsonb,'[]'::jsonb,'fb52701fe389641417e6c1a999d12639e857d1eac461a07e8dc7d4e696be85b2' from public.game_levels where id='2580149a-f752-5d8d-8db0-235f0b9ef926'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=64
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('2580149a-f752-5d8d-8db0-235f0b9ef926'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('fea6301a-3e3e-53f4-8791-9fef3d07cbf8'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,65,'مغامرة الترتيب 65','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات إعداد لوحة فنية من البداية إلى النهاية.","items":["إضافة التفاصيل","رسم التخطيط","تلوين المساحات","اختيار الفكرة","اختيار الألوان"],"answer":["اختيار الفكرة","رسم التخطيط","اختيار الألوان","تلوين المساحات","إضافة التفاصيل"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات إعداد لوحة فنية.","world_slug":"adventure","level_number":65}'::jsonb,'[]'::jsonb,'c53a291d422b8872a9f9b6d63318165143a9c74aef70fd25eb8fcf737f6be8bd' from public.game_levels where id='fea6301a-3e3e-53f4-8791-9fef3d07cbf8'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=65
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('fea6301a-3e3e-53f4-8791-9fef3d07cbf8'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('e0f46151-cd27-5772-b348-91e7fab5f06a'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,66,'مغامرة الترتيب 66','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات إعداد لوحة فنية من البداية إلى النهاية.","items":["رسم التخطيط","إضافة التفاصيل","ترك اللوحة لتجف","تلوين المساحات","اختيار الألوان"],"answer":["رسم التخطيط","اختيار الألوان","تلوين المساحات","إضافة التفاصيل","ترك اللوحة لتجف"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات إعداد لوحة فنية.","world_slug":"adventure","level_number":66}'::jsonb,'[]'::jsonb,'d356333bc2776ab1e603b1924b5f8d5e1d12bb6e5ee80b52113ea48b096ccf11' from public.game_levels where id='e0f46151-cd27-5772-b348-91e7fab5f06a'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=66
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('e0f46151-cd27-5772-b348-91e7fab5f06a'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('b7a60e3d-04c5-5204-a2cb-29acd9e33353'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,67,'مغامرة الترتيب 67','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات إعداد لوحة فنية من البداية إلى النهاية.","items":["تلوين المساحات","ترك اللوحة لتجف","إضافة التفاصيل","اختيار الفكرة","رسم التخطيط","اختيار الألوان"],"answer":["اختيار الفكرة","رسم التخطيط","اختيار الألوان","تلوين المساحات","إضافة التفاصيل","ترك اللوحة لتجف"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات إعداد لوحة فنية.","world_slug":"adventure","level_number":67}'::jsonb,'[]'::jsonb,'c3db7426c9783d8fb0b1f369aec56bf7a704d1bab29466c62c0509af800234b4' from public.game_levels where id='b7a60e3d-04c5-5204-a2cb-29acd9e33353'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=67
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('b7a60e3d-04c5-5204-a2cb-29acd9e33353'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('ed0ca6f3-9114-5d9f-9e0c-da942509ca56'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,68,'مغامرة الترتيب 68','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات إعداد لوحة فنية من النهاية إلى البداية.","items":["اختيار الفكرة","ترك اللوحة لتجف","اختيار الألوان","إضافة التفاصيل","رسم التخطيط","تلوين المساحات"],"answer":["ترك اللوحة لتجف","إضافة التفاصيل","تلوين المساحات","اختيار الألوان","رسم التخطيط","اختيار الفكرة"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات إعداد لوحة فنية.","world_slug":"adventure","level_number":68}'::jsonb,'[]'::jsonb,'3ff5b0707b1b3543b719dee08cd401c7ad3c78a2545200d4f9372b7de1bb978e' from public.game_levels where id='ed0ca6f3-9114-5d9f-9e0c-da942509ca56'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=68
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('ed0ca6f3-9114-5d9f-9e0c-da942509ca56'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('1e82d4e2-2025-5925-9372-db309914ada1'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,69,'مغامرة الترتيب 69','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات إصلاح دراجة من البداية إلى النهاية.","items":["إعادة التركيب","فحص العطل","تجهيز الأدوات","استبدال القطعة","فك الجزء التالف"],"answer":["فحص العطل","تجهيز الأدوات","فك الجزء التالف","استبدال القطعة","إعادة التركيب"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات إصلاح دراجة.","world_slug":"adventure","level_number":69}'::jsonb,'[]'::jsonb,'09f28401c38ae1c7b32f51ebc9f2a97eaf4639e7a388c2bb80d7e06983df33cc' from public.game_levels where id='1e82d4e2-2025-5925-9372-db309914ada1'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=69
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('1e82d4e2-2025-5925-9372-db309914ada1'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('fe488078-bbce-5c1d-b085-0aff2f2e0931'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,70,'مغامرة الترتيب 70','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات إصلاح دراجة من البداية إلى النهاية.","items":["فك الجزء التالف","إعادة التركيب","تجهيز الأدوات","استبدال القطعة","اختبار الدراجة"],"answer":["تجهيز الأدوات","فك الجزء التالف","استبدال القطعة","إعادة التركيب","اختبار الدراجة"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات إصلاح دراجة.","world_slug":"adventure","level_number":70}'::jsonb,'[]'::jsonb,'34ebc7fa83beeb85dc2210b63f5083e3abd86693c3ad74552347a9d89a702bd7' from public.game_levels where id='fe488078-bbce-5c1d-b085-0aff2f2e0931'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=70
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('fe488078-bbce-5c1d-b085-0aff2f2e0931'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('87be2a68-f438-50a6-a355-c55241f51a85'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,71,'مغامرة الترتيب 71','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات إصلاح دراجة من البداية إلى النهاية.","items":["استبدال القطعة","فك الجزء التالف","اختبار الدراجة","إعادة التركيب","فحص العطل","تجهيز الأدوات"],"answer":["فحص العطل","تجهيز الأدوات","فك الجزء التالف","استبدال القطعة","إعادة التركيب","اختبار الدراجة"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات إصلاح دراجة.","world_slug":"adventure","level_number":71}'::jsonb,'[]'::jsonb,'b1da9503063f81f861035f66e32ce0584f23ffe0e08b43b87e05094ed25d6cbd' from public.game_levels where id='87be2a68-f438-50a6-a355-c55241f51a85'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=71
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('87be2a68-f438-50a6-a355-c55241f51a85'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('adbaeb08-db3d-5f7b-a3c8-3e370fefd5f8'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,72,'مغامرة الترتيب 72','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات إصلاح دراجة من النهاية إلى البداية.","items":["تجهيز الأدوات","فك الجزء التالف","فحص العطل","استبدال القطعة","إعادة التركيب","اختبار الدراجة"],"answer":["اختبار الدراجة","إعادة التركيب","استبدال القطعة","فك الجزء التالف","تجهيز الأدوات","فحص العطل"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات إصلاح دراجة.","world_slug":"adventure","level_number":72}'::jsonb,'[]'::jsonb,'02f1e1ff5d200bfe42bbd1aafbdf3a9f8bd4a8539f34dfd5149750c36673dcb7' from public.game_levels where id='adbaeb08-db3d-5f7b-a3c8-3e370fefd5f8'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=72
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('adbaeb08-db3d-5f7b-a3c8-3e370fefd5f8'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('fa0a5773-ff2c-5fde-be9c-f43884bcb0df'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,73,'مغامرة الترتيب 73','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات تجهيز حديقة من البداية إلى النهاية.","items":["اختيار المكان","زرع الشتلات","تنظيف الأرض","الري","تقليب التربة"],"answer":["اختيار المكان","تنظيف الأرض","تقليب التربة","زرع الشتلات","الري"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات تجهيز حديقة.","world_slug":"adventure","level_number":73}'::jsonb,'[]'::jsonb,'1592549bb60237d53157d89922a8a7b0f005273916a910df5ddcd8fbfe661868' from public.game_levels where id='fa0a5773-ff2c-5fde-be9c-f43884bcb0df'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=73
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('fa0a5773-ff2c-5fde-be9c-f43884bcb0df'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('9e10b0f1-fa06-5db3-b0f6-1faa93bb7b5b'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,74,'مغامرة الترتيب 74','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات تجهيز حديقة من البداية إلى النهاية.","items":["تقليب التربة","زرع الشتلات","الري","العناية بالنباتات","تنظيف الأرض"],"answer":["تنظيف الأرض","تقليب التربة","زرع الشتلات","الري","العناية بالنباتات"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات تجهيز حديقة.","world_slug":"adventure","level_number":74}'::jsonb,'[]'::jsonb,'f8c3241499c2bce1011e17f46d1dc3d2e31d4d6587228509a6248dda50d603a1' from public.game_levels where id='9e10b0f1-fa06-5db3-b0f6-1faa93bb7b5b'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=74
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('9e10b0f1-fa06-5db3-b0f6-1faa93bb7b5b'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('a027ee40-0d9a-5cb2-80c6-5962003ea17d'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,75,'مغامرة الترتيب 75','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات تجهيز حديقة من البداية إلى النهاية.","items":["اختيار المكان","تنظيف الأرض","الري","العناية بالنباتات","تقليب التربة","زرع الشتلات"],"answer":["اختيار المكان","تنظيف الأرض","تقليب التربة","زرع الشتلات","الري","العناية بالنباتات"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات تجهيز حديقة.","world_slug":"adventure","level_number":75}'::jsonb,'[]'::jsonb,'032c88eab615c7d6bb8e0c5f6da173ccf93bf66a4e01e456396d5f9a8da8e081' from public.game_levels where id='a027ee40-0d9a-5cb2-80c6-5962003ea17d'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=75
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('a027ee40-0d9a-5cb2-80c6-5962003ea17d'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('f541225e-b939-55a2-81a4-727d6ad54abe'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,76,'مغامرة الترتيب 76','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات تجهيز حديقة من النهاية إلى البداية.","items":["الري","تقليب التربة","زرع الشتلات","تنظيف الأرض","اختيار المكان","العناية بالنباتات"],"answer":["العناية بالنباتات","الري","زرع الشتلات","تقليب التربة","تنظيف الأرض","اختيار المكان"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات تجهيز حديقة.","world_slug":"adventure","level_number":76}'::jsonb,'[]'::jsonb,'7662684a003edf0ad4327d7d5b0439fc7e6e09d691a2fd857cb4f1c1d6260473' from public.game_levels where id='f541225e-b939-55a2-81a4-727d6ad54abe'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=76
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('f541225e-b939-55a2-81a4-727d6ad54abe'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('ae69ce4c-34af-50fa-a8e0-d2954a23cf2e'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,77,'مغامرة الترتيب 77','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات إطلاق صاروخ من البداية إلى النهاية.","items":["العد التنازلي","الإقلاع","فحص الأنظمة","تعبئة الوقود","إخلاء منطقة الإطلاق"],"answer":["فحص الأنظمة","تعبئة الوقود","إخلاء منطقة الإطلاق","العد التنازلي","الإقلاع"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات إطلاق صاروخ.","world_slug":"adventure","level_number":77}'::jsonb,'[]'::jsonb,'01d7fbe77ff228a93210a923338402347b691bafba0a8848a5b204e2a8038b71' from public.game_levels where id='ae69ce4c-34af-50fa-a8e0-d2954a23cf2e'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=77
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('ae69ce4c-34af-50fa-a8e0-d2954a23cf2e'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('9916a1b6-314a-5f5e-a8bf-b61ac4761289'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,78,'مغامرة الترتيب 78','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات إطلاق صاروخ من البداية إلى النهاية.","items":["العد التنازلي","الوصول إلى المدار","تعبئة الوقود","إخلاء منطقة الإطلاق","الإقلاع"],"answer":["تعبئة الوقود","إخلاء منطقة الإطلاق","العد التنازلي","الإقلاع","الوصول إلى المدار"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات إطلاق صاروخ.","world_slug":"adventure","level_number":78}'::jsonb,'[]'::jsonb,'7a2ee207bfbab37182b8d4be61a9ccbb9c1d07663ccebbb023c50a8421a82f4c' from public.game_levels where id='9916a1b6-314a-5f5e-a8bf-b61ac4761289'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=78
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('9916a1b6-314a-5f5e-a8bf-b61ac4761289'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('9d10691d-e8ad-5449-b37e-5798b78689d9'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,79,'مغامرة الترتيب 79','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات إطلاق صاروخ من البداية إلى النهاية.","items":["إخلاء منطقة الإطلاق","تعبئة الوقود","العد التنازلي","الإقلاع","الوصول إلى المدار","فحص الأنظمة"],"answer":["فحص الأنظمة","تعبئة الوقود","إخلاء منطقة الإطلاق","العد التنازلي","الإقلاع","الوصول إلى المدار"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات إطلاق صاروخ.","world_slug":"adventure","level_number":79}'::jsonb,'[]'::jsonb,'ac0a61366b2665c3dee81572c1a90d61cff7805238efed0a4f09cf3861576dfb' from public.game_levels where id='9d10691d-e8ad-5449-b37e-5798b78689d9'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=79
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('9d10691d-e8ad-5449-b37e-5798b78689d9'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('5c84b0ae-5f07-5c3d-ac12-fb33bfbb57f1'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,80,'مغامرة الترتيب 80','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات إطلاق صاروخ من النهاية إلى البداية.","items":["الوصول إلى المدار","إخلاء منطقة الإطلاق","الإقلاع","فحص الأنظمة","تعبئة الوقود","العد التنازلي"],"answer":["الوصول إلى المدار","الإقلاع","العد التنازلي","إخلاء منطقة الإطلاق","تعبئة الوقود","فحص الأنظمة"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات إطلاق صاروخ.","world_slug":"adventure","level_number":80}'::jsonb,'[]'::jsonb,'7994a3d4b75c85831d49da170d0f5608e8791041b1ec4c573cda9a6186684cf9' from public.game_levels where id='5c84b0ae-5f07-5c3d-ac12-fb33bfbb57f1'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=80
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('5c84b0ae-5f07-5c3d-ac12-fb33bfbb57f1'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('aafeb241-6d45-590c-aebf-c2d53c22a5fa'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,81,'مغامرة الترتيب 81','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات إنشاء كتاب من البداية إلى النهاية.","items":["كتابة المسودة","طباعة الصفحات","مراجعة النص","تحرير المحتوى","تصميم الغلاف"],"answer":["كتابة المسودة","مراجعة النص","تحرير المحتوى","تصميم الغلاف","طباعة الصفحات"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات إنشاء كتاب.","world_slug":"adventure","level_number":81}'::jsonb,'[]'::jsonb,'79f360f332deab0edb48f3ba21b713733e50545d1e30c4469aab5137ad8fb2dc' from public.game_levels where id='aafeb241-6d45-590c-aebf-c2d53c22a5fa'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=81
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('aafeb241-6d45-590c-aebf-c2d53c22a5fa'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('38b71b0d-4a0a-5320-96a6-7cb5c9c032ec'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,82,'مغامرة الترتيب 82','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات إنشاء كتاب من البداية إلى النهاية.","items":["تحرير المحتوى","مراجعة النص","طباعة الصفحات","تجليد الكتاب","تصميم الغلاف"],"answer":["مراجعة النص","تحرير المحتوى","تصميم الغلاف","طباعة الصفحات","تجليد الكتاب"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات إنشاء كتاب.","world_slug":"adventure","level_number":82}'::jsonb,'[]'::jsonb,'b2ab14c828e7dc7a885363293edf578dac13defde0842277f21e01f2684a3e4a' from public.game_levels where id='38b71b0d-4a0a-5320-96a6-7cb5c9c032ec'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=82
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('38b71b0d-4a0a-5320-96a6-7cb5c9c032ec'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('43af186f-5cce-58da-963c-4e5f73e47837'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,83,'مغامرة الترتيب 83','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات إنشاء كتاب من البداية إلى النهاية.","items":["مراجعة النص","تحرير المحتوى","تصميم الغلاف","طباعة الصفحات","كتابة المسودة","تجليد الكتاب"],"answer":["كتابة المسودة","مراجعة النص","تحرير المحتوى","تصميم الغلاف","طباعة الصفحات","تجليد الكتاب"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات إنشاء كتاب.","world_slug":"adventure","level_number":83}'::jsonb,'[]'::jsonb,'379f3982ef05064287c84fc3df7b00edaa38ea562648e58512d88783e50738ad' from public.game_levels where id='43af186f-5cce-58da-963c-4e5f73e47837'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=83
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('43af186f-5cce-58da-963c-4e5f73e47837'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('cefa8b7e-7fe2-5714-8370-d810f2ecc331'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,84,'مغامرة الترتيب 84','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات إنشاء كتاب من النهاية إلى البداية.","items":["كتابة المسودة","طباعة الصفحات","تحرير المحتوى","مراجعة النص","تصميم الغلاف","تجليد الكتاب"],"answer":["تجليد الكتاب","طباعة الصفحات","تصميم الغلاف","تحرير المحتوى","مراجعة النص","كتابة المسودة"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات إنشاء كتاب.","world_slug":"adventure","level_number":84}'::jsonb,'[]'::jsonb,'5fa8c6f395e044b758dd8bef574be7a86ec245b6c51c5b7ae690a13bdccdf6b9' from public.game_levels where id='cefa8b7e-7fe2-5714-8370-d810f2ecc331'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=84
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('cefa8b7e-7fe2-5714-8370-d810f2ecc331'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('65356c29-28c7-5ba2-ac46-e53d9ca4a4a4'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,85,'مغامرة الترتيب 85','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات تحضير وجبة من البداية إلى النهاية.","items":["تجهيز المكونات","اختيار الوصفة","الطهي","تقطيع المكونات","غسل المكونات"],"answer":["اختيار الوصفة","تجهيز المكونات","غسل المكونات","تقطيع المكونات","الطهي"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات تحضير وجبة.","world_slug":"adventure","level_number":85}'::jsonb,'[]'::jsonb,'dfc4264321b70d0f54ac38b4ea54e7ae856fa344d43ead78d8ed2111bed356e9' from public.game_levels where id='65356c29-28c7-5ba2-ac46-e53d9ca4a4a4'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=85
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('65356c29-28c7-5ba2-ac46-e53d9ca4a4a4'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('93f50b87-1529-5283-a701-1e78079534d2'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,86,'مغامرة الترتيب 86','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات تحضير وجبة من البداية إلى النهاية.","items":["غسل المكونات","تجهيز المكونات","التقديم","تقطيع المكونات","الطهي"],"answer":["تجهيز المكونات","غسل المكونات","تقطيع المكونات","الطهي","التقديم"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات تحضير وجبة.","world_slug":"adventure","level_number":86}'::jsonb,'[]'::jsonb,'508a14b6d5434acfaab3bdbcd4a0d2935fa0bd2dcb94144ae4c4b5b40d4b94e4' from public.game_levels where id='93f50b87-1529-5283-a701-1e78079534d2'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=86
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('93f50b87-1529-5283-a701-1e78079534d2'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('bf27e1d5-ad93-58b1-bef2-83935f940418'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,87,'مغامرة الترتيب 87','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات تحضير وجبة من البداية إلى النهاية.","items":["غسل المكونات","تجهيز المكونات","اختيار الوصفة","تقطيع المكونات","التقديم","الطهي"],"answer":["اختيار الوصفة","تجهيز المكونات","غسل المكونات","تقطيع المكونات","الطهي","التقديم"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات تحضير وجبة.","world_slug":"adventure","level_number":87}'::jsonb,'[]'::jsonb,'039012cd37183ee028c0527bb6f72d16cf9931f1e59b3cf273001c07540647d1' from public.game_levels where id='bf27e1d5-ad93-58b1-bef2-83935f940418'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=87
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('bf27e1d5-ad93-58b1-bef2-83935f940418'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('ece9088a-61ba-5580-9794-44ddcbe3d93d'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,88,'مغامرة الترتيب 88','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات تحضير وجبة من النهاية إلى البداية.","items":["التقديم","غسل المكونات","تقطيع المكونات","تجهيز المكونات","اختيار الوصفة","الطهي"],"answer":["التقديم","الطهي","تقطيع المكونات","غسل المكونات","تجهيز المكونات","اختيار الوصفة"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات تحضير وجبة.","world_slug":"adventure","level_number":88}'::jsonb,'[]'::jsonb,'7aebb90df9ced1605fc921bbcd27ce85c2d4e08dc723e578866110c4349b6b5b' from public.game_levels where id='ece9088a-61ba-5580-9794-44ddcbe3d93d'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=88
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('ece9088a-61ba-5580-9794-44ddcbe3d93d'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('f8bef892-e0d5-5c73-a9a6-ae7d6ee1ef47'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,89,'مغامرة الترتيب 89','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات تجهيز حقيبة سفر من البداية إلى النهاية.","items":["إغلاق الحقيبة","إعداد قائمة الأغراض","طي الملابس","ترتيب المستلزمات","اختيار الحقيبة"],"answer":["اختيار الحقيبة","إعداد قائمة الأغراض","طي الملابس","ترتيب المستلزمات","إغلاق الحقيبة"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات تجهيز حقيبة سفر.","world_slug":"adventure","level_number":89}'::jsonb,'[]'::jsonb,'e02c34d38a31364364ed22b796c2399257eff3ca36dcbbe5d408d8b5e913fc04' from public.game_levels where id='f8bef892-e0d5-5c73-a9a6-ae7d6ee1ef47'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=89
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('f8bef892-e0d5-5c73-a9a6-ae7d6ee1ef47'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('abc054b2-f480-5478-aaba-48f59e594932'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,90,'مغامرة الترتيب 90','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات تجهيز حقيبة سفر من البداية إلى النهاية.","items":["إغلاق الحقيبة","إعداد قائمة الأغراض","ترتيب المستلزمات","طي الملابس","مراجعة المحتويات"],"answer":["إعداد قائمة الأغراض","طي الملابس","ترتيب المستلزمات","إغلاق الحقيبة","مراجعة المحتويات"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات تجهيز حقيبة سفر.","world_slug":"adventure","level_number":90}'::jsonb,'[]'::jsonb,'b5affc8767a5a3f5066e1a9c5c7e9594fba19333fe8dc0307bdaa8392e59966c' from public.game_levels where id='abc054b2-f480-5478-aaba-48f59e594932'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=90
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('abc054b2-f480-5478-aaba-48f59e594932'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('8a4a1d2b-ca7b-59fd-90ec-c1c40db1b924'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,91,'مغامرة الترتيب 91','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات تجهيز حقيبة سفر من البداية إلى النهاية.","items":["ترتيب المستلزمات","إغلاق الحقيبة","طي الملابس","اختيار الحقيبة","إعداد قائمة الأغراض","مراجعة المحتويات"],"answer":["اختيار الحقيبة","إعداد قائمة الأغراض","طي الملابس","ترتيب المستلزمات","إغلاق الحقيبة","مراجعة المحتويات"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات تجهيز حقيبة سفر.","world_slug":"adventure","level_number":91}'::jsonb,'[]'::jsonb,'55483653d54303c5b1cf0a6172f53f09c9a00f18392127e1017f11cb0c8173c3' from public.game_levels where id='8a4a1d2b-ca7b-59fd-90ec-c1c40db1b924'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=91
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('8a4a1d2b-ca7b-59fd-90ec-c1c40db1b924'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('7613a25b-371d-5c83-9e53-aa4c0f8f99a6'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,92,'مغامرة الترتيب 92','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات تجهيز حقيبة سفر من النهاية إلى البداية.","items":["اختيار الحقيبة","ترتيب المستلزمات","إعداد قائمة الأغراض","طي الملابس","مراجعة المحتويات","إغلاق الحقيبة"],"answer":["مراجعة المحتويات","إغلاق الحقيبة","ترتيب المستلزمات","طي الملابس","إعداد قائمة الأغراض","اختيار الحقيبة"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات تجهيز حقيبة سفر.","world_slug":"adventure","level_number":92}'::jsonb,'[]'::jsonb,'1c7ee7a7d5f0def39b2e238befe42ac0184a66411f2230761dcbac8b1c61b019' from public.game_levels where id='7613a25b-371d-5c83-9e53-aa4c0f8f99a6'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=92
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('7613a25b-371d-5c83-9e53-aa4c0f8f99a6'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('3b95e201-710c-549d-949a-84f5e8d9cb57'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,93,'مغامرة الترتيب 93','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات تشغيل الحاسوب من البداية إلى النهاية.","items":["تشغيل الجهاز","فحص المكونات","توصيل الطاقة","تحميل النظام","فتح سطح المكتب"],"answer":["توصيل الطاقة","تشغيل الجهاز","فحص المكونات","تحميل النظام","فتح سطح المكتب"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات تشغيل الحاسوب.","world_slug":"adventure","level_number":93}'::jsonb,'[]'::jsonb,'beba5f3cb44820b0e52cf69924e65f8e71ab53c65d42e0893e6fe5d7851970bf' from public.game_levels where id='3b95e201-710c-549d-949a-84f5e8d9cb57'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=93
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('3b95e201-710c-549d-949a-84f5e8d9cb57'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('31cfc8af-c40c-53fd-b36c-50b2df7cea14'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,94,'مغامرة الترتيب 94','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات تشغيل الحاسوب من البداية إلى النهاية.","items":["تشغيل البرنامج","فتح سطح المكتب","فحص المكونات","تشغيل الجهاز","تحميل النظام"],"answer":["تشغيل الجهاز","فحص المكونات","تحميل النظام","فتح سطح المكتب","تشغيل البرنامج"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات تشغيل الحاسوب.","world_slug":"adventure","level_number":94}'::jsonb,'[]'::jsonb,'071a31a65888b03a09417bc9e09384754b842a97a698d5779a19fcfe79952f6a' from public.game_levels where id='31cfc8af-c40c-53fd-b36c-50b2df7cea14'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=94
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('31cfc8af-c40c-53fd-b36c-50b2df7cea14'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('516fd71d-9082-59f3-9592-34eb937398fc'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,95,'مغامرة الترتيب 95','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات تشغيل الحاسوب من البداية إلى النهاية.","items":["تحميل النظام","فحص المكونات","فتح سطح المكتب","تشغيل البرنامج","توصيل الطاقة","تشغيل الجهاز"],"answer":["توصيل الطاقة","تشغيل الجهاز","فحص المكونات","تحميل النظام","فتح سطح المكتب","تشغيل البرنامج"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات تشغيل الحاسوب.","world_slug":"adventure","level_number":95}'::jsonb,'[]'::jsonb,'3dc11ec8dd0c3fb4da66e186f61f075167a37c209adc1e2ec2d94ac7a204c0a1' from public.game_levels where id='516fd71d-9082-59f3-9592-34eb937398fc'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=95
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('516fd71d-9082-59f3-9592-34eb937398fc'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('5c772684-133f-5fe7-a41c-c16a9e468be2'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,96,'مغامرة الترتيب 96','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات تشغيل الحاسوب من النهاية إلى البداية.","items":["فتح سطح المكتب","تحميل النظام","تشغيل البرنامج","تشغيل الجهاز","توصيل الطاقة","فحص المكونات"],"answer":["تشغيل البرنامج","فتح سطح المكتب","تحميل النظام","فحص المكونات","تشغيل الجهاز","توصيل الطاقة"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات تشغيل الحاسوب.","world_slug":"adventure","level_number":96}'::jsonb,'[]'::jsonb,'7af108f3acff0d305fba845c61dd93549bab6eb83a936bdc07f868b96b151297' from public.game_levels where id='5c772684-133f-5fe7-a41c-c16a9e468be2'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=96
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('5c772684-133f-5fe7-a41c-c16a9e468be2'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('8e249a35-23e0-5294-ae4b-0f4fa7d0565a'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,97,'مغامرة الترتيب 97','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات إنقاذ في الطوارئ من البداية إلى النهاية.","items":["تقييم الموقف","طلب المساعدة","تقديم الإسعاف الأولي","وصول المختصين","تأمين المكان"],"answer":["تقييم الموقف","طلب المساعدة","تأمين المكان","تقديم الإسعاف الأولي","وصول المختصين"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات إنقاذ في الطوارئ.","world_slug":"adventure","level_number":97}'::jsonb,'[]'::jsonb,'1cb820e920d4197e0abd03d1cd2d2cf049eeed23fcb6feb145aaa02b4acb969f' from public.game_levels where id='8e249a35-23e0-5294-ae4b-0f4fa7d0565a'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=97
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('8e249a35-23e0-5294-ae4b-0f4fa7d0565a'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('bcda4437-cb72-57a3-9ee7-d9f6b311afe9'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,98,'مغامرة الترتيب 98','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات إنقاذ في الطوارئ من البداية إلى النهاية.","items":["تقديم الإسعاف الأولي","طلب المساعدة","وصول المختصين","تأمين المكان","نقل المصاب عند الحاجة"],"answer":["طلب المساعدة","تأمين المكان","تقديم الإسعاف الأولي","وصول المختصين","نقل المصاب عند الحاجة"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات إنقاذ في الطوارئ.","world_slug":"adventure","level_number":98}'::jsonb,'[]'::jsonb,'f82bfad478774186dbef2107608be806d06ae0c1c1b2cd62eacbd9db2f4166cf' from public.game_levels where id='bcda4437-cb72-57a3-9ee7-d9f6b311afe9'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=98
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('bcda4437-cb72-57a3-9ee7-d9f6b311afe9'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('7ab1d3f3-afc1-5bf0-813a-e20d50036022'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,99,'مغامرة الترتيب 99','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات إنقاذ في الطوارئ من البداية إلى النهاية.","items":["وصول المختصين","تأمين المكان","نقل المصاب عند الحاجة","طلب المساعدة","تقديم الإسعاف الأولي","تقييم الموقف"],"answer":["تقييم الموقف","طلب المساعدة","تأمين المكان","تقديم الإسعاف الأولي","وصول المختصين","نقل المصاب عند الحاجة"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات إنقاذ في الطوارئ.","world_slug":"adventure","level_number":99}'::jsonb,'[]'::jsonb,'2d0d3cf474d8b8cebd97e080fdc945e7de4f6b2575de1bae29bb80eb3e59976e' from public.game_levels where id='7ab1d3f3-afc1-5bf0-813a-e20d50036022'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=99
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('7ab1d3f3-afc1-5bf0-813a-e20d50036022'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('cae6806d-470e-5a5b-b73a-22a0ec5222b8'::uuid,'76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid,100,'مغامرة الترتيب 100','expert',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;
insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات إنقاذ في الطوارئ من النهاية إلى البداية.","items":["تقييم الموقف","نقل المصاب عند الحاجة","وصول المختصين","طلب المساعدة","تقديم الإسعاف الأولي","تأمين المكان"],"answer":["نقل المصاب عند الحاجة","وصول المختصين","تقديم الإسعاف الأولي","تأمين المكان","طلب المساعدة","تقييم الموقف"],"hints":["حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.","ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.","اتبع التسلسل الصحيح حتى نهاية العملية."],"explanation_ar":"هذا هو التسلسل الصحيح لخطوات إنقاذ في الطوارئ.","world_slug":"adventure","level_number":100}'::jsonb,'[]'::jsonb,'6ba429a422551d80ea3b1729d700b53ceb7da892f4212a3b5314b47c075ebba7' from public.game_levels where id='cae6806d-470e-5a5b-b73a-22a0ec5222b8'::uuid and mode_id='76890d5c-e144-5d68-b27a-3bc1b422bb7c'::uuid and level_number=100
on conflict (level_id) do nothing;
insert into public.level_hints(level_id,hint_one,hint_two,hint_three) values ('cae6806d-470e-5a5b-b73a-22a0ec5222b8'::uuid,'حدد ما يجب أن يحدث أولاً وما لا يمكن أن يسبقه.','ابحث عن الخطوة التي تعتمد عليها الخطوة التالية.','اتبع التسلسل الصحيح حتى نهاية العملية.') on conflict (level_id) do update set hint_one=excluded.hint_one,hint_two=excluded.hint_two,hint_three=excluded.hint_three,updated_at=now();

-- Expand the idempotent guest progress import bound for the 1,000-stage catalog.
create or replace function public.claim_guest_progress(
  p_parent_user_id uuid,
  p_player_id uuid,
  p_claim_id uuid,
  p_progress jsonb
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_item jsonb;
  v_count integer := 0;
  v_level_id uuid;
  v_score integer;
  v_stars smallint;
  v_completed boolean;
  v_version integer;
  v_receipt uuid;
begin
  if p_parent_user_id is null or p_player_id is null or p_claim_id is null
     or p_progress is null or jsonb_typeof(p_progress) <> 'array'
     or jsonb_array_length(p_progress) > 1000 then
    raise exception 'invalid_claim_payload' using errcode = '22023';
  end if;
  if not exists (
    select 1 from public.player_profiles p
    where p.id = p_player_id and p.parent_user_id = p_parent_user_id and p.is_active = true
  ) then
    raise exception 'player_not_owned_or_inactive' using errcode = '42501';
  end if;

  insert into public.guest_claim_receipts(parent_user_id, player_id, claim_id, imported_levels)
  values (p_parent_user_id, p_player_id, p_claim_id, 0)
  on conflict (parent_user_id, claim_id) do nothing
  returning id into v_receipt;
  if v_receipt is null then
    return jsonb_build_object('duplicate', true, 'imported_levels', 0);
  end if;

  for v_item in select value from jsonb_array_elements(p_progress)
  loop
    begin
      v_level_id := (v_item ->> 'level_id')::uuid;
      v_score := greatest(0, least(1000000, (v_item ->> 'best_score')::integer));
      v_stars := greatest(0, least(3, (v_item ->> 'best_stars')::smallint));
      v_completed := coalesce((v_item ->> 'completed')::boolean, false);
      v_version := greatest(1, (v_item ->> 'content_version')::integer);
    exception when others then
      raise exception 'invalid_claim_item' using errcode = '22023';
    end;

    if exists (
      select 1 from public.game_levels l
      join public.game_modes m on m.id = l.mode_id
      join public.game_worlds w on w.id = m.world_id
      where l.id = v_level_id and l.status = 'published'
        and m.status = 'published' and w.status = 'published'
        and l.content_version = v_version
    ) then
      insert into public.player_progress (
        player_id, level_id, best_score, best_stars, completed,
        attempts_count, first_completed_at, last_played_at, content_version
      ) values (
        p_player_id, v_level_id, v_score, v_stars, v_completed,
        0, case when v_completed then now() else null end, now(), v_version
      ) on conflict (player_id, level_id) do update set
        best_score = case when public.player_progress.content_version = excluded.content_version
          then greatest(public.player_progress.best_score, excluded.best_score) else excluded.best_score end,
        best_stars = case when public.player_progress.content_version = excluded.content_version
          then greatest(public.player_progress.best_stars, excluded.best_stars) else excluded.best_stars end,
        completed = case when public.player_progress.content_version = excluded.content_version
          then public.player_progress.completed or excluded.completed else excluded.completed end,
        first_completed_at = case when public.player_progress.content_version = excluded.content_version
          then coalesce(public.player_progress.first_completed_at, excluded.first_completed_at) else excluded.first_completed_at end,
        last_played_at = greatest(public.player_progress.last_played_at, excluded.last_played_at),
        content_version = excluded.content_version,
        updated_at = now();
      v_count := v_count + 1;
    end if;
  end loop;

  update public.guest_claim_receipts set imported_levels = v_count where id = v_receipt;
  return jsonb_build_object('duplicate', false, 'imported_levels', v_count);
end;
$$;

commit;
