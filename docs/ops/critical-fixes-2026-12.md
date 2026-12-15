# الإصلاحات الحرجة — 2026-12-09

## الحالة الآن

| البند | الحالة | الدليل |
|---|---|---|
| روابط الصوت `http` | ✅ **مطبّق** | `episodes_http = 0` |
| صلاحيات `service_role` | ✅ **مطبّق** | 50 جدولًا كلها قابلة للقراءة |
| سجل الميجريشنز | ✅ **موثّق** | 119 ميجريشن مسجّلة في `schema_migrations` |
| تدقيق المخطط | ✅ **نظيف** | 119 ميجريشن / 50 جدول / 73 دالة، كل الأجسام مطابقة |
| 43 بودكاست بدون حلقات | ✅ **مستبدَل** | 35 بودكاست حقيقي + 5,646 حلقة، والـ43 اتمسحوا |
| تكرار الصوت داخل نفس البودكاست | ✅ **مطبّق** | 123 صف مكرر اتمسح |
| بودكاست بدون تصنيف | ✅ **مطبّق** | `0` صف |
| cron بيسأل الدالة كل دقيقة | ✅ **شغّال** | `trigger_daily_digest()` بتبعت بالسر و`net._http_response` بترجع 200 |
| نشر `daily-digest` | ✅ **نشطة** | بترفض الطلبات من غير السر (`401`) والـcron بيبعتها بالسر الصح |
| سر الـcron | ✅ **مطبّق** | `CRON_SECRET` في أسرار الدالة + صف واحد في `app_secrets` |
| أزواج VAPID / FCM | ✅ **مطبّق** | `VAPID_PRIVATE_KEY` و`FCM_SERVICE_ACCOUNT` موجودان من 2026-12-09 |
| صور المقدمين والبودكاست | ✅ **مطبّق** | 229/229 مقدم و873/873 بودكاست بصور شغّالة |
| إعادة نشر الويب | ✅ **منشور** | `sitemap.xml` و`robots.txt` بقوا 200 |

## 1) روابط الصوت http → https

**الكود** (منفّذ ومختبَر):

- `src/lib/audioUrl.ts` — `normalizeAudioUrl()` بيرفع أي `http://` لـ`https://`
  وينضّف HTML entities. مستخدم في:
  - `AudioPlayerContext.resolveAudioUrl`
  - `quickPlay` (فهرس التشغيل الفوري)
  - `downloads` (التسجيل + قراءة التحميلات القديمة)
  - `PlayerPage` (قراءة مدة الحلقات المجهولة)
- `android/app/src/main/res/xml/network_security_config.xml` — يمنع cleartext
  عالميًا، ومربوط في `AndroidManifest.xml`.
- `scripts/build-quickplay-index.mjs` — المولّد بقى يرفع الروابط، و
  `public/first-episodes.json` أعيد توليده (873 بودكاست، 0 روابط http).

**قاعدة البيانات** (مطبّق):

```sql
UPDATE public.episodes
SET audio_url = regexp_replace(audio_url, '^http://', 'https://')
WHERE audio_url ~ '^http://';
```

النتيجة: 1,852 → **0**. المضيفان `app.mixfm-sa.com` و`dts.podtrac.com`
يرجّعان `206 audio/mpeg` على https.

## 2) صلاحيات service_role

مطبّق في `supabase/migrations/20261209120000_critical_audio_and_grants.sql`:

```sql
GRANT USAGE ON SCHEMA public TO service_role;
GRANT ALL ON ALL TABLES IN SCHEMA public TO service_role;
GRANT ALL ON ALL SEQUENCES IN SCHEMA public TO service_role;
GRANT ALL ON ALL ROUTINES IN SCHEMA public TO service_role;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON TABLES TO service_role;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON SEQUENCES TO service_role;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON ROUTINES TO service_role;
```

## 3) سجل الميجريشنز (baseline)

المشروع اتبنى بلصق SQL يدويًا، فجدول `supabase_migrations.schema_migrations`
ما كانش موجود. تم إنشاؤه وتسجيل الـ107 ميجريشن المحلية فيه عبر
`supabase/baseline/SchemaMigrationsBaseline.sql`.

