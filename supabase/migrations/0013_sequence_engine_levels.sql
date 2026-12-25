-- AL ABQARI | Migration 0013
-- Add the first dedicated sequence/pattern puzzle engine stages to the existing Logic world.
-- Existing level IDs and player progress are not modified.
-- Apply after 0012_character_collection_scale.sql.

begin;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('b8a1573a-7572-51a0-a41d-fd8788837358'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,41,'تحدي المتتاليات 41','easy',10,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"sequence","instruction_ar":"راقب ترتيب الأعداد، واكتشف القاعدة ثم اختر العدد التالي.","sequence":["٣","٦","٩","١٢"],"options":["١٤","١٥","١٦","١٨"],"answer":"١٥","explanation_ar":"نزيد ٣ في كل خطوة.","world_slug":"logic","level_number":41}'::jsonb,'[]'::jsonb,'443c70f7bae884da3781facd39ac5b4213485866058cf4488c4acf1599f7f432'
from public.game_levels where id='b8a1573a-7572-51a0-a41d-fd8788837358'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=41
on conflict (level_id) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('f6390022-a4d7-55e1-b6b2-f4a36c6ae17f'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,42,'تحدي المتتاليات 42','easy',10,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"sequence","instruction_ar":"راقب ترتيب الأعداد، واكتشف القاعدة ثم اختر العدد التالي.","sequence":["٢٠","١٨","١٦","١٤"],"options":["١٠","١١","١٢","١٣"],"answer":"١٢","explanation_ar":"ننقص ٢ في كل خطوة.","world_slug":"logic","level_number":42}'::jsonb,'[]'::jsonb,'d2a4b910fb3786404d4f51b25dc54c75479c35927cab8b177d0e4a5061d4a13d'
from public.game_levels where id='f6390022-a4d7-55e1-b6b2-f4a36c6ae17f'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=42
on conflict (level_id) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('6223b79b-dadc-5dda-87c9-d9df076cb07f'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,43,'تحدي المتتاليات 43','easy',10,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"sequence","instruction_ar":"راقب ترتيب الأعداد، واكتشف القاعدة ثم اختر العدد التالي.","sequence":["٢","٤","٨","١٦"],"options":["٢٤","٣٠","٣٢","٣٦"],"answer":"٣٢","explanation_ar":"كل عدد يساوي ضعف العدد السابق.","world_slug":"logic","level_number":43}'::jsonb,'[]'::jsonb,'d2ea5adb691a4fbbfa1adff5f8363d9cc68ad50275becbaa9635165d25e6bad2'
from public.game_levels where id='6223b79b-dadc-5dda-87c9-d9df076cb07f'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=43
on conflict (level_id) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('8620cb6e-4033-552b-9a87-948943c2fbcb'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,44,'تحدي المتتاليات 44','medium',10,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"sequence","instruction_ar":"راقب ترتيب الأعداد، واكتشف القاعدة ثم اختر العدد التالي.","sequence":["٣","٥","٩","١١","١٥"],"options":["١٦","١٧","١٨","١٩"],"answer":"١٧","explanation_ar":"النمط يتناوب بين إضافة ٢ ثم إضافة ٤.","world_slug":"logic","level_number":44}'::jsonb,'[]'::jsonb,'007478909c02ead93711323a9ba6a8cc81c1bf7a42a0ec6edc8226425cc0d5f2'
from public.game_levels where id='8620cb6e-4033-552b-9a87-948943c2fbcb'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=44
on conflict (level_id) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('e354151b-095c-5456-9d91-3f1ad349121b'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,45,'تحدي المتتاليات 45','medium',10,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"sequence","instruction_ar":"راقب ترتيب الأعداد، واكتشف القاعدة ثم اختر العدد التالي.","sequence":["١","٤","٩","١٦"],"options":["٢٠","٢٤","٢٥","٣٦"],"answer":"٢٥","explanation_ar":"هذه مربعات الأعداد: ١²، ٢²، ٣²، ٤²، ثم ٥².","world_slug":"logic","level_number":45}'::jsonb,'[]'::jsonb,'87e328410a0bf084bf4ef7be1a23170a42cd3f2708e057470c15773a4cdf07f3'
from public.game_levels where id='e354151b-095c-5456-9d91-3f1ad349121b'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=45
on conflict (level_id) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('bb598506-d6fe-5359-850b-72c5c2a1bc40'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,46,'تحدي المتتاليات 46','medium',10,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"sequence","instruction_ar":"راقب ترتيب الأعداد، واكتشف القاعدة ثم اختر العدد التالي.","sequence":["٢","٣","٥","٨","١٣"],"options":["١٨","٢٠","٢١","٢٣"],"answer":"٢١","explanation_ar":"كل عدد يساوي مجموع العددين السابقين.","world_slug":"logic","level_number":46}'::jsonb,'[]'::jsonb,'9f4b65ccec0de5b7b7a2fb0ef48c26069beb1d1cfce3fbb3b3b9faac03bb35c9'
from public.game_levels where id='bb598506-d6fe-5359-850b-72c5c2a1bc40'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=46
on conflict (level_id) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('114d1a5d-6029-5309-82f9-6353c7764b65'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,47,'تحدي المتتاليات 47','hard',10,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"sequence","instruction_ar":"راقب ترتيب الأعداد، واكتشف القاعدة ثم اختر العدد التالي.","sequence":["٢","٥","١٤","٤١"],"options":["٨١","١٠٨","١٢٢","١٢٣"],"answer":"١٢٢","explanation_ar":"نضرب في ٣ ثم نطرح ١ في كل خطوة.","world_slug":"logic","level_number":47}'::jsonb,'[]'::jsonb,'9e688c1ff183064bfa9cae1f85c68ef0a2c012f8b48a1ae655f11033dc3be3d9'
from public.game_levels where id='114d1a5d-6029-5309-82f9-6353c7764b65'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=47
on conflict (level_id) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('c53deeb0-73a0-5bda-bbf8-ee791a7bf512'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,48,'تحدي المتتاليات 48','hard',10,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"sequence","instruction_ar":"راقب ترتيب الأعداد، واكتشف القاعدة ثم اختر العدد التالي.","sequence":["٥","٩","١١","١٥","١٧"],"options":["١٩","٢٠","٢١","٢٣"],"answer":"٢١","explanation_ar":"النمط يتناوب بين إضافة ٤ ثم إضافة ٢.","world_slug":"logic","level_number":48}'::jsonb,'[]'::jsonb,'bbd31a507d50cb04153a536c47a80a4b4bc7acebb9e78bc0f79949c79b32ccd4'
from public.game_levels where id='c53deeb0-73a0-5bda-bbf8-ee791a7bf512'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=48
on conflict (level_id) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('5601eec5-b2a7-5b0a-bdda-ce004fc62b87'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,49,'تحدي المتتاليات 49','hard',10,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"sequence","instruction_ar":"راقب ترتيب الأعداد، واكتشف القاعدة ثم اختر العدد التالي.","sequence":["١","٢","٦","٢٤","١٢٠"],"options":["٢٤٠","٣٦٠","٦٠٠","٧٢٠"],"answer":"٧٢٠","explanation_ar":"نضرب في ٢ ثم ٣ ثم ٤ ثم ٥، وبعدها في ٦.","world_slug":"logic","level_number":49}'::jsonb,'[]'::jsonb,'20c1eb3c7a290d0b2c9011e7cdeaeed2f5325a51cb63f3787c40662d410978bc'
from public.game_levels where id='5601eec5-b2a7-5b0a-bdda-ce004fc62b87'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=49
on conflict (level_id) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('7de0aa59-6f99-5ce9-b019-a30685038870'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,50,'تحدي المتتاليات 50','hard',10,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"sequence","instruction_ar":"راقب ترتيب الأعداد، واكتشف القاعدة ثم اختر العدد التالي.","sequence":["٨١","٢٧","٩","٣"],"options":["٠","١","٢","٦"],"answer":"١","explanation_ar":"نقسم على ٣ في كل خطوة.","world_slug":"logic","level_number":50}'::jsonb,'[]'::jsonb,'9a8c8fe1ac3801fe647809460f2c682459f14b10f71cd85eaa2eda5281d086be'
from public.game_levels where id='7de0aa59-6f99-5ce9-b019-a30685038870'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=50
on conflict (level_id) do nothing;

commit;
