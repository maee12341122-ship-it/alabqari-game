-- AL ABQARI | Migration 0018
-- Add ten formal deduction / inference stages (Logic world 81-90).
-- Apply after 0017_spatial_reasoning_levels.sql. Existing level IDs and player progress remain unchanged.

begin;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('4c3de95c-3e5d-5252-87e1-52cf9da95a72'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,81,'الاستنتاج المنطقي 81','medium',10,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('676a5ad4-32f5-51cc-9715-ee2f655bd61d'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,82,'الاستنتاج المنطقي 82','medium',10,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('719f254e-e8c9-5cd7-ae26-24b7cd681e97'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,83,'الاستنتاج المنطقي 83','medium',10,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('ee09292b-c9c2-512d-a966-828953d99b4a'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,84,'الاستنتاج المنطقي 84','medium',10,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('f41737d3-fa9c-5dac-a4a8-44a5704b01e1'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,85,'الاستنتاج المنطقي 85','hard',10,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('dfed7af5-ba5b-5472-a565-16e212ca4922'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,86,'الاستنتاج المنطقي 86','hard',10,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('2589b72b-b7e7-523c-a0a2-c998de7219e1'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,87,'الاستنتاج المنطقي 87','hard',10,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('52d3c1da-12cd-5802-a0d5-6cf8db394b3a'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,88,'الاستنتاج المنطقي 88','hard',10,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('536cfb3b-5655-5849-a39e-7c63ee9b71e8'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,89,'الاستنتاج المنطقي 89','expert',10,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.game_levels (id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,content_version,status,published_at)
values ('bf74d478-facb-588d-8249-e473358356a1'::uuid,'91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid,90,'الاستنتاج المنطقي 90','expert',10,120,1,'published',now())
on conflict (mode_id,level_number) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"deduction","instruction_ar":"اقرأ المعطيات بدقة، ثم اختر النتيجة التي تلزم عنها دون افتراض معلومات إضافية.","premises":["كل الثدييات تتنفس الهواء.","الدلفين من الثدييات."],"question_ar":"ما النتيجة التي تلزم من المعطيين؟","options":[{"key":"أ","text":"الدلفين من الأسماك"},{"key":"ب","text":"كل الحيوانات تعيش في الماء"},{"key":"ج","text":"الدلفين يتنفس الهواء"},{"key":"د","text":"الثدييات لا تتنفس الهواء"}],"deduction":{"type":"syllogism","rule":{"subject":"الثدييات","predicate":"يتنفس الهواء"},"fact":{"entity":"الدلفين","category":"الثدييات"}},"answer":"ج","explanation_ar":"بما أن كل الثدييات تتنفس الهواء، والدلفين من الثدييات، إذن الدلفين يتنفس الهواء.","world_slug":"logic","level_number":81}'::jsonb,'[]'::jsonb,'123c30971e4224f5b49c336a3f8a572d69872545573603610bb6ae4526ee418b'
from public.game_levels where id='4c3de95c-3e5d-5252-87e1-52cf9da95a72'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=81
on conflict (level_id) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"deduction","instruction_ar":"اقرأ المعطيات بدقة، ثم اختر النتيجة التي تلزم عنها دون افتراض معلومات إضافية.","premises":["كل ثمار السلة الذهبية ناضجة.","التفاحة من ثمار السلة الذهبية."],"question_ar":"أي عبارة نستنتجها بالتأكيد؟","options":[{"key":"أ","text":"التفاحة ناضجة"},{"key":"ب","text":"كل التفاح لونه أحمر"},{"key":"ج","text":"السلة الذهبية تحتوي موزاً فقط"},{"key":"د","text":"التفاحة أكبر الثمار"}],"deduction":{"type":"syllogism","rule":{"subject":"ثمار السلة الذهبية","predicate":"ناضجة"},"fact":{"entity":"التفاحة","category":"ثمار السلة الذهبية"}},"answer":"أ","explanation_ar":"القاعدة تشمل كل ثمار السلة الذهبية، والتفاحة تنتمي إليها؛ لذلك تنطبق عليها صفة النضج.","world_slug":"logic","level_number":82}'::jsonb,'[]'::jsonb,'3ca4891c5a8c21c55c4274b5ab27d7b591c7e3aeca48bd329414684a70c1080f'
from public.game_levels where id='676a5ad4-32f5-51cc-9715-ee2f655bd61d'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=82
on conflict (level_id) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"deduction","instruction_ar":"اقرأ المعطيات بدقة، ثم اختر النتيجة التي تلزم عنها دون افتراض معلومات إضافية.","premises":["كل أعضاء فريق النجوم يرتدون شارة ذهبية.","مريم عضوة في فريق النجوم."],"question_ar":"ما النتيجة المنطقية الوحيدة؟","options":[{"key":"أ","text":"فريق النجوم لا يملك شارات"},{"key":"ب","text":"مريم قائدة الفريق"},{"key":"ج","text":"كل من يرتدي شارة ذهبية عضو في الفريق"},{"key":"د","text":"مريم ترتدي شارة ذهبية"}],"deduction":{"type":"syllogism","rule":{"subject":"أعضاء فريق النجوم","predicate":"ترتدي شارة ذهبية"},"fact":{"entity":"مريم","category":"أعضاء فريق النجوم"}},"answer":"د","explanation_ar":"القاعدة تقول إن كل عضو يرتدي الشارة، ومريم عضوة؛ إذن هي ترتديها.","world_slug":"logic","level_number":83}'::jsonb,'[]'::jsonb,'2d5d6072a791f3bba0e691d212c499166b98c9fab172836912032a2f11ce4488'
from public.game_levels where id='719f254e-e8c9-5cd7-ae26-24b7cd681e97'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=83
on conflict (level_id) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"deduction","instruction_ar":"اقرأ المعطيات بدقة، ثم اختر النتيجة التي تلزم عنها دون افتراض معلومات إضافية.","premises":["نورة أطول من خالد.","خالد أطول من ريم."],"question_ar":"من الأطول من ريم وفق المعطيين؟","options":[{"key":"أ","text":"ريم أطول من نورة"},{"key":"ب","text":"نورة أطول من ريم"},{"key":"ج","text":"خالد أقصر من ريم"},{"key":"د","text":"لا يمكن مقارنة نورة وريم"}],"deduction":{"type":"transitive","relation":"أطول من","chain":["نورة","خالد","ريم"],"facts":[{"left":"نورة","right":"خالد","relation":"أطول من"},{"left":"خالد","right":"ريم","relation":"أطول من"}]},"answer":"ب","explanation_ar":"العلاقة تنتقل عبر خالد: نورة أطول من خالد، وخالد أطول من ريم؛ إذن نورة أطول من ريم.","world_slug":"logic","level_number":84}'::jsonb,'[]'::jsonb,'17a992b7571c228a1d38fbe0cd8cf84e2a23beef51cceeb0abaa2eefc6bf31d6'
from public.game_levels where id='ee09292b-c9c2-512d-a966-828953d99b4a'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=84
on conflict (level_id) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"deduction","instruction_ar":"اقرأ المعطيات بدقة، ثم اختر النتيجة التي تلزم عنها دون افتراض معلومات إضافية.","premises":["المحطة أ أبعد من المحطة ب.","المحطة ب أبعد من المحطة ج."],"question_ar":"أي مقارنة تلزم عن بُعد المحطات؟","options":[{"key":"أ","text":"المحطة ب أبعد من المحطة أ"},{"key":"ب","text":"المحطات الثلاث متساوية البعد"},{"key":"ج","text":"المحطة أ أبعد من المحطة ج"},{"key":"د","text":"المحطة ج أبعد من المحطة أ"}],"deduction":{"type":"transitive","relation":"أبعد من","chain":["المحطة أ","المحطة ب","المحطة ج"],"facts":[{"left":"المحطة أ","right":"المحطة ب","relation":"أبعد من"},{"left":"المحطة ب","right":"المحطة ج","relation":"أبعد من"}]},"answer":"ج","explanation_ar":"بما أن أ أبعد من ب، وب أبعد من ج، فإن أ أبعد من ج.","world_slug":"logic","level_number":85}'::jsonb,'[]'::jsonb,'2e9eb2d5228b7f221403535bb8aa6d74440a5e030a8e4ff2aa5c3b44a9fa9847'
from public.game_levels where id='f41737d3-fa9c-5dac-a4a8-44a5704b01e1'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=85
on conflict (level_id) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"deduction","instruction_ar":"اقرأ المعطيات بدقة، ثم اختر النتيجة التي تلزم عنها دون افتراض معلومات إضافية.","premises":["إذا أنهى سامر واجبه فإنه يحصل على نجمة.","سامر أنهى واجبه."],"question_ar":"ما النتيجة التي تتبع مباشرة؟","options":[{"key":"أ","text":"كل من يحصل على نجمة أنهى واجبه"},{"key":"ب","text":"سامر لم يبدأ واجبه"},{"key":"ج","text":"سامر يحصل على نجمتين"},{"key":"د","text":"سامر يحصل على نجمة"}],"deduction":{"type":"conditional","condition":"سامر أنهى واجبه","observed":"سامر أنهى واجبه","consequence":"سامر يحصل على نجمة"},"answer":"د","explanation_ar":"عندما يتحقق الشرط المذكور، تتحقق نتيجته؛ وقد ورد أن سامر أنهى واجبه.","world_slug":"logic","level_number":86}'::jsonb,'[]'::jsonb,'452eb6a7cd54395d67cf169e8876f7740b7db9ae68772c589950839d67d4b589'
from public.game_levels where id='dfed7af5-ba5b-5472-a565-16e212ca4922'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=86
on conflict (level_id) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"deduction","instruction_ar":"اقرأ المعطيات بدقة، ثم اختر النتيجة التي تلزم عنها دون افتراض معلومات إضافية.","premises":["إذا انخفضت الحرارة إلى ما دون الصفر يتجمد الماء.","درجة الحرارة الآن خمس درجات تحت الصفر."],"question_ar":"ما الذي نستنتجه بحسب القاعدة المعطاة؟","options":[{"key":"أ","text":"الماء يتجمد"},{"key":"ب","text":"الماء يغلي"},{"key":"ج","text":"الحرارة ترتفع تلقائياً"},{"key":"د","text":"الماء يتحول إلى بخار"}],"deduction":{"type":"conditional","condition":"الحرارة أقل من صفر مئوي","observed":"الحرارة أقل من صفر مئوي","consequence":"الماء يتجمد"},"answer":"أ","explanation_ar":"المعطى يحقق شرط انخفاض الحرارة دون الصفر، وبالتالي تنطبق النتيجة المذكورة في القاعدة.","world_slug":"logic","level_number":87}'::jsonb,'[]'::jsonb,'4f6ebbbbeacff94b56cde76186c73b453b7c1c0006f136e6c83b90a664abb019'
from public.game_levels where id='2589b72b-b7e7-523c-a0a2-c998de7219e1'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=87
on conflict (level_id) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"deduction","instruction_ar":"اقرأ المعطيات بدقة، ثم اختر النتيجة التي تلزم عنها دون افتراض معلومات إضافية.","premises":["المفتاح ليس في الصندوق الأحمر.","المفتاح ليس في الصندوق الأخضر.","المفتاح ليس في الصندوق الأصفر."],"question_ar":"في أي صندوق يوجد المفتاح؟","options":[{"key":"أ","text":"الصندوق الأخضر"},{"key":"ب","text":"الصندوق الأزرق"},{"key":"ج","text":"الصندوق الأصفر"},{"key":"د","text":"الصندوق الأحمر"}],"deduction":{"type":"elimination","candidates":["الصندوق الأحمر","الصندوق الأزرق","الصندوق الأخضر","الصندوق الأصفر"],"excluded":["الصندوق الأحمر","الصندوق الأخضر","الصندوق الأصفر"]},"answer":"ب","explanation_ar":"استبعدنا الأحمر والأخضر والأصفر، ولم يبق إلا الصندوق الأزرق.","world_slug":"logic","level_number":88}'::jsonb,'[]'::jsonb,'368ea0fe231df68bc6fa2fd34abcf5185b687da7248052abd786e07230492a97'
from public.game_levels where id='52d3c1da-12cd-5802-a0d5-6cf8db394b3a'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=88
on conflict (level_id) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"deduction","instruction_ar":"اقرأ المعطيات بدقة، ثم اختر النتيجة التي تلزم عنها دون افتراض معلومات إضافية.","premises":["الكتاب ليس على الرف الأول.","الكتاب ليس على الرف الثالث.","الكتاب ليس على الرف الرابع."],"question_ar":"على أي رف يوجد الكتاب؟","options":[{"key":"أ","text":"الرف الرابع"},{"key":"ب","text":"الرف الأول"},{"key":"ج","text":"الرف الثالث"},{"key":"د","text":"الرف الثاني"}],"deduction":{"type":"elimination","candidates":["الرف الأول","الرف الثاني","الرف الثالث","الرف الرابع"],"excluded":["الرف الأول","الرف الثالث","الرف الرابع"]},"answer":"د","explanation_ar":"بعد استبعاد الرفوف الأول والثالث والرابع، يبقى الرف الثاني وحده.","world_slug":"logic","level_number":89}'::jsonb,'[]'::jsonb,'870707ac3447c20e7fdbf2818b7372aac8941624d4dd24251bd8c7985ce5c4a4'
from public.game_levels where id='536cfb3b-5655-5849-a39e-7c63ee9b71e8'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=89
on conflict (level_id) do nothing;

insert into public.level_content (level_id,schema_version,content,asset_manifest,checksum)
select id,1,'{"kind":"deduction","instruction_ar":"اقرأ المعطيات بدقة، ثم اختر النتيجة التي تلزم عنها دون افتراض معلومات إضافية.","premises":["كل من يحمل بطاقة زرقاء يستطيع دخول المكتبة.","سليم يحمل بطاقة زرقاء."],"question_ar":"ما النتيجة المؤكدة؟","options":[{"key":"أ","text":"سليم يعمل أمين مكتبة"},{"key":"ب","text":"كل زوار المكتبة يحملون بطاقة زرقاء"},{"key":"ج","text":"سليم يستطيع دخول المكتبة"},{"key":"د","text":"سليم لا يستطيع دخول المكتبة"}],"deduction":{"type":"syllogism","rule":{"subject":"حاملي البطاقة الزرقاء","predicate":"يستطيع دخول المكتبة"},"fact":{"entity":"سليم","category":"حاملي البطاقة الزرقاء"}},"answer":"ج","explanation_ar":"تنطبق قاعدة دخول المكتبة على كل حامل للبطاقة الزرقاء، وسليم يحملها.","world_slug":"logic","level_number":90}'::jsonb,'[]'::jsonb,'7cffc6b1bccebf8dc7651c35dfc9fd537553af1be451b3a88fa4f9ac7080cf8d'
from public.game_levels where id='bf74d478-facb-588d-8249-e473358356a1'::uuid and mode_id='91f7bbec-c177-5544-9cdb-5e5ae3dfd7d8'::uuid and level_number=90
on conflict (level_id) do nothing;

insert into public.level_hints(level_id,hint_one,hint_two,hint_three)
values
('4c3de95c-3e5d-5252-87e1-52cf9da95a72'::uuid,'افصل كل معلومة عن الأخرى، وحدد ما تقوله كل مقدمة حرفياً.','ابحث عن الصفة العامة، ثم تحقق هل ينتمي الاسم المذكور إلى الفئة نفسها.','اختر النتيجة التي تؤكدها المعطيات وحدها؛ لا تضف افتراضاً من عندك.'),
('676a5ad4-32f5-51cc-9715-ee2f655bd61d'::uuid,'افصل كل معلومة عن الأخرى، وحدد ما تقوله كل مقدمة حرفياً.','ابحث عن الصفة العامة، ثم تحقق هل ينتمي الاسم المذكور إلى الفئة نفسها.','اختر النتيجة التي تؤكدها المعطيات وحدها؛ لا تضف افتراضاً من عندك.'),
('719f254e-e8c9-5cd7-ae26-24b7cd681e97'::uuid,'افصل كل معلومة عن الأخرى، وحدد ما تقوله كل مقدمة حرفياً.','ابحث عن الصفة العامة، ثم تحقق هل ينتمي الاسم المذكور إلى الفئة نفسها.','اختر النتيجة التي تؤكدها المعطيات وحدها؛ لا تضف افتراضاً من عندك.'),
('ee09292b-c9c2-512d-a966-828953d99b4a'::uuid,'افصل كل معلومة عن الأخرى، وحدد ما تقوله كل مقدمة حرفياً.','اربط العلاقة الأولى بالثانية عبر العنصر المشترك بينهما.','اختر النتيجة التي تؤكدها المعطيات وحدها؛ لا تضف افتراضاً من عندك.'),
('f41737d3-fa9c-5dac-a4a8-44a5704b01e1'::uuid,'افصل كل معلومة عن الأخرى، وحدد ما تقوله كل مقدمة حرفياً.','اربط العلاقة الأولى بالثانية عبر العنصر المشترك بينهما.','اختر النتيجة التي تؤكدها المعطيات وحدها؛ لا تضف افتراضاً من عندك.'),
('dfed7af5-ba5b-5472-a565-16e212ca4922'::uuid,'افصل كل معلومة عن الأخرى، وحدد ما تقوله كل مقدمة حرفياً.','تحقق أولاً من تحقق الشرط، ثم اقرأ النتيجة التي تتبعه.','اختر النتيجة التي تؤكدها المعطيات وحدها؛ لا تضف افتراضاً من عندك.'),
('2589b72b-b7e7-523c-a0a2-c998de7219e1'::uuid,'افصل كل معلومة عن الأخرى، وحدد ما تقوله كل مقدمة حرفياً.','تحقق أولاً من تحقق الشرط، ثم اقرأ النتيجة التي تتبعه.','اختر النتيجة التي تؤكدها المعطيات وحدها؛ لا تضف افتراضاً من عندك.'),
('52d3c1da-12cd-5802-a0d5-6cf8db394b3a'::uuid,'افصل كل معلومة عن الأخرى، وحدد ما تقوله كل مقدمة حرفياً.','ابدأ بقائمة الاحتمالات، واشطب كل احتمال تنفيه إحدى المقدمات.','اختر النتيجة التي تؤكدها المعطيات وحدها؛ لا تضف افتراضاً من عندك.'),
('536cfb3b-5655-5849-a39e-7c63ee9b71e8'::uuid,'افصل كل معلومة عن الأخرى، وحدد ما تقوله كل مقدمة حرفياً.','ابدأ بقائمة الاحتمالات، واشطب كل احتمال تنفيه إحدى المقدمات.','اختر النتيجة التي تؤكدها المعطيات وحدها؛ لا تضف افتراضاً من عندك.'),
('bf74d478-facb-588d-8249-e473358356a1'::uuid,'افصل كل معلومة عن الأخرى، وحدد ما تقوله كل مقدمة حرفياً.','ابحث عن الصفة العامة، ثم تحقق هل ينتمي الاسم المذكور إلى الفئة نفسها.','اختر النتيجة التي تؤكدها المعطيات وحدها؛ لا تضف افتراضاً من عندك.')
on conflict (level_id) do update set
  hint_one=excluded.hint_one,
  hint_two=excluded.hint_two,
  hint_three=excluded.hint_three,
  updated_at=now();

commit;