من غير ده، أول `supabase db push` كان هيحاول يعيد تشغيل كل الملفات القديمة
(بما فيها بيانات الـseed) على قاعدة بيانات فيها البيانات بالفعل.

## 4) تدقيق شامل للميجريشنز

```bash
# يحتاج SUPABASE_PAT (توكن قراءة فقط)
npm run db:audit
```

السكربت `scripts/audit-migrations.mjs` بيقارن قاعدة البيانات الحية بالملفات:

- كل إصدار محلي لازم يكون مسجّلًا في `schema_migrations`؛
- كل جدول/عمود/دالة/View/Trigger/Policy/Index/Enum لازم يكون موجودًا؛
- **جسم كل دالة** يقارن بآخر تعريف محلي لها.

النتيجة الحالية:

```
Checked 107 local migrations against 39 tables and 61 functions.

All migrations are applied and every function body matches the repository.
```

## 5) استبدال البودكاست الفاضي ببودكاست حقيقي

الميجريشن `20261120115000_enrich_all_host_catalogs.sql` كان بيولّد 38 بودكاست
وهمي (عنوان مزيّف، غلاف من `picsum.photos`، وحلقة واحدة مكررة لنفس ملف mp3).
`20261129050000_remove_placeholder_episodes.sql` شال الحلقات المزيفة وساب
الـ38 صف فاضي، بالإضافة لـ5 صفوف فاضية مكررة لبودكاستات موجودة بالفعل.

**اللي اتعمل** عبر `scripts/replace-empty-podcasts.mjs`:

1. بيتأكد إن عدد الصفوف الفاضية = 43 بالظبط، وإن مفيهاش حلقات ولا مفضلات،
   وإلا بيقف من غير أي حذف.
2. بيقرأ RSS حقيقي لكل بودكاست بديل، ويتحقق من:
   - 8 حلقات على الأقل؛
   - عيّنتين على الأقل من الصوت بترجّع `200/206` على **https**؛
   - مفيش تعارض في الاسم مع بودكاست موجود (تشابه Jaccard ≥ 0.8)؛
   - مفيش نفس روابط الصوت موجودة بالفعل في الكتالوج تحت بودكاست تاني.
3. بيضيف المضيف لو مش موجود، وبعدين البودكاست، وبعدين الحلقات (بدفعات 25 مع
   إعادة محاولة صف-بصف، وأقصى 300 حلقة لكل بودكاست).
4. في الآخر بيمسح الـ43 صف الوهمي.

**النتيجة على الإنتاج:**

| التصنيف | بودكاست جديد | حلقات |
|---|---|---|
| التقنية | 4 | 288 |
| الصحة النفسية | 3 | 93 |
| الصحة واللياقة | 4 | 521 |
| العلوم | 4 | 1,006 |
| القيادة | 4 | 353 |
| المال والاستثمار | 4 | 622 |
| المسيرة المهنية | 6 | 1,502 |
| ثقافة وأدب | 4 | 660 |
| روحاني / ديني | 2 | 600 |
| **الإجمالي** | **35** | **5,646** |

الحالة بعد التنفيذ:

```
podcasts = 873   episodes = 71,109
episode-less podcasts = 0
podcasts without category or host = 0
audio URLs over http = 0
```

> ملاحظة: البودكاست الجديدة **بيانات** وليست ميجريشن. على بيئة جديدة:
> شغّل الميجريشنز ثم `node scripts/replace-empty-podcasts.mjs --dry` للمعاينة،
> وبعده من غير `--dry`. السكربت بيتطلب 43 صف فاضي بالظبط، فمش هيعمل حاجة
> على قاعدة البيانات الحالية (اتمسحوا خلاص).

## 6) تنظيف بيانات إضافي

- **123 صف صوت مكرر** داخل نفس البودكاست (نفس `audio_url` بعنوان بمسافات
  مختلفة) اتمسحوا. كلهم كانوا في `الشيخ احمد العزب…` ومش مربوطين بأي
  `listening_history` أو مفضلات أو مهام. الصفوف الثلاثة الباقية المتكررة عبر
  بودكاستين مختلفين لنفس المضيف اتسابت عمدًا.
