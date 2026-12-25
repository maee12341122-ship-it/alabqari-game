-- AL ABQARI | Migration 0015
-- Add the matching-pairs engine and ten new Logic world stages (61-70).
-- Apply after 0014_ordering_engine_levels.sql. Existing stage IDs and progress remain untouched.

begin;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('330c1ad1-029e-529d-9f29-e372612977bb'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,61,'عواصم العالم','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"طابق كل دولة مع عاصمتها.","pairs":[{"left":"اليمن","right":"صنعاء"},{"left":"مصر","right":"القاهرة"},{"left":"اليابان","right":"طوكيو"},{"left":"فرنسا","right":"باريس"}],"explanation_ar":"صنعاء عاصمة اليمن، والقاهرة عاصمة مصر، وطوكيو عاصمة اليابان، وباريس عاصمة فرنسا.","world_slug":"logic","level_number":61}'::jsonb,'[]'::jsonb,'79a18b49c6536fb832b8c78713de88fecac8c1995406ff28684dab4752d8833b'
from public.game_levels where id='330c1ad1-029e-529d-9f29-e372612977bb'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=61
on conflict (level_id) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('9246ac63-4729-5b5d-b10b-98ac5f4a34ae'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,62,'الحيوانات وصغارها','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صل كل حيوان باسم صغيره.","pairs":[{"left":"الأسد","right":"شبل"},{"left":"الحصان","right":"مهر"},{"left":"البقرة","right":"عجل"},{"left":"الخروف","right":"حَمَل"}],"explanation_ar":"الأسد صغيره شبل، والحصان مهر، والبقرة عجل، والخروف حَمَل.","world_slug":"logic","level_number":62}'::jsonb,'[]'::jsonb,'7828977c4bd72ac130d0b115d5a4f177ef8b54e43f8a0b9cfb1341063133feb6'
from public.game_levels where id='9246ac63-4729-5b5d-b10b-98ac5f4a34ae'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=62
on conflict (level_id) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('24c1f16d-3e2d-5d23-a7a6-8751783c68fb'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,63,'الأدوات واستخداماتها','easy',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"طابق كل أداة مع الاستخدام المناسب لها.","pairs":[{"left":"المطرقة","right":"طرق المسامير"},{"left":"المقص","right":"قص الورق"},{"left":"الفرشاة","right":"تمشيط الشعر"},{"left":"المفتاح","right":"فتح الباب"}],"explanation_ar":"المطرقة للطرق، والمقص للقص، والفرشاة للتمشيط، والمفتاح لفتح الباب.","world_slug":"logic","level_number":63}'::jsonb,'[]'::jsonb,'33cfdf820105f119c606cb81d7412dbf8f1f1980ccb1924a20b9718d8a2fcb67'
from public.game_levels where id='24c1f16d-3e2d-5d23-a7a6-8751783c68fb'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=63
on conflict (level_id) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('bd81fd4c-1ca2-5494-9b4e-800b57257c14'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,64,'الحواس وأعضاء الجسم','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صل كل عضو بالحاسة التي يساعدنا على استخدامها.","pairs":[{"left":"العين","right":"البصر"},{"left":"الأذن","right":"السمع"},{"left":"الأنف","right":"الشم"},{"left":"اللسان","right":"التذوق"}],"explanation_ar":"العين للبصر، والأذن للسمع، والأنف للشم، واللسان للتذوق.","world_slug":"logic","level_number":64}'::jsonb,'[]'::jsonb,'9017436e3fbe20f7c3f55212a2226ee295f23c7dbb5f764c0a00a520389d6758'
from public.game_levels where id='bd81fd4c-1ca2-5494-9b4e-800b57257c14'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=64
on conflict (level_id) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('a3ee51b8-2ce7-5a07-a4fe-6aebd0e4297c'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,65,'الرموز الرياضية','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"طابق كل رمز رياضي مع العملية التي يدل عليها.","pairs":[{"left":"+","right":"الجمع"},{"left":"−","right":"الطرح"},{"left":"×","right":"الضرب"},{"left":"÷","right":"القسمة"}],"explanation_ar":"+ للجمع، و− للطرح، و× للضرب، و÷ للقسمة.","world_slug":"logic","level_number":65}'::jsonb,'[]'::jsonb,'7b6208fb2053dea8182245b102f4c18ca47b07b1d6d696497de516f6fee12908'
from public.game_levels where id='a3ee51b8-2ce7-5a07-a4fe-6aebd0e4297c'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=65
on conflict (level_id) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('ce5022f8-c912-5203-be48-a35211c90804'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,66,'الأشكال وعدد الأضلاع','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"طابق كل شكل مع عدد أضلاعه.","pairs":[{"left":"مثلث","right":"٣ أضلاع"},{"left":"مربع","right":"٤ أضلاع"},{"left":"خماسي","right":"٥ أضلاع"},{"left":"سداسي","right":"٦ أضلاع"}],"explanation_ar":"المثلث ٣ أضلاع، والمربع ٤، والخماسي ٥، والسداسي ٦.","world_slug":"logic","level_number":66}'::jsonb,'[]'::jsonb,'95675b735218802c396fcfd586880db99329dc0231909cb74ac9bf30747b37d3'
from public.game_levels where id='ce5022f8-c912-5203-be48-a35211c90804'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=66
on conflict (level_id) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('8de06dc0-3b66-5239-b9b7-670b4c97fd71'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,67,'العناصر ورموزها','medium',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"طابق اسم العنصر الكيميائي مع رمزه.","pairs":[{"left":"الذهب","right":"Au"},{"left":"الفضة","right":"Ag"},{"left":"الأكسجين","right":"O"},{"left":"الحديد","right":"Fe"}],"explanation_ar":"رمز الذهب Au، والفضة Ag، والأكسجين O، والحديد Fe.","world_slug":"logic","level_number":67}'::jsonb,'[]'::jsonb,'d78e70967a021dba3925fde0606f0bcef8b8328f4810512324427b0ee99a8355'
from public.game_levels where id='8de06dc0-3b66-5239-b9b7-670b4c97fd71'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=67
on conflict (level_id) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('ca588766-c74c-5b4a-8669-315938d6dc9a'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,68,'الدول والعملات','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"صل كل دولة بالعملة الرسمية المذكورة لها.","pairs":[{"left":"اليمن","right":"الريال اليمني"},{"left":"اليابان","right":"الين"},{"left":"المملكة المتحدة","right":"الجنيه الإسترليني"},{"left":"الولايات المتحدة","right":"الدولار الأمريكي"}],"explanation_ar":"اليمن تستخدم الريال اليمني، واليابان الين، والمملكة المتحدة الجنيه الإسترليني، والولايات المتحدة الدولار الأمريكي.","world_slug":"logic","level_number":68}'::jsonb,'[]'::jsonb,'239cd7d836dd62e65fb1d3070efaaa94ebee5d8b2464f49b740c0f67957a9173'
from public.game_levels where id='ca588766-c74c-5b4a-8669-315938d6dc9a'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=68
on conflict (level_id) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('3ce31d84-d3d2-5ed1-8edf-bd888283dce8'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,69,'الأطعمة ومصادرها','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"طابق كل منتج غذائي مع مصدره الأساسي.","pairs":[{"left":"العسل","right":"النحل"},{"left":"الحليب","right":"الأبقار"},{"left":"زيت الزيتون","right":"ثمار الزيتون"},{"left":"الخبز","right":"القمح"}],"explanation_ar":"العسل ينتجه النحل، والحليب نحصل عليه من الأبقار، والزيت من ثمار الزيتون، والخبز يصنع غالباً من القمح.","world_slug":"logic","level_number":69}'::jsonb,'[]'::jsonb,'aae9a9c79c0872432b817c17eb7418bb918a64757194c7e7877dfe7602364e1f'
from public.game_levels where id='3ce31d84-d3d2-5ed1-8edf-bd888283dce8'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=69
on conflict (level_id) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('29b642a8-8271-5430-831a-bcf5de7d33aa'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,70,'المهن وأدواتها','hard',8,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"matching","instruction_ar":"طابق كل مهنة مع الأداة المناسبة لها.","pairs":[{"left":"الطبيب","right":"السماعة الطبية"},{"left":"النجار","right":"المطرقة"},{"left":"الرسام","right":"فرشاة الرسم"},{"left":"الطاهي","right":"المقلاة"}],"explanation_ar":"الطبيب يستخدم السماعة الطبية، والنجار المطرقة، والرسام فرشاة الرسم، والطاهي المقلاة.","world_slug":"logic","level_number":70}'::jsonb,'[]'::jsonb,'69a22293bf57b958e45830e6b3359ab0b21300f50f436c1a75a3d4fc2bc9ad97'
from public.game_levels where id='29b642a8-8271-5430-831a-bcf5de7d33aa'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=70
on conflict (level_id) do nothing;

-- Replace generic trigger-generated hints with hints specific to the matching puzzles.
insert into public.level_hints(level_id,hint_one,hint_two,hint_three)
values
('330c1ad1-029e-529d-9f29-e372612977bb'::uuid,'ابدأ بالدول التي تعرف عواصمها جيداً.','صنعاء عاصمة اليمن، والقاهرة عاصمة مصر، وطوكيو عاصمة اليابان، وباريس عاصمة فرنسا.','المطابقة الصحيحة: اليمن ↔ صنعاء، مصر ↔ القاهرة، اليابان ↔ طوكيو، فرنسا ↔ باريس'),
('9246ac63-4729-5b5d-b10b-98ac5f4a34ae'::uuid,'فكر في الاسم الذي نطلقه على صغير كل حيوان.','الأسد صغيره شبل، والحصان مهر، والبقرة عجل، والخروف حَمَل.','المطابقة الصحيحة: الأسد ↔ شبل، الحصان ↔ مهر، البقرة ↔ عجل، الخروف ↔ حَمَل'),
('24c1f16d-3e2d-5d23-a7a6-8751783c68fb'::uuid,'تخيل الموقف الذي تحتاج فيه إلى كل أداة.','المطرقة للطرق، والمقص للقص، والفرشاة للتمشيط، والمفتاح لفتح الباب.','المطابقة الصحيحة: المطرقة ↔ طرق المسامير، المقص ↔ قص الورق، الفرشاة ↔ تمشيط الشعر، المفتاح ↔ فتح الباب'),
('bd81fd4c-1ca2-5494-9b4e-800b57257c14'::uuid,'تذكر كيف نعرف الضوء والصوت والرائحة والطعم.','العين للبصر، والأذن للسمع، والأنف للشم، واللسان للتذوق.','المطابقة الصحيحة: العين ↔ البصر، الأذن ↔ السمع، الأنف ↔ الشم، اللسان ↔ التذوق'),
('a3ee51b8-2ce7-5a07-a4fe-6aebd0e4297c'::uuid,'انظر إلى شكل الرمز وتذكر اسمه في العمليات الحسابية.','+ للجمع، و− للطرح، و× للضرب، و÷ للقسمة.','المطابقة الصحيحة: + ↔ الجمع، − ↔ الطرح، × ↔ الضرب، ÷ ↔ القسمة'),
('ce5022f8-c912-5203-be48-a35211c90804'::uuid,'عدّ الأضلاع حول كل شكل مرة واحدة.','المثلث ٣ أضلاع، والمربع ٤، والخماسي ٥، والسداسي ٦.','المطابقة الصحيحة: مثلث ↔ ٣ أضلاع، مربع ↔ ٤ أضلاع، خماسي ↔ ٥ أضلاع، سداسي ↔ ٦ أضلاع'),
('8de06dc0-3b66-5239-b9b7-670b4c97fd71'::uuid,'بعض الرموز مأخوذ من الأسماء اللاتينية للعناصر.','رمز الذهب Au، والفضة Ag، والأكسجين O، والحديد Fe.','المطابقة الصحيحة: الذهب ↔ Au، الفضة ↔ Ag، الأكسجين ↔ O، الحديد ↔ Fe'),
('ca588766-c74c-5b4a-8669-315938d6dc9a'::uuid,'تذكر اسم العملة المستخدمة في التعاملات اليومية في كل دولة.','اليمن تستخدم الريال اليمني، واليابان الين، والمملكة المتحدة الجنيه الإسترليني، والولايات المتحدة الدولار الأمريكي.','المطابقة الصحيحة: اليمن ↔ الريال اليمني، اليابان ↔ الين، المملكة المتحدة ↔ الجنيه الإسترليني، الولايات المتحدة ↔ الدولار الأمريكي'),
('3ce31d84-d3d2-5ed1-8edf-bd888283dce8'::uuid,'اسأل نفسك: من أين نحصل على هذا المنتج أو ممّ يُصنع؟','العسل ينتجه النحل، والحليب نحصل عليه من الأبقار، والزيت من ثمار الزيتون، والخبز يصنع غالباً من القمح.','المطابقة الصحيحة: العسل ↔ النحل، الحليب ↔ الأبقار، زيت الزيتون ↔ ثمار الزيتون، الخبز ↔ القمح'),
('29b642a8-8271-5430-831a-bcf5de7d33aa'::uuid,'تخيل الأداة التي يستخدمها صاحب كل مهنة أثناء عمله.','الطبيب يستخدم السماعة الطبية، والنجار المطرقة، والرسام فرشاة الرسم، والطاهي المقلاة.','المطابقة الصحيحة: الطبيب ↔ السماعة الطبية، النجار ↔ المطرقة، الرسام ↔ فرشاة الرسم، الطاهي ↔ المقلاة')
on conflict (level_id) do update set
  hint_one=excluded.hint_one,
  hint_two=excluded.hint_two,
  hint_three=excluded.hint_three,
  updated_at=now();

commit;
