-- AL ABQARI | Migration 0014
-- Add the ordering/sorting engine and ten new Logic world stages (51-60).
-- Apply after 0013_sequence_engine_levels.sql. Existing stage IDs and progress remain untouched.

begin;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('942824ff-c9b9-5734-a9d5-25b5af244aeb'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,51,'ترتيب الأعداد 51','easy',10,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب الأعداد من الأصغر إلى الأكبر.","items":["٥","١","٤","٢","٣"],"answer":["١","٢","٣","٤","٥"],"explanation_ar":"الأعداد تصاعدياً: ١، ٢، ٣، ٤، ٥.","world_slug":"logic","level_number":51}'::jsonb,'[]'::jsonb,'44b21115bef615505465af82cc23db812d04c990a8a5d72a2c81d41081b36bbd'
from public.game_levels where id='942824ff-c9b9-5734-a9d5-25b5af244aeb'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=51
on conflict (level_id) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('55630276-6f7f-54fe-a532-25871b7e7b45'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,52,'ترتيب الأعداد 52','easy',10,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب الأعداد من الأكبر إلى الأصغر.","items":["٣","١٢","٦","٩"],"answer":["١٢","٩","٦","٣"],"explanation_ar":"الترتيب التنازلي هو: ١٢، ٩، ٦، ٣.","world_slug":"logic","level_number":52}'::jsonb,'[]'::jsonb,'e06e4c52dc9c6eba79cb28e2790df2e62e75b0a1bb05e202d16cfe3cf79ebde8'
from public.game_levels where id='55630276-6f7f-54fe-a532-25871b7e7b45'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=52
on conflict (level_id) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('0a924662-702d-534e-a58b-1e9156b3c577'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,53,'مراحل نمو الفراشة','easy',10,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب مراحل نمو الفراشة من البداية إلى النهاية.","items":["فراشة مكتملة","بيضة","شرنقة","يرقة"],"answer":["بيضة","يرقة","شرنقة","فراشة مكتملة"],"explanation_ar":"بيضة ← يرقة ← شرنقة ← فراشة مكتملة.","world_slug":"logic","level_number":53}'::jsonb,'[]'::jsonb,'aafff9729fd5d5627a1f2b74018d203349edc19ff61dd22c1fb7bb97e4de0b49'
from public.game_levels where id='0a924662-702d-534e-a58b-1e9156b3c577'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=53
on conflict (level_id) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('a9cc8f79-6250-5f46-9625-094e5ff2b0e2'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,54,'خطوات إرسال رسالة','easy',10,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب خطوات إرسال رسالة عبر تطبيق محادثة.","items":["اضغط إرسال","اكتب الرسالة","افتح التطبيق","اختر المحادثة"],"answer":["افتح التطبيق","اختر المحادثة","اكتب الرسالة","اضغط إرسال"],"explanation_ar":"افتح التطبيق ← اختر المحادثة ← اكتب الرسالة ← اضغط إرسال.","world_slug":"logic","level_number":54}'::jsonb,'[]'::jsonb,'2033c2edae144022fe79b6055d74410408347107764390a61a76bd7938441ef3'
from public.game_levels where id='a9cc8f79-6250-5f46-9625-094e5ff2b0e2'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=54
on conflict (level_id) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('ddfcfbf4-609a-5656-9ddb-fe75085bf119'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,55,'وحدات الزمن','medium',10,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب وحدات الزمن من الأقصر إلى الأطول.","items":["يوم","ثانية","ساعة","دقيقة"],"answer":["ثانية","دقيقة","ساعة","يوم"],"explanation_ar":"ثانية ← دقيقة ← ساعة ← يوم.","world_slug":"logic","level_number":55}'::jsonb,'[]'::jsonb,'6c432ee9a12068c9bdd8de632a04388fea091aca67a78c8f384633141323166c'
from public.game_levels where id='ddfcfbf4-609a-5656-9ddb-fe75085bf119'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=55
on conflict (level_id) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('a0846ffe-5948-58e1-a66f-3ded050fd2bd'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,56,'خطوات زراعة بذرة','medium',10,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب الخطوات الأساسية لزراعة بذرة في التربة.","items":["ري التربة","تغطية البذرة بالتربة","حرث التربة","وضع البذرة"],"answer":["حرث التربة","وضع البذرة","تغطية البذرة بالتربة","ري التربة"],"explanation_ar":"حرث التربة ← وضع البذرة ← تغطيتها ← ري التربة.","world_slug":"logic","level_number":56}'::jsonb,'[]'::jsonb,'c64fac2a2267d4cb681a83d2951b741a156f8b3fb38a5f4c4df023722eb0cb66'
from public.game_levels where id='a0846ffe-5948-58e1-a66f-3ded050fd2bd'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=56
on conflict (level_id) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('38a80170-f39c-55c8-9311-65e87b27d872'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,57,'ترتيب الأعداد 57','medium',10,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب الأعداد من الأصغر إلى الأكبر.","items":["١٥","٣","٢١","٩","٦"],"answer":["٣","٦","٩","١٥","٢١"],"explanation_ar":"٣، ٦، ٩، ١٥، ٢١.","world_slug":"logic","level_number":57}'::jsonb,'[]'::jsonb,'cda2acd80903d33eda056020d0ef429ec700b1e243117764e4a02f48e68e3ed6'
from public.game_levels where id='38a80170-f39c-55c8-9311-65e87b27d872'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=57
on conflict (level_id) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('16ffae21-dac8-5c99-9469-cdebba78a334'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,58,'دورة الماء','medium',10,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب مراحل دورة الماء ابتداءً من سطح البحر.","items":["الهطول","التبخر","التجمع","التكاثف"],"answer":["التبخر","التكاثف","الهطول","التجمع"],"explanation_ar":"التبخر ← التكاثف ← الهطول ← التجمع.","world_slug":"logic","level_number":58}'::jsonb,'[]'::jsonb,'4b8917e2b8a40de8394dc8c05b9c92ee6d532c624c581b3db1ae40ca8f557f47'
from public.game_levels where id='16ffae21-dac8-5c99-9469-cdebba78a334'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=58
on conflict (level_id) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('381ff6cd-0fa7-52d9-b1ac-dd5de7f6c70e'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,59,'أيام الدراسة','hard',10,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب أيام الدراسة من الأحد إلى الخميس.","items":["الخميس","الأحد","الثلاثاء","الاثنين","الأربعاء"],"answer":["الأحد","الاثنين","الثلاثاء","الأربعاء","الخميس"],"explanation_ar":"الأحد ← الاثنين ← الثلاثاء ← الأربعاء ← الخميس.","world_slug":"logic","level_number":59}'::jsonb,'[]'::jsonb,'672fef2dc33bc85970371511c21617b7b2a90118325eaa80eaf9c7eb513be860'
from public.game_levels where id='381ff6cd-0fa7-52d9-b1ac-dd5de7f6c70e'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=59
on conflict (level_id) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('521e3553-fdc4-5efb-8e03-0d1df1a5e333'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,60,'الكواكب القريبة من الشمس','hard',10,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"ordering","instruction_ar":"رتّب هذه الكواكب من الأقرب إلى الأبعد عن الشمس.","items":["الأرض","عطارد","المريخ","الزهرة"],"answer":["عطارد","الزهرة","الأرض","المريخ"],"explanation_ar":"عطارد ← الزهرة ← الأرض ← المريخ.","world_slug":"logic","level_number":60}'::jsonb,'[]'::jsonb,'e59e08203f447ce46e2b83eec65aef88c2ec30e21ef34602de030a90288df9e8'
from public.game_levels where id='521e3553-fdc4-5efb-8e03-0d1df1a5e333'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=60
on conflict (level_id) do nothing;

-- Replace generic trigger-generated hints with hints specific to the ordering puzzles.
insert into public.level_hints(level_id,hint_one,hint_two,hint_three)
values
('942824ff-c9b9-5734-a9d5-25b5af244aeb'::uuid,'ابدأ بالعدد الأقل قيمة، ثم انتقل إلى العدد الأكبر في كل خطوة.','الأعداد تصاعدياً: ١، ٢، ٣، ٤، ٥.','الترتيب الصحيح: ١ ← ٢ ← ٣ ← ٤ ← ٥'),
('55630276-6f7f-54fe-a532-25871b7e7b45'::uuid,'ابدأ بأكبر عدد، ثم اختر الأعداد الأقل منه بالتتابع.','الترتيب التنازلي هو: ١٢، ٩، ٦، ٣.','الترتيب الصحيح: ١٢ ← ٩ ← ٦ ← ٣'),
('0a924662-702d-534e-a58b-1e9156b3c577'::uuid,'تبدأ دورة حياة الفراشة ببيضة، ثم تتحول إلى يرقة.','بيضة ← يرقة ← شرنقة ← فراشة مكتملة.','الترتيب الصحيح: بيضة ← يرقة ← شرنقة ← فراشة مكتملة'),
('a9cc8f79-6250-5f46-9625-094e5ff2b0e2'::uuid,'ابدأ بفتح التطبيق، ولا يمكنك كتابة الرسالة قبل اختيار المحادثة.','افتح التطبيق ← اختر المحادثة ← اكتب الرسالة ← اضغط إرسال.','الترتيب الصحيح: افتح التطبيق ← اختر المحادثة ← اكتب الرسالة ← اضغط إرسال'),
('ddfcfbf4-609a-5656-9ddb-fe75085bf119'::uuid,'تذكّر أن الدقيقة تتكون من ٦٠ ثانية، والساعة من ٦٠ دقيقة.','ثانية ← دقيقة ← ساعة ← يوم.','الترتيب الصحيح: ثانية ← دقيقة ← ساعة ← يوم'),
('a0846ffe-5948-58e1-a66f-3ded050fd2bd'::uuid,'جهّز التربة أولاً، ثم ضع البذرة وغطّها قبل ريها.','حرث التربة ← وضع البذرة ← تغطيتها ← ري التربة.','الترتيب الصحيح: حرث التربة ← وضع البذرة ← تغطية البذرة بالتربة ← ري التربة'),
('38a80170-f39c-55c8-9311-65e87b27d872'::uuid,'قارن القيم، ولا تعتمد على شكل الرقم أو عدد خاناته فقط.','٣، ٦، ٩، ١٥، ٢١.','الترتيب الصحيح: ٣ ← ٦ ← ٩ ← ١٥ ← ٢١'),
('16ffae21-dac8-5c99-9469-cdebba78a334'::uuid,'تبدأ الدورة عندما تسخّن الشمس الماء فيتبخر، ثم يبرد بخار الماء.','التبخر ← التكاثف ← الهطول ← التجمع.','الترتيب الصحيح: التبخر ← التكاثف ← الهطول ← التجمع'),
('381ff6cd-0fa7-52d9-b1ac-dd5de7f6c70e'::uuid,'ابدأ بالأحد، ثم أكمل أيام الدراسة بالترتيب المعروف.','الأحد ← الاثنين ← الثلاثاء ← الأربعاء ← الخميس.','الترتيب الصحيح: الأحد ← الاثنين ← الثلاثاء ← الأربعاء ← الخميس'),
('521e3553-fdc4-5efb-8e03-0d1df1a5e333'::uuid,'ابدأ بالكوكب الأول بعد الشمس، ثم تابع بالترتيب الخارجي.','عطارد ← الزهرة ← الأرض ← المريخ.','الترتيب الصحيح: عطارد ← الزهرة ← الأرض ← المريخ')
on conflict (level_id) do update set
  hint_one=excluded.hint_one,
  hint_two=excluded.hint_two,
  hint_three=excluded.hint_three,
  updated_at=now();

commit;