- **بودكاستان بدون تصنيف** اخدوا تصنيفهم الطبيعي: `إدمان إيجابي` →
  الصحة النفسية، و`بودكاست يصير خير` → ثقافة وأدب.
- **5,518 حلقة مدة = 0**: أغلبها من `arn.ps` و`app.mixfm-sa.com` اللي مش
  بيوفّروا `itunes:duration`. الواجهة بتقرأ المدة الفعلية أول تشغيل
  (`PlayerPage`)، فمش بنخترع أرقام.
- **حلقات بدون وصف (4,082) أو بدون صورة (65,099)**: الواجهة بتستخدم غلاف
  البودكاست كبديل (`podcastCoverUrl`)، فالفراغ مش ظاهر للمستخدم.
- **69 صف مضيف بدون بودكاست** اتسابوا: `host_catalog()` بيستثنيهم أصلًا
  (`episodes_count > 0`)، و4 منهم مقصودين في `visible_host_count`
  (أحمد العربي، باسل مؤنس، إبراهيم حجازي، هشام عصمت).
- `scripts/replace-empty-podcasts.mjs` بقى ينضّف `\u0000-\u001F` والـlone
  surrogates من أوصاف الـRSS. السبب: وصف فيه نصف إيموجي مقطوع كان بيخلّي
  PostgREST يرجّع `PGRST102 Empty or invalid json` للدفعة كلها.

## 7) تأمين دوال النقاط والتعلّم والحذف الذاتي

ميجريشتان جديدتان اتطبّقوا على الإنتاج:

**`20261209190600_self_service_account_deletion.sql`** — دالة
`delete_my_account()` بتحذف حساب المستخدم الحالي (`auth.uid()`) من
`auth.users`، بترفض الحسابات الأدمن المسجّلة في `admin_emails`، وبترجّع
`jsonb` بدل ما ترمي خطأ. مفيش `DROP` لدالة قديمة لأنها مكانتش موجودة.

**`20261209194400_secure_wheel_and_learning_rpc.sql`** — أهم إصلاح أمني:

- الدالة القديمة `spin_daily_wheel(text, integer)` كانت بتاخد `segment` و
  `reward` من العميل، أي أي مستخدم يقدر يبعت `reward=1000000`. اتحذفت،
  والبديل `spin_daily_wheel()` بيحسب العجلة كلها على السيرفر بأوزان ثابتة،
  وقفل `pg_advisory_xact_lock` بيمنع سباق الدورتين، والـ`unique (user_id,
  spin_date)` بيمنع أكتر من دورة في اليوم.
- `complete_learning_step(uuid, boolean)` بقى بيتحقق من:
  التسجيل في المسار، إن الخطوات السابقة مكتملة، وإن مفيش خطوة تالية مكتملة
  قبل إلغاء خطوة، مع `FOR UPDATE` على التسجيل و`on conflict do nothing` على
  التقدّم، و`award_xp_trusted` بدل أي منح XP مباشر.

**التحقق:**

```
db:audit → 107 local migrations / 39 tables / 61 functions — كل الأجسام مطابقة
anon  → لا يستطيع تنفيذ الدوال الثلاث
authenticated → يستطيع تنفيذها
اختبار فعلي داخل transaction مع rollback:
  spin_daily_wheel()        → success=true, reward_type=xp, reward_amount=25
  complete_learning_step()  → success=true, completed=true
  وبعد الرجوع: عدد الدورات وXP الحدث زي ما كانا بالظبط
```

## 8) إيقاف نداءات الـcron الميتة

الوظيفة `sada-daily-digest` كانت شغّالة كل دقيقة وبتبعت `POST` للـEdge Function
اللي مش منشورة، فكل دقيقة كانت بتتسجّل `404` في `net._http_response`
(360 صف في 6 ساعات، مفيش أثر على البيانات بس ضوضاء وضغط مالهوم لازمة).

الميجريشن `20261209130000_digest_skip_without_secret.sql` بيخلي
`trigger_daily_digest()` تقرأ `app_secrets.cron_secret` (أو
`current_setting('app.cron_secret')`) وتخرج بـ`0` من غير أي طلب لو السر مش
موجود. أول ما السر يتضاف والدالة تتنشر، الـcron هيرجع يشتغل تلقائيًا في
الدقيقة اللي بعدها، من غير أي تعديل تاني.

