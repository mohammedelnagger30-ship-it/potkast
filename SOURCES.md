# مصادر الحقائق — صفحة صدى

هذا الملف هو السجل الوحيد المسموح للصفحة العامة أن تستند إليه. أي رقم أو ادعاء لا يظهر هنا يُعرض كـ **TODO** ولا يُنشر كحقيقة.

## 1. مصادر من المنتج نفسه (داخل المستودع)

| الادعاء المعروض في الصفحة | المصدر في الكود / قاعدة البيانات | ملاحظة |
| --- | --- | --- |
| عتبة الاكتمال 90% من الحلقة | `src/context/AudioPlayerContext.tsx` — `COMPLETION_RATIO = 0.9`؛ و`supabase/migrations/20261127220000_listening_completion_backfill.sql` — `floor(duration * 0.9)` | الرقم الوحيد المسموح في محاكاة الهيرو. |
| القفز للأمام لا يضيف وقت استماع | `supabase/tests/listening_engine.sql` | اختبارات تتحقق من رفض أحداث seek/replay. |
| المتصفح لا يمنح النقاط بنفسه | `src/lib/statsHelper.ts` — `supabase.rpc('record_listening_progress', …)` | الاحتساب يتم عبر إجراء موثوق على الخادم. |
| الإشعارات مرتبطة بأحداث حقيقية وتفتح شاشة الفعل | `src/lib/notificationCopy.ts` — `NOTIFICATION_LINKS` | نصوص الإشعارات المستخدمة فعلاً في التطبيق. |
| ترتيب المتصدّرين من نقاط مسجّلة، والأسبوعي من آخر 7 أيام | `src/lib/statsHelper.ts` وصفحات `LeaderboardPage` / `ProgressPage` | لا تُعرض أسماء أو مراكز وهمية في Landing. |
| أرقام الحلقات / البودكاستات / المقدمين «حية» | `src/components/marketing/TrustStrip.tsx` — ثلاث استعلامات `count: 'exact', head: true` على `episodes`, `podcasts`, `hosts` | عند الفشل تُعرض «—» بدل رقم مفترض. |
| أرقام شريط الدليل قبل FAQ، و«—» للحلقات المُكتملة باستماع فعلي | `src/components/marketing/SocialProofSection.tsx` — نفس استعلامات `count: 'exact', head: true` على `episodes` و`podcasts` ودالة `visible_host_count()`؛ أما `completed` في جدول `listening_history` و`user_missions` فمحمي بـ RLS ولا يمنح anon قراءة، ولا RPC عام يجمعه (`get_leaderboard` للمصادقين فقط)، لذلك يُعرض «—» | «—» تعني «لا مصدر عام موثّق» لا صفراً؛ لا شهادات ولا أرقام مستخدمين مُخترعة. |
| تعريفات المقدمين والروابط الرسمية | `supabase/migrations/20261128150000_host_catalog_rpc.sql` — دالة `host_catalog()` (تتضمن `social_links`, `is_verified`, `followers_source_url`)؛ و`src/types/podcast.ts` — `HostSocialLinks` | لا تُعرض صور شخصية قبل تأكيد حق استخدامها. تُقبل روابط `https://` فقط من الحقول الرسمية، وإلا تظهر «رابط المصدر: TODO». |
| المهام مرتبطة بالمحتوى وتطلب إثباتاً | صفحات `MissionsPage` / `JournalPage` في المستودع | مثال الهيرو «توضيحي» ومُعلن عنه صراحة. |
| الخطوط: Cairo للعناوين وTajawal للنص | `index.html` — تحميل `Cairo` و`Tajawal` بـ `display=swap`؛ `tailwind.config.js` — `fontFamily`؛ `src/index.css` | تحميل غير حاجز للرسم الأول. |
| الألوان/الثيمات الفاتح والداكن | `src/index.css` — متغيرات `--primary-*`, `--accent-*`, `--success-*`؛ `src/context/ThemeContext.tsx` | تبديل الثيم وقت التشغيل دون إعادة بناء. |
| القياس بلا طرف ثالث | `src/lib/analytics.ts` | الأحداث في `sessionStorage` وحدث `CustomEvent` محلي؛ لا كوكيز ولا معرّفات ولا إرسال شبكي. |
| `lang="ar" dir="rtl"` وبيانات SEO | `index.html`؛ `src/hooks/usePageMetadata.ts`؛ `useJsonLd`؛ `scripts/generate-web-seo.mjs` | الـ sitemap يُولَّد فقط عند ضبط `VITE_SITE_URL`. |

## 2. مصادر خارجية (معايير فقط — لا إحصائيات ولا دراسات سلوكية)

| المرجع | ما استُخدم منه |
| --- | --- |
| [WCAG 2.2 — W3C](https://www.w3.org/TR/WCAG22/) | معايير التباين، حجم اللمس، إدارة التركيز، و`prefers-reduced-motion`. |
| [MDN — CSS logical properties](https://developer.mozilla.org/en-US/docs/Web/CSS/CSS_logical_properties_and_values) | استخدام `start/end` بدل `left/right` في RTL. |
| [Google Search Central — JSON-LD](https://developers.google.com/search/docs/appearance/structured-data/intro-structured-data) | صيغة `SoftwareApplication` و`FAQPage`. |
| [Schema.org — SoftwareApplication](https://schema.org/SoftwareApplication) و[FAQPage](https://schema.org/FAQPage) | أنواع البيانات المنظمة المستخدمة. |
| [web.dev — Lighthouse](https://web.dev/articles/lighthouse) | أهداف الأداء/الوصولية/SEO. |
| [Google Fonts — Cairo](https://fonts.google.com/specimen/Cairo) و[Tajawal](https://fonts.google.com/specimen/Tajawal) | اختيار خطين عربيين مرخّصين للاستخدام العام. |
| [قناة باسل مؤنس الرسمية على YouTube](https://www.youtube.com/@BaselMoanes) | صور مصغرات فيديوهات التلاوات المطابقة لعناوين السور، بربط موثق في `src/lib/quranArtwork.ts`. غلاف سورة التوبة من الصورة التي قدّمها المستخدم؛ السور بلا فيديو مطابق تحتفظ بالغلاف المحلي. |

لم يُقتبس أي رقم «دراسة» أو سلوك مستخدمين من هذه المصادر؛ وُصفت فقط بالقواعد التي تفرضها المعايير.

## 3. ممنوع النشر قبل مصدر موثق (TODO)

- شهادات عملاء أو أسماء مستخدمين أو صورهم.
- عدد المستخدمين، ساعات الاستماع الكلية، أو «نسبة من يطبّقون» — لا يوجد استعلام حقيقي لها الآن.
- عدد التقييمات أو النجوم أو أرقام المتابعين غير المرتبطة بمصدر مُسمّى في `followers_source_url`.
- صور المقدمين من مصادر غير مؤكدة الترخيص (مثل `unavatar.io` أو روابط صور عشوائية).
- أي نص قانوني معتمد نهائياً لسياسة الخصوصية أو الشروط (الموجود مسوّدة شفافة تحمل TODO مراجعة قانونية).
- البريد الرسمي أو نموذج التواصل لحذف الحساب.

## 4. كيف يُضاف مصدر جديد

1. أضف الادعاء في الجدول (1) مع مسار الملف أو اسم الإجراء/الاستعلام.
2. اربطه في الكود بمصدره (تعليق قصير أو ثابت مُسمّى)، ولا تكتب رقماً داخل JSX مباشرة.
3. إن لم يوجد مصدر، اعرض «—» أو TODO ولا تختر رقماً «تقديرياً».
