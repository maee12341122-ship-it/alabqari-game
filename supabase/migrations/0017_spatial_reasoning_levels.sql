-- AL ABQARI | Migration 0017
-- Add the spatial reasoning / rotation engine and ten Logic world stages (71-80).
-- Apply after 0016_arithmetic_engine_levels.sql. Existing stage IDs and progress remain untouched.

begin;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('a250b840-12f8-5011-8dfb-0260a23ef306'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,71,'التفكير المكاني 71','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('fd1da756-26d1-5d2a-b216-bcee1fe0558f'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,72,'التفكير المكاني 72','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('c22f8bd9-e0bd-543e-8d57-d0369e89ea93'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,73,'التفكير المكاني 73','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('9be0e005-6a70-53b8-a2d1-5b52e670833a'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,74,'التفكير المكاني 74','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('63ba63e0-5fd6-55e0-b981-ede67eae4152'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,75,'التفكير المكاني 75','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('e63ff0dc-94d2-570f-960c-fc2f17c3f6e4'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,76,'التفكير المكاني 76','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('8afe9747-3022-5365-9aa5-c383457376b8'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,77,'التفكير المكاني 77','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('3ff0223b-6f70-591d-acab-132aa609f521'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,78,'التفكير المكاني 78','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('30b98cc9-8843-58ea-b678-3cc3369a8314'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,79,'التفكير المكاني 79','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('5f8110fc-395a-54ae-841d-2418031c5799'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,80,'التفكير المكاني 80','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"دوّر الشكل باتجاه عقارب الساعة، ثم اختر الشبكة التي تطابق مواضعه الجديدة.","grid_size":3,"source_cells":[0,1,3,7],"rotation_steps":1,"options":[{"key":"أ","cells":[1,5,7,8]},{"key":"ب","cells":[0,1,3,7]},{"key":"ج","cells":[3,5,6,7]},{"key":"د","cells":[1,2,3,5]}],"answer":"د","explanation_ar":"حرّك كل خلية ربع دورة باتجاه عقارب الساعة 1 مرة؛ المواضع الناتجة تطابق الخيار د.","world_slug":"logic","level_number":71}'::jsonb,'[]'::jsonb,'9fba753a174bc6bb0997629923d3d624fc268aea6fe3b3ac27bf82c819ab5e46'
from public.game_levels where id='a250b840-12f8-5011-8dfb-0260a23ef306'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=71
on conflict (level_id) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"دوّر الشكل باتجاه عقارب الساعة، ثم اختر الشبكة التي تطابق مواضعه الجديدة.","grid_size":3,"source_cells":[0,1,4,6,7],"rotation_steps":2,"options":[{"key":"أ","cells":[0,1,4,6,7]},{"key":"ب","cells":[3,4,5,6,8]},{"key":"ج","cells":[0,2,3,4,5]},{"key":"د","cells":[1,2,4,7,8]}],"answer":"د","explanation_ar":"حرّك كل خلية ربع دورة باتجاه عقارب الساعة 2 مرة؛ المواضع الناتجة تطابق الخيار د.","world_slug":"logic","level_number":72}'::jsonb,'[]'::jsonb,'76067c8af8c831c15385bd73fe1484f0c473f43881762d10b11fc70d5ba2ca09'
from public.game_levels where id='fd1da756-26d1-5d2a-b216-bcee1fe0558f'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=72
on conflict (level_id) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"دوّر الشكل باتجاه عقارب الساعة، ثم اختر الشبكة التي تطابق مواضعه الجديدة.","grid_size":3,"source_cells":[0,2,3,4,7],"rotation_steps":3,"options":[{"key":"أ","cells":[1,2,3,4,8]},{"key":"ب","cells":[1,4,5,6,8]},{"key":"ج","cells":[0,4,5,6,7]},{"key":"د","cells":[0,2,3,4,7]}],"answer":"ج","explanation_ar":"حرّك كل خلية ربع دورة باتجاه عقارب الساعة 3 مرة؛ المواضع الناتجة تطابق الخيار ج.","world_slug":"logic","level_number":73}'::jsonb,'[]'::jsonb,'1bda3487e354a7f6e67e860eb4da866dfef8b178169d12124491b2b8c717cded'
from public.game_levels where id='c22f8bd9-e0bd-543e-8d57-d0369e89ea93'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=73
on conflict (level_id) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"دوّر الشكل باتجاه عقارب الساعة، ثم اختر الشبكة التي تطابق مواضعه الجديدة.","grid_size":3,"source_cells":[1,2,3,4,6],"rotation_steps":1,"options":[{"key":"أ","cells":[0,3,4,7,8]},{"key":"ب","cells":[0,1,4,5,8]},{"key":"ج","cells":[1,2,3,4,6]},{"key":"د","cells":[2,4,5,6,7]}],"answer":"ب","explanation_ar":"حرّك كل خلية ربع دورة باتجاه عقارب الساعة 1 مرة؛ المواضع الناتجة تطابق الخيار ب.","world_slug":"logic","level_number":74}'::jsonb,'[]'::jsonb,'d448ba2ea9da4db72cf379af8158bd41dab5585a5dc4b4fa346c2690029dc91f'
from public.game_levels where id='9be0e005-6a70-53b8-a2d1-5b52e670833a'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=74
on conflict (level_id) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"دوّر الشكل باتجاه عقارب الساعة، ثم اختر الشبكة التي تطابق مواضعه الجديدة.","grid_size":3,"source_cells":[0,3,4,5,7],"rotation_steps":2,"options":[{"key":"أ","cells":[1,3,4,5,8]},{"key":"ب","cells":[1,4,5,6,7]},{"key":"ج","cells":[0,3,4,5,7]},{"key":"د","cells":[1,2,3,4,7]}],"answer":"أ","explanation_ar":"حرّك كل خلية ربع دورة باتجاه عقارب الساعة 2 مرة؛ المواضع الناتجة تطابق الخيار أ.","world_slug":"logic","level_number":75}'::jsonb,'[]'::jsonb,'67f1fd1234d7c1477bfedee00d2ef3b9474bd8ebfe16d96a7df58fd63a2b1a83'
from public.game_levels where id='63ba63e0-5fd6-55e0-b981-ede67eae4152'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=75
on conflict (level_id) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"دوّر الشكل باتجاه عقارب الساعة، ثم اختر الشبكة التي تطابق مواضعه الجديدة.","grid_size":4,"source_cells":[0,1,5,9,13],"rotation_steps":3,"options":[{"key":"أ","cells":[0,1,5,9,13]},{"key":"ب","cells":[2,6,10,14,15]},{"key":"ج","cells":[3,4,5,6,7]},{"key":"د","cells":[8,9,10,11,12]}],"answer":"د","explanation_ar":"حرّك كل خلية ربع دورة باتجاه عقارب الساعة 3 مرة؛ المواضع الناتجة تطابق الخيار د.","world_slug":"logic","level_number":76}'::jsonb,'[]'::jsonb,'bfb1b3fb90e8dd5b2722969dc117ce1989460727641a358c6efc6012a5a519d5'
from public.game_levels where id='e63ff0dc-94d2-570f-960c-fc2f17c3f6e4'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=76
on conflict (level_id) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"دوّر الشكل باتجاه عقارب الساعة، ثم اختر الشبكة التي تطابق مواضعه الجديدة.","grid_size":4,"source_cells":[2,3,6,10,14],"rotation_steps":1,"options":[{"key":"أ","cells":[8,9,10,11,15]},{"key":"ب","cells":[0,4,5,6,7]},{"key":"ج","cells":[2,3,6,10,14]},{"key":"د","cells":[1,5,9,12,13]}],"answer":"أ","explanation_ar":"حرّك كل خلية ربع دورة باتجاه عقارب الساعة 1 مرة؛ المواضع الناتجة تطابق الخيار أ.","world_slug":"logic","level_number":77}'::jsonb,'[]'::jsonb,'e9f40c481a4b3dc14afdbb58a7594148a5907aa054621d432d9e349306f9c891'
from public.game_levels where id='8afe9747-3022-5365-9aa5-c383457376b8'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=77
on conflict (level_id) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"دوّر الشكل باتجاه عقارب الساعة، ثم اختر الشبكة التي تطابق مواضعه الجديدة.","grid_size":4,"source_cells":[0,4,5,6,10,15],"rotation_steps":2,"options":[{"key":"أ","cells":[0,5,9,10,11,15]},{"key":"ب","cells":[0,4,5,6,10,15]},{"key":"ج","cells":[3,5,6,9,12,13]},{"key":"د","cells":[2,3,6,9,10,12]}],"answer":"أ","explanation_ar":"حرّك كل خلية ربع دورة باتجاه عقارب الساعة 2 مرة؛ المواضع الناتجة تطابق الخيار أ.","world_slug":"logic","level_number":78}'::jsonb,'[]'::jsonb,'63b5baa961841847c17122990cd2801c22063fca2a3c5ab3cdff0d951964ffac'
from public.game_levels where id='3ff0223b-6f70-591d-acab-132aa609f521'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=78
on conflict (level_id) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"دوّر الشكل باتجاه عقارب الساعة، ثم اختر الشبكة التي تطابق مواضعه الجديدة.","grid_size":4,"source_cells":[1,5,6,10,11,14],"rotation_steps":3,"options":[{"key":"أ","cells":[2,5,6,7,8,9]},{"key":"ب","cells":[1,4,5,9,10,14]},{"key":"ج","cells":[6,7,8,9,10,13]},{"key":"د","cells":[1,5,6,10,11,14]}],"answer":"أ","explanation_ar":"حرّك كل خلية ربع دورة باتجاه عقارب الساعة 3 مرة؛ المواضع الناتجة تطابق الخيار أ.","world_slug":"logic","level_number":79}'::jsonb,'[]'::jsonb,'15d783d6ba1e5cdb4494192a8087d14415732f3bbe3246ed9784b95f7f176522'
from public.game_levels where id='30b98cc9-8843-58ea-b678-3cc3369a8314'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=79
on conflict (level_id) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"spatial","instruction_ar":"دوّر الشكل باتجاه عقارب الساعة، ثم اختر الشبكة التي تطابق مواضعه الجديدة.","grid_size":4,"source_cells":[0,1,5,6,10,14,15],"rotation_steps":1,"options":[{"key":"أ","cells":[0,1,5,6,10,14,15]},{"key":"ب","cells":[3,6,7,8,9,10,12]},{"key":"ج","cells":[3,5,6,7,8,9,12]},{"key":"د","cells":[0,1,5,9,10,14,15]}],"answer":"ب","explanation_ar":"حرّك كل خلية ربع دورة باتجاه عقارب الساعة 1 مرة؛ المواضع الناتجة تطابق الخيار ب.","world_slug":"logic","level_number":80}'::jsonb,'[]'::jsonb,'cf639a51a4ae3f227a15fffaed5ff2faab964423087816741763a1b209b98d19'
from public.game_levels where id='5f8110fc-395a-54ae-841d-2418031c5799'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=80
on conflict (level_id) do nothing;