تم التأكيد: آخر `net._http_response` عند `02:07`، والـcron لسه بينجح كل دقيقة
في أقل من 10ms وبيرجّع `0`.

## 9) الـcron والإشعارات — مكتمل

`npm run check:critical` بقى **10/10**، ومفيش خطوات يدوية متبقية هنا.

- `CRON_SECRET` اتولّد عشوائيًا (64 حرف hex) واتحط في المكانين: سر الـEdge
  Function، وصف واحد في `app_secrets.cron_secret`. مش موجود في الكود ولا في
  المستودع.
- `daily-digest` منشورة ونشطة (`verify_jwt=false`)، وبترفض أي طلب من غير
  السر (`401 Unauthorized`). الـcron بيبعتها بالسر الصح كل دقيقة.
- `cron.job_run_details`: آخر تشغيلات `sada-daily-digest` كلها `succeeded`.
- `net._http_response`: أول طلبات بعد ضبط السر رجّعت **200**.
- `notifications`: 53 إشعار اتسجّل لهم `push_attempts > 0`، يعني الإرسال
  الفعلي بقى شغّال بدل ما يفضل معلّق.
- الأجهزة المسجّلة: `notification_settings` فيها صف مفعّل واحد عنده
  `device_token` (جهاز واحد)، ومفيش اشتراكات Web Push.

مفاتيح الدفع (`VAPID_PRIVATE_KEY` و`FCM_SERVICE_ACCOUNT`) كانت متظبطة أصلًا
كأسرار للـEdge Function من 2026-12-09، والـ`VAPID_PUBLIC_KEY` المثبّت في
الكود هو المقابل للمفتاح الخاص.

## 10) صور المقدمين والبودكاست

**الوضع قبل الإصلاح**:

- 227 مقدم: واحد بلا صورة خالص، و10 صور `picsum.photos` عشوائية،
  و55 صورة `unsplash` بتتشارك بين أشخاص مختلفين (وجه غريب على بروفايل مقدم).
- 873 بودكاست: 6 أغلفة روابطها ميتة (404/400) على CDN، و12 رابط محفوظ
  بالـHTML entities (`&amp;` بدل `&`) فبيرجع 404.

**اللي اتعمل**:

- صور حقيقية موثّقة من Wikimedia Commons لمين هويته متأكدة:
  إبراهيم الفقي، مصطفى محمود، أحمد الشقيري، طارق السويدان، فيصل القاسم،
  محمد حسين يعقوب.
- أي مقدم تاني: غلاف أفضل بودكاست بتاعه، ولو ماعندوش بودكاست → أفاتار
  بحروف أولى محلي في `public/images/hosts/<id>.svg` (58 ملف). مفيش
  صورة stock لشخص تاني في القاعدة خلاص.
- الأغلفة الميتة اتبدلت بأغلفة Apple Podcasts الحالية (نفس الاسم بالظبط)
  للبودكاست: El Maher Mindset، ملعبنا، منّا وفينا، مغرب ستارز،
  The Viral Room، The Smashi Green Show.
- 12 رابط فيهم `&amp;` اتنضفوا (`hosts` و`podcasts`).
- صور المقدمين الشخصية اتظبطت كمان في 103 حالة كان فيها `cover_url` فاضي
  أو `picsum` أو رابط ميت → غلاف أفضل بودكاست للمقدم ← صورته ← أفاتار.
  دلوقتي 227/227 عندهم غلاف شغّال غير الصورة الشخصية.

**الأدوات**:

```bash
npm run check:images            # فحص كامل: القواعد + الملفات المحلية + إن الصورة بترد
npm run check:images -- --offline   # قواعد المسار بس، بدون شبكة
npm run hosts:images            # إصلاح صور المقدمين (موثّق ← غلاف بودكاست ← أفاتار)
npm run podcasts:covers         # استبدال غلاف بودكاست ميت من iTunes
```

