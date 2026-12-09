# الإصلاحات الحرجة — 2026-12-09

## الحالة الآن

| البند | الحالة | الدليل |
|---|---|---|
| روابط الصوت `http` | ✅ **مطبّق** | `episodes_http = 0` |
| صلاحيات `service_role` | ✅ **مطبّق** | 39 جدولًا كلها قابلة للقراءة |
| سجل الميجريشنز | ✅ **موثّق** | 105 ميجريشن مسجّلة في `schema_migrations` |
| تدقيق المخطط | ✅ **نظيف** | 105 ميجريشن / 39 جدول / 60 دالة، كل الأجسام مطابقة |
| 43 بودكاست بدون حلقات | ✅ **مستبدَل** | 35 بودكاست حقيقي + 5,646 حلقة، والـ43 اتمسحوا |
| تكرار الصوت داخل نفس البودكاست | ✅ **مطبّق** | 123 صف مكرر اتمسح |
| بودكاست بدون تصنيف | ✅ **مطبّق** | `0` صف |
| cron بيسأل دالة مش منشورة كل دقيقة | ✅ **موقوف** | `trigger_daily_digest()` بترجع `0` من غير أي طلب |
| نشر `daily-digest` | ⏳ يدوي | الدالة 404، ومفيش أي دالة منشورة |
| سر الـcron | ⏳ يدوي | `app_secrets` فاضي |
| أزواج VAPID / FCM | ⏳ يدوي | مفاتيح الدفع غير موجودة أصلًا (0 secrets) |
| إعادة نشر الويب | ⏳ يدوي | `sitemap.xml` لسه 404 وVercel CLI مش مسجّل |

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
ما كانش موجود. تم إنشاؤه وتسجيل الـ105 ميجريشن المحلية فيه عبر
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
Checked 105 local migrations against 39 tables and 60 functions.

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

## 7) إيقاف نداءات الـcron الميتة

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

## 8) الخطوات اليدوية المتبقية

### أ) مفاتيح الدفع — مش موجودة خالص

Management API بيرجّع `0 functions` و`0 secrets`. يعني:

- دالة `daily-digest` عمرها ما اتنشرت؛
- `VAPID_PRIVATE_KEY` مش متخزّن في أي مكان، ومش ممكن نولّد زوج جديد لأن
  الـ`VAPID_PUBLIC_KEY` المثبّت في الكود وفي نسخة الويب المنشورة مربوط بالمفتاح
  القديم — تغييره محتاج إعادة نشر الويب الأول؛
- `FCM_SERVICE_ACCOUNT` كذلك غير موجود، فإشعارات أندرويد مش هتشتغل.

**متحطّش `cron_secret` وتنشر الدالة قبل ما مفاتيح الدفع تتظبط**: الـcron
بيشتغل كل دقيقة، وأول ما الدالة تشتغل هتحاول تدفع الـ32 إشعار المعلّق،
وتفشل بـ`vapid-private-key-missing` وتستهلك محاولاتهم الخمس.

```bash
supabase secrets set CRON_SECRET=<secret-قوي-32-حرفًا-على-الأقل>
supabase secrets set VAPID_PRIVATE_KEY=<المفتاح الخاص المطابق للـpublic key في index.ts>
supabase secrets set FCM_SERVICE_ACCOUNT=<json>
supabase functions deploy daily-digest --no-verify-jwt
```

### ب) نفس السر في قاعدة البيانات

```sql
INSERT INTO public.app_secrets (name, value)
VALUES ('cron_secret', '<نفس السر>')
ON CONFLICT (name) DO UPDATE SET value = excluded.value, updated_at = now();
```

### ج) تأكيد الـcron

الوظيفتان موجودتان وشغّالتان بالفعل:

```sql
SELECT jobname, schedule, active FROM cron.job WHERE jobname LIKE 'sada-%';
-- sada-assign-daily-missions | 5 * * * *  | t
-- sada-daily-digest          | * * * * *  | t
```

بعد أول تشغيل ناجح لازم تلاقي `push_attempts > 0` في `notifications`.

### د) إعادة نشر الويب

`dist/` مبني بالفعل وفيه `sitemap.xml` و`robots.txt` بسطر `Sitemap:`،
بس Vercel CLI على الجهاز **مسجّل خروج** (`vercel whoami` → Logged out).

```bash
vercel login
npx vercel --prod   # مع VITE_SITE_URL=https://potkast-iota.vercel.app في بيئة البناء
```

بعد النشر لازم:

- `https://potkast-iota.vercel.app/sitemap.xml` → 200
- `robots.txt` فيه سطر `Sitemap:`

## التحقق النهائي

```bash
npm run check:critical   # 9 فحوصات إنتاج (4 ناجحة، 5 مستنية خطوات المالك)
npm run db:audit         # مطابقة المخطط + أجسام الدوال
```

الحالة الحالية:

```
PASS  audio URLs upgraded to https — remaining=0
PASS  service_role table privileges — all reachable
PASS  catalog: no episode-less podcasts — remaining=0
PASS  catalog: podcasts have host and category — orphans=0
FAIL  app_secrets.cron_secret present — rows=0
FAIL  daily-digest function deployed — 404
FAIL  push attempts recorded — recent=32
FAIL  production sitemap.xml — 404
FAIL  production robots.txt has Sitemap: — 200
```

فحوصات الكود المحلي:

```
npm run typecheck        ✅
npm test                 ✅ 15/15
npm run build            ✅ + sitemap مولّد
npx cap copy android     ✅
npm run release:check    ✅ (7 ملفات، v1.10.6، versionCode 27)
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
  `scripts/audit-migrations.mjs`، `scripts/check-critical.mjs`.