-- Install spatial-rotation hints without changing existing hint rows.
insert into public.level_hints(level_id,hint_one,hint_two,hint_three)
values
('a250b840-12f8-5011-8dfb-0260a23ef306'::uuid,'راقب كل خلية بالنسبة إلى مركز الشبكة؛ لا تغيّر شكل القطع أو عددها.','عند التدوير 90 درجة، انتبه إلى انتقال الخلايا بين الصفوف والأعمدة.','بعد تطبيق التدوير على كل خلية، يكون الشكل الصحيح هو الخيار د.'),
('fd1da756-26d1-5d2a-b216-bcee1fe0558f'::uuid,'راقب كل خلية بالنسبة إلى مركز الشبكة؛ لا تغيّر شكل القطع أو عددها.','عند التدوير 180 درجة، انتبه إلى انتقال الخلايا بين الصفوف والأعمدة.','بعد تطبيق التدوير على كل خلية، يكون الشكل الصحيح هو الخيار د.'),
('c22f8bd9-e0bd-543e-8d57-d0369e89ea93'::uuid,'راقب كل خلية بالنسبة إلى مركز الشبكة؛ لا تغيّر شكل القطع أو عددها.','عند التدوير 270 درجة، انتبه إلى انتقال الخلايا بين الصفوف والأعمدة.','بعد تطبيق التدوير على كل خلية، يكون الشكل الصحيح هو الخيار ج.'),
('9be0e005-6a70-53b8-a2d1-5b52e670833a'::uuid,'راقب كل خلية بالنسبة إلى مركز الشبكة؛ لا تغيّر شكل القطع أو عددها.','عند التدوير 90 درجة، انتبه إلى انتقال الخلايا بين الصفوف والأعمدة.','بعد تطبيق التدوير على كل خلية، يكون الشكل الصحيح هو الخيار ب.'),
('63ba63e0-5fd6-55e0-b981-ede67eae4152'::uuid,'راقب كل خلية بالنسبة إلى مركز الشبكة؛ لا تغيّر شكل القطع أو عددها.','عند التدوير 180 درجة، انتبه إلى انتقال الخلايا بين الصفوف والأعمدة.','بعد تطبيق التدوير على كل خلية، يكون الشكل الصحيح هو الخيار أ.'),
('e63ff0dc-94d2-570f-960c-fc2f17c3f6e4'::uuid,'راقب كل خلية بالنسبة إلى مركز الشبكة؛ لا تغيّر شكل القطع أو عددها.','عند التدوير 270 درجة، انتبه إلى انتقال الخلايا بين الصفوف والأعمدة.','بعد تطبيق التدوير على كل خلية، يكون الشكل الصحيح هو الخيار د.'),
('8afe9747-3022-5365-9aa5-c383457376b8'::uuid,'راقب كل خلية بالنسبة إلى مركز الشبكة؛ لا تغيّر شكل القطع أو عددها.','عند التدوير 90 درجة، انتبه إلى انتقال الخلايا بين الصفوف والأعمدة.','بعد تطبيق التدوير على كل خلية، يكون الشكل الصحيح هو الخيار أ.'),
('3ff0223b-6f70-591d-acab-132aa609f521'::uuid,'راقب كل خلية بالنسبة إلى مركز الشبكة؛ لا تغيّر شكل القطع أو عددها.','عند التدوير 180 درجة، انتبه إلى انتقال الخلايا بين الصفوف والأعمدة.','بعد تطبيق التدوير على كل خلية، يكون الشكل الصحيح هو الخيار أ.'),
('30b98cc9-8843-58ea-b678-3cc3369a8314'::uuid,'راقب كل خلية بالنسبة إلى مركز الشبكة؛ لا تغيّر شكل القطع أو عددها.','عند التدوير 270 درجة، انتبه إلى انتقال الخلايا بين الصفوف والأعمدة.','بعد تطبيق التدوير على كل خلية، يكون الشكل الصحيح هو الخيار أ.'),
('5f8110fc-395a-54ae-841d-2418031c5799'::uuid,'راقب كل خلية بالنسبة إلى مركز الشبكة؛ لا تغيّر شكل القطع أو عددها.','عند التدوير 90 درجة، انتبه إلى انتقال الخلايا بين الصفوف والأعمدة.','بعد تطبيق التدوير على كل خلية، يكون الشكل الصحيح هو الخيار ب.')
on conflict (level_id) do update set
  hint_one=excluded.hint_one,
  hint_two=excluded.hint_two,
  hint_three=excluded.hint_three,
  updated_at=now();

commit;
