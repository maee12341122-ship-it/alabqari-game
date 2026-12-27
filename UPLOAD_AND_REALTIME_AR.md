# العبقري — رفع التعديلات وتفعيل Realtime

## ترتيب ملفات Supabase

بعد رفع الملفات إلى GitHub، طبّق ملفات الترحيل الجديدة بالترتيب:

1. `supabase/migrations/0043_admin_audit_level_content_ids.sql`
2. `supabase/migrations/0044_replace_spatial_and_maze_engines.sql`
3. `supabase/migrations/0045_world_friend_challenges.sql`

إذا كان المستودع ما زال يحتوي على الملف القديم `supabase/migrations/0041_admin_audit_level_content_ids.sql` فاحذف هذا الملف المكرر فقط. لا تحذف `0041_authenticated_game_rpcs.sql` أو `0042_engagement_snapshot_rpc.sql` أو ملف 0043 الجديد.

## جداول Realtime الأساسية

من Supabase افتح Database → Publications → `supabase_realtime` وفعّل الجداول التالية:

- `player_wallets`
- `player_progress`
- `player_task_progress`
- `player_achievements`
- `player_notifications`
- `season_player_scores`
- `challenge_results`
- `friend_challenges`
- `friend_challenge_entries` (يُنشأ في ترحيل 0045)
- `tournament_participants`
- `tournament_round_entries`
- `tournaments`
- `tournament_rounds`

## تحديث المحتوى المنشور مباشرة

هذه الجداول اختيارية إذا أردت أن يتحدث كتالوج العوالم والمراحل عند تعديل المشرف للمحتوى:

- `game_worlds`
- `game_modes`
- `game_levels`
- `level_content`

لا حاجة إلى تفعيل `level_attempts` أو `attempt_sessions` أو `wallet_transactions` لمجرد تحديث الواجهة؛ حجم أحداثها مرتفع وهي سجلات معاملات داخلية.

مهم: تفعيل الجداول في Publication لا يكفي وحده. ملفات Flutter المعدّلة في هذا الإصدار تحتوي أيضاً على اشتراكات Realtime وتحديث هادئ للواجهات عند وصول الأحداث.

## ما الذي يتغير في اللعبة؟

- استبدال نمط الدوران المكاني بـ **اكتشف الاختلاف**.
- استبدال نمط المتاهة بـ **شفرة الكنز**.
- تثبيت المظهر الفاتح الموحد وتحسين وضوح عناصر اللعب.
- عرض المحتوى المحلي أولاً ثم تحديثه من Supabase دون انتظار شاشة تحميل طويلة.
- تحدي الأصدقاء يتيح اختيار مرحلة واحدة أو عالماً كاملاً.

تم الحفاظ على معرّفات العوالم والمراحل؛ لا تحذف بيانات التقدم أو المحافظ أو سجلات اللاعبين.