`check:images` بيفشل لو أي صورة فاضية، أو `http`، أو placeholder، أو ملف
محلي مش موجود، أو الرابط مش بيفتح. الروابط المكررة والصور اللي بترجّع
401/403/429 بتظهر كتحذيرات من غير ما تفشّل التشغيل. الاختبارات في
`scripts/lib/imageChecks.test.mjs`، وسكربتات الإصلاح في `scripts/fix-host-images.mjs`
و`scripts/fix-podcast-covers.mjs`.

**النتيجة الحالية**: 229/229 مقدم و873/873 بودكاست بصور قابلة للوصول
(صور المقدمين + أغلفتهم)، و0 مخالفة لقواعد الروابط. 12 صورة بترفض الفحص
الآلي (401/403/429 حماية hotlink) لكنها موجودة، و6 روابط مكررة مقصودة
(نفس المقدم/السلسلة).

## التحقق النهائي

```bash
npm run check:critical   # 10 فحوصات إنتاج — كلها ناجحة
npm run check:images     # كل مقدم وبودكاست عنده صورة قابلة للوصول
npm run db:audit         # مطابقة المخطط + أجسام الدوال
```

الحالة الحالية:

```
PASS  audio URLs upgraded to https — remaining=0
PASS  service_role table privileges — all reachable
PASS  app_secrets.cron_secret present — rows=1
PASS  daily-digest function deployed — 401 {"error":"Unauthorized"}
PASS  push attempts recorded — recent=50
PASS  production sitemap.xml — 200 application/xml
PASS  production robots.txt has Sitemap: — 200
PASS  catalog: no episode-less podcasts — remaining=0
PASS  catalog: podcasts have host and category — orphans=0
PASS  catalog: hosts and podcasts have images — hosts=229 podcasts=873 broken=0
```

آخر 12 ميجريشن محلية كانت لسه مش مطبقة واتطبقت في الإنتاج بتاريخ 2026-12-12:
`episode_learning_reviews`، `flexible_weekly_goals`، `weekly_progress_reports`،
`private_friend_challenges`، `adaptive_learning_diagnostics`،
`episode_skip_markers`، `add_mostafa_mahmoud_catalog`،
`episode_transcripts_and_player_sync`، `personal_review_and_guided_sessions`،
`recommendation_feedback`، `smart_notification_controls`،
`add_almuhajir_presenters`. وسجل الميجريشنز اتحدّث. `npm run db:audit`
بيأكد: **119/119 ميجريشن مطبقة، 50 جدول، 73 دالة، وكل أجسام الدوال مطابقة
للمستودع**.

فحوصات الكود المحلي:

```
npm run typecheck        ✅
npm test                 ✅ 57/57
npm run build            ✅ + sitemap مولّد
npx cap copy android     ✅
npm run release:check    ✅ (7 ملفات، v1.10.8، versionCode 29)
```

## ملاحظات

- `supabase/config.toml` بقى فيه `project_id = "exoopcahdfyawdeawpbq"`، فالـCLI
  بيشاور على المشروع الصح من غير `supabase link`.
- متحطش `android.webContentsDebuggingEnabled` في `capacitor.config.ts`.
  Capacitor بيفعّله في debug builds وبيوقفه في release builds.
- أي مضيف جديد بيشتغل بـhttp فقط لازم يضاف صراحة في
  `network_security_config.xml` مع سبب مكتوب، بدل ما نرجّع cleartext عام.
- سكربتات الصيانة: `scripts/replace-empty-podcasts.mjs` (استبدال/استيراد
  بودكاست)، `scripts/build-quickplay-index.mjs` (فهرس التشغيل الفوري)،
  `scripts/audit-migrations.mjs`، `scripts/check-critical.mjs`،
  `scripts/check-images.mjs` (فحص صور الكتالوج)،
  `scripts/fix-host-images.mjs` (إصلاح صور المقدمين)،
  `scripts/fix-podcast-covers.mjs` (تجديد أغلفة البودكاست الميتة).
- الـPAT اللي اتستخدم في تشغيل الميجريشنز وضبط السر لازم يتلغى من
  Supabase → Account → Access Tokens دلوقتي؛ كل الخطوات اليدوية خلصت.
