-- Communication arts catalog expansion (2026-12-05).
-- Adds four verified Arabic shows and completes the existing «لسن» feed.
-- Every audio enclosure was checked against the live RSS feed and returned
-- HTTP 200 with an audio/octet-stream body (365 episodes verified).
-- Safe to re-run: fixed UUIDs, ON CONFLICT for shows/hosts, and NOT EXISTS
-- by (podcast_id, audio_url) for episodes.

begin;

-- 1) Presenters -----------------------------------------------------------

insert into public.hosts
  (id, name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar,
   country, category_id, is_verified, followers_count, social_links)
values (
  'c0a10000-0000-4000-8000-000000000001'::uuid, 'شيماء العباسي', 'shaima-alabbasi', 'https://media.podeo.co/podcasts/MTAwMjY/image.jpg?ivc=1745863302', '',
  'مدربة تواصل وثقة بالنفس', 'مهارات التواصل والثقة بالنفس', 'شيماء العباسي مدربة معتمدة للموظفات وسيدات الأعمال في الثقة بالنفس ومهارات التحدث والذكاء العاطفي ومهارات التواصل الفعّالة، ومقدمة بودكاست «حلقة وصل».',
  '', 'a5845eb9-0f0d-4ead-9453-d4ce7e8da9bd'::uuid, false, 0, '{}'::jsonb
)
on conflict (id) do update set
  name_ar = excluded.name_ar,
  slug = excluded.slug,
  photo_url = excluded.photo_url,
  title_ar = excluded.title_ar,
  specialty_ar = excluded.specialty_ar,
  bio_ar = excluded.bio_ar,
  country = excluded.country,
  category_id = excluded.category_id;

insert into public.hosts
  (id, name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar,
   country, category_id, is_verified, followers_count, social_links)
values (
  'c0a10000-0000-4000-8000-000000000002'::uuid, 'رشا', 'rasha-eh-el-3elaka', 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_nologo/43989233/f2676c408bd84ec8.jpg', '',
  'مقدمة بودكاست إيه العلاقة', 'العلاقات والتواصل', 'رشا مقدمة بودكاست «إيه العلاقة»، تناقش فيه العلاقات العاطفية والزواج والتواصل بين الشريكين.',
  'مصر', 'bf355132-0144-4e6c-a332-f8d4239f78f6'::uuid, false, 0, '{}'::jsonb
)
on conflict (id) do update set
  name_ar = excluded.name_ar,
  slug = excluded.slug,
  photo_url = excluded.photo_url,
  title_ar = excluded.title_ar,
  specialty_ar = excluded.specialty_ar,
  bio_ar = excluded.bio_ar,
  country = excluded.country,
  category_id = excluded.category_id;

insert into public.hosts
  (id, name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar,
   country, category_id, is_verified, followers_count, social_links)
values (
  'c0a10000-0000-4000-8000-000000000003'::uuid, 'مضرّب', 'mudarrep', 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', '',
  'منصة تدريب', 'التدريب والإلقاء', 'مضرّب منصة تدريب متخصصة في أدوات احتراف التدريب ومهارات الإلقاء والحديث العام.',
  '', 'ed3c22c9-f929-4cb0-973f-d394fd812824'::uuid, false, 0, '{}'::jsonb
)
on conflict (id) do update set
  name_ar = excluded.name_ar,
  slug = excluded.slug,
  photo_url = excluded.photo_url,
  title_ar = excluded.title_ar,
  specialty_ar = excluded.specialty_ar,
  bio_ar = excluded.bio_ar,
  country = excluded.country,
  category_id = excluded.category_id;

insert into public.hosts
  (id, name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar,
   country, category_id, is_verified, followers_count, social_links)
values (
  'c0a10000-0000-4000-8000-000000000004'::uuid, 'منال الدباغ', 'manal-aldabbagh', 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_nologo/38860260/b7138163bc72da2e.jpeg', '',
  'مقدمة بودكاست', 'الحوار وعلم النفس', 'منال الدباغ مقدمة بودكاست «Start The Conversation لنبدأ الحوار»، تفتح فيه حوارات حول مواضيع إنسانية ونفسية واجتماعية.',
  'السعودية', 'eb96e956-ce53-4b46-83e1-7d151594c8da'::uuid, false, 0, '{}'::jsonb
)
on conflict (id) do update set
  name_ar = excluded.name_ar,
  slug = excluded.slug,
  photo_url = excluded.photo_url,
  title_ar = excluded.title_ar,
  specialty_ar = excluded.specialty_ar,
  bio_ar = excluded.bio_ar,
  country = excluded.country,
  category_id = excluded.category_id;


-- 2) Podcasts -------------------------------------------------------------

insert into public.podcasts
  (id, title, description, host_name, host_bio, category_id, type, cover_url,
   audience_level, host_id, plays_count, rating_avg, episodes_count)
values (
  'c0a20000-0000-4000-8000-000000000001'::uuid, 'حلقة وصل', 'هل أنتِ سيدة طموحة تسعى لتحقيق أهدافها وبناء علاقات قوية وفعّالة في حياتها المهنية والشخصية؟ 🎧✨ مرحباً بكِ في "حلقة وصل" - أنا شيماء العباسي، مدربة معتمدة للموظفات وسيدات الأعمال في الثقة بالنفس، مهارات التحدث، الذكاء العاطفي ومهارات التواصل الفعّالة. في هذا البودكاست، سنستكشف سوياً أسرار مهارات التواصل وكيفية استخدامها لتحسين حياتنا وعلاقاتنا، وذلك لتمكين النساء الطموحات من تحقيق أهدافهن والتميز في حياتهن المهنية والشخصية من خلال فهم وتطبيق استراتيجيات وأفكار عملية، مثبتة علمياً ولا تحيد عن أسس الشريعة الإسلامية ! 🎙️✨ سواء كنتِ رائدة أعمال، موظفة، أو أمًا مجتهدة تسعين لتحقيق التوازن بين حياتكِ المهنية والأسرية أو لتحقيق أهدافكِ، فإن هذا البودكاست مصمم خصيصاً لكِ. في "حلقة وصل"، سأتحدث معكِ عنِ: • مهارات التواصل الفعّالة التي تساهم في تحسين علاقاتكِ مع نفسكِ ومع الآخرين • نصائح عملية مبنية على أسس علمية وتعاليم الشريعة الإسلامية وعلم النفس الإيجابي • تجارب وقصص نجاح سواء لشخصيات معروفة، لبعض الضيوف المميزين أو حتى لبعض متدرباتي وعميلاتي استعدي لتطوير مهاراتكِ وبناء حياة أقل توتراً وأكثر سعادة، بعلاقات أقوى وتواصل أعمق. تابعي الحلقات واستمتعي برحلة مليئة بالإلهام والتعلم، لتكوني جزءاً من مجتمع النساء القويات والملهمات والمتواصلات بفعالية! 🚀🌟. يمكنكِ متابعتي والتواصل معي عبر المنصات التالية: للمزيد من المحتوى المجاني، المنتجات والخدمات: https://linktr.ee/shaimaalabbasi االانستغرام: https://www.instagram.com/confidence.with.shaima/ اليوتيوب: https://www.youtube.com/@confidence.with.shaima لينكد إن: www.linkedin.com/in/shaimaalabbasi Powered by Podeo — Listen here', 'شيماء العباسي',
  'شيماء العباسي مدربة معتمدة في الثقة بالنفس ومهارات التحدث والذكاء العاطفي ومهارات التواصل الفعّالة.', 'a5845eb9-0f0d-4ead-9453-d4ce7e8da9bd'::uuid, 'communication',
  'https://media.podeo.co/podcasts/MTAwMjY/image.jpg?ivc=1745863302', 'beginner', 'c0a10000-0000-4000-8000-000000000001'::uuid, 0, 0, 0
)
on conflict (id) do update set
  title = excluded.title,
  description = excluded.description,
  host_name = excluded.host_name,
  host_bio = excluded.host_bio,
  category_id = excluded.category_id,
  type = excluded.type,
  cover_url = excluded.cover_url,
  host_id = excluded.host_id;

insert into public.podcasts
  (id, title, description, host_name, host_bio, category_id, type, cover_url,
   audience_level, host_id, plays_count, rating_avg, episodes_count)
values (
  'c0a20000-0000-4000-8000-000000000002'::uuid, 'Eh el 3elaka - إيه العلاقة', 'في بودكاست إيه العلاقة هنناقش مواضيع مختلفة عن الجواز و العلاقات العاطفية', 'رشا',
  'رشا مقدمة بودكاست «إيه العلاقة»، تناقش العلاقات العاطفية والزواج والتواصل بين الشريكين.', 'bf355132-0144-4e6c-a332-f8d4239f78f6'::uuid, 'communication',
  'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_nologo/43989233/f2676c408bd84ec8.jpg', 'beginner', 'c0a10000-0000-4000-8000-000000000002'::uuid, 0, 0, 0
)
on conflict (id) do update set
  title = excluded.title,
  description = excluded.description,
  host_name = excluded.host_name,
  host_bio = excluded.host_bio,
  category_id = excluded.category_id,
  type = excluded.type,
  cover_url = excluded.cover_url,
  host_id = excluded.host_id;

insert into public.podcasts
  (id, title, description, host_name, host_bio, category_id, type, cover_url,
   audience_level, host_id, plays_count, rating_avg, episodes_count)
values (
  'c0a20000-0000-4000-8000-000000000003'::uuid, 'المدرب المحترف', 'صندوق ادوات لاحتراف التدريب', 'مضرّب',
  'مضرّب منصة تدريب متخصصة في أدوات احتراف التدريب ومهارات الإلقاء والحديث العام.', 'ed3c22c9-f929-4cb0-973f-d394fd812824'::uuid, 'communication',
  'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 'beginner', 'c0a10000-0000-4000-8000-000000000003'::uuid, 0, 0, 0
)
on conflict (id) do update set
  title = excluded.title,
  description = excluded.description,
  host_name = excluded.host_name,
  host_bio = excluded.host_bio,
  category_id = excluded.category_id,
  type = excluded.type,
  cover_url = excluded.cover_url,
  host_id = excluded.host_id;

insert into public.podcasts
  (id, title, description, host_name, host_bio, category_id, type, cover_url,
   audience_level, host_id, plays_count, rating_avg, episodes_count)
values (
  'c0a20000-0000-4000-8000-000000000004'::uuid, 'Start The Conversation لنبدأ الحوار', 'لنبدأ الحوار الهدف البودكاست انه نفتح باب الحوار في مواضيع مختلفة محد اتكلم فيها او ما اخدت مساحة كافية من الحوار. الفكرة الاساسية انه كيف نقدر نعيش بكليتنا مش ك اجزاء متفرقة و نفهم نفسنا ونقدر نتعامل مع اللي حولنا. بعض الحلقات بتكون مع اشخاص استثمروا وقتهم في مواضيع تثير فضولي و ابغى اعرف عنها اكثر، والحلقات الأخرى بتكون عن مواضيع انا شخصية مهتمه وشغوفة بها وقضيت وقت اتعلمها واحب اشارك بها الاخرينبالتعاون مع اركاستStart The Conversation this podcast is a space to start conversations on topics worth discussing and exploring. The central theme is how we can lead a holistic, not fragmented life where we understand who we are and how we relate to those around us. Some episodes will be with individuals who are investing their time in issues I''m curious about, while others will be on topics I''m passionate about and learning in my journey. In collaboration with arcast', 'منال الدباغ',
  'منال الدباغ مقدمة بودكاست «Start The Conversation لنبدأ الحوار»، تفتح حوارات حول مواضيع إنسانية ونفسية واجتماعية.', 'eb96e956-ce53-4b46-83e1-7d151594c8da'::uuid, 'communication',
  'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_nologo/38860260/b7138163bc72da2e.jpeg', 'beginner', 'c0a10000-0000-4000-8000-000000000004'::uuid, 0, 0, 0
)
on conflict (id) do update set
  title = excluded.title,
  description = excluded.description,
  host_name = excluded.host_name,
  host_bio = excluded.host_bio,
  category_id = excluded.category_id,
  type = excluded.type,
  cover_url = excluded.cover_url,
  host_id = excluded.host_id;


-- 3) Existing «لسن» show: correct type, artwork and counter -------------

update public.podcasts
set type = 'communication',
    cover_url = 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded_nologo/690565/690565-1582864423938-efc797c4dfc22.jpg',
    description = 'فن التواصل باختصار لَسِن: كلمة عربية تصف من يجيد التحدث هذه القناة متخصصة في كل ما يتعلق بمهارات وفن التواصل من إعداد وتقديم: حسين الحباب كما يمكنكم متابعتنا على حساباتنا في تويتر, انستجرام وفيسبوك على @NetworkLasin يوتيوب على https://www.youtube.com/channel/UCZFUbU4WxV_GhvHwFJ9n0KA لخدمات التدريب في مجالات التواصل ولطلبات التعليق الصوتي يمكنكم التواصل على الايميل info@lasin.net www.Lasin.net',
    episodes_count = (select count(*)::int from public.episodes e where e.podcast_id = 'e9eda82d-8d29-5399-bdb2-294066ca2613'::uuid)
where id = 'e9eda82d-8d29-5399-bdb2-294066ca2613'::uuid;


-- 4) Episodes -------------------------------------------------------------

-- «لسن» (46 feed episodes)

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '2cc75a6c-cd55-5ca9-ab73-bcb3a96c99aa'::uuid, p.id, 'التعليق الصوتي', 'كيف تبدأ في التعليق الصوتي --------------------------------------------------------------------------------------------------------------- يمكنكم مشاهدة الحلقة على اليوتيوب والاستماع لها عبر تطبيقات الـ #بودكاست أبل بودكاست قوقل بودكاست وبقية برامج البودكاست الأخرى ومواقع الكتب الصوتية والمكتبات الغنائية للتسجيل في الدورات التدريبية على الرابط http://www.lasin.net --------------------------------------------------------------- الحلقة من إعداد وتقديم / م. حسين الحباب https://instagram.com/hussainalhabbab?igshid=8pwyl3ot0xpe https://twitter.com/hussainalhabbab h.alhabbab@lasin.net ----------------------------------------------------------------- لا تنسوا الدعاء لصانع المحتوى ولتواصل أفضل شاركونا آرائكم على مواقع التواصل الاجتماعي تويتر https://twitter.com/NetworkLasin انستجرام https://www.instagram.com/networklasin/ فيسبوك https://www.facebook.com/Networklasin/ تيك توك https://www.tiktok.com/@networklasin سناب تشات https://www.snapchat.com/networklasin لتقديم هذا المحتوى أو أي ورشة لمهارات التواصل في ورشة تدريبية خاصة ولطلبات التعليق الصوتي يمكنكم التواصل على الايميل networklasin@gmail.com شبكة لَسِنْ فن التواصل باختصار http://www.lasin.net', 'https://anchor.fm/s/4b64e74/podcast/play/87511795/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2024-5-2%2F3be1f0c5-45d7-4135-1693-be709cc8d3e2.mp3',
       1120, '2024-06-02T16:44:59+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/690565/690565-1717328918956-fce3f4f581fcf.jpg', 0
from public.podcasts p
where p.id = 'e9eda82d-8d29-5399-bdb2-294066ca2613'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/4b64e74/podcast/play/87511795/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2024-5-2%2F3be1f0c5-45d7-4135-1693-be709cc8d3e2.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'f1b2d2d3-5f4f-548e-a665-d75a798ddea4'::uuid, p.id, 'اطلق صوتك', 'كيف تتحكم في نبرات صوتك وتصل لمستوى احترافي ------------------------------------------------------------------------------ يمكنكم مشاهدة الحلقة على اليوتيوب والاستماع لها عبر تطبيقات الـ #بودكاست أبل بودكاست قوقل بودكاست وبقية برامج البودكاست الأخرى ومواقع الكتب الصوتية والمكتبات الغنائية للتسجيل في الدورات التدريبية على الرابط http://www.lasin.net --------------------------------------------------------------- الحلقة من إعداد وتقديم / م. حسين الحباب https://instagram.com/hussainalhabbab?igshid=8pwyl3ot0xpe https://twitter.com/hussainalhabbab h.alhabbab@lasin.net ----------------------------------------------------------------- لا تنسوا الدعاء لصانع المحتوى ولتواصل أفضل شاركونا آرائكم على مواقع التواصل الاجتماعي تويتر https://twitter.com/NetworkLasin انستجرام https://www.instagram.com/networklasin/ فيسبوك https://www.facebook.com/Networklasin/ تيك توك https://www.tiktok.com/@networklasin سناب تشات https://www.snapchat.com/networklasin اتقديم هذا المحتوى في ورشة تدريبية خاصة ولطلبات التعليق الصوتي يمكنكم التواصل على الايميل info@lasin.net شبكة لَسِنْ فن التواصل باختصار http://www.lasin.net', 'https://anchor.fm/s/4b64e74/podcast/play/73033725/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-6-5%2F338132747-44100-2-bc57e61017b1c.mp3',
       2773, '2023-07-05T18:50:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/690565/690565-1688582119267-a1b20523fa09b.jpg', 0
from public.podcasts p
where p.id = 'e9eda82d-8d29-5399-bdb2-294066ca2613'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/4b64e74/podcast/play/73033725/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-6-5%2F338132747-44100-2-bc57e61017b1c.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'e51d49a8-291e-5ce7-a56f-c9bfb6cdd740'::uuid, p.id, 'مقياس بيركمان', 'ماهو مقياس تحليل بيركمان وما هي فائدته نستضيف في هذه الحلقة من حوار بودكاست #لسن الدكتور عبدالرحمن خفاجي لنتعرف بشكل مفصل عن مميزات هذا المقياس لكل فرد ضيف الحلقة االدكتور عبدالرحمن خفاجي: طبيب متخصص في الجراحة العامة مستشار معتمد بمقياس بيركمان العالمي للسلوك البشري مدرب معتمد من الاتحاد الدولي للمدربین في بريطانيا ICF مرشد مهني في التطوير الوظيفي من الجمعیة الوطنیة للتطویرالمهني بأمريكا عضو في أندية التوستماسترز للخطابة حاصل على المركز الثالث في الخطب العربية على مستوى المملكة تويتر https://twitter.com/abdulrhman_mkh/ انستجرام https://www.instagram.com/abdulrhman_khafagy/ واتساب https://wa.me/+966543055088 ايميل abdurhman.mk@gmail.com خصم خاص لكل متابعين بودكاست لسن على تحليل بيركمان ------------------------------------------- هذه الحلقة من انتاج مؤسسة #شبكة_لسن للتفاصيل والحجز https:// www.lasin.net تويتر https://twitter.com/NetworkLasin انستجرام https://www.instagram.com/networklasin/ فيسبوك https://www.facebook.com/Networklasin/ يوتيوب https://www.youtube.com/@networklasin تيك توك https://www.tiktok.com/@networklasin سناب تشات @Networklasin --------------------------------------------------------------------- الحلقة من إعداد وتقديم / م. حسين الحباب https://instagram.com/hussainalhabbab?igshid=8pwyl3ot0xpe https://twitter.com/hussainalhabbab ------------------------------------- يمكنكم مشاهدة حلقات لسن على اليوتيوب والاستماع لها عبر تطبيقات البودكاست أبل بودكاست قوقل بودكاست وبقية برامج البودكاست الأخرى ومواقع الكتب الصوتية والمكتبات الغنائية على الرابط https://www.lasin.net ---------------------------------------- لا تنسوا 1- الاشتراك بالقناة ليصلكم كل جديد 2- الضغط على زر الإعجاب 3- مشاركتها مع من تحبون 4- كتابة رأيكم بالحلقة أو البودكاست ولتواصل أفضل شاركونا آرائكم على هاشتاق #أصدقاء_بودكاست_لسن وذلك على مواقع التواصل الاجتماعي @networklasin لخدمات التدريب في مجالات التواصل (تحسين نبرات الصوت، الإقناع،،،) ولطلبات التعليق الصوتي يمكنكم التواصل على الايميل info@lasin.net http://www.lasin.net شبكة لَسِن،،، فن التواصل باختصار', 'https://anchor.fm/s/4b64e74/podcast/play/61907364/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2022-11-8%2F400f518a-d7f3-b7dc-737c-eac1cd8ec0af.mp3',
       2245, '2022-12-08T21:57:11+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded_episode/690565/690565-1670536530382-7a9c10bcb9b6.jpg', 0
from public.podcasts p
where p.id = 'e9eda82d-8d29-5399-bdb2-294066ca2613'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/4b64e74/podcast/play/61907364/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2022-11-8%2F400f518a-d7f3-b7dc-737c-eac1cd8ec0af.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '4f01e86e-e2d6-57af-90dd-59be56cca317'::uuid, p.id, 'كيف أفهم نفسي بتحليل ديسك', 'نستضيف في هذه الحلقة من حوار بودكاست #لسن عن تحليل ديسك DISC لفهم السلوك والتواصل مع الذات بشكل أفضل، المحاور 1-ليش مهم انك تتعرف على سماتك السلوكية؟ ٢-كيف بدات قصتك مع المقياس ؟ ٣-هل المقياس لفئة محددة ؟ ٤- ماهى فوائد التقييم الافراد والمنظمات؟ ٥-ما علاقة التقييم بمقياس هيرمان او بيركمان او سترونج او هولاند ٦-اعطينا فكرة عن المقياس ؟ ٧-هل هو فقط تقييم او في دورة متخصصة؟ ولمن تنصح ياخذها؟ ضيف الحلقة المهندس عبدالرحيم عمر محمد: مهندس كهربائي– باحث ماجستير جودة حالياً بجامعة القاهرة يعمل حالياً (بشركة) لأكثر من 25 سنة وخبير تطوير موارد بشرية وحاصل Level 5 L&D ) CIPD ) مستشار معتمد من وزارة التجارة ومدرب معتمد TVTC ومقيم تميز مؤسسي معتمد EFQM&KAQA Lead Auditor Certified IRCA ISO 9001:2015 أخصائي ابتكار معتمد من GIA حاصل على برنامج تعديل سلوك للأطفال والمراهقين ممارس كوتشينيج معتمد ICF مستشار التحسين المستمر والإدارة الرشيقة ( المنهجية اليابانية) معتمد في مقياس فهم التصرفات الشخصية DiSC من Wiley الامريكية ومدرب مدربين المقياس للحصول على الامتياز التجاري سفير جودة أول ضمن الاستراتيجية الوطنية SASO عضو بالجمعية السعودية للجودة والمجلس السعودي للجودة وجمعية المهندسين و المدربين السعوديين تويتر https://twitter.com/aomohammed1 تويتر مؤسسة صندوق الأعمال https://twitter.com/BusinessBox5/ واتساب مؤسسة صندوق الأعمال لحجز تقيم ديسك https://t.co/fMJWGDSNyD بريد الكتروني Consultingbusbox@gmail.com خصم خاص لكل متابعين بودكاست لسن على تحليل ديسك بقيمة 15% من مؤسسة صندوق الأعمال ------------------------------------------- هذه الحلقة من انتاج مؤسسة #شبكة_لسن للتفاصيل والحجز https://www.lasin.net تويتر https://twitter.com/NetworkLasin انستجرام https://www.instagram.com/networklasin/ فيسبوك https://www.facebook.com/Networklasin/ يوتيوب https://www.youtube.com/@networklasin تيك توك https://www.tiktok.com/@networklasin سناب تشات @Networklasin --------------------------------------------------------------------- الحلقة من إعداد وتقديم / م. حسين الحباب https://instagram.com/hussainalhabbab?igshid=8pwyl3ot0xpe https://twitter.com/hussainalhabbab ------------------------------------- يمكنكم مشاهدة حلقات لسن على اليوتيوب والاستماع لها عبر تطبيقات البودكاست أبل بودكاست قوقل بودكاست وبقية برامج البودكاست الأخرى ومواقع الكتب الصوتية والمكتبات الغنائية على الرابط https://www.lasin.net ---------------------------------------- لا تنسوا 1- الاشتراك بالقناة ليصلكم كل جديد 2- الضغط على زر الإعجاب 3- مشاركتها مع من تحبون 4- كتابة رأيكم بالحلقة أو البودكاست ولتواصل أفضل شاركونا آرائكم على هاشتاق #أصدقاء_بودكاست_لسن وذلك على مواقع التواصل الاجتماعي @networklasin لخدمات التدريب في مجالات التواصل (تحسين نبرات الصوت، الإقناع،،،) ولطلبات التعليق الصوتي يمكنكم التواصل على الايميل info@lasin.net http://www.lasin.net شبكة لَسِن،،، فن التواصل باختصار', 'https://anchor.fm/s/4b64e74/podcast/play/59780229/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2022-9-29%2F293881112-44100-2-dacd8561f4505.m4a',
       5587, '2022-10-29T22:13:52+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded_episode/690565/690565-1667081621957-b6c6eeca0b8f5.jpg', 0
from public.podcasts p
where p.id = 'e9eda82d-8d29-5399-bdb2-294066ca2613'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/4b64e74/podcast/play/59780229/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2022-9-29%2F293881112-44100-2-dacd8561f4505.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'b0b7c4ee-8049-5a4f-a84a-acb946812c47'::uuid, p.id, 'طريقة فورد للحوار مع أي شخص', 'كيف تفتح موضوع مع احد حابب تتكلم معاه وتضمن انه الحوار يفضل مستمر --------------------------------------------------------------------------------------------------------------- الحلقة من إعداد وتقديم / م. حسين الحباب https://instagram.com/hussainalhabbab?igshid=8pwyl3ot0xpe https://twitter.com/hussainalhabbab h.alhabbab@lasin.net تصوير / عبدالرحمن الحباب https://www.instagram.com/dahmi1988/ https://twitter.com/DAHMI1988 --------------------------------------------------------------- يمكنكم مشاهدة الحلقة على اليوتيوب والاستماع لها عبر تطبيقات الـ #بودكاست أبل بودكاست قوقل بودكاست وبقية برامج البودكاست الأخرى ومواقع الكتب الصوتية والمكتبات الغنائية على الرابط http://www.lasin.net ----------------------------------------------------------------- لا تنسوا 1- الاشتراك بالقناة ليصلكم كل جديد 2- الضغط على زر الإعجاب 3- مشاركتها مع من تحبون ولتواصل أفضل شاركونا آرائكم على هاشتاق #أصدقاء_بودكاست_لسن وذلك على مواقع التواصل الاجتماعي @networklasin تويتر https://twitter.com/NetworkLasin انستجرام https://www.instagram.com/networklasin/ فيسبوك https://www.facebook.com/Networklasin/ لخدمات التدريب في مجالات التواصل ولطلبات التعليق الصوتي يمكنكم التواصل على الايميل info@lasin.net شبكة لَسِنْ فن التواصل باختصار http://www.lasin.net', 'https://anchor.fm/s/4b64e74/podcast/play/58609199/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2022-9-5%2Fad42f8cd-1dad-5c9d-21ab-07bb16016fc5.mp3',
       533, '2022-10-05T14:41:21+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded_episode/690565/690565-1665002386912-6b28b90829387.jpg', 0
from public.podcasts p
where p.id = 'e9eda82d-8d29-5399-bdb2-294066ca2613'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/4b64e74/podcast/play/58609199/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2022-9-5%2Fad42f8cd-1dad-5c9d-21ab-07bb16016fc5.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '96189ea1-5b21-55d1-8f25-45f262cc6955'::uuid, p.id, 'فن المقاطعة', 'بعض الأشخاص ما يوقف لو بدا يتكلم، فكيف نقدر نقاطعهم؟ الحلقة من إعداد وتقديم / م. حسين الحباب https://instagram.com/hussainalhabbab?igshid=8pwyl3ot0xpe https://twitter.com/hussainalhabbab h.alhabbab@lasin.net تصوير / عبدالرحمن الحباب https://www.instagram.com/dahmi1988/ https://twitter.com/DAHMI1988 --------------------------------------------------------------- يمكنكم مشاهدة الحلقة على اليوتيوب والاستماع لها عبر تطبيقات الـ #بودكاست أبل بودكاست قوقل بودكاست وبقية برامج البودكاست الأخرى ومواقع الكتب الصوتية والمكتبات الغنائية على الرابط http://www.lasin.net ----------------------------------------------------------------- لا تنسوا 1- الاشتراك بالقناة ليصلكم كل جديد 2- الضغط على زر الإعجاب 3- مشاركتها مع من تحبون ولتواصل أفضل شاركونا آرائكم على هاشتاق #أصدقاء_بودكاست_لسن وذلك على مواقع التواصل الاجتماعي @networklasin تويتر https://twitter.com/NetworkLasin انستجرام https://www.instagram.com/networklasin/ فيسبوك https://www.facebook.com/Networklasin/ لخدمات التدريب في مجالات التواصل ولطلبات التعليق الصوتي يمكنكم التواصل على الايميل info@lasin.net شبكة لَسِنْ فن التواصل باختصار http://www.lasin.net', 'https://anchor.fm/s/4b64e74/podcast/play/56815617/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2022-7-29%2Fdbca97a3-8d74-8402-fdf1-5768393ad4c6.mp3',
       361, '2022-08-31T13:08:58+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded_episode/690565/690565-1661803783307-ae9d8a4ad78a8.jpg', 0
from public.podcasts p
where p.id = 'e9eda82d-8d29-5399-bdb2-294066ca2613'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/4b64e74/podcast/play/56815617/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2022-7-29%2Fdbca97a3-8d74-8402-fdf1-5768393ad4c6.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'ab5bbdd1-c1d5-5a87-91bf-bc23e9143e04'::uuid, p.id, 'كيف تحترف لغة الجسد', 'أسرار لغة الجسد كما لم تراها من قبل شاهد وتعلم كيف تتحكم في لغة جسدك - الحلقة من إعداد وتقديم / م. حسين الحباب https://instagram.com/hussainalhabbab?igshid=8pwyl3ot0xpe https://twitter.com/hussainalhabbab h.alhabbab@lasin.net تصوير / عبدالرحمن الحباب https://www.instagram.com/dahmi1988/ https://twitter.com/DAHMI1988 --------------------------------------------------------------- يمكنكم مشاهدة الحلقة على اليوتيوب والاستماع لها عبر تطبيقات الـ #بودكاست أبل بودكاست قوقل بودكاست وبقية برامج البودكاست الأخرى ومواقع الكتب الصوتية والمكتبات الغنائية على الرابط http://www.lasin.net ----------------------------------------------------------------- لا تنسوا 1- الاشتراك بالقناة ليصلكم كل جديد 2- الضغط على زر الإعجاب 3- مشاركتها مع من تحبون ولتواصل أفضل شاركونا آرائكم على هاشتاق #أصدقاء_بودكاست_لسن وذلك على مواقع التواصل الاجتماعي @networklasin تويتر https://twitter.com/NetworkLasin انستجرام https://www.instagram.com/networklasin/ فيسبوك https://www.facebook.com/Networklasin/ لخدمات التدريب في مجالات التواصل ولطلبات التعليق الصوتي يمكنكم التواصل على الايميل info@lasin.net شبكة لَسِنْ فن التواصل باختصار http://www.lasin.net', 'https://anchor.fm/s/4b64e74/podcast/play/55387054/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2022-6-27%2F01218e68-4f68-bd7c-95ae-837798914be8.mp3',
       517, '2022-07-27T14:01:12+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded_episode/690565/690565-1658930454782-13be508f89dd8.jpg', 0
from public.podcasts p
where p.id = 'e9eda82d-8d29-5399-bdb2-294066ca2613'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/4b64e74/podcast/play/55387054/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2022-6-27%2F01218e68-4f68-bd7c-95ae-837798914be8.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'da10663a-91e0-51d7-b5b6-f3ecc0d94039'::uuid, p.id, 'تقييم سترونج لتحديد الميول التخصصية والمهنية', 'نستضيف في هذه الحلقة من حوار بودكاست #لسن عن تقييم سترونج لتحديد الميول التخصصية والمهنية، المهندس عمر العماري: خبره اكثر من ٢٠ سنه كمهندس تخطيط بكبرى الشركات الخدميه بالقطاع الخاص، حاليا يشغل منصب خبير بمركز كفاءة الأداء. هو مدرب معتمد من مركز المدربون المتحدون للتدريب، ومعتمد من مركز اوكتاريوم السعوديه للاستشارات (advance life coach) حسب معايير ال ICF العالميه. مجاز من شركة مايرز آند بريجز الامريكيه في تحليل تقييم strong inventory assessment لمساعدة المستفيدين في تحديد الميول المهنيه والدراسية تويتر https://twitter.com/alammaryomar/ انستجرام https://www.instagram.com/alammaryomar/ يوتيوب https://www.youtube.com/alammaryomar/ بريد الكرتوني alammariomar@gmail.com ------------------------------------------- سنتعرف في هذه الحلقة على: -ليش مهم تعرف ميولك المهنية بدري -كيف تسأل نفسك الاسئلة الصح عشان تعرف ميولك المهنية -تقييم سترونج واهدافه وانواعه -قصص حقيقية من الاخرين -قصتك الشخصية -رسالة للمقبلين للجامعة -رسالة للموظفين الراغبين في تحويل مسار العمل او لمن فقد الشغف في مجال عمله ------------------------------------------- هذه الحلقة من انتاج مؤسسة #شبكة_لسن للتفاصيل والحجز https://www.lasin.net تويتر https://twitter.com/NetworkLasin انستجرام https://www.instagram.com/networklasin/ فيسبوك https://www.facebook.com/Networklasin/ يوتيوب https://www.youtube.com/channel/UCZFUbU4WxV_GhvHwFJ9n0KA وتسجيل صوتي: معتز امبون https://www.instagram.com/mutassem.a/ https://twitter.com/MattyHA92 --------------------------------------------------------------------- الحلقة من إعداد وتقديم / م. حسين الحباب https://instagram.com/hussainalhabbab?igshid=8pwyl3ot0xpe https://twitter.com/hussainalhabbab ------------------------------------- يمكنكم مشاهدة حلقات لسن على اليوتيوب والاستماع لها عبر تطبيقات البودكاست أبل بودكاست قوقل بودكاست وبقية برامج البودكاست الأخرى ومواقع الكتب الصوتية والمكتبات الغنائية على الرابط https://www.lasin.net ---------------------------------------- لا تنسوا 1- الاشتراك بالقناة ليصلكم كل جديد 2- الضغط على زر الإعجاب 3- مشاركتها مع من تحبون 4- كتابة رأيكم بالحلقة أو البودكاست ولتواصل أفضل شاركونا آرائكم على هاشتاق #أصدقاء_بودكاست_لسن وذلك على مواقع التواصل الاجتماعي @networklasin تويتر https://twitter.com/NetworkLasin انستجرام https://www.instagram.com/networklasin/ فيسبوك https://www.facebook.com/Networklasin/ لخدمات التدريب في مجالات التواصل ولطلبات التعليق الصوتي يمكنكم التواصل على الايميل info@lasin.net http://www.lasin.net شبكة لَسِن،،، فن التواصل باختصار', 'https://anchor.fm/s/4b64e74/podcast/play/54218263/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2022-5-30%2F0705908b-bfd1-ba20-00b0-f760c72554f4.mp3',
       5569, '2022-06-30T13:38:43+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded_episode/690565/690565-1656595604442-b55bcd6291f57.jpg', 0
from public.podcasts p
where p.id = 'e9eda82d-8d29-5399-bdb2-294066ca2613'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/4b64e74/podcast/play/54218263/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2022-5-30%2F0705908b-bfd1-ba20-00b0-f760c72554f4.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '8da17dd1-f9f9-56d8-8d73-81fcf396b281'::uuid, p.id, 'أنواع الاتفاقيات', 'هل تعرف انك بتستخدم أنواع من الاتفاقيات كل يوم ؟ شوف الحلقة واتعرف على أكثر أنواع الاتفاقيات استخداماً --------------------------------------------------------------------------------------------------------------- الحلقة من إعداد وتقديم / م. حسين الحباب https://instagram.com/hussainalhabbab?igshid=8pwyl3ot0xpe https://twitter.com/hussainalhabbab h.alhabbab@lasin.net تصوير / عبدالرحمن الحباب https://www.instagram.com/dahmi1988/ https://twitter.com/DAHMI1988 مراجعة قانونية / حمد اليحيى https://instagram.com/hamad_1412 https://twitter.com/hamad_1412 --------------------------------------------------------------- يمكنكم مشاهدة الحلقة على اليوتيوب والاستماع لها عبر تطبيقات الـ #بودكاست أبل بودكاست قوقل بودكاست وبقية برامج البودكاست الأخرى ومواقع الكتب الصوتية والمكتبات الغنائية على الرابط http://www.lasin.net ----------------------------------------------------------------- لا تنسوا 1- الاشتراك بالقناة ليصلكم كل جديد 2- الضغط على زر الإعجاب 3- مشاركتها مع من تحبون ولتواصل أفضل شاركونا آرائكم على هاشتاق #أصدقاء_بودكاست_لسن وذلك على مواقع التواصل الاجتماعي @networklasin تويتر https://twitter.com/NetworkLasin انستجرام https://www.instagram.com/networklasin/ فيسبوك https://www.facebook.com/Networklasin/ لخدمات التدريب في مجالات التواصل ولطلبات التعليق الصوتي يمكنكم التواصل على الايميل info@lasin.net شبكة لَسِنْ فن التواصل باختصار http://www.lasin.net', 'https://anchor.fm/s/4b64e74/podcast/play/52425309/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2022-4-23%2F1a9bde68-da75-5a98-6a63-b5d50e5f3e7c.mp3',
       587, '2022-05-23T14:12:17+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded_episode/690565/690565-1653315131267-dcd0fd4e481e2.jpg', 0
from public.podcasts p
where p.id = 'e9eda82d-8d29-5399-bdb2-294066ca2613'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/4b64e74/podcast/play/52425309/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2022-4-23%2F1a9bde68-da75-5a98-6a63-b5d50e5f3e7c.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '318fbb17-1724-5aba-811b-e65cfeccdc8e'::uuid, p.id, 'الخط العربي مع المهندس سراج علاف', 'نستضيف في هذه الحلقة من بودكاست #لسن عن الخط العربي، المهندس سراج علاف: فنان وخطاط سعودي مجاز في مجال الخط العربي. حاصل على العديد من الاستحقاقات والجوائز ومن أكثر المعلمين شهرة في مجال تعليم الخط العربي ومتخصص في التعليم عن بعد. أحد رواد دمج تقنيات الذكاء الصناعي والخط العربي. مستشار هندسي وطالب دكتوراه في هندسة الحاسبات. تويتر https://twitter.com/sirajallaf/ انستجرام https://www.instagram.com/sirajallaf/ لينكد ان https://www.linkedin.com/in/sirajallaf/ موقع الكرتوني https://sirajallaf.com/ ------------------------------------------- سنتعرف في هذه الحلقة على: الخط العربي ودوره في مهارات التواصل بين العرب ------------------------------------------- هذه الحلقة من انتاج مؤسسة #شبكة_لسن للتفاصيل والحجز https:// www.lasin.net تويتر https://twitter.com/NetworkLasin انستجرام https://www.instagram.com/networklasin/ فيسبوك https://www.facebook.com/Networklasin/ يوتيوب https://www.youtube.com/channel/UCZFUbU4WxV_GhvHwFJ9n0KA تصوير وتسجيل صوتي ومونتاج فيديو: معتز امبون https://www.instagram.com/mutassem.a/ https://twitter.com/MattyHA92 --------------------------------------------------------------------- الحلقة من إعداد وتقديم / م. حسين الحباب https://instagram.com/hussainalhabbab?igshid=8pwyl3ot0xpe https://twitter.com/hussainalhabbab ------------------------------------- يمكنكم مشاهدة حلقات لسن على اليوتيوب والاستماع لها عبر تطبيقات البودكاست أبل بودكاست قوقل بودكاست وبقية برامج البودكاست الأخرى ومواقع الكتب الصوتية والمكتبات الغنائية على الرابط https://www.lasin.net ---------------------------------------- لا تنسوا 1- الاشتراك بالقناة ليصلكم كل جديد 2- الضغط على زر الإعجاب 3- مشاركتها مع من تحبون 4- كتابة رأيكم بالحلقة أو البودكاست ولتواصل أفضل شاركونا آرائكم على هاشتاق #أصدقاء_بودكاست_لسن وذلك على مواقع التواصل الاجتماعي @networklasin تويتر https://twitter.com/NetworkLasin انستجرام https://www.instagram.com/networklasin/ فيسبوك https://www.facebook.com/Networklasin/ لخدمات التدريب في مجالات التواصل ولطلبات التعليق الصوتي يمكنكم التواصل على الايميل info@lasin.net http://www.lasin.net شبكة لَسِن،،، فن التواصل باختصار', 'https://anchor.fm/s/4b64e74/podcast/play/51040892/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2022-4-8%2F45b6c66d-b212-aa9c-93e7-7e2baebcc61d.mp3',
       4723, '2022-04-24T23:55:28+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded_episode400/690565/690565-1650844488597-bff94e7ccc7b8.jpg', 0
from public.podcasts p
where p.id = 'e9eda82d-8d29-5399-bdb2-294066ca2613'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/4b64e74/podcast/play/51040892/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2022-4-8%2F45b6c66d-b212-aa9c-93e7-7e2baebcc61d.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '75337e3c-96c6-5a27-832f-52c33c166e78'::uuid, p.id, 'نموذج GROW', 'هل سمعت عن نموذج Grow أربعة خطوات سريعة تساعد في اتخاذ القرار --------------------------------------------------------------------------------------------------------------- الحلقة من إعداد وتقديم / م. حسين الحباب https://instagram.com/hussainalhabbab?igshid=8pwyl3ot0xpe https://twitter.com/hussainalhabbab h.alhabbab@lasin.net تصوير / عبدالرحمن الحباب https://www.instagram.com/dahmi1988/ https://twitter.com/DAHMI1988 --------------------------------------------------------------- يمكنكم مشاهدة الحلقة على اليوتيوب والاستماع لها عبر تطبيقات الـ #بودكاست أبل بودكاست قوقل بودكاست وبقية برامج البودكاست الأخرى ومواقع الكتب الصوتية والمكتبات الغنائية على الرابط http://www.lasin.net ----------------------------------------------------------------- لا تنسوا 1- الاشتراك بالقناة ليصلكم كل جديد 2- الضغط على زر الإعجاب 3- مشاركتها مع من تحبون ولتواصل أفضل شاركونا آرائكم على هاشتاق #أصدقاء_بودكاست_لسن وذلك على مواقع التواصل الاجتماعي @networklasin تويتر https://twitter.com/NetworkLasin انستجرام https://www.instagram.com/networklasin/ فيسبوك https://www.facebook.com/Networklasin/ لخدمات التدريب في مجالات التواصل ولطلبات التعليق الصوتي يمكنكم التواصل على الايميل info@lasin.net شبكة لَسِنْ فن التواصل باختصار http://www.lasin.net', 'https://anchor.fm/s/4b64e74/podcast/play/49860201/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2022-2-30%2Fbbb6426c-f140-3e19-0909-d50f5c8e998a.mp3',
       470, '2022-03-30T18:51:54+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded_episode/690565/690565-1648666293486-66b02fd370c69.jpg', 0
from public.podcasts p
where p.id = 'e9eda82d-8d29-5399-bdb2-294066ca2613'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/4b64e74/podcast/play/49860201/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2022-2-30%2Fbbb6426c-f140-3e19-0909-d50f5c8e998a.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'a30463c8-d77f-561d-a603-79beea6ea4cc'::uuid, p.id, 'نموذج العمل الشخصي مع أ. عبدالله بن عفيف', 'نستضيف في هذه الحلقة من بودكاست #لسن ، الأستاذ عبدالله بن عفيف: صاحب خبرة تزيد عن العشرين عاما في تقديم الاستشارات التعليمية والتدريب والتيسير وتطوير الأداء المهني وقيادة التغير بعدد ساعات تجاوز الخمسة الاف ساعة. وفي مجال التعليم وتطوير المؤسسات والأفراد ساهم في تطوير وتنفيذ أكثر من 110 مشروع وفي المملكة وفي 14 دولة أخرى هو مستشار في في التميز المؤسسي وفي مقياس PQASSO للجودة ويحمل شهادة مهنية قياس العائد على الاستثار ومؤشرت الأداء المتوازن وفي التوستماسترز هو حاصل على أعلى درجاتها كعريف مميز وأحد أبطال المملكة في الخطابة الارتجالية تويتر https://twitter.com/aafeef?s=11 https://twitter.com/bmyarabic?s=11 تيليجرام https://t.me/bmyarabic ------------------------------------------- سنتعرف في هذه الحلقة على: نموذج العمل الشخصي لتحميل النموذج https://drive.google.com/file/d/1zRCHUJ1j6I_L17GNMgAOrktX1lxoeG3q/view?usp=sharing ------------------------------------------- هذه الحلقة من انتاج مؤسسة #شبكة_لسن للتفاصيل والحجز https://www.lasin.net تويتر https://twitter.com/NetworkLasin انستجرام https://www.instagram.com/networklasin/ فيسبوك https://www.facebook.com/Networklasin/ يوتيوب https://www.youtube.com/channel/UCZFUbU4WxV_GhvHwFJ9n0KA تصوير وتسجيل صوتي : عبدالرحمن الحباب https://www.instagram.com/dahmi1988/ https://twitter.com/DAHMI1988 مونتاج صوتي: معتصم أمبون https://www.instagram.com/mutassem_ambon/ --------------------------------------------------------------------- الحلقة من إعداد وتقديم / م. حسين الحباب https://instagram.com/hussainalhabbab?igshid=8pwyl3ot0xpe https://twitter.com/hussainalhabbab ------------------------------------- يمكنكم مشاهدة حلقات لسن على اليوتيوب والاستماع لها عبر تطبيقات البودكاست أبل بودكاست قوقل بودكاست وبقية برامج البودكاست الأخرى ومواقع الكتب الصوتية والمكتبات الغنائية على الرابط https://www.lasin.net ---------------------------------------- لا تنسوا 1- الاشتراك بالقناة ليصلكم كل جديد 2- الضغط على زر الإعجاب 3- مشاركتها مع من تحبون 4- كتابة رأيكم بالحلقة أو البودكاست ولتواصل أفضل شاركونا آرائكم على هاشتاق #أصدقاء_بودكاست_لسن وذلك على مواقع التواصل الاجتماعي @networklasin تويتر https://twitter.com/NetworkLasin انستجرام https://www.instagram.com/networklasin/ فيسبوك https://www.facebook.com/Networklasin/ لخدمات التدريب في مجالات التواصل ولطلبات التعليق الصوتي يمكنكم التواصل على الايميل info@lasin.net http://www.lasin.net شبكة لَسِن،،، فن التواصل باختصار', 'https://anchor.fm/s/4b64e74/podcast/play/48323503/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2022-1-28%2Fa0c28c20-cf6c-2a21-72a0-9a8660234717.mp3',
       5154, '2022-02-28T11:35:48+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded_episode400/690565/690565-1646048031200-2feda63fc1acb.jpg', 0
from public.podcasts p
where p.id = 'e9eda82d-8d29-5399-bdb2-294066ca2613'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/4b64e74/podcast/play/48323503/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2022-1-28%2Fa0c28c20-cf6c-2a21-72a0-9a8660234717.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '36c018f7-ec6a-5a09-9cce-d612952aa0fe'::uuid, p.id, '7 أسرار للفكاهة', 'هل تعلم بأن الفكاهة علم يمكنك تعلم أساسياته شاهد في هذه الحلقة كيف تستطيع إضافة الفكاهة إلى حديثك وإلقائك بكل سهولة --------------------------------------------------------------------------------------------------------------- الحلقة من إعداد وتقديم / م. حسين الحباب https://instagram.com/hussainalhabbab?igshid=8pwyl3ot0xpe https://twitter.com/hussainalhabbab h.alhabbab@lasin.net تصوير / عبدالرحمن الحباب https://www.instagram.com/dahmi1988/ https://twitter.com/DAHMI1988 --------------------------------------------------------------- يمكنكم مشاهدة الحلقة على اليوتيوب والاستماع لها عبر تطبيقات الـ #بودكاست أبل بودكاست قوقل بودكاست وبقية برامج البودكاست الأخرى ومواقع الكتب الصوتية والمكتبات الغنائية على الرابط http://www.lasin.net ----------------------------------------------------------------- لا تنسوا 1- الاشتراك بالقناة ليصلكم كل جديد 2- الضغط على زر الإعجاب 3- مشاركتها مع من تحبون ولتواصل أفضل شاركونا آرائكم على هاشتاق #أصدقاء_بودكاست_لسن وذلك على مواقع التواصل الاجتماعي @networklasin تويتر https://twitter.com/NetworkLasin انستجرام https://www.instagram.com/networklasin/ فيسبوك https://www.facebook.com/Networklasin/ لخدمات التدريب في مجالات التواصل ولطلبات التعليق الصوتي يمكنكم التواصل على الايميل info@lasin.net شبكة لَسِنْ فن التواصل باختصار http://www.lasin.net', 'https://anchor.fm/s/4b64e74/podcast/play/46899173/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2022-0-30%2F1f179863-e50a-47a5-73c6-d5fcb3a9398d.mp3',
       911, '2022-01-30T14:15:35+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded_episode400/690565/690565-1643552066148-ae65d61b1c465.jpg', 0
from public.podcasts p
where p.id = 'e9eda82d-8d29-5399-bdb2-294066ca2613'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/4b64e74/podcast/play/46899173/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2022-0-30%2F1f179863-e50a-47a5-73c6-d5fcb3a9398d.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '5e8f8b53-dc21-5715-a9c6-900795f98556'::uuid, p.id, 'المغالطات المنطقية مع م. عبدالعزيز الحارثي', 'نستضيف في هذه الحلقة من بودكاست لسن ، المهندس عبدالعزيز الحارثي: هو مهندس تخطيط كهربائي صباحاً أما في المساء فهو مدرب في مجال الخطابة، شاعر، كاتب محتوى ومعلق صوتي مقدم بودكاست رمل جمال وبودكاست أتاريك كاتب ومخرج مسرحية يداً بيد التي قدمت على مسرح كورنيش مدينة جدة في ملتقى مكة الثقافي الرابع كما أنه فائز بمسابقة فارس العرب للخطابة على مستوى العالم العربي لعام ٢٠٢٠م والفائز ببطولة المملكة للخطابة العربية لعامي ٢٠٢٠ و ٢٠٢١م تويتر https://twitter.com/azizharthi انستجرام https://www.instagram.com/ezzo18/ --------------------------------------------------------------------------------------------------------------- سنتعرف في هذه الحلقة على: ايش هيا المغالطات المنطقية وايش أنواعها ومتى تستخدم وهل يعتبر استخدامها يصح استخدامها أم لا ------------------------------------------- هذه الحلقة من انتاج مؤسسة شبكة لسن للتفاصيل والحجز https://www.lasin.net تويتر https://twitter.com/NetworkLasin انستجرام https://www.instagram.com/networklasin/ فيسبوك https://www.facebook.com/Networklasin/ يوتيوب https://www.youtube.com/channel/UCZFUbU4WxV_GhvHwFJ9n0KA تصوير وإخراج : هديل حريري https://www.instagram.com/hadeel_hariri/ https://twitter.com/hadeel2u --------------------------------------------------------------------- الحلقة من إعداد وتقديم / م. حسين الحباب https://instagram.com/hussainalhabbab?igshid=8pwyl3ot0xpe https://twitter.com/hussainalhabbab وتعليق صوتي / هديل حريري https://www.instagram.com/hadeel_hariri/ https://twitter.com/hadeel2u ------------------------------------- يمكنكم مشاهدة الحلقة على اليوتيوب والاستماع لها عبر تطبيقات البودكاست أبل بودكاست قوقل بودكاست وبقية برامج البودكاست الأخرى ومواقع الكتب الصوتية والمكتبات الغنائية على الرابط https://www.lasin.net ---------------------------------------- لا تنسوا 1- الاشتراك بالقناة ليصلكم كل جديد 2- الضغط على زر الإعجاب 3- مشاركتها مع من تحبون 4- كتابة رأيكم بالحلقة أو البودكاست ولتواصل أفضل شاركونا آرائكم على هاشتاق #أصدقاء_بودكاست_لسن وذلك على مواقع التواصل الاجتماعي @networklasin تويتر https://twitter.com/NetworkLasin انستجرام https://www.instagram.com/networklasin/ فيسبوك https://www.facebook.com/Networklasin/ لخدمات التدريب في مجالات التواصل ولطلبات التعليق الصوتي يمكنكم التواصل على الايميل info@lasin.net http://www.lasin.net شبكة لَسِن،،، فن التواصل باختصار', 'https://anchor.fm/s/4b64e74/podcast/play/45355381/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2021-11-27%2Fbcefdd43-61a6-1af7-def5-30281c178e3e.mp3',
       2768, '2021-12-27T04:40:28+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded_episode/690565/690565-1640579990983-977ff07bdd562.jpg', 0
from public.podcasts p
where p.id = 'e9eda82d-8d29-5399-bdb2-294066ca2613'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/4b64e74/podcast/play/45355381/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2021-11-27%2Fbcefdd43-61a6-1af7-def5-30281c178e3e.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '542a5abe-c99c-5f55-83f5-b64c7b2d3724'::uuid, p.id, 'هل سمعت عن الاقناع الخفي بأسلوب Priming', 'هل سمعت عن الاقناع الخفي Priming كيف تقدر تطبقه على الآخرين وهل تقدر تطبقه على نفسك --------------------------------------------------------------------------------------------------------------- الحلقة من إعداد وتقديم / م. حسين الحباب https://instagram.com/hussainalhabbab?igshid=8pwyl3ot0xpe https://twitter.com/hussainalhabbab h.alhabbab@lasin.net تصوير / هديل حريري https://www.instagram.com/hadeel_hariri/ https://twitter.com/hadeel2u --------------------------------------------------------------- يمكنكم مشاهدة الحلقة على اليوتيوب والاستماع لها عبر تطبيقات الـ #بودكاست أبل بودكاست قوقل بودكاست وبقية برامج البودكاست الأخرى ومواقع الكتب الصوتية والمكتبات الغنائية على الرابط http://www.lasin.net ----------------------------------------------------------------- لا تنسوا 1- الاشتراك بالقناة ليصلكم كل جديد 2- الضغط على زر الإعجاب 3- مشاركتها مع من تحبون ولتواصل أفضل شاركونا آرائكم على هاشتاق #أصدقاء_بودكاست_لسن وذلك على مواقع التواصل الاجتماعي @networklasin تويتر https://twitter.com/NetworkLasin انستجرام https://www.instagram.com/networklasin/ فيسبوك https://www.facebook.com/Networklasin/ لخدمات التدريب في مجالات التواصل ولطلبات التعليق الصوتي يمكنكم التواصل على الايميل info@lasin.net شبكة لَسِنْ فن التواصل باختصار http://www.lasin.net', 'https://anchor.fm/s/4b64e74/podcast/play/42664048/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2021-10-1%2F6ba57203-80a5-22af-06ed-31745752fc7b.mp3',
       551, '2021-11-01T20:14:15+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded_episode/690565/690565-1635797603281-3ca7ab6642c39.jpg', 0
from public.podcasts p
where p.id = 'e9eda82d-8d29-5399-bdb2-294066ca2613'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/4b64e74/podcast/play/42664048/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2021-10-1%2F6ba57203-80a5-22af-06ed-31745752fc7b.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '2a1ef2c2-e321-5974-9e3d-2708f4652204'::uuid, p.id, 'كيف تقنع باستخدام AIDA', 'هل سمعت عن الاقناع باستخدام أسلوب AIDA أربع خطوات بسيطه ستجعلك سريع في الاقناع --------------------------------------------------------------------------------------------------------------- الحلقة من إعداد وتقديم / م. حسين الحباب https://instagram.com/hussainalhabbab?igshid=8pwyl3ot0xpe https://twitter.com/hussainalhabbab h.alhabbab@lasin.net تصوير / هديل حريري https://www.instagram.com/hadeel_hariri/ https://twitter.com/hadeel2u --------------------------------------------------------------- يمكنكم مشاهدة الحلقة على اليوتيوب والاستماع لها عبر تطبيقات الـ #بودكاست أبل بودكاست قوقل بودكاست وبقية برامج البودكاست الأخرى ومواقع الكتب الصوتية والمكتبات الغنائية على الرابط http://www.lasin.net ----------------------------------------------------------------- لا تنسوا 1- الاشتراك بالقناة ليصلكم كل جديد 2- الضغط على زر الإعجاب 3- مشاركتها مع من تحبون ولتواصل أفضل شاركونا آرائكم على هاشتاق #أصدقاء_بودكاست_لسن وذلك على مواقع التواصل الاجتماعي @networklasin تويتر https://twitter.com/NetworkLasin انستجرام https://www.instagram.com/networklasin/ فيسبوك https://www.facebook.com/Networklasin/ لخدمات التدريب في مجالات التواصل ولطلبات التعليق الصوتي يمكنكم التواصل على الايميل info@lasin.net شبكة لَسِنْ فن التواصل باختصار http://www.lasin.net', 'https://anchor.fm/s/4b64e74/podcast/play/41181279/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2021-9-2%2F58e8ab82-ddbe-ecbc-5eff-317b091a3b73.mp3',
       560, '2021-10-02T16:28:23+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded_episode/690565/690565-1633192009540-8ea22f58aefd4.jpg', 0
from public.podcasts p
where p.id = 'e9eda82d-8d29-5399-bdb2-294066ca2613'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/4b64e74/podcast/play/41181279/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2021-9-2%2F58e8ab82-ddbe-ecbc-5eff-317b091a3b73.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'be898c59-fc67-584e-a0d2-59627f748147'::uuid, p.id, 'مهارات التواصل في بيئة العمل مع عبداللطيف حريري', 'نستضيف في هذه الحلقة من بودكاست لسن ، عبداللطيف حريري: خصائي تطوير اعمال حاصل على البكالريوس في الموارد البشرية من جامعة الملك عبدالعزيز كوتش ممارس بمعايير ال icf شريك مؤسس لطور ذاتك ومسؤول التعليم والتدريب حاصل على شهادة دبلوم في التسويق الرقمي عضو في اندية التوستماسترز منذ سنتين وتقلد عدد من المناصب الادارية باندية لسن والابداع تويتر https://twitter.com/AbdullatifJam انستجرام https://www.instagram.com/abdullatif_hariri/ --------------------------------------------------------------------------------------------------------------- سنتعرف في هذه الحلقة على: اهمية الخطابة في القياده تعريف التواصل في بيئة العمل الفرق بينها وبين التواصل خارج ساعات العمل التواصل الفعال في بيئة العمل واثره أخطاء شائعة في التواصل واثرها الفروقات في التواصل بين (الرئيس والمرؤوس , الزملاء , الرجال والنساء ) كيف نطور تواصلنا في العمل ------------------------------------------- هذه الحلقة من انتاج مؤسسة شبكة لسن للتفاصيل والحجز https://www.lasin.net تويتر https://twitter.com/NetworkLasin انستجرام https://www.instagram.com/networklasin/ فيسبوك https://www.facebook.com/Networklasin/ يوتيوب https://www.youtube.com/channel/UCZFUbU4WxV_GhvHwFJ9n0KA تصوير وإخراج : هديل حريري https://www.instagram.com/hadeel_hariri/ https://twitter.com/hadeel2u --------------------------------------------------------------------- الحلقة من إعداد وتقديم / م. حسين الحباب https://instagram.com/hussainalhabbab?igshid=8pwyl3ot0xpe https://twitter.com/hussainalhabbab وتعليق صوتي / هديل حريري https://www.instagram.com/hadeel_hariri/ https://twitter.com/hadeel2u ------------------------------------- يمكنكم مشاهدة الحلقة على اليوتيوب والاستماع لها عبر تطبيقات البودكاست أبل بودكاست قوقل بودكاست وبقية برامج البودكاست الأخرى ومواقع الكتب الصوتية والمكتبات الغنائية على الرابط https://www.lasin.net ---------------------------------------- لا تنسوا 1- الاشتراك بالقناة ليصلكم كل جديد 2- الضغط على زر الإعجاب 3- مشاركتها مع من تحبون 4- كتابة رأيكم بالحلقة أو البودكاست ولتواصل أفضل شاركونا آرائكم على هاشتاق #أصدقاء_بودكاست_لسن وذلك على مواقع التواصل الاجتماعي @networklasin تويتر https://twitter.com/NetworkLasin انستجرام https://www.instagram.com/networklasin/ فيسبوك https://www.facebook.com/Networklasin/ لخدمات التدريب في مجالات التواصل ولطلبات التعليق الصوتي يمكنكم التواصل على الايميل info@lasin.net http://www.lasin.net شبكة لَسِن،،، فن التواصل باختصار', 'https://anchor.fm/s/4b64e74/podcast/play/39611407/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2021-7-31%2Fff3d034c-a844-2a65-33fd-2c39360a2a9e.mp3',
       2989, '2021-08-31T15:47:50+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded_episode400/690565/690565-1630424818991-298c630c0d5bd.jpg', 0
from public.podcasts p
where p.id = 'e9eda82d-8d29-5399-bdb2-294066ca2613'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/4b64e74/podcast/play/39611407/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2021-7-31%2Fff3d034c-a844-2a65-33fd-2c39360a2a9e.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '8d8a9cdd-313e-5a64-88a7-c5df84cc90af'::uuid, p.id, 'أهمية الخطابة في القيادة', 'نستضيف في هذه الحلقة من بودكاست لسن ، المهندس حاتم قانديه: وهو حاصل على درجة الماجستير في الهندسة الكهربائية من جامعة الملك عبدالعزيز بجدة .. وهو مهندس تدرج في السلم المهني ليصل إلى مستويات قيادية كبيرة بالشركة التي يعمل بها حالياً. ومؤسس نادي الطاقة للتوستماسترز بجدة وعضو في أندية التوستماسترز للخطابة والقيادة منذ عام 2014م م. حاتم قانديه تويتر https://twitter.com/HatimGandayh انستجرام https://www.instagram.com/hatim_gandayh/ --------------------------------------------------------------------------------------------------------------- سنتعرف في هذه الحلقة على: اهمية الخطابة في القياده دور مهارات الالقاء في العمل دورها في الترقيه اهمية الارتجال للموظف كيفية مهارة التقييم للمدراء كلمة اخيره لكل موظف سيبدأ مسيرته العمليه وكلمه لمن قطع شوط في مسيرته العمليه وحابب يرتقي بوظيفته ------------------------------------------- هذه الحلقة من انتاج مؤسسة شبكة لسن للتفاصيل والحجز https://www.lasin.net تويتر https://twitter.com/NetworkLasin انستجرام https://www.instagram.com/networklasin/ فيسبوك https://www.facebook.com/Networklasin/ يوتيوب https://www.youtube.com/channel/UCZFUbU4WxV_GhvHwFJ9n0KA تصوير وإخراج : هديل حريري https://www.instagram.com/hadeel_hariri/ https://twitter.com/hadeel2u --------------------------------------------------------------------- الحلقة من إعداد وتقديم / م. حسين الحباب https://instagram.com/hussainalhabbab?igshid=8pwyl3ot0xpe https://twitter.com/hussainalhabbab وتعليق صوتي / عبدالعزيز الحارثي https://www.instagram.com/ezzo18 https://twitter.com/azizharthi ------------------------------------- يمكنكم مشاهدة الحلقة على اليوتيوب والاستماع لها عبر تطبيقات البودكاست أبل بودكاست قوقل بودكاست وبقية برامج البودكاست الأخرى ومواقع الكتب الصوتية والمكتبات الغنائية على الرابط https://www.lasin.net ---------------------------------------- لا تنسوا 1- الاشتراك بالقناة ليصلكم كل جديد 2- الضغط على زر الإعجاب 3- مشاركتها مع من تحبون 4- كتابة رأيكم بالحلقة أو البودكاست ولتواصل أفضل شاركونا آرائكم على هاشتاق #أصدقاء_بودكاست_لسن وذلك على مواقع التواصل الاجتماعي @networklasin تويتر https://twitter.com/NetworkLasin انستجرام https://www.instagram.com/networklasin/ فيسبوك https://www.facebook.com/Networklasin/ لخدمات التدريب في مجالات التواصل ولطلبات التعليق الصوتي يمكنكم التواصل على الايميل info@lasin.net http://www.lasin.net شبكة لَسِن،،، فن التواصل باختصار', 'https://anchor.fm/s/4b64e74/podcast/play/37800586/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2021-6-25%2Fc12b3563-cf4b-0db4-77bc-bf5b4bce4e9a.mp3',
       3005, '2021-07-25T15:47:04+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded_episode400/690565/690565-1627228028872-163781d2f8831.jpg', 0
from public.podcasts p
where p.id = 'e9eda82d-8d29-5399-bdb2-294066ca2613'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/4b64e74/podcast/play/37800586/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2021-6-25%2Fc12b3563-cf4b-0db4-77bc-bf5b4bce4e9a.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'f845dc14-7ec3-5cea-a403-d72236aa1542'::uuid, p.id, 'كيف تجتاز المقابلة الشخصية', 'اجتياز المقابلة الشخصية لوظيفة جديدة تعتبر مهمة صعبة ولكن بودكاست لسن سيكشف لكم أشهر الأسئلة والأجوبة النموذجية لها --------------------------------------------------------------------------------------------------------------- الحلقة من إعداد وتقديم / م. حسين الحباب https://instagram.com/hussainalhabbab?igshid=8pwyl3ot0xpe https://twitter.com/hussainalhabbab h.alhabbab@lasin.net تصوير / هديل حريري https://www.instagram.com/hadeel_hariri/ https://twitter.com/hadeel2u --------------------------------------------------------------- يمكنكم مشاهدة الحلقة على اليوتيوب والاستماع لها عبر تطبيقات الـ #بودكاست أبل بودكاست قوقل بودكاست وبقية برامج البودكاست الأخرى ومواقع الكتب الصوتية والمكتبات الغنائية على الرابط http://www.lasin.net ----------------------------------------------------------------- لا تنسوا 1- الاشتراك بالقناة ليصلكم كل جديد 2- الضغط على زر الإعجاب 3- مشاركتها مع من تحبون ولتواصل أفضل شاركونا آرائكم على هاشتاق #أصدقاء_بودكاست_لسن وذلك على مواقع التواصل الاجتماعي @networklasin تويتر https://twitter.com/NetworkLasin انستجرام https://www.instagram.com/networklasin/ فيسبوك https://www.facebook.com/Networklasin/ لخدمات التدريب في مجالات التواصل ولطلبات التعليق الصوتي يمكنكم التواصل على الايميل info@lasin.net شبكة لَسِنْ فن التواصل باختصار http://www.lasin.net', 'https://anchor.fm/s/4b64e74/podcast/play/35802035/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2021-5-19%2F47dad280-a6f7-618d-e8cc-586ee7819a48.mp3',
       640, '2021-06-19T17:20:34+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded_episode/690565/690565-1624123242596-6f961e91bb80d.jpg', 0
from public.podcasts p
where p.id = 'e9eda82d-8d29-5399-bdb2-294066ca2613'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/4b64e74/podcast/play/35802035/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2021-5-19%2F47dad280-a6f7-618d-e8cc-586ee7819a48.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'b6b53363-c985-5ec1-b68a-a842b5a66812'::uuid, p.id, 'كيف تكتب سيرة ذاتية مميزة', 'كتابة سيرة ذاتية متميزة بعد عام 2020 تختلف عما سبق سنجلس على كرسي المدير ونفحص السيرة الذاتية من نظارته خطوة بخطوة --------------------------------------------------------------------------------------- مصادر ومراجع: 4 Keys to a KILLER RESUME 2020 (with Examples): Make your resume STAND-OUT with modern resume tips https://www.youtube.com/watch?v=TDjM-3s4UfA&ab_channel=BadassCareers How To Make Your Resume Stand Out In 2020 https://www.youtube.com/watch?v=BG54YI0AMsM&ab_channel=DanLok 5 Resume Mistakes You Need to Avoid https://www.youtube.com/watch?v=9tdyZWbGWO0&ab_channel=ThomasFrank How to write a CV in 2020 [Get noticed by employers] https://www.youtube.com/watch?v=_fP43gcBywU&ab_channel=StandOutCV --------------------------------------------------------------------------------------------------------------- الحلقة من إعداد وتقديم / م. حسين الحباب https://instagram.com/hussainalhabbab?igshid=8pwyl3ot0xpe https://twitter.com/hussainalhabbab h.alhabbab@lasin.net تصوير / هديل حريري https://www.instagram.com/hadeel_hariri/ https://twitter.com/hadeel2u --------------------------------------------------------------- يمكنكم مشاهدة الحلقة على اليوتيوب والاستماع لها عبر تطبيقات الـ #بودكاست أبل بودكاست قوقل بودكاست وبقية برامج البودكاست الأخرى ومواقع الكتب الصوتية والمكتبات الغنائية على الرابط http://www.lasin.net ----------------------------------------------------------------- لا تنسوا 1- الاشتراك بالقناة ليصلكم كل جديد 2- الضغط على زر الإعجاب 3- مشاركتها مع من تحبون ولتواصل أفضل شاركونا آرائكم على هاشتاق #أصدقاء_بودكاست_لسن وذلك على مواقع التواصل الاجتماعي @networklasin تويتر https://twitter.com/NetworkLasin انستجرام https://www.instagram.com/networklasin/ فيسبوك https://www.facebook.com/Networklasin/ لخدمات التدريب في مجالات التواصل ولطلبات التعليق الصوتي يمكنكم التواصل على الايميل info@lasin.net شبكة لَسِنْ فن التواصل باختصار http://www.lasin.net', 'https://anchor.fm/s/4b64e74/podcast/play/33761933/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2021-4-18%2F1d4e9cd9-991b-c884-e637-031e689d35a6.mp3',
       543, '2021-05-18T18:58:32+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded_episode/690565/690565-1621364320446-a361143973347.jpg', 0
from public.podcasts p
where p.id = 'e9eda82d-8d29-5399-bdb2-294066ca2613'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/4b64e74/podcast/play/33761933/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2021-4-18%2F1d4e9cd9-991b-c884-e637-031e689d35a6.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '76aeb5a6-a996-59df-87fb-11047db698d9'::uuid, p.id, 'مفهوم الإرشاد مع الدكتور عبدالرحمن حريري', 'نستضيف في هذه الحلقة من بودكاست لسن ، الدكتور عبدالرحمن حريري: وهو حاصل على درجة الماجستير في تميز الأعمال والدكتوراة في الابتكار .. وهو المؤسس لمنصة منتِرني للإرشاد. ومؤسس موقع Startup45.com لتعليم أسس ريادة الأعمال من خلال كورسات ومصادر أون لاين مؤلف كتاب استكشاف الأفكار في الشركة الناشئة. ومؤسس الأكاديمية التعليمية لتعليم البحث العلمي وهي أحد أهم المراجع العربية الرقمية لتعلم البحث العلمي. سنتعرف في هذه الحلقة على: ماذا تعني كلمة منتور من يحتاج يراجع منتور ما هي مؤهلات المنتور الفرق بين المنتور والكوتش والمستشار ما هي طريقة الجلسات وما هي الية المتابعه وهل هناك حدود للخصوصية وأخيرا كيف تجد منتور في التخصص المطلوب ------------------------------------------- هذه الحلقة برعاية تطبيق منترني وهي منصة إلكترونيه تفاعلية تهدف إلى تكوين روابط بين المنتور الخبراء في مجالاتهم والأشخاص المحتاجين للارشاد بشكل مجاني. يمكنكم الدخول إلى المنصة عبر موقعهم الإلكتروني https://mntrni.com/ التطبيق متوفر في متاجر أجهزة أبل وأندرويد. متجر أبل https://apps.apple.com/sa/app/%D9%85%D9%86%D8%AA%D8%B1%D9%86%D9%8A-%D8%A7%D9%84%D8%A5%D8%B1%D8%B4%D8%A7%D8%AF-%D8%A7%D9%84%D8%B0%D9%8A-%D8%AA%D8%AD%D8%AA%D8%A7%D8%AC%D9%87-%D9%84%D8%AA%D9%86%D8%AC%D8%AD/id1224160553 متجر قوقل أندرويد https://play.google.com/store/apps/details?id=com.mntrni ويمكن متابعتهم على مواقع التواصل الاجتماعي تويتر https://twitter.com/mntrniapp/media انستجرام https://www.instagram.com/mntrniapp/ فيسبوك https://www.facebook.com/mntrniapp لينكدن https://www.linkedin.com/company/mntrniapp -------------------------------------------- هذه الحلقة من انتاج مؤسسة شبكة لسن للتفاصيل والحجز https://www.lasin.net تويتر https://twitter.com/NetworkLasin انستجرام https://www.instagram.com/networklasin/ فيسبوك https://www.facebook.com/Networklasin/ يوتيوب https://www.youtube.com/channel/UCZFUbU4WxV_GhvHwFJ9n0KA تصوير وإخراج : هديل حريري https://www.instagram.com/hadeel_hariri/ https://twitter.com/hadeel2u --------------------------------------------------------------------- الحلقة من إعداد وتقديم / م. حسين الحباب https://instagram.com/hussainalhabbab?igshid=8pwyl3ot0xpe https://twitter.com/hussainalhabbab وتعليق صوتي / هديل حريري https://www.instagram.com/hadeel_hariri/ https://twitter.com/hadeel2u ------------------------------------- يمكنكم مشاهدة الحلقة على اليوتيوب والاستماع لها عبر تطبيقات البودكاست أبل بودكاست قوقل بودكاست وبقية برامج البودكاست الأخرى ومواقع الكتب الصوتية والمكتبات الغنائية على الرابط http://www.lasin.net ---------------------------------------- لا تنسوا 1- الاشتراك بالقناة ليصلكم كل جديد 2- الضغط على زر الإعجاب 3- مشاركتها مع من تحبون ولتواصل أفضل شاركونا آرائكم على هاشتاق #أصدقاء_بودكاست_لسن وذلك على مواقع التواصل الاجتماعي @networklasin تويتر https://twitter.com/NetworkLasin انستجرام https://www.instagram.com/networklasin/ فيسبوك https://www.facebook.com/Networklasin/ لخدمات التدريب في مجالات التواصل ولطلبات التعليق الصوتي يمكنكم التواصل على الايميل info@lasin.net http://Lasin.net شبكة لَسِنْ فن التواصل باختصار', 'https://anchor.fm/s/4b64e74/podcast/play/31625518/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2021-3-17%2Ffd432b1a-3543-341c-03a7-45ae39e9f5f0.mp3',
       1428, '2021-04-17T16:18:24+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded_episode/690565/690565-1618676312960-cd6d9cbcbfd6f.jpg', 0
from public.podcasts p
where p.id = 'e9eda82d-8d29-5399-bdb2-294066ca2613'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/4b64e74/podcast/play/31625518/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2021-3-17%2Ffd432b1a-3543-341c-03a7-45ae39e9f5f0.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'aac322c0-4e32-5d47-9bf9-9d0d463435d2'::uuid, p.id, 'كيف تقول لا من غير ما تقول لا', 'قد يصعب علينا أحياناً قول كلمة لأ في هذه الحلقة سنتطرق إلى 6 طرق للرفض من دون قول كلمة لأ كما سنتعرف على الأسباب التي تجعلنا لا نستطيع الرفض --------------------------------------------------------------------------------------- الحلقة من إعداد وتقديم / م. حسين الحباب https://instagram.com/hussainalhabbab?igshid=8pwyl3ot0xpe https://twitter.com/hussainalhabbab h.alhabbab@lasin.net تصوير / هديل حريري https://www.instagram.com/hadeel_hariri/ https://twitter.com/hadeel2u ------------------------------------- يمكنكم مشاهدة الحلقة على اليوتيوب https://youtu.be/DHEVSvWyzNM والاستماع لها عبر تطبيقات الـ #بودكاست أبل بودكاست https://podcasts.apple.com/us/podcast/%D9%83%D9%8A%D9%81-%D8%AA%D9%82%D9%88%D9%84-%D9%84%D8%A7-%D9%85%D9%86-%D8%BA%D9%8A%D8%B1-%D9%85%D8%A7-%D8%AA%D9%82%D9%88%D9%84-%D9%84%D8%A7/id1402080331?i=1000511762327 قوقل بودكاست https://podcasts.google.com/feed/aHR0cHM6Ly9hbmNob3IuZm0vcy80YjY0ZTc0L3BvZGNhc3QvcnNz/episode/NzVkYTRhMGMtZjVmMC00YjcyLTk5NzMtZjAyYjk5ODNiYmYy?sa=X&ved=0CAUQkfYCahcKEwiA0IWqua_vAhUAAAAAHQAAAAAQAg وبقية برامج البودكاست الأخرى ومواقع الكتب الصوتية والمكتبات الغنائية على الرابط http://www.lasin.net ---------------------------------------- لا تنسوا 1- الاشتراك بالقناة ليصلكم كل جديد 2- الضغط على زر الإعجاب 3- مشاركتها مع من تحبون ولتواصل أفضل شاركونا آرائكم على هاشتاق #أصدقاء_بودكاست_لسن وذلك على مواقع التواصل الاجتماعي @networklasin تويتر https://twitter.com/NetworkLasin انستجرام https://www.instagram.com/networklasin/ فيسبوك https://www.facebook.com/Networklasin/ لخدمات التدريب في مجالات التواصل ولطلبات التعليق الصوتي يمكنكم التواصل على الايميل info@lasin.net شبكة لَسِنْ فن التواصل باختصار http://www.lasin.net', 'https://anchor.fm/s/4b64e74/podcast/play/28072815/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2021-2-5%2Ff0ded52e-9987-1e3d-02a6-d9d4b2e9f47c.mp3',
       592, '2021-03-05T20:38:23+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded_episode/690565/690565-1615099304054-4e93397742a0a.jpg', 0
from public.podcasts p
where p.id = 'e9eda82d-8d29-5399-bdb2-294066ca2613'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/4b64e74/podcast/play/28072815/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2021-2-5%2Ff0ded52e-9987-1e3d-02a6-d9d4b2e9f47c.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '7780cd03-f552-5557-bf24-fa66376d2aaa'::uuid, p.id, 'كيف تكتب بيان العائلة', 'بيان العائلة هو صياغة رؤية ورسالة للعائلة لتجعلهم يعملون كفريق لتحقيق السعادة هذه الحلقة ستعطيكم ستة أساليب تساعدكم في كتابة بيان العائلة الخاص بيكم ------------------------------------------- المراجع التي تم استخدامها في الحلقة https://drive.google.com/file/d/1iwtS4641CV5QL_kbxOiVs0NPGtiW1w4d/view?usp=sharing قائمة الأسئلة المقترحة https://drive.google.com/file/d/1NitOo6idVL73XT3LwkGzHc3qM-e1YRQh/view?usp=sharing --------------------------------------------------------------------------------------- الحلقة من إعداد وتقديم / م. حسين الحباب https://instagram.com/hussainalhabbab?igshid=8pwyl3ot0xpe https://twitter.com/hussainalhabbab h.alhabbab@lasin.net تصوير / هديل حريري https://www.instagram.com/hadeel_hariri/ https://twitter.com/hadeel2u ------------------------------------- يمكنكم مشاهدة الحلقة على اليوتيوب https://youtu.be/4zktIIlLoO0 والاستماع لها عبر تطبيقات الـ #بودكاست أبل بودكاست قوقل بودكاست وبقية برامج البودكاست الأخرى ومواقع الكتب الصوتية والمكتبات الغنائية على الرابط http://www.lasin.net ---------------------------------------- لا تنسوا 1- الاشتراك بالقناة ليصلكم كل جديد 2- الضغط على زر الإعجاب 3- مشاركتها مع من تحبون ولتواصل أفضل شاركونا آرائكم على هاشتاق #أصدقاء_بودكاست_لسن وذلك على مواقع التواصل الاجتماعي @networklasin تويتر https://twitter.com/NetworkLasin انستجرام https://www.instagram.com/networklasin/ فيسبوك https://www.facebook.com/Networklasin/ لخدمات التدريب في مجالات التواصل ولطلبات التعليق الصوتي يمكنكم التواصل على الايميل info@lasin.net شبكة لَسِنْ فن التواصل باختصار http://www.lasin.net', 'https://anchor.fm/s/4b64e74/podcast/play/25296012/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2021-0-16%2F8b188f2b-93c3-b7e0-6295-f4ce1ec23cd1.mp3',
       928, '2021-01-24T22:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded_episode/690565/690565-1610834970611-b0e970e0539ab.jpg', 0
from public.podcasts p
where p.id = 'e9eda82d-8d29-5399-bdb2-294066ca2613'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/4b64e74/podcast/play/25296012/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2021-0-16%2F8b188f2b-93c3-b7e0-6295-f4ce1ec23cd1.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '53b74d72-4398-518a-8ac8-a7b306ee9ff3'::uuid, p.id, 'كيف تحسن نبرات صوتك', 'كيف تحسن نبرات صوتك هذه الحلقة حتعطيك سبعة أساليب تساعدك تغير نبرات صوتك للأفضل ------------------------------------------- المراجع التي تم استخدامها في الحلقة تجارب شخصية --------------------------------------------------------------------------------------- الحلقة من إعداد وتقديم / م. حسين الحباب https://instagram.com/hussainalhabbab?igshid=8pwyl3ot0xpe https://twitter.com/hussainalhabbab h.alhabbab@lasin.net تصوير / هديل حريري https://www.instagram.com/hadeel_hariri/ https://twitter.com/hadeel2u ------------------------------------- يمكنكم مشاهدة الحلقة على اليوتيوب https://youtu.be/LkiaHL2xaGQ والاستماع لها عبر تطبيقات الـ #بودكاست أبل بودكاست https://podcasts.apple.com/sa/podcast/%D9%84%D8%B3%D9%86/id1402080331#episodeGuid=a41ea949-17ab-44ca-aba6-b110815c5ed3 قوقل بودكاست https://podcasts.google.com/?feed=aHR0cHM6Ly9hbmNob3IuZm0vcy80YjY0ZTc0L3BvZGNhc3QvcnNz&ep=14&episode=YTQxZWE5NDktMTdhYi00NGNhLWFiYTYtYjExMDgxNWM1ZWQz وبقية برامج البودكاست الأخرى ومواقع الكتب الصوتية والمكتبات الغنائية على الرابط http://www.lasin.net ---------------------------------------- لا تنسوا 1- الاشتراك بالقناة ليصلكم كل جديد 2- الضغط على زر الإعجاب 3- مشاركتها مع من تحبون ولتواصل أفضل شاركونا آرائكم على هاشتاق #أصدقاء_بودكاست_لسن وذلك على مواقع التواصل الاجتماعي @networklasin تويتر https://twitter.com/NetworkLasin انستجرام https://www.instagram.com/networklasin/ فيسبوك https://www.facebook.com/Networklasin/ لخدمات التدريب في مجالات التواصل ولطلبات التعليق الصوتي يمكنكم التواصل على الايميل info@lasin.net شبكة لَسِنْ فن التواصل باختصار http://www.lasin.net', 'https://anchor.fm/s/4b64e74/podcast/play/20296712/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2020-8-28%2F7c56624f-d76b-2358-1e01-6676c9ad1617.mp3',
       490, '2020-09-28T18:08:29+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded_episode/690565/690565-1601316517921-f2eadf73173c2.jpg', 0
from public.podcasts p
where p.id = 'e9eda82d-8d29-5399-bdb2-294066ca2613'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/4b64e74/podcast/play/20296712/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2020-8-28%2F7c56624f-d76b-2358-1e01-6676c9ad1617.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '92d4d089-c346-5db6-b86a-1ed81958242b'::uuid, p.id, 'كيف تقنع أي شخص وتأخذ ما تريد', 'الاقناع يحتاج أسلوب وهذه الحلقة حتعطيك سبعة أساليب تساعدك تقنع أي شخص وتاخد اللي تبغاه وهي كالتالي: التكرار المقارنة الاستفهام التشبيه الأرقام والمعلومات الحوار الثنائي كلمات التحكم ------------------------------------------- المراجع التي تم استخدامها في الحلقة https://drive.google.com/open?id=1G61UlkL9HqWWGzQ40eNfitQhh8JLIwlw --------------------------------------------------------------------------------------- الحلقة من إعداد وتقديم / م. حسين الحباب https://instagram.com/hussainalhabbab?igshid=8pwyl3ot0xpe https://twitter.com/hussainalhabbab h.alhabbab@lasin.net تصوير / هديل حريري https://www.instagram.com/hadeel_hariri/ https://twitter.com/hadeel2u ------------------------------------- يمكنكم مشاهدة الحلقة على اليوتيوب https://youtu.be/Z_ypon0GFqk والاستماع لها عبر تطبيقات الـ #بودكاست أبل بودكاست https://podcasts.apple.com/sa/podcast/%D9%84%D8%B3%D9%86/id1402080331#episodeGuid=5b895206-60b8-4de3-b601-6cac2c31155d قوقل بودكاست https://podcasts.google.com/?feed=aHR0cHM6Ly9hbmNob3IuZm0vcy80YjY0ZTc0L3BvZGNhc3QvcnNz&ep=14&episode=NWI4OTUyMDYtNjBiOC00ZGUzLWI2MDEtNmNhYzJjMzExNTVk ساوندكلاود https://soundcloud.com/lasinpodcast/qzlv3ev3pusd وبقية برامج البودكاست الأخرى ومواقع الكتب الصوتية والمكتبات الغنائية على الرابط http://www.lasin.net ---------------------------------------- لا تنسوا 1- الاشتراك بالقناة ليصلكم كل جديد 2- الضغط على زر الإعجاب 3- مشاركتها مع من تحبون ولتواصل أفضل شاركونا آرائكم على هاشتاق #أصدقاء_بودكاست_لسن وذلك على مواقع التواصل الاجتماعي @networklasin تويتر https://twitter.com/NetworkLasin انستجرام https://www.instagram.com/networklasin/ فيسبوك https://www.facebook.com/Networklasin/ لخدمات التدريب في مجالات التواصل ولطلبات التعليق الصوتي يمكنكم التواصل على الايميل info@lasin.net شبكة لَسِنْ فن التواصل باختصار http://www.lasin.net', 'https://anchor.fm/s/4b64e74/podcast/play/17986091/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2020-7-13%2F98076626-44100-2-a69d440ae90eb.m4a',
       464, '2020-08-13T13:46:41+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded_episode/690565/690565-1597326409728-392718c3af7a7.jpg', 0
from public.podcasts p
where p.id = 'e9eda82d-8d29-5399-bdb2-294066ca2613'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/4b64e74/podcast/play/17986091/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2020-7-13%2F98076626-44100-2-a69d440ae90eb.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'c84784c7-e29a-5c1f-be01-955a5b716397'::uuid, p.id, 'أربعة أسئلة للسعادة - ايكيجاي', 'ايكيجاي هي فلسفة يابانية تهتم بإيجاد هدفك في الحياة سنتعرف على كيفية إيجاد هدفك في هذه الحياة عن طريق التواصل الداخلي مع الذات والخطوات بالتفصيل المختصر ------------------------------------------- يمكنكم مشاهدة الحلقة على اليوتيوب https://youtu.be/IUO1cpCIhhA والاستماع لها عبر تطبيقات الـ #بودكاست أبل بودكاست https://podcasts.apple.com/sa/podcast/%D9%84%D8%B3%D9%86/id1402080331#episodeGuid=305ec27f-c4aa-4650-ab67-f699688ef1ad قوقل بودكاست https://podcasts.google.com/?feed=aHR0cHM6Ly9hbmNob3IuZm0vcy80YjY0ZTc0L3BvZGNhc3QvcnNz&ep=14 ساوندكلاود https://soundcloud.com/lasinpodcast/e5qtpnosgeko وبقية برامج البودكاست الأخرى ومواقع الكتب الصوتية والمكتبات الغنائية على الرابط http://www.lasin.net المراجع التي تم استخدامها في الحلقة https://drive.google.com/open?id=1PafkfpHaqaFpMjo0-qST76l2Yf4F8STW --------------------------------------------------------------------------------------- الحلقة من إعداد وتقديم / م. حسين الحباب https://instagram.com/hussainalhabbab?igshid=8pwyl3ot0xpe https://twitter.com/hussainalhabbab h.alhabbab@lasin.net تصوير / هديل حريري https://www.instagram.com/hadeel_hariri/ https://twitter.com/hadeel2u ---------------------------------------------------------------------------------------- لا تنسوا 1- الاشتراك بالقناة ليصلكم كل جديد 2- الضغط على زر الإعجاب 3- مشاركتها مع من تحبون ولتواصل أفضل شاركونا آرائكم على هاشتاق #أصدقاء_بودكاست_لسن وذلك على مواقع التواصل الاجتماعي @networklasin تويتر https://twitter.com/NetworkLasin انستجرام https://www.instagram.com/networklasin/ فيسبوك https://www.facebook.com/Networklasin/ لخدمات التدريب في مجالات التواصل ولطلبات التعليق الصوتي يمكنكم التواصل على الايميل info@lasin.net شبكة لَسِنْ فن التواصل باختصار http://www.lasin.net', 'https://anchor.fm/s/4b64e74/podcast/play/15820877/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-5-28%2F85940137-48000-1-63415a6d4c256.mp3',
       680, '2020-06-28T08:26:54+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded_episode/690565/690565-1593601187438-c02b2b3ea1874.jpg', 0
from public.podcasts p
where p.id = 'e9eda82d-8d29-5399-bdb2-294066ca2613'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/4b64e74/podcast/play/15820877/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-5-28%2F85940137-48000-1-63415a6d4c256.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'ebbbd9bc-ae3f-5a55-818b-4faa1f3958c3'::uuid, p.id, 'أسرار ستجعل رسائلك النصية و الفورية أسطورية', 'رسائلك على الواتساب ومواقع التواصل الاجتماعي والـ SMS ستتطور بعد مشاهدة هذه الحلقة. سنتطرق إلى احصائيات هامة عن الرسائل النصية والفورية وأبرز مميزاتها وعيوبها وكيف نتخلص من هذه العيوب لنصل إلى تواصل مكتوب متطور ------------------------------------------- المراجع التي تم استخدامها في الحلقة https://drive.google.com/open?id=1R5gkykPzYLEy20Ci-R8T2YHhqy8qDipn --------------------------------------------------------------------------------------- الحلقة من إعداد وتقديم / م. حسين الحباب https://instagram.com/hussainalhabbab?igshid=8pwyl3ot0xpe https://twitter.com/hussainalhabbab h.alhabbab@lasin.net تصوير / هديل حريري https://www.instagram.com/hadeel_hariri/ https://twitter.com/hadeel2u ------------------------------------- يمكنكم مشاهدة الحلقة على اليوتيوب https://youtu.be/KsqrNQ53f1I والاستماع لها عبر تطبيقات الـ #بودكاست أبل بودكاست https://podcasts.apple.com/sa/podcast/%D9%84%D8%B3%D9%86/id1402080331#episodeGuid=9ca99d96-d45c-48d0-972e-96232e72ba54 قوقل بودكاست https://podcasts.google.com/?feed=aHR0cHM6Ly9hbmNob3IuZm0vcy80YjY0ZTc0L3BvZGNhc3QvcnNz&ep=14&episode=OWNhOTlkOTYtZDQ1Yy00OGQwLTk3MmUtOTYyMzJlNzJiYTU0 ساوندكلاود https://soundcloud.com/lasinpodcast/5uoiaxd56ot6 وبقية برامج البودكاست الأخرى ومواقع الكتب الصوتية والمكتبات الغنائية على الرابط www.lasin.net ---------------------------------------- لا تنسوا 1- الاشتراك بالقناة ليصلكم كل جديد 2- الضغط على زر الإعجاب 3- مشاركتها مع من تحبون ولتواصل أفضل شاركونا آرائكم على هاشتاق #أصدقاء_بودكاست_لسن وذلك على مواقع التواصل الاجتماعي @networklasin تويتر https://twitter.com/NetworkLasin انستجرام https://www.instagram.com/networklasin/ فيسبوك https://www.facebook.com/Networklasin/ لخدمات التدريب في مجالات التواصل ولطلبات التعليق الصوتي يمكنكم التواصل على الايميل info@lasin.net شبكة لَسِنْ فن التواصل باختصار www.lasin.net', 'https://anchor.fm/s/4b64e74/podcast/play/13916458/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-4-18%2F74280741-48000-1-4ae202efa45da.mp3',
       862, '2020-05-18T09:41:44+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded_episode/690565/690565-1589794912724-be6a65bad2404.jpg', 0
from public.podcasts p
where p.id = 'e9eda82d-8d29-5399-bdb2-294066ca2613'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/4b64e74/podcast/play/13916458/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-4-18%2F74280741-48000-1-4ae202efa45da.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'f909615b-6af5-559d-b8df-fb1d68cf84ae'::uuid, p.id, 'هل يمكن لعشرة دقائق أن تغير اجتماعك ( الحضوري و المرئي ) للأبد ؟', 'حابب تكون أرهب واحد يدير اجتماعات؟ ستة أسباب لو عرفتها الآن ستجعلك ملك الاجتماعات القادمه وعشرة نصائح ستجعل اجتماعك المرئي أفضل من الاجتماع الحضوري ------------------------------------------- الكتب والمراجع التي تم استخدامها في الحلقة https://drive.google.com/open?id=1nvCcZ4sPpH5CRnHsE_sO3YeBM1PsSS7X --------------------------------------------------------------------------------------- الحلقة من إعداد وتقديم / م. حسين الحباب https://instagram.com/hussainalhabbab?igshid=8pwyl3ot0xpe https://twitter.com/hussainalhabbab h.alhabbab@lasin.net تصوير / جسار الحباب ------------------------------------- يمكنكم مشاهدة الحلقة على اليوتيوب https://youtu.be/6ICeIfuL8Xw والاستماع لها عبر تطبيقات البودكاست أبل بودكاست https://podcasts.apple.com/sa/podcast/%D9%84%D8%B3%D9%86/id1402080331#episodeGuid=33d03f31-568d-4fb2-a565-7efeb96a2992 قوقل بودكاست https://podcasts.google.com/?feed=aHR0cHM6Ly9hbmNob3IuZm0vcy80YjY0ZTc0L3BvZGNhc3QvcnNz&ep=14&episode=MzNkMDNmMzEtNTY4ZC00ZmIyLWE1NjUtN2VmZWI5NmEyOTky ساوندكلاود https://soundcloud.com/lasinpodcast/aiokekmgeau4 وبقية برامج البودكاست الأخرى ومواقع الكتب الصوتية والمكتبات الغنائية على الرابط www.lasin.net ---------------------------------------- لا تنسوا 1- الاشتراك بالقناة ليصلكم كل جديد 2- الضغط على زر الإعجاب 3- مشاركتها مع من تحبون ولتواصل أفضل شاركونا آرائكم على هاشتاق #أصدقاء_بودكاست_لسن وذلك على مواقع التواصل الاجتماعي @networklasin تويتر https://twitter.com/NetworkLasin انستجرام https://www.instagram.com/networklasin/ فيسبوك https://www.facebook.com/Networklasin/ لخدمات التدريب في مجالات التواصل ولطلبات التعليق الصوتي يمكنكم التواصل على الايميل info@lasin.net www.lasin.net شبكة لَسِنْ فن التواصل باختصار', 'https://anchor.fm/s/4b64e74/podcast/play/13004697/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-3-28%2F68256277-48000-1-e5d329f87c4b6.mp3',
       622, '2020-04-28T17:35:48+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded_episode/690565/690565-1588103718048-3d1cbca676037.jpg', 0
from public.podcasts p
where p.id = 'e9eda82d-8d29-5399-bdb2-294066ca2613'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/4b64e74/podcast/play/13004697/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-3-28%2F68256277-48000-1-e5d329f87c4b6.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '9720f3d0-b7d0-5932-a0d6-ce185aa3b0ab'::uuid, p.id, 'كيف تحترف العروض التقديمية مع د. هاشم الزين', 'نستضيف في هذه الحلقة من بودكاست لسن ، الدكتور هاشم الزين وهو رائد أعمال ومقدم عروض تقديمية منذ أكثر من 21 سنة نتعرف في هذه الحلقة على: • تعريفه الخاص بالعروض التقديمية • انواعها إن كان لها أنواع • ما الفرق بينهم • الجمهور المتلقي • هل الجمهور نوع واحد أو أنواع مختلفة • إذا كان الجمهور مختلف فكيف نصل لكل نوع منهم • تفاصيل صغيره توصلنا إننا نكون محترفين في تقديم العروض التقديمية ------------------------------------------- هذه الحلقة برعاية تطبيق اوديو كتاب وهي منصة إلكترونيه تفاعلية تهدف إلى تكوين مكتبة صوتية لأهم الكتب والمقالات و البودكاست في مختلف المجالات. يمكنكم الدخول إلى المنصة عبر موقعهم الإلكتروني http://www.audioketab.Com التطبيق متوفر في متاجر أجهزة أبل وأندرويد. متجر أبل https://apps.apple.com/us/app/audioketab/id1070777171 متجر قوقل أندرويد https://play.google.com/store/apps/details?id=rws.sm3.app ويمكن متابعتهم على مواقع التواصل الاجتماعي تويتر https://twitter.com/AudioKetab?ref_src=twsrc%5Egoogle%7Ctwcamp%5Eserp%7Ctwgr%5Eauthor انستجرام https://www.instagram.com/audioketab/ فيسبوك https://www.facebook.com/AudioKetab-407799662739429/ يوتيوب https://www.youtube.com/channel/UC0vwPfmcT8czY-uKJCkfOwA -------------------------------------------- هذه الحلقة من انتاج فوتوجينيك للتفاصيل والحجز https://www.Photogenicsa.Com انستجرام https://instagram.com/photogenic.r?igshid=1epwtjdxbh0jg يوتيوب https://www.youtube.com/channel/UC5ogTOjuwXPrc0gZBv41Zkg?view_as=subscriber اخراج : وائل اليوبي https://instagram.com/wailalyoubi?igshid=1cpd8pmd1u709 https://twitter.com/wailAlyoubi تصوير: ريان بن عفيف https://instagram.com/ibinafif?igshid=okz88xkk4na9 https://twitter.com/iBinAfif --------------------------------------------------------------------- وكذلك برعاية شركة دار التقنية للخدمات الهندسية http://www.dartec.com.sa/ حساباتهم على مواقع التواصل https://instagram.com/dartec_eng?igshid=j8rcvidqxmrg https://twitter.com/Dartec_Eng حسابات الدكتور هاشم الزين على مواقع التواصل https://instagram.com/dr.hashimalzain?igshid=n32f15fcdjrq https://twitter.com/hashimooto?lang=ar الكتب والمراجع التي ذكرها الدكتور في الحلقة Made to stick https://www.amazon.com/Made-Stick-Ideas-Survive-Others-ebook/dp/B000N2HCKQ/ref=sr_1_1?crid=2TM40AUBHMF6L&keywords=made+to+stick&qid=1585042638&s=digital-text&sprefix=made+to+st%2Cdigital-text%2C258&sr=1-1 the presentation secrets of Steve jobs https://www.amazon.com/Presentation-Secrets-Steve-Jobs-Insanely-ebook/dp/B002Z8IWMS The Toyota Way Fieldbook https://www.amazon.com/Toyota-Way-Fieldbook-Practical-Implementing-ebook/dp/B000SBTWBE/ref=sr_1_5?crid=2Z7AJUME4CQ9K&keywords=toyota+way&qid=1585042713&s=digital-text&sprefix=toyo%2Cdigital-text%2C268&sr=1-5 The Ultimate Hero''s Journey https://www.amazon.com/Ultimate-Heros-Journey-Essential-Stages-ebook/dp/B073XN758R/ref=sr_1_4?keywords=the+hero+journey&qid=1585042823&s=digital-text&sr=1-4 كتب أخرى ينصح بها Purple cow Outliers the story of success The tipping point Little red book of selling Walt Disney King of the world The autobiography of Malcom X Story by Robert McKEE Toastmasters…', 'https://anchor.fm/s/4b64e74/podcast/play/11620079/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-2-27%2F59488716-48000-1-bc52be10210f9.mp3',
       2733, '2020-03-28T13:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded_episode/690565/690565-1585328653823-7885043cdf279.jpg', 0
from public.podcasts p
where p.id = 'e9eda82d-8d29-5399-bdb2-294066ca2613'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/4b64e74/podcast/play/11620079/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-2-27%2F59488716-48000-1-bc52be10210f9.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'a812296a-94e2-54d0-a067-096cfe52dbae'::uuid, p.id, 'ماهو مفهوم الكوتشينج مع الكوتش صالح باخطمه', 'نستضيف في هذه الحلقه الكوتش صالح باخطمه وهو كوتش ممارس لأكثر من 10 سنوات نتعرف في هذه الحلقة عن: مفهوم الكوتشينج الفروقات بين الكوتش والمنتور وغيرها من المسميات الفرق بينهم مم يحتاج لها آلية الجلسات الخصوصية خطورتها شهاداتها واعتماداتها كيفية الحصول على الجلسات ------------------------------------------- هذه الحلقة من انتاج فوتوجينيك https://instagram.com/photogenic.r?igshid=1epwtjdxbh0jg لمزيد من التفاصيل والحجز www.Photogenicsa.Com اخراج : وائل اليوبي https://instagram.com/wailalyoubi?igshid=1cpd8pmd1u709 وكذلك برعاية كافيه بيوند – جده، حي الفيحاء، طريق عبدالله سليمان Beyond Coffee - بيوند كوفي الفيحاء https://maps.app.goo.gl/FfGcSvrCbKqKcf3UA وكذلك برعاية شركة يو بوزيتيف للاستشارات حسابهم على انستجرام https://instagram.com/youpositiveu?igshid=14nqe72l1e50r لمزيد من التفاصيل والحجوزات https://youpositive.co/ar/مجالاتنا/ الحلقة من اعداد وتقديم / م. حسين الحباب https://instagram.com/hussainalhabbab?igshid=8pwyl3ot0xpe وتعليق صوتي / هديل حريري يمكنكم مشاهدة الحلقة على اليوتيوب https://youtu.be/6-MWz7eRp0Y إذا أستفدت من الحلقة فشاركها مع من تحب ولتواصل أفضل شاركونا آرائكم على هاشتاق #أصدقاء_بودكاست_لسن وذلك على مواقع التواصل الإجتماعي فيسبوك و انستجرام و تويتر على @networklasin لخدمات التدريب في مجالات التواصل ولطلبات التعليق الصوتي يمكنكم التواصل على الايميل info@lasin.net www.Lasin.net', 'https://anchor.fm/s/4b64e74/podcast/play/10713209/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-1-29%2F53474466-44100-1-89676419bfa34.mp3',
       2971, '2020-02-29T16:40:09+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded_episode/690565/690565-1582994368050-8067e9504121d.jpg', 0
from public.podcasts p
where p.id = 'e9eda82d-8d29-5399-bdb2-294066ca2613'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/4b64e74/podcast/play/10713209/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-1-29%2F53474466-44100-1-89676419bfa34.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'f1a29e71-5fe4-542f-99af-45e398c7acd3'::uuid, p.id, 'أسرار لغة الجسد', 'أهمية تأثير لغة الجسد على التواصل بين البشر ولمزيد من المعلومات حول هذا الموضوع نقترح لكم الكتب التالية: -What every body is saying is saying by Joe Navarro -The definitive book of body language by Allan & Barbara Pease -Lie detecting 101 by Dr. David Craig -Youtube channel Mark Bowden https://www.youtube.com/user/MarkBowden1 إذا أستفدت من الحلقة فشاركها مع من تحب لتواصل أفضل شاركونا على هاشتاق #أصدقاء_بودكاست_لسن على مواقع التواصل الإجتماعي فيسبوك و انستجرام و تويتر على @networklasin ايميل i nfo@lasin.net www.lasin.net من اعداد وتقديم حسين الحباب هديل حريري', 'https://anchor.fm/s/4b64e74/podcast/play/8733459/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2019-10-30%2F36149447-44100-1-6a622b8bb521e.mp3',
       513, '2019-11-30T20:26:14+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded_episode/690565/690565-1575145582205-fc212e790dbc6.jpg', 0
from public.podcasts p
where p.id = 'e9eda82d-8d29-5399-bdb2-294066ca2613'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/4b64e74/podcast/play/8733459/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2019-10-30%2F36149447-44100-1-6a622b8bb521e.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '2992c0da-2321-57a0-a167-1e37cc0381d9'::uuid, p.id, 'كيف تتحاور مع أي شخص', 'في هذه القصة القصيرة نستعرض أبرز طرق فتح حوار مع أي شخص النقاط كالتالي: اخذ زمام المبادرة كسر الجليد فتح باب النقاش خلي النقاش مستمر النقاش من طرفين تفاعل مع الطرف الاخر اوجد العوامل المشتركه لا تحرج الطرف الاخر إذا أستفدت من الحلقة فشاركها مع من تحب لتواصل أفضل شاركونا على هاشتاق #أصدقاء_بودكاست_لسن على مواقع التواصل الإجتماعي فيسبوك و انستجرام و تويتر على @networklasin ايميل info@lasin.net www.lasin.net', 'https://anchor.fm/s/4b64e74/podcast/play/4874614/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2019-8-26%2F25064078-44100-1-c9ecfb199170f.mp3',
       399, '2019-09-26T21:37:57+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded_episode/690565/690565-1569533885574-becf2c22f2f8d.jpg', 0
from public.podcasts p
where p.id = 'e9eda82d-8d29-5399-bdb2-294066ca2613'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/4b64e74/podcast/play/4874614/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2019-8-26%2F25064078-44100-1-c9ecfb199170f.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'ca38e446-bf54-57f8-8fca-2262882a7666'::uuid, p.id, 'كيف تكسب الأصدقاء وتؤثر في الناس', 'في هذه الحلقة سنستعرض أبرز النقاط التي ذكرها المؤلف ديل كارينجي في كتابه "كيف تكسب الأصدقاء وتؤثر في الناس" بشكل مختصر إذا أستفدت من الحلقة فشاركها مع من تحب لتواصل أفضل تابعونا على مواقع التواصل الإجتماعي فيسبوك و انستجرام و تويتر على @NetworkLasin ايميل info@lasin.net www.lasin.net', 'https://anchor.fm/s/4b64e74/podcast/play/3983048/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2019-6-25%2F19574591-44100-1-b9202ef50d12a.mp3',
       390, '2019-07-25T21:55:02+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded_episode/690565/690565-1564091711292-8db7f482ae89f.jpg', 0
from public.podcasts p
where p.id = 'e9eda82d-8d29-5399-bdb2-294066ca2613'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/4b64e74/podcast/play/3983048/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2019-6-25%2F19574591-44100-1-b9202ef50d12a.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '634968f4-eb16-5172-bc99-cfa77f8085c3'::uuid, p.id, 'كاريزما : أسرار ومفاتيح الشخصية الجذابة', 'هذه الحلقة تلخيص لكتاب جاذبية، سبعة مفاتيح لتطوير المغناطيسية التي تؤدي إلى النجاح (توني اليساندرو) ماذا سنتعلم في هذه الحلقة سوف تتعلم: 1) ما هي الكاريزما 2) كيفية تحديد وتطوير العناصر السبعة للكاريزما 3) لماذا تحتاج الى مهارات استثنائية في التحدث والاستماع لتكون قائدا فعالا لتواصل أفضل تابعونا على مواقع التواصل الإجتماعي فيسبوك و انستجرام و تويتر على @networklasin ايميل info@lasin.net www.lasin.net', 'https://anchor.fm/s/4b64e74/podcast/play/3614364/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2019-5-19%2F17206480-44100-1-c277cee177648.mp3',
       837, '2019-06-19T16:29:31+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded_episode/690565/690565-1560961779461-99970299565ab.jpg', 0
from public.podcasts p
where p.id = 'e9eda82d-8d29-5399-bdb2-294066ca2613'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/4b64e74/podcast/play/3614364/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2019-5-19%2F17206480-44100-1-c277cee177648.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'b390bce5-3994-5468-96ad-f5a79693d1f2'::uuid, p.id, 'كيف تجعل الجميع يرغب في الحديث معك', 'هناك أربعة أنواع رئيسية من المستمعين ومهارات التي يجب أن نعمل على تطويرها لنكون مستمعين نشطين لتواصل أفضل تابعونا على مواقع التواصل الإجتماعي فيسبوك و انستجرام و تويتر على @networklasin ايميل info@lasin.net www.lasin.net', 'https://anchor.fm/s/4b64e74/podcast/play/3137630/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2019-4-4%2F14087848-44100-1-0a16c9441ee05.mp3',
       392, '2019-05-04T16:28:05+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded_episode/690565/690565-1556987293422-b5d760a38bb82.jpg', 0
from public.podcasts p
where p.id = 'e9eda82d-8d29-5399-bdb2-294066ca2613'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/4b64e74/podcast/play/3137630/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2019-4-4%2F14087848-44100-1-0a16c9441ee05.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '7e52f833-e019-5f1b-9391-1ab9c0ea5ed6'::uuid, p.id, 'تحذير - قبل أن تنطق، اكتشف لماذا كلماتنا تهم', 'لَمْ أَكُنْ أُؤَمِّنُ أَنْ لِلكَلِمَةِ قُوَّةٌ إلىَ أَنْ مَرَرْتُ بِأَرْبَعَةِ مَوَاقِفَ غَيَّرَتْ نَظْرَتُي لتواصل أفضل تابعونا على مواقع التواصل الإجتماعي فيسبوك و انستجرام و تويتر على @networklasin ايميل info@lasin.net www.lasin.net', 'https://anchor.fm/s/4b64e74/podcast/play/2326141/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2019-1-8%2F9743260-44100-1-6d36e852b6e96.mp3',
       417, '2019-02-08T22:58:50+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded_episode/690565/690565-1549666738140-4620a44df65b7.jpg', 0
from public.podcasts p
where p.id = 'e9eda82d-8d29-5399-bdb2-294066ca2613'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/4b64e74/podcast/play/2326141/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2019-1-8%2F9743260-44100-1-6d36e852b6e96.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'e692ed30-866b-5a11-aa4e-54a4e0ab94e0'::uuid, p.id, 'لون صوتك مع عادل بارباع', 'في هذه الحلقة سنتناقش مع المذيع و الإعلامي عادل بارباع عن كل ما يتعلق بتطوير القدرات الصوتية. سيستعرض لنا مسيرته في مجال الإلقاء ثم سيتطرق لأنواع الصوت البشري و كيفية تطويره ومن يحتاج الى هذا التطوير لتواصل أفضل مع الإعلامي عادل بارباع, يمكنكم متابعته على حسابات مواقع التواصل الإجتماعي التالية: Twitter: @b6rb3 Instagram: adelbaraba Snapchat: barabbaa لتواصل أفضل, تابعونا على مواقع التواصل الإجتماعي. فيسبوك و انستجرام و تويتر على @networklasin ايميل networklasin@gmail.com www.lasin.net', 'https://anchor.fm/s/4b64e74/podcast/play/1936391/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2018-11-17%2F7255419-44100-2-84f7ae886ff45.mp3',
       1529, '2018-12-17T20:08:38+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded_episode/690565/690565-1545077326441-fc9e5814f5c2.jpg', 0
from public.podcasts p
where p.id = 'e9eda82d-8d29-5399-bdb2-294066ca2613'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/4b64e74/podcast/play/1936391/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2018-11-17%2F7255419-44100-2-84f7ae886ff45.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'b9c538c2-41bd-53a8-a52e-1f7fce957742'::uuid, p.id, 'هل سمعت عن الخرافات ااتوستماسترية', 'أبرز عشر الخرافات متعلقة بالتوستماسترز. وبعد ذلك سنذكر طريقة الإشتراك في أندية التوستماسترز. نشكر كل من شارك في تسجيل هذه الحلقة, وهم كالتالي: م. عبدالرحمن الحباب محمد سالم محمود الجندلي د. عبدالرحمن حريري م. شعبان السيد م. حمدان الغامدي م. عبدالعزيز الحارثي د. فارس عارف م. البراء سيندي م. محمود ميسري د. عبدالله العلاوي م. معتز خياط مصطفى علي م. هاني السهلي م. عبدالرحمن حافظ من اعداد و تقديم: م. حسين الحباب و هديل حريري لتواصل أفضل, تابعونا على مواقع التواصل الإجتماعي. فيسبوك و انستجرام و تويتر على @networklasin ايميل info@lasin.net www.lasin.net', 'https://anchor.fm/s/4b64e74/podcast/play/1742507/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2018-10-17%2F5861884-44100-1-d5e95d8a2d0f5.mp3',
       960, '2018-11-17T00:37:19+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded_episode400/690565/690565-1542415045537-34ded9337457c.jpg', 0
from public.podcasts p
where p.id = 'e9eda82d-8d29-5399-bdb2-294066ca2613'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/4b64e74/podcast/play/1742507/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2018-10-17%2F5861884-44100-1-d5e95d8a2d0f5.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '2edcbaab-b798-5b2f-804d-c57ec23ffe0d'::uuid, p.id, 'سلسلة الإقناع: خمس خطوات مثبتة لإتقان فن الإقناع', 'نلخص لكم ماذكرته "كارماين غالو" في كتابها "خمس نجوم: أسرار التواصل من أجل الخير" حيث قامت بذكر خمس تقنيات أثبتت جدواها لتطوير مهارة الإقناع كانت هذه الحلقة. الأولى من سلسلسة تطوير مهارات الإقناع. وبإذن الله سوف يكون هنالك المزيد من التقنيات و الأساليب التي أثبتت جدواها في تطوير هذه المهارة المهمة. من تقديم: حسين الحباب, هديل حريري لتواصلٍ أفضل: info@lasin.net كما يمكنكم متابعتنا على حساباتنا في تويتر, انستجرام و فيسبوك على @networklasin', 'https://anchor.fm/s/4b64e74/podcast/play/1497155/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2018-9-9%2F5045978-44100-1-3b386229909d.mp3',
       620, '2018-10-09T20:25:13+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded_episode/690565/690565-1539116721439-d8ff3741470ca.jpg', 0
from public.podcasts p
where p.id = 'e9eda82d-8d29-5399-bdb2-294066ca2613'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/4b64e74/podcast/play/1497155/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2018-9-9%2F5045978-44100-1-3b386229909d.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '4e8cebc9-0064-504e-a8f4-672484852894'::uuid, p.id, 'قصة عرض تقديمي - بريزينتيشن', 'بتحضر لعرض بريزينتيشن أو أي نوع من أنواع الإلقاء؟ حابب تعرف الخلطة السريه اللي تضمنلك انها حتكون ناجحه؟ حلقة بودكاست لَسِن حتكشفلك السر في قصة مشوقه من تقديم: حسين الحباب, هديل حريري, عبدالحميد الحباب, جسار ونايا الحباب لتواصلٍ أفضل: info@lasin.net كما يمكنكم متابعتنا على حساباتنا في تويتر, انستجرام و فيسبوك على @networklasin', 'https://anchor.fm/s/4b64e74/podcast/play/1294176/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2018-8-9%2F4477994-44100-1-08dec335c237a.mp3',
       1129, '2018-09-09T14:22:06+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded_episode400/690565/690565-1536502932374-2dfb9f9c7e1a3.jpg', 0
from public.podcasts p
where p.id = 'e9eda82d-8d29-5399-bdb2-294066ca2613'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/4b64e74/podcast/play/1294176/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2018-8-9%2F4477994-44100-1-08dec335c237a.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '459fa14e-7367-50bb-b3ef-251b6b5737d4'::uuid, p.id, 'ما هي فوائد التوستماسترز ؟', 'اذا كنت تعتقد ان الفائدة الوحيدة من التوستماسترز هي تعلم الخطابة, فهذه الحلقة موجهة لك. 01:55 سنستعرض في البداية الأدوار الواجب توفرها لعقد اجتماع دوري 02:33 ومن ثم سنسرد مجريات الاجتماع 06:00 ونختتم بمجموعة من الفوائد مع ذكر مصدر هذه الفائدة من أدوار الاجتماع. اذا اعجبتكم الحلقة, شاركونا دعمكم بالاشتراك في القناة و التقييم ونشرها لمن يهمه الامر. لتواصل أفضل info@lasin.net من اعداد وتقديم: حسين الحباب و هديل حريري كما يمكنكم متابعتنا على حساباتنا في تويتر, انستجرام و فيسبوك على @networklasin', 'https://anchor.fm/s/4b64e74/podcast/play/1070953/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2018-7-5%2F3941696-44100-1-92f66d31cfc42.mp3',
       540, '2018-08-05T22:01:40+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded_episode400/690565/690565-1533506506395-294398cc4ff75.jpg', 0
from public.podcasts p
where p.id = 'e9eda82d-8d29-5399-bdb2-294066ca2613'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/4b64e74/podcast/play/1070953/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2018-7-5%2F3941696-44100-1-92f66d31cfc42.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '78d94e69-2e64-5b75-8de5-e1f5e48224fe'::uuid, p.id, 'كيف تصبح متحدث بارع', 'ي هذه الحلقه سوف نذكر اهم الصفات التي يجب ان يتحلى بها الخطيب البارع. هذه الصفات ممكن ان يتم اعتبارها بانها خارطة الطريق لتصبح متحدث يشار له بالبنان من اعداد وتقديم: حسين الحباب و هديل حريري لتواصلٍ أفضل: info@lasin.net كما يمكنكم متابعتنا على حساباتنا في تويتر, انستجرام و فيسبوك على @networklasin ولمشاهدة الحلقة على اليوتيوب يمكنكم زيارة الموقع الالكتروني www.lasin.net', 'https://anchor.fm/s/4b64e74/podcast/play/961584/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2018-6-23%2F3735407-44100-1-15d3531cd489.mp3',
       758, '2018-07-23T23:16:07+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded_episode400/690565/690565-1532387762315-839da1b3f9318.jpg', 0
from public.podcasts p
where p.id = 'e9eda82d-8d29-5399-bdb2-294066ca2613'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/4b64e74/podcast/play/961584/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2018-6-23%2F3735407-44100-1-15d3531cd489.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '917d1f47-7695-5087-b25a-d1dff1c191ae'::uuid, p.id, 'هل التوستماسترز دورة تدريبية', 'سنجيب عن هذا السؤال و سنستعرض المسارات التدريبيه القديمه و الجديده في التوستماسترز من اعداد وتقديم: حسين الحباب و هديل حريري لتواصلٍ أفضل: info@lasin.net كما يمكنكم متابعتنا على حساباتنا في تويتر, انستجرام و فيسبوك على @networklasin تفضلو بزيارة موقعنا الالكتروني www.lasin.net', 'https://anchor.fm/s/4b64e74/podcast/play/883687/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2018-6-10%2F3565860-44100-1-2fc05b3b9ed1f.mp3',
       295, '2018-07-10T23:41:09+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded_episode400/690565/690565-1531266074871-e3bbd42077746.jpg', 0
from public.podcasts p
where p.id = 'e9eda82d-8d29-5399-bdb2-294066ca2613'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/4b64e74/podcast/play/883687/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2018-6-10%2F3565860-44100-1-2fc05b3b9ed1f.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'f5f605aa-40cc-5ad0-af06-a053cb8125c2'::uuid, p.id, 'ماذا تعرف عن توستماسترز', 'سنقوم في هذه الحلقه بالتعريف عن التوستماسترز مع نبذه عن التاريخ وسبب التسمية من اعداد وتقديم: حسين الحباب و هديل حريري لتواصلٍ أفضل: info@lasin.net كما يمكنكم متابعتنا على حساباتنا في تويتر, انستجرام و فيسبوك على @networklasin تفضلو بزيارة موقعنا الالكتروني www.lasin.net', 'https://anchor.fm/s/4b64e74/podcast/play/883670/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2018-6-10%2F3565822-44100-1-1d041e098b5e6.mp3',
       202, '2018-07-10T23:38:36+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded_episode400/690565/690565-1531265920381-6d707d005f649.jpg', 0
from public.podcasts p
where p.id = 'e9eda82d-8d29-5399-bdb2-294066ca2613'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/4b64e74/podcast/play/883670/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2018-6-10%2F3565822-44100-1-1d041e098b5e6.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '0dd41d35-5820-5cad-9838-1e2bbed893cb'::uuid, p.id, 'لن تخاف من التحدث أمام الجمهور بعد هذه النصائح العشر', 'في هذه الحلقه سنطرح عشرة حلول للتغلب على الخوف من التحدث امام الجمهور من اعداد وتقديم: حسين الحباب و هديل حريري لتواصلٍ أفضل: info@lasin.net كما يمكنكم متابعتنا على حساباتنا في تويتر, انستجرام و فيسبوك على @networklasin تفضلو بزيارة موقعنا الالكتروني www.lasin.net', 'https://anchor.fm/s/4b64e74/podcast/play/883661/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2018-6-10%2F3565786-44100-1-d8d14d2097de.mp3',
       412, '2018-07-10T23:34:08+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded_episode400/690565/690565-1531265655233-d333e0d38d141.jpg', 0
from public.podcasts p
where p.id = 'e9eda82d-8d29-5399-bdb2-294066ca2613'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/4b64e74/podcast/play/883661/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2018-6-10%2F3565786-44100-1-d8d14d2097de.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '9a1b204a-16de-5c3d-ad58-4e35da769aeb'::uuid, p.id, 'مهارات التواصل', 'هذه الحلقه هي مقدمة تعريفيه بتوجهات هذا البودكاست من اعداد وتقديم: حسين الحباب و هديل حريري لتواصلٍ أفضل: info@lasin.net كما يمكنكم متابعتنا على حساباتنا في تويتر, انستجرام و فيسبوك على @networklasin وتفضلو بزيارة موقعنا الالكتروني www.lasin.net', 'https://anchor.fm/s/4b64e74/podcast/play/883656/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2018-6-10%2F3565738-44100-1-46c28b3f917c4.mp3',
       164, '2018-07-10T23:31:34+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded_episode400/690565/690565-1531265762785-1d24b7db0dd94.jpg', 0
from public.podcasts p
where p.id = 'e9eda82d-8d29-5399-bdb2-294066ca2613'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/4b64e74/podcast/play/883656/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2018-6-10%2F3565738-44100-1-46c28b3f917c4.mp3'
  )
on conflict (id) do nothing;


-- حلقة وصل (41 episodes)

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '2f86863c-7b23-5bde-9941-88b926003396'::uuid, p.id, 'وجوه مختلفة، والقصة نفسها...لماذا؟', 'هل لاحظتِ يوماً أن الأشخاص والظروف تتغير، لكنكِ تجدين نفسكِ أمام المشاعر نفسها والنهايات نفسها؟ قد يحدث ذلك في الزواج، أو مع الأهل، أو الصديقات، أو حتى في بيئة العمل. تتغير الوجوه، لكن يبقى الإحساس بعدم التقدير، أو الاستنزاف، أو حمل المسؤولية وحدكِ… وكأن القصة تعيد نفسها بأسماء مختلفة. في هذه الحلقة، نقترب من الأنماط الخفية التي قد تؤثر في طريقة فهمنا للمواقف وتفاعلنا مع الآخرين، ونناقش الفرق المهم بين تحمّل المسؤولية ولوم الذات، من منظور نفسي مدعوم بالأبحاث، مع إضاءة من القرآن والسنة. قد تساعدكِ هذه الحلقة على النظر إلى تجاربكِ من زاوية مختلفة، وملاحظة خيط مشترك لم تنتبهي إليه من قبل. استمعي إلى الحلقة، واسألي نفسكِ:هل تتغير الوجوه في حياتي… بينما أستمر في عيش القصة نفسها؟ ✨ التسجيل مفتوح الآن في برنامج «سعادتي بيدي»رحلة تحول تمتد لثلاثة أشهر، تساعدكِ على بناء علاقة أفضل مع نفسكِ، وفهم احتياجاتكِ، وتغيير الأنماط التي تستنزفكِ، وبناء ثقتكِ وتوازنكِ الداخلي. https://shaima-alabbasi.com/li/ichoosehappiness وللاطلاع على دوراتي الأخرى، والمواد المجانية، وحجز جلسة كوتشينج معي: https://shaima-alabbasi.com/li/confidence-with-shaima Powered by Podeo — Listen to this episode', 'https://media.podeo.co/episodes/MTI3Mjk3/audio.mp3',
       1535, '2026-08-06T16:04:47+00:00'::timestamptz, 'https://media.podeo.co/episodes/MTI3Mjk3/image.jpg?ivc=1786033815', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000001'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://media.podeo.co/episodes/MTI3Mjk3/audio.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '459a7f5b-1d44-59df-9e7d-60cc858564d5'::uuid, p.id, 'أنت أكبر من لقب مطلقة - كيف تتعاملين مع نظرة الناس بعد الطلاق؟', 'بعد الطلاق، قد لا تكون التجربة نفسها هي الجزء الأصعب دائمًا؛ فأحيانًا تصبح نظرات الناس وتعليقاتهم وأحكامهم عبئًا إضافيًا تتحمله المرأة فوق ما مرت به. فكيف تحمين نفسك من هذه الأحكام دون أن تنكري مشاعرك؟ وكيف تتذكرين أن قيمتك أكبر من أي لقب أو تجربة مررت بها؟ في هذه الحلقة نتناول جانبًا تعيشه كثير من النساء بصمت، ونفتح بابًا مهمًا لفهم أثر نظرة المجتمع بعد الطلاق. ولأن التعامل مع آثار الطلاق يحتاج إلى مساحة أعمق من حلقة واحدة، يمكنك الحصول على تسجيل ورشة: حين يهز الطلاق حياتك ورشة تفاعلية للسيدات تساعدك على فهم أثر التجربة، واستعادة توازنك، والبدء في بناء مستقبلك من الداخل. كان معنا فيها الدكتور عبدالله الدناصوري، مستشار وخطيب سابق بوزارة العدل والشؤون الإسلامية، ومدرس للفقه وأصوله، في فقرة خاصة للإجابة عن الأسئلة الشرعية المتعلقة بالطلاق والتي كانت ثرية ومفيدة للجميع. وستحصلين فيها أيضاً على ملفين رقميين: 1- خريطة التوتزن بعد الأثر (ملف تطبيقي مرتبط بالورشة) 2- بوصلة الخطوة التالية (تقييم ذاتي يساعدك أن تعرفي الخطوة التالية المناسبة لك حسب وضعك الحالي) أحصلي على تسجيل الورشة من خلال الصفحة التالية: https://shaima-alabbasi.com/c/4762/%D8%B9%D9%86%D8%AF%D9%85%D8%A7%20%D9%8A%D9%87%D8%B2%20%D8%A7%D9%84%D8%B7%D9%84%D8%A7%D9%82%20%D8%AD%D9%8A%D8%A7%D8%AA%D9%83landing Powered by Podeo — Listen to this episode', 'https://media.podeo.co/episodes/MTIzMDg1/audio.mp3',
       1260, '2026-07-21T16:50:50+00:00'::timestamptz, 'https://media.podeo.co/episodes/MTIzMDg1/image.jpg?ivc=1785782269', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000001'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://media.podeo.co/episodes/MTIzMDg1/audio.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '1edf0453-72b8-51bb-a7ff-3ba6e70e5602'::uuid, p.id, 'انظري لنفسك: المرآة وسيلة لبناء الثقة بالنفس', 'هل تجدين صعوبة في النظر إلى نفسك في المرآة؟ كثير من النساء يتجنبن النظر إلى انعكاسهن لأن المرآة قد تذكّرهن بما لم ينجحن فيه، أو بما لا يحببن رؤيته في أنفسهن. لكن الحقيقة هي أن المرآة يمكن أن تكون أداة قوية لبناء علاقة صحّية مع الذات، لو استخدمناها بالطريقة الصحيحة. في هذه الحلقة أشاركك تجربتي الشخصية مع نظرتي لنفسي وكيف تغيرت مع الوقت...بالإضافة إلى ستة استراتيجيات عملية تساعدك على تحويل المرآة من مصدر نقد إلى وسيلة لتعزيز تقديرك لذاتك، وزيادة ثقتك بنفسك، وتعلُّم كيف تنظرين إلى نفسك بعين أكثر حبًا وقبولًا. استمعي للحلقة لتتعلمي كيف تُصبح المرآة صديقتك بدلًا من عدوّتك، وكيف يمكنكِ أن تحبي ما ترينه كل يوم، خطوة بخطوة. إذا تشعرين بالحاجة للمزيد من الدعم… يمكنك الحصول على موارد مجانية، حجز جلسة أو الاشتراك في الدورات عبر زيارة الصفحة التالية https://linktr.ee/shaimaalabbasi Powered by Podeo — Listen to this episode', 'https://media.podeo.co/episodes/ODMzMTM/audio.mp3',
       888, '2025-11-09T18:59:36+00:00'::timestamptz, 'https://media.podeo.co/episodes/ODMzMTM/image.jpg?ivc=1762715001', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000001'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://media.podeo.co/episodes/ODMzMTM/audio.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '79072481-3a47-519a-bd17-82608a6efcb5'::uuid, p.id, 'كيف تردين على الأسئلة غير اللائقة بدون إحراج؟', 'في هذه الحلقة من بودكاست حلقة وصل، نتحدث عن المواقف التي تُحرجنا حين يوجّه لنا أحدهم سؤالًا غير لائق أو شخصي… فنجد أنفسنا نجيب رغم أننا لا نريد!لماذا يحدث ذلك؟ ولماذا يصعب علينا الرفض أو وضع الحدود في تلك اللحظة؟ أشاركك في هذه الحلقة الأسباب النفسية وراء هذا السلوك، ثم أقدّم ست استراتيجيات عملية تساعدك على التعامل مع الأسئلة غير اللائقة بأسلوب لبق وواثق دون إحراج أو توتر. استمعي لتتعلمي كيف تحمين خصوصيتك وتحافظين على هدوئك في أصعب المواقف. إذا تشعرين بالحاجة للمزيد من الدعم… يمكنك الحصول على موارد مجانية، حجز جلسة أو الاشتراك في الدرورات عبر زيارة الصفحة التاليةhttps://linktr.ee/shaimaalabbasi Powered by Podeo — Listen to this episode', 'https://media.podeo.co/episodes/ODIwOTE/audio.mp3',
       1435, '2025-10-26T12:30:00+00:00'::timestamptz, 'https://media.podeo.co/episodes/ODIwOTE/image.jpg?ivc=1761420622', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000001'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://media.podeo.co/episodes/ODIwOTE/audio.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '8e2dd086-c77c-50c9-b823-f412457ba819'::uuid, p.id, 'هل تبحثين عن رضا الناس… أو عن راحة نفسك؟', 'في هذه الحلقة من حلقة وصل، نفتح باب الحديث عن إرضاء الناس: ذلك السلوك الذي يبدو ظاهره لطفًا… لكن باطنه استنزاف وتعب. لماذا نسعى جاهدات لرضى الآخرين، حتى لو على حساب راحتنا؟ وهل يمكن أن نكون طيّبات ومحترمات، من دون أن نضحّي بأنفسنا كل مرة؟ تستمعين في هذه الحلقة إلى حديث عميق مدعوم بمرجعيات إسلامية، ودراسات علمية، وتجارب واقعية… مع خمس خطوات عملية تساعدك على التحرر من هذا النمط المنهك. 🎧 استمعي الآن، وابدئي رحلة الراحة الداخلية. إذا تشعرين بالحاجة للمزيد من الدعم… يمكنك الحصول على موارد مجانية، حجز جلسة أو الاشتراك في الدورات عبر زيارة الصفحة التالية https://linktr.ee/shaimaalabbasi 6FL4pCf3FcspUGHQ8c6I Powered by Podeo — Listen to this episode', 'https://media.podeo.co/episodes/Nzk4Mjc/audio.mp3',
       907, '2025-10-05T12:30:00+00:00'::timestamptz, 'https://media.podeo.co/episodes/Nzk4Mjc/image.jpg?ivc=1760598488', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000001'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://media.podeo.co/episodes/Nzk4Mjc/audio.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '42ccf0e8-9bae-5345-b703-9387b6460ddc'::uuid, p.id, '“شنو بيقولون عني؟”… السؤال اللي عطّل حياتك', 'هل صار إنك ترددت أو غيرت رأيك بس لأنك خفت من كلام الناس؟ هل نظرة الآخرين صارت هي البوصلة اللي تتحكم في قراراتك؟ في هذه الحلقة، نتكلم عن الخوف من حكم الناس وتأثيره العميق على حياتنا اليومية — من قراراتنا الشخصية إلى اختياراتنا المهنية. نستكشف الأسباب الجذرية لهذا الخوف، مثل حاجتنا العميقة للانتماء، وطريقة تربيتنا اللي عززت أهمية “كلام الناس”. راح تسمعين أفكار تفتح لك منظور جديد، وتمارين عملية تساعدك تبنين ثقة أكبر، وتعيشين حياة نابعة من قناعتك، مو من نظرة غيرك. 🎧 استمعي الآن وخذي خطوة أقرب للحرية النفسية. إذا تشعرين بالحاجة للمزيد من الدعم… يمكنك الحصول على موارد مجانية، حجز جلسة أو الاشتراك في الدرورات عبر زيارة الصفحة التالية https://linktr.ee/shaimaalabbasi Powered by Podeo — Listen to this episode', 'https://media.podeo.co/episodes/NzY4NjI/audio.mp3',
       1046, '2025-09-21T12:30:00+00:00'::timestamptz, 'https://media.podeo.co/episodes/NzY4NjI/image.jpg?ivc=1758440115', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000001'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://media.podeo.co/episodes/NzY4NjI/audio.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '6639c0e4-8107-5725-ae56-464617a8d81a'::uuid, p.id, 'لماذا لا تشعرين بالثقة رغم كل إنجازاتِك؟', 'هل سبق وحققّتِ شيئاً عظيماً… لكنكِ مع ذلك لم تشعري بالثقة؟ هل تسمعين من الناس أنكِ ناجحة، ذكية، مبدعة… لكن داخلكِ يقول: “أنا لا أستحق”؟ في هذه الحلقة الافتتاحية من الموسم الرابع لبودكاست “حلقة وصل”، نغوص معاً في واحدة من أكثر المشاعر المحبطة التي تواجهها الكثير من النساء:الإحساس بعدم الكفاءة أو ما يُعرف بمتلازمة المحتال (Imposter Syndrome). • لماذا نشعر بهذا الشكل؟ • وما دور الخوف في تغذية هذا الإحساس؟ • وهل فعلاً الإنجازات تكفي لبناء الثقة؟ • كيف نبدأ في استرجاع إحساسنا بذاتنا من الداخل؟ •خطوات عملية تساعدكِ على التحرر من هذا الإحساس كل ذلك في هذه الحلقة... استمعي لها الآن، لأنكِ تستحقين، وشاركيها مع غيرك. يمكنكِ الحصول على موارد أخرى، حجز مكالمة معي أو التعرف على برامجي التدريبية أو الاستماع لمحاضراتي عبر الصفحة التالية: https://linktr.ee/shaimaalabbasi Powered by Podeo — Listen to this episode', 'https://media.podeo.co/episodes/NzU4Mzg/audio.mp3',
       1365, '2025-09-07T12:25:57+00:00'::timestamptz, 'https://media.podeo.co/episodes/NzU4Mzg/image.png?ivc=1757248054', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000001'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://media.podeo.co/episodes/NzU4Mzg/audio.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '246b0211-cd85-5a4a-9f5b-0baa22b825e4'::uuid, p.id, 'الثقة ليست شعوراً ولا فطرة، بل مهارة يمكن بناؤها', 'هل تعتقدين أن الثقة بالنفس شيء يولد معنا؟ في هذه الحلقة، أشاركك أدلة قوية من الدراسات العلمية، والكتب المعتمدة، والقرآن الكريم، والسنة النبوية تؤكد أن الثقة بالنفس وتقدير الذات ليستا صفات ثابتة، بل مهارات يمكن تنميتها وتطويرها. أقدّم لكِ ٣ خطوات بسيطة تساعدك على تقوية تقديرك لذاتك والاقتراب أكثر من المرأة التي تطمحين أن تكونيها.استمعي الآن، وخذي أول خطوة نحو التغيير الحقيقي من الداخل 🌱 يمكنك حجز استشارة، الاشتراك بدورة تدريبية أو الحصول على أي من المواد الأخرى، عبر هذه الصفحة: https://linktr.ee/shaimaalabbasi Powered by Podeo — Listen to this episode', 'https://media.podeo.co/episodes/Njk0Njg/audio.mp3',
       1000, '2025-06-29T00:30:00+00:00'::timestamptz, 'https://media.podeo.co/episodes/Njk0Njg/image.png?ivc=1750930015', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000001'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://media.podeo.co/episodes/Njk0Njg/audio.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '9e6be83d-0e4f-56d1-8076-c5bc98b89d47'::uuid, p.id, 'الإيجابية وحدها لا تكفي: ما لا يُقال عن قانون الجذب', 'هل التكرار والتفكير الإيجابي والتصوّر الذهني يجذب “الكون” حقًا؟ أم أن هناك خيطًا رفيعًا بين التفاؤل الحقيقي والإيمان، وبين مفاهيم قد تُفسد العقيدة دون أن نشعر؟ في هذه الحلقة، نكشف الفروق الجوهرية بين التفاؤل المشروع في الإسلام، وبين المفاهيم الحديثة مثل “قانون الجذب” التي تبدو بريئة ولكنها تحمل في طياتها تصورات تخالف التوحيد. أشاركك قصتي الشخصية مع هذه الأفكار، كيف خُدعتُ بها سابقًا، وما الذي غيّر نظرتي بالكامل. كما أقدم لك بدائل عملية، مستمدة من القرآن والسنة، تساعدك على أن تكوني إيجابية، مطمئنة، واثقة، بدون أن تنزلقي إلى ما يُغضب الله. استمعي الآن واكتشفي: ✅ ما الفرق بين التفاؤل والتوكل؟ ✅ كيف نطلب ما نريد من الله بطريقة ترضيه؟ ✅ ولماذا بعض الممارسات المنتشرة اليوم قد تضعف إيمانك دون أن تدري؟ هذه الحلقة لكل امرأة تبحث عن الوضوح، الطمأنينة، والإيمان العميق. 🎧 استمعي وشاركيها مع من تحبين، فقد تكون سببًا في تصحيح مسار شخص ما. Powered by Podeo — Listen to this episode', 'https://media.podeo.co/episodes/Njg2MjE/audio.mp3',
       2168, '2025-06-15T12:30:00+00:00'::timestamptz, 'https://media.podeo.co/episodes/Njg2MjE/image.png?ivc=1749939489', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000001'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://media.podeo.co/episodes/Njg2MjE/audio.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '19cd9c76-f291-568c-a75e-76b21a09049c'::uuid, p.id, 'قولي لا...بثقة، وبدون الشعور بالذنب!', 'كم مرة وافقتِ على شيء ما فقط لأنك خفتِ من حكم أحد عليكِ؟ أو شعرتِ بالذنب عندما قلتي “لا”؟ في هذه الحلقة، نكمّل حديثنا عن الحدود، لكن هذه المرة مع جميع الناس: الأصدقاء، الأقارب، الشريك، الزميلات، وحتى العملاء. أشاركك مواقف من الحياة الواقعية، ونقطة رائعة ذُكرت على لسان أحد الصحابة في زمن النبي صلى الله عليه وسلم، تدل على أهمية إعطاء نفسك حقها والاهتمام براحتك النفسية. وأستعرض لك أفكار من كتاب When I Say No, I Feel Guilty، وأعطيك عبارات عملية تقولين فيها “لا” بأسلوب مؤدب وواضح. تذكّري، قول “لا” لا يعني قسوة، أو قلة ذوق… بل احترام لنفسك ولوقتك وطاقتك. استمعي للحلقة وشاركيها مع كل سيدة تحتاج أن تتعلّم كيف تضع حدودها. ولا تنسي: قيّمي البودكاست، اكتبي لي رأيك في التعليقات، واسأليني أي سؤال يخطر على بالك. أحب أن أسمع منك! ي قسوة، أو قلة ذوق… بل احترام لنفسك ولوقتك وطاقتك.استمعي للحلقة وشاركيها مع كل سيدة تحتاج أن تتعلّم كيف تضع حدودها.ولا تنسي: قيّمي البودكاست، اكتبي لي رأيك في التعليقات، واسأليني أي سؤال يخطر على بالك. أحب أن أسمع منك! يمكنكِ متابعتي على الانستغرام على: https://www.instagram.com/confidence.with.shaima/ أو على التيك توك: https://www.tiktok.com/search?q=confidence.with.shaima&t=1748174193006 كما يمكنكِ حجز مكالمة استكشافية مجانية إذا أردت الحوصل على دعم شخصي، لنرى كيف يمكننا العمل معاً لتصلي إلى أهدافك من خلال الرابط التالي:https://calendar.google.com/calendar/appointments/schedules/AcZssZ02M8tQ3tl60hqaYbe5C_oQIX68xzXzLRJY8A3MwJ9d2sjFVMSr0--JoUZxponbTLtMpuOCNQXr Powered by Podeo — Listen to this episode', 'https://media.podeo.co/episodes/NjYyMDQ/audio.mp3',
       1110, '2025-05-25T12:30:00+00:00'::timestamptz, 'https://media.podeo.co/episodes/NjYyMDQ/image.jpg?ivc=1748174498', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000001'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://media.podeo.co/episodes/NjYyMDQ/audio.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'd15a8427-f517-56a4-986d-efcd831cf4bb'::uuid, p.id, 'الحدود ليست عقوقاً: إعادة تعريف البر', 'هل شعرتِ يومًا أن وضع حدود في علاقتك مع والديكِ يعني أنكِ عاقّة أو مقصّرة؟ هل مررتِ بموقف جعل ضميرك يؤنبك فقط لأنك حاولتِ حماية نفسك عاطفيًا أو نفسيًا؟ هذه الحلقة خصيصًا لكِ.في هذه الحلقة، نغوص سويًا في عمق هذا الصراع الذي تعيشه كثير من الفتيات: كيف نوازن بين برّ والدينا وبين صون كرامتنا وراحتنا النفسية؟ أتحدث معك من القلب، وأشاركك: • آية من القرآن الكريم توضّح المعنى الحقيقي للبرّ، بعيدًا عن الطاعة العمياء. • قصة من حياة أحد الصحابة تُظهر كيف كان يُفهم البرّ في زمن النبوّة، حين واجه أحد الأبناء موقفًا صعبًا مع والدته.• مثال من واقعنا المعاصر يعكس التحديات اليومية التي نواجهها كبنات.• جانب علمي من مختصة عن هذا الموضوع وما يسمى بالابتزاز العاطفي.• وفي النهاية، أقدّم لك خطوات عملية وسهلة التطبيق، تساعدك على التعامل مع الابتزاز العاطفي بطريقة تحميك، وتحفظ برّك، وتُرضي ربك.لأنك تستحقين علاقة صحّية، متوازنة، لا تجرح قلبك ولا تُربك إيمانك. استمعي أيضًا للحلقة السابقة: “كوني أقرب صديقة لنفسك”، لأن علاقتك بنفسك هي الأساس في كل علاقة أخرى. ولا تنسي تقييم البودكاست ومشاركته من تحبين — فقد يكون هذا التوازن هو ما تحتاجه صديقة لك اليوم.ولا تنسي أيضاً المشاركة في التعليقات: ما أكثر شيء لامسك؟ أو إذا كان لديكِ سؤالاً أو اقتراحاً لموضوع معيّن للحلقات القادمة، سأستقبلها بحب. تستطيعين حجز مكالمة استكشافية مجانية إذا كنتِ تحتاجين دعم مخصص لك من خلال هذا الرابط: https://calendar.app.google/JhodFBpei5ZCy32t8 تابعيني لمحتوى أكثر عن الثقة بالنفس، العلاقات، والسلام الداخلي. Powered by Podeo — Listen to this episode', 'https://media.podeo.co/episodes/NjA0Mzg/audio.mp3',
       855, '2025-05-11T12:30:00+00:00'::timestamptz, 'https://media.podeo.co/episodes/NjA0Mzg/image.jpg?ivc=1746962607', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000001'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://media.podeo.co/episodes/NjA0Mzg/audio.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '73eb4717-fa30-5971-8451-72d9383246a0'::uuid, p.id, 'أعيدي برمجة صوتك الداخلي', 'هل سبق أن سمعتِ نفسك تهمسين: “أنا فاشلة”، “لا أستطيع”، أو “أنا لست مميزة”؟ هذا الحديث الداخلي ليس دائمًا صوتك الحقيقي… أحيانًا هو صوت الناس الذين مرّوا بحياتك، وتركوا أثرهم فيكِ. في هذه الحلقة، أتحدث معكِ عن: • معنى الحديث الداخلي وأصله• كيف يتشكل من تجاربنا، خاصة في الطفولة• أثر الحديث الداخلي الواعي في تقليل التوتر وتحسين القرارات • ٣ خطوات عملية لإعادة برمجة حديثك الداخلي بأسلوب علمي وسهل تخيّلي لو أصبح صوتك الداخلي صديقك المقرّب… كيف سيخف التوتر؟ هل ستزداد ثقتك؟ اسمعي الحلقة وشاركيها مع من تحبين... اشتركي في القناة، وقيّميها بتقييم جميل يخبرني ويخبر المنصة، أن هذا المحتوى مفيد! ولا تنسي المشاركة في التعليقات: ما أكثر شيء لامسك؟ أو إذا كان لديكِ سؤالاً أو اقتراحاً لموضوع معيّن للحلقات القادمة، سأستقبلها بحب. Powered by Podeo — Listen to this episode', 'https://media.podeo.co/episodes/NTE3NTY/audio.mp3',
       1197, '2025-04-27T12:30:00+00:00'::timestamptz, 'https://media.podeo.co/episodes/NTE3NTY/image.png?ivc=1745398270', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000001'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://media.podeo.co/episodes/NTE3NTY/audio.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '7bb42f33-fe32-563c-9def-8e0c6957f230'::uuid, p.id, 'كوني أقرب صديقة لنفسِك', 'في أول حلقة بعد رمضان، أشاركك رسالة خفيفة لكن عميقة: قبل أن تبحثي عن الدعم أو الحُب أو الفهم من الآخرين، اسألي نفسك… هل أنا قريبة من نفسي؟في هذه الحلقة القصيرة، نتحدث عن أهمية أن نحب أنفسنا، لأن هذا هو الأساس لأي علاقة ناجحة في حياتنا. أشاركك بعض النصائح العملية لتبدأي في بناء علاقة أقوى مع نفسك، وتعيشي بسلام داخلي ينعكس على علاقاتك مع من حولك.هذه الحلقة موجهة لكل امرأة تطمح لحياة أكثر اتزاناً، وراحة نفسية، وعلاقات صحّية تبدأ من الداخل. إذا أعجبتك الحلقة، لا تنسي تقييم البودكاست، وشاركي رأيك أو استفساراتك أو اقتراحاتك لحلقات قادمة في التعليقات. وتستطيعين حجز مكالمة استكشافية مجانية إذا كنتِ تحتاجين دعم مخصص لك من خلال هذا الرابط: https://calendar.app.google/JhodFBpei5ZCy32t8 تابعيني لمحتوى أكثر عن الثقة بالنفس، العلاقات، والسلام الداخلي. Powered by Podeo — Listen to this episode', 'https://media.podeo.co/episodes/NDk3ODY/audio.mp3',
       683, '2025-04-13T12:30:00+00:00'::timestamptz, 'https://media.podeo.co/episodes/NDk3ODY/image.jpg?ivc=1745173701', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000001'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://media.podeo.co/episodes/NDk3ODY/audio.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '25b60c4d-a6da-5b32-8398-3d0f802b0ec1'::uuid, p.id, 'كيف أمارس الامتنان بالشكل الصحيح؟', 'الامتنان ليس مجرد كلمات تُقال، بل هو أسلوب حياة يمكن أن يُغيّر حياتكِ للأفضل. في هذه الحلقة، سنصحح المفاهيم الخاطئة حول الامتنان، ونتعمق في معنى "الحمد" وكيف يمكن أن يكون ممارسة يومية تزيد سعادتكِ ورضاكِ عن حياتكِ. استعدي لاكتشاف طرق جديدة للعيش بامتنان حقيقي! ✨ استمعي، شاركي رأيكِ، وابدئي رحلتكِ نحو ثقة أقوى وسعادة أعمق! 🚀 Powered by Podeo — Listen to this episode', 'https://media.podeo.co/episodes/NDYyNDA/audio.mp3',
       1189, '2025-03-23T12:00:00+00:00'::timestamptz, 'https://media.podeo.co/episodes/NDYyNDA/image.png?ivc=1741075131', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000001'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://media.podeo.co/episodes/NDYyNDA/audio.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'e16a5184-9eb5-5d69-8c26-b342ec9cc424'::uuid, p.id, 'لماذا لا يجب أن تقارني نفسكِ بالآخرين؟', 'المقارنة المستمرة مع الآخرين قد تكون من أكثر الأمور التي تسرق سعادتكِ وثقتكِ بنفسكِ. في هذه الحلقة، نتحدث عن خطورة المقارنة وتأثيرها السلبي على حياتكِ، وكيفية التحرر منها من خلال أفكار وقواعد أساسية من التعاليم الإسلامية . Powered by Podeo — Listen to this episode', 'https://media.podeo.co/episodes/NDYyMzk/audio.mp3',
       960, '2025-03-16T12:00:00+00:00'::timestamptz, 'https://media.podeo.co/episodes/NDYyMzk/image.png?ivc=1741074495', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000001'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://media.podeo.co/episodes/NDYyMzk/audio.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '43c01b9e-ad6f-54c3-9044-fa7f599adae3'::uuid, p.id, 'لماذا نفتقد الثقة بأنفسنا؟ وكيف نستعيدها؟', 'ما الذي يجعلنا نشعر بأننا غير كافيات؟ في هذه الحلقة، نناقش الأسباب العميقة لضعف الثقة بالنفس، وكيفية التخلص منها بطرق عملية . سأشارك معكِ خطوات تساعدكِ على إعادة بناء ثقتكِ واستعادة إحساسكِ بالقيمة الذاتية. Powered by Podeo — Listen to this episode', 'https://media.podeo.co/episodes/NDYyMzg/audio.mp3',
       1076, '2025-03-09T12:00:00+00:00'::timestamptz, 'https://media.podeo.co/episodes/NDYyMzg/image.png?ivc=1741073771', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000001'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://media.podeo.co/episodes/NDYyMzg/audio.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'c124a5ae-462e-537d-954c-316df1cfa8c3'::uuid, p.id, 'زيادة الثقة بالنفس للمرأة الطموحة', 'الثقة بالنفس ليست مجرد شعور، بل هي أسلوب حياة! في هذه الحلقة، سنتحدث عن كيفية بناء ثقة حقيقية بالنفس من الداخل، بعيدًا عن الشكوك والتردد. كيف يمكن للمرأة الطموحة أن تستمد قوتها ثقتها بالله ومن إيمانها بقدراتها وتجاوز نواقصها؟ وكيف تؤثر نظرتنا لأنفسنا على نجاحاتنا؟ إذا كنتِ تسعين لتعزيز ثقتكِ بنفسكِ واتخاذ خطوات جريئة نحو أهدافكِ، فهذه الحلقة لكِ! Powered by Podeo — Listen to this episode', 'https://media.podeo.co/episodes/NDU4OTI/audio.mp3',
       1205, '2025-03-02T12:00:00+00:00'::timestamptz, 'https://media.podeo.co/episodes/NDU4OTI/image.png?ivc=1740376282', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000001'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://media.podeo.co/episodes/NDU4OTI/audio.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '5b517ef8-b94a-5b13-9ffb-c55690428986'::uuid, p.id, 'تدريب الحياة، ضرورة أم رفاهية؟', 'في الحلقة الأخيرة من الموسم الثاني، شاركتني فيها، معدة ومقدمة بودكاست "يوم سعيد" د.آش، من الإمارات العربية المتحدة، لنلقي الضوء على تدريب الحياة، وتوضيح اللبس الموجود بخصوص هذا الموضوع في المجتمعات العربية والخليجية. هذه الحلقة توضح الفارق بين تدريب الحياة والعلاج النفسي، وكيف يمكن أن يكون التدريب أداة فعّالة لمعالجة العقبات الداخلية التي تعيق تقدمنا ودور مدربات الحياة في إحداث فرق حقيقي في حياتنا. للتواصل مع كوتش عايشة، يمكنكِ متابعتها على الإنستغرام @dr.ash_101 وبمناسبة ختام هذا الموسم، يسعدني سماع آرائكن! شاركونا ما تعلمتموه من هذه الحلقة، وأفكاركن حول تدريب الحياة، وأي مواضيع تودون أن أتناولها في الحلقات القادمة. سأعود قريباً بموسم جديد مليء بالمزيد من المواضيع حول النمو، والثقة، والتمكين الشخصي. تابعوني على الانستغرام @confidence.with.shaima للبقاء على اطلاع دائم، وإذا كنتِ مستعدة لاتخاذ الخطوة التالية، احجزي جلسة استكشافية مجانية لتتعرفي على كيف يمكن للتدريب أن يكون داعماً لكِ في رحلتك. https://calendly.com/shaima-alabbasi/free_discovery_call Powered by Podeo — Listen to this episode', 'https://media.podeo.co/episodes/MzgzNjk/audio.mp3',
       3508, '2024-11-03T12:30:00+00:00'::timestamptz, 'https://media.podeo.co/episodes/MzgzNjk/image.jpg?ivc=1730573885', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000001'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://media.podeo.co/episodes/MzgzNjk/audio.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'e82b27cc-40a1-56ee-9080-289e340c4ac0'::uuid, p.id, 'دردشة عن التغيير', 'في هذه الحلقة المميزة والاستثنائية من بودكاست "حلقة وصل"، أتشرف بالتعاون مع كارولين حداد، معدة مقدمة بودكاست "بامبو شرقي" @bambou_sharki ، في حوار مشترك حول موضوع التغيير. نتحدث عن مفهوم التغيير بالنسبة لنا، متى نقرر التغيير، وما هي العوامل التي تدفعنا نحو اتخاذ قرار التغيير، وأيضًا نتناول الأسباب التي تجعلنا نتردد أو نختار عدم التغيير في بعض الأحيان. حلقة مليئة بالتأملات الشخصية والتجارب العميقة التي تجمع بين رؤيتين مختلفتين حول موضوع يهم كل منا. تابعي الحلقة إلى الآخر وسأخبركِ عن خبر خاص لا تريدي أن يفلوتك! وإذا كنتي حابة تاخذين خطوة للأمام للتغيير، من خلال هذا الرابط، تقدرين تحجزين جلسة استكشافية مجانية معاي عشان أسمع منج وأشوف شلون أقدر أساعدج، أو تسجلين في البرنامج التدريبي القادم “سعادتي بيدي” اللي راح يبدأ تاريخ 28-10 وراح يكون أونلاين يعني ممكن الانضمام من أي مكان في العالم: https://linktr.ee/shaimaalabbasi Powered by Podeo — Listen to this episode', 'https://media.podeo.co/episodes/Mzc4Nzg/audio.mp3',
       5013, '2024-10-20T00:30:00+00:00'::timestamptz, 'https://media.podeo.co/episodes/Mzc4Nzg/image.jpg?ivc=1729454912', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000001'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://media.podeo.co/episodes/Mzc4Nzg/audio.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'eb94b9e0-8b85-5a6a-8c4a-63bdeefe1ef8'::uuid, p.id, 'هديتي لكِ: وكأنكِ في جلسة استشارة شخصية مجانية مع مرشدة نفسية', 'إلى كل امرأة تشعر بالإرهاق النفسي، سواء كنتِ أمًا أو لا، هذه الحلقة هديتي لكِ: "وكأنكِ في جلسة استشارة شخصية مجانية مع مرشدة نفسية". في هذه الحلقة، ستتعرفين على نصائح سريعة تساعدكِ في العناية بنفسكِ نفسيًا وعاطفيًا، لتخففي من التوتر وتستعيدي طاقتك. سنتحدث عن أهمية الاعتناء بنفسكِ وسط مشاغل الحياة اليومية، وكيف يمكنكِ تخصيص لحظات لنفسكِ دون الشعور بالذنب. وفي نهاية الحلقة، هناك هدية خاصة لكِ: تمرين تأمل موجه يساعدكِ على الاسترخاء والتخلص من التوتر. يمكنكِ العودة إليه في أي وقت تشعرين فيه بالضغط النفسي أو الإرهاق. استمعي الآن وامنحي نفسكِ الوقت الذي تستحقينه!وكما وعدتكِ، تجدين رابط الكتيب الإلكتروني المجاني الذي تحدثت عنه خلال الحلقة في الأسفل أو في حسابي على الانستغرام في الهايلايت: https://shaimaalabbasi.kartra.com/page/3simpleactsebook وأدناه ستجدين رابط التسجيل للماستر كلاس القادم، الذي سيتناول كيفية تعزيز صحتك النفسية والعاطفية بشكل أعمق: https://us02web.zoom.us/meeting/register/tZArde-upj4rG9TL5bJwGflMqoaHEL3MMKM4 لا تفوتي هذه الفرصة لمواصلة رحلتكِ نحو الراحة النفسية والتوازن العاطفي! Powered by Podeo — Listen to this episode', 'https://media.podeo.co/episodes/MzcwOTQ/audio.mp3',
       1260, '2024-10-06T12:53:13+00:00'::timestamptz, 'https://media.podeo.co/episodes/MzcwOTQ/image.jpg?ivc=1728219225', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000001'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://media.podeo.co/episodes/MzcwOTQ/audio.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '8aad5ecf-0c62-5d3d-9c73-813b2663c36a'::uuid, p.id, 'الصحة النفسية للأم - تحديات وحلول', 'في هذه الحلقة المميزة من حلقة وصل، نستضيف معالجة متخصصة في العلاج النفسي السلوكي، وباحثة في الإعاقات المتعددة، الاستاذة: آلاء البحيصي، للحديث عن أهمية الصحة النفسية للأمهات وتأثيرها على حياتهن وحياة أطفالهن. سواء كان لديكِ أطفال سليمين أو أطفال ذوو احتياجات خاصة أو تحديات سلوكية، فإن هذه الحلقة تفتح لكِ أبواباً جديدة لفهم دورك العاطفي وكيف يؤثر استقرارك النفسي على أبنائك. سنستمع إلى نصائح علمية وعملية تساعدكِ في تعزيز صحتكِ النفسية وتحقيق توازن عاطفي يساعدكِ على رعاية أسرتكِ بشكل أفضل. لا تفوتي فرصة الاستفادة من النقاش الذي دار بيني وبين آلاء والذي قد يغير حياتكِ للأفضل. يمكنكِ التواصل معها عبر إنستغرام @loloalbohaisi Powered by Podeo — Listen to this episode', 'https://media.podeo.co/episodes/MzY0NDc/audio.mp3',
       4465, '2024-09-22T12:30:00+00:00'::timestamptz, 'https://media.podeo.co/episodes/MzY0NDc/image.jpg?ivc=1726778043', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000001'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://media.podeo.co/episodes/MzY0NDc/audio.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '7e46729a-7659-5716-9d57-0125326a3753'::uuid, p.id, 'ثقة الأم بنفسها - الجزء 2', 'هذه الحلقة هي تكملة للحلقة السابقة والتي تناولنا فيها (أنا وضيفتاي حصة وفاطمة) أهمية الثقة بالنفس للنساء، وخصوصاً للأمهات. لنواصل الاستكشاف من خلال هذا الحوار كيف يمكن للثقة بالنفس أن تكون المفتاح للتغلب على التحديات اليومية وتعزيز القوة الداخلية. لنتعلم كيف يمكن لكل أم أن تجد طريقها نحو الثقة بالنفس وتعيش حياة مليئة بالإنجازات والنجاحات. لا تفوتوا هذه الحلقة المليئة بالدروس والقيم التي يمكن أن تغير حياتكم. Powered by Podeo — Listen to this episode', 'https://media.podeo.co/episodes/MzQ4MDg/audio.mp3',
       2406, '2024-09-08T12:45:00+00:00'::timestamptz, 'https://media.podeo.co/episodes/MzQ4MDg/image.jpg?ivc=1724756227', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000001'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://media.podeo.co/episodes/MzQ4MDg/audio.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '61bb748c-990e-5714-89b6-ae477d13feac'::uuid, p.id, 'ثقة الأم بنفسها - الجزء 1', 'في هذه الحلقة المميزة من بودكاست "حلقة وصل"، نتناول أهمية الثقة بالنفس للنساء، وخصوصاً للأمهات. ستكتشفون كيف يمكن للثقة بالنفس أن تكون المفتاح للتغلب على التحديات اليومية وتعزيز القوة الداخلية. في هذه الحلقة، استضفت اثنتين من الأمهات اللواتي تمكنّ من تطوير ثقتهن بأنفسهن، وسنتعرف على تأثير ذلك على حياتهن. سنتعلم كيف يمكن لكل أم أن تجد طريقها نحو الثقة بالنفس وتعيش حياة مليئة بالإنجازات والنجاحات. لا تفوتوا هذه الحلقة المليئة بالدروس والقيم التي يمكن أن تغير حياتكم حتى لو لم تكونوا أمهات بعد. Powered by Podeo — Listen to this episode', 'https://media.podeo.co/episodes/MzQ3MTQ/audio.mp3',
       3013, '2024-08-25T12:45:00+00:00'::timestamptz, 'https://media.podeo.co/episodes/MzQ3MTQ/image.jpg?ivc=1724584347', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000001'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://media.podeo.co/episodes/MzQ3MTQ/audio.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'f36dba91-974e-53d4-aa2b-c96620c22acc'::uuid, p.id, 'الثبات الانفعالي', 'هل سبق وشعرتِ بأنكِ تفقدين السيطرة على ردود أفعالك؟ هل تساءلتِ كيف يمكن للآخرين البقاء هادئين وسط الضغوطات؟ الإجابة تكمن في ما يسمى بالثبات الانفعالي وهو التحكم في ردود الأفعال.في هذه الحلقة الخاصة من "حلقة وصل"، نغوص في أعماق مفهوم الثبات الانفعالي وكيف يمكن لهذه المهارة الحيوية أن تقودنا نحو حياة أكثر توازنًا ونجاحًا بغض النظر عن الظروف، الضغوطات والمسؤوليات التي لدينا. سنناقش في هذه الحلقة: •ما هو الثبات الانفعالي؟ •لماذا يعتبر التحكم الذاتي مهارة أساسية لتحقيق النجاح الشخصي والمهني؟ •أمثلة للثبات الانفعالي في حياتنا اليومية. •كيف يمكن للتحكم الذاتي أن يعزز من صحتك النفسية ويقلل من التوتر؟ •مقابلة مع إحدى المتدربات (موظفة وأم) تتحدث فيها عن تطورها في هذا الجانب وكيف أحدث ذلك فرقاً في حياتها على جميع الأصعدة. •تطبيقين عمليين يساعدكِ أنتِ اليوم على تطبيق الثبات الانفعالي. انضمي إلينا لتكتشفي كيف يمكنكِ تطوير مهارة الثبات الانفعالي لتصبحي أكثر توازنًا وثقة. لا تفوّتي هذه الفرصة لتتعلمي كيف تتحكمي في مشاعركِ وتصرفاتك، وتحققي أهدافكِ بأسلوب هادئ وفعّال. استعدي لتغيير حياتك وتحقيق النجاح الذي تستحقينه! Powered by Podeo — Listen to this episode', 'https://media.podeo.co/episodes/MzMyNzY/audio.mp3',
       2213, '2024-08-11T12:30:00+00:00'::timestamptz, 'https://media.podeo.co/episodes/MzMyNzY/image.jpg?ivc=1720435731', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000001'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://media.podeo.co/episodes/MzMyNzY/audio.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'b1246978-c0c5-5740-b3d1-1fe21966780d'::uuid, p.id, 'الاستماع بتعاطف', 'بعد أن تعرفنا عن معنى الاستماع الفعّال في الحلقة السابقة (إن لم تستمعي لها بعد، أنصحكِ بذلك)، نستكشف في حلقة اليوم عالم الاستماع بتعاطف، ونكتشف كيف يمكن لهذه المهارة أن تعمق روابطنا مع الآخرين وتخلق تواصلًا إنسانيًا حقيقيًا. هل تساءلتِ يومًا كيف يمكنك أن تكوني مستمعة أفضل وأكثر تفهمًا؟ أوهل تمنيتِ أن يفهمكِ الآخرون عندما تفتحين لهم قلبكِ عما يزعجك؟ الاستماع بتعاطف هو الجواب. سنناقش في هذه الحلقة: •تعريف الاستماع بتعاطف وكيف يختلف عن الأنواع الأخرى من الاستماع. •كيف يمكن للاستماع بتعاطف أن يبني جسور الثقة والتفاهم في علاقاتك؟ •خطوات وأساليب عملية لتطوير مهارة الاستماع بتعاطف.• الأثر الإيجابي للاستماع بعطف على صحتك النفسية والعاطفية. انضمي إلينا لاكتشاف كيف يمكن للاستماع بتعاطف أن يحسن تواصلكِ مع من حولك، ويجعلكِ شخصًا يُقدّر ويُفهم بعمق. لا تفوّتي هذه الفرصة لتطوير واحدة من أهم المهارات التي يمكن أن تخلق فرقًا حقيقيًا في حياتكِ وحياة الآخرين. استعدي لتكوني مستمعة متعاطفة ويتعاطف معكِ الآخرون! Powered by Podeo — Listen to this episode', 'https://media.podeo.co/episodes/MzMyNzU/audio.mp3',
       1398, '2024-07-28T12:30:00+00:00'::timestamptz, 'https://media.podeo.co/episodes/MzMyNzU/image.jpg?ivc=1720432242', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000001'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://media.podeo.co/episodes/MzMyNzU/audio.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'b3a3a777-9650-54a2-a0c0-22fdfd6892f2'::uuid, p.id, 'الاستماع الفعّال', 'هل سبق أن شعرتِ أن الشخص الذي تتحدثين معه لا يستمع إليكِ حقًا؟ أو أنكِ لم تستطيعي فهم مشاعر الشخص الآخر؟ الاستماع الفعّال ليس مجرد سماع الكلمات، بل هو فهم المعاني والمشاعر خلفها. في هذه الحلقة من "حلقة وصل"، نستكشف معًا فن الاستماع الفعّال وكيفية تطوير هذه المهارة الحيوية لتعزيز تواصلنا مع الآخرين. سنتحدث عن الفرق بين الاستماع العادي والاستماع الفعّال، كيف يساعد الاستماع الفعّال في بناء علاقات أعمق وأكثر فهمًا، بالإضافة إلى نصائح وتقنيات لتحسين مهاراتك في الاستماع الفعّال وتأثير الاستماع الفعّال على صحتك النفسية والعاطفية. انضمي إلينا لتكتشفي كيف يمكنكِ أن تصبحي مستمعة أفضل، وأن تحققي تواصلًا أعمق وأكثر فعالية في حياتك اليومية. لا تفوّتي هذه الفرصة لتطوير واحدة من أهم مهارات التواصل لديكِ. Powered by Podeo — Listen to this episode', 'https://media.podeo.co/episodes/MzMyNTY/audio.mp3',
       731, '2024-07-14T12:31:00+00:00'::timestamptz, 'https://media.podeo.co/episodes/MzMyNTY/image.jpg?ivc=1720364780', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000001'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://media.podeo.co/episodes/MzMyNTY/audio.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '54b77ab7-8176-5a13-a095-9c71cc4d311f'::uuid, p.id, 'ماهي مهارات التواصل؟', 'في أولى حلقات البودكاست بحلته الجديدة، ستكون هذه الحلقة سريعة وخفيفة …نتعرف من خلالها على مهارات التواصل. ماهي، وماهي أهميتها وفوائدها، حتى نعرف لماذا نحتاج أن نتعلمها ونطبقها في حياتنا اليومية. متابعة ممتعة أتمناها لكم. ولا تنسوا اخباري برأيكم، أو حتى اقتراحاتكم لمواضيع تهمكم من خلال الراسئل الخاصة عبر الانستغرام على: @shaima.training Powered by Podeo — Listen to this episode', 'https://media.podeo.co/episodes/MzMwMjA/audio.mp3',
       340, '2024-06-30T13:00:00+00:00'::timestamptz, 'https://media.podeo.co/episodes/MzMwMjA/image.jpg?ivc=1719447678', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000001'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://media.podeo.co/episodes/MzMwMjA/audio.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'edc3ffc0-5d55-5225-b6a1-cd24435c1cd2'::uuid, p.id, 'كيف أُحدِث تغيير كفرد في ظل الظروف الحالية؟', 'نشعر بالحزن والغضب والعجز خلال الفترة الحالية ولا نعرف متى وكيف ننتصر. خلال هذه الحلقة أتحدث عن الطريقة الصحيحة للتعامل مع هذا الوضع لنُحدِث التغيير كأفراد. Instagram: @coach.shaima.alabbasi (English) @shaima.alabbasi.coach (Arabic) Powered by Podeo — Listen to this episode', 'https://media.podeo.co/episodes/MzIwNzY/audio.mp3',
       849, '2023-11-15T21:00:00+00:00'::timestamptz, 'https://media.podeo.co/episodes/MzIwNzY/image.jpg?ivc=1715770511', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000001'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://media.podeo.co/episodes/MzIwNzY/audio.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '54e29fb3-65d6-504f-946d-1cb0b8b2243f'::uuid, p.id, 'كيف أتعامل مع الإحساس بالعجز عند المصائب؟', 'مع متابعة الأحداث الحالية مع اخواننا في غ.ز.ة، كثير منا يشعر بالخجل والعجز لعدم قدرتنا على الوصول لهم لمناصرتهم... في هذه الحلقة أتحدث عن هذه المشاعر وغيرها وكيف يمكننا أن نتعامل معها، وما العمل للخروج من تلك الحالة؟ Instagram: @coach.shaima.alabbasi (English) @shaima.alabbasi.coach (Arabic) Powered by Podeo — Listen to this episode', 'https://media.podeo.co/episodes/MzIwNzc/audio.mp3',
       1608, '2023-10-18T20:00:00+00:00'::timestamptz, 'https://media.podeo.co/episodes/MzIwNzc/image.jpg?ivc=1715770523', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000001'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://media.podeo.co/episodes/MzIwNzc/audio.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'd77543c9-f758-5e08-ab2a-81c1507dbe09'::uuid, p.id, 'لبناء علاقات قوية', 'في هذه الحلقة (آخر حلقة في هذا الموسم) أتحدث عن مهارتين مهمتين في التواصل، تساعدنا على تقوية علاقاتنا الاجتماعية بشكل كبير، وهي مهارة الانصات وإعطاء النصيحة. لا تنسوا مشاركة الحلقة مع من تحبون. لحجز استشارة شخصية ممجانية، الرجاء زيارة الموقع التالي: https://calendly.com/shaima-alabbasi/freeconsultation Instagram: @coach.shaima.alabbasi (English) @shaima.alabbasi.coach (Arabic) Powered by Podeo — Listen to this episode', 'https://media.podeo.co/episodes/MzIwNzg/audio.mp3',
       583, '2023-07-29T21:00:00+00:00'::timestamptz, 'https://media.podeo.co/episodes/MzIwNzg/image.jpg?ivc=1715770529', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000001'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://media.podeo.co/episodes/MzIwNzg/audio.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '20dba17b-5a44-514b-a142-708e82ecd109'::uuid, p.id, 'Communication Skills (Listening VS Giving Advise)', 'In this episode, I explore the importance of listening to someone, plus the "wrong" times to give someone advice and why. Those 2 skills are crucial to build stronger relationships and avoid conflict. If you''d like help with a challenge you''re facing in your life, book a discovery call through the following link: https://calendly.com/shaima-alabbasi/freeconsultation If all spots are taken, contact me through Instagram to get on the waiting list. Instagram: @coach.shaima.alabbasi (English) @shaima.alabbasi.coach (Arabic) Powered by Podeo — Listen to this episode', 'https://media.podeo.co/episodes/MzIwNzk/audio.mp3',
       480, '2023-07-15T21:00:00+00:00'::timestamptz, 'https://media.podeo.co/episodes/MzIwNzk/image.jpg?ivc=1715770535', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000001'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://media.podeo.co/episodes/MzIwNzk/audio.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'c4869ce1-c3df-5325-948e-4f5766a7b617'::uuid, p.id, 'توقعات الآخرين', 'هنا نتحدث عن بعد آخر عن التوقعات....كيف للآخرين أن يؤثروا على حياتنا من خلال نظرتهم لنا، حكمهم علينا وتوقعاتهم منا، سواء طان ذلك حقيقياً أو من نسج خيالنا! تابعوا التحلقة للمزيد. Instagram: @coach.shaima.alabbasi (English) @shaima.alabbasi.coach (Arabic) Powered by Podeo — Listen to this episode', 'https://media.podeo.co/episodes/MzIwODA/audio.mp3',
       758, '2023-07-01T21:00:00+00:00'::timestamptz, 'https://media.podeo.co/episodes/MzIwODA/image.jpg?ivc=1715770541', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000001'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://media.podeo.co/episodes/MzIwODA/audio.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'b0fcb176-86bc-5fb3-b773-6d153bc2a56e'::uuid, p.id, 'Others'' Expectations', 'Today''s episode comes hand in hand with the previous episode on our own expectations. Learn how our anticipation and/or fear of others'' expectations of us, or of their judgment can come in the way of us living a great life or achieving our goals. Instagram: @coach.shaima.alabbasi (English) @shaima.alabbasi.coach (Arabic) Powered by Podeo — Listen to this episode', 'https://media.podeo.co/episodes/MzIwODE/audio.mp3',
       640, '2023-06-17T21:00:00+00:00'::timestamptz, 'https://media.podeo.co/episodes/MzIwODE/image.jpg?ivc=1715770548', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000001'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://media.podeo.co/episodes/MzIwODE/audio.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'd68504cd-c721-5332-80d2-7c1734ed770a'::uuid, p.id, 'التوقعات', 'موضوع اليوم مهم جداً. نرى كيف لتوقعاتنا ومعاييرنا أن تؤثر على مزاجنا، نفسيتنا وعلاقاتنا بالآخرين، وبالتالي حياتنا ككل! Instagram: @coach.shaima.alabbasi (English) @shaima.alabbasi.coach (Arabic) Powered by Podeo — Listen to this episode', 'https://media.podeo.co/episodes/MzIwODI/audio.mp3',
       739, '2023-06-03T21:00:00+00:00'::timestamptz, 'https://media.podeo.co/episodes/MzIwODI/image.jpg?ivc=1715770555', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000001'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://media.podeo.co/episodes/MzIwODI/audio.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '4e1c7b3a-a14a-5305-9061-4b2bdad6c3c9'::uuid, p.id, 'Expect Not!', 'One of the main reasons we get many unpleasant feelings and thoughts, which may affect our mood, our relationships, and our lives is our Expectations! Find out in this episode, the effect of having expectations and not having them in your life, and what to do to change the way you think about them now. Instagram: @coach.shaima.alabbasi (English) @shaima.alabbasi.coach (Arabic) Powered by Podeo — Listen to this episode', 'https://media.podeo.co/episodes/MzIwODM/audio.mp3',
       587, '2023-05-20T21:00:00+00:00'::timestamptz, 'https://media.podeo.co/episodes/MzIwODM/image.jpg?ivc=1715770561', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000001'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://media.podeo.co/episodes/MzIwODM/audio.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'a8ec1db2-29c3-5802-92c8-4baf0ed10ef7'::uuid, p.id, 'ليلحين (حتى الآن)', 'ماهي حدود قدراتنا؟ وكيف نحددها؟ الإجابة في دقائق هذه الحلقة بالإضافة إلى التفكير الصحيح للتطور والتقدم بالإضافة إلى الفكرة السابقة (أخذ الخطوة والسعي). Instagram: @coach.shaima.alabbasi (English) @shaima.alabbasi.coach (Arabic) Powered by Podeo — Listen to this episode', 'https://media.podeo.co/episodes/MzIwODQ/audio.mp3',
       363, '2023-05-06T21:00:00+00:00'::timestamptz, 'https://media.podeo.co/episodes/MzIwODQ/image.jpg?ivc=1715770566', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000001'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://media.podeo.co/episodes/MzIwODQ/audio.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'c1d1360e-6e7f-5f31-b7f1-cb74ee51ee52'::uuid, p.id, 'Yet!', 'Did you ever say "I can''t" or think you can''t do something? Why did you say that? This episode explores our limits and the right mindset to add to the foundation of taking action to develop and move forward. Instagram: @coach.shaima.alabbasi (English) @shaima.alabbasi.coach (Arabic) Powered by Podeo — Listen to this episode', 'https://media.podeo.co/episodes/MzIwODU/audio.mp3',
       356, '2023-04-22T21:00:00+00:00'::timestamptz, 'https://media.podeo.co/episodes/MzIwODU/image.jpg?ivc=1715770571', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000001'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://media.podeo.co/episodes/MzIwODU/audio.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '560b28a1-c7cf-5026-aa25-404e42306e8b'::uuid, p.id, 'لماذا "سعادتي بيدي"؟', 'في هذه الحلقة، كبداية، أشرح لكِ سبب اختياري لاسم البودكاست، والذي يتضمن قاعدة أساسية تساعدنا على التطور والتقدم في حياتنا. إذا حابة تعرفين أكثر عن البرنامج التدريبي للأمهات "سعادتي بيدي" تواصلي معاي عبر الخاص في الانستغرام للاستفسار أوالتسجيل للدورة القادمة اللي راح تبدأ بعد شهر رمضان بإذن الله. Instagram: @coach.shaima.alabbasi (English) @shaima.alabbasi.coach (Arabic) Powered by Podeo — Listen to this episode', 'https://media.podeo.co/episodes/MzIwODY/audio.mp3',
       342, '2023-04-08T21:00:00+00:00'::timestamptz, 'https://media.podeo.co/episodes/MzIwODY/image.jpg?ivc=1715770576', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000001'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://media.podeo.co/episodes/MzIwODY/audio.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '500cb5a0-2c9d-538d-8444-ae1391ba7986'::uuid, p.id, 'Why "I Choose Happiness"?', 'As the first topic, I would like to explain why I''ve decided to go with "I Choose Happiness" as a title for my podcast, sharing a vital tip that helps us develop and move forward in life. If you are interested or would like to sign up for the mothers'' group coaching program "I Choose Happiness", DM me on Instagram to grab your spot for the upcoming program after Ramadan insha''Allah. Instagram: @coach.shaima.alabbasi (English) @shaima.alabbasi.coach (Arabic) Powered by Podeo — Listen to this episode', 'https://media.podeo.co/episodes/MzIwODc/audio.mp3',
       261, '2023-03-25T21:00:00+00:00'::timestamptz, 'https://media.podeo.co/episodes/MzIwODc/image.jpg?ivc=1715770580', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000001'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://media.podeo.co/episodes/MzIwODc/audio.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '2d5e1780-1117-5790-a825-c5ea6b84245d'::uuid, p.id, 'مقدمة', 'هذه مقدمة بسيطة عن البودكاست، لماذا بدأته، متى ستتم إذاعة الحلقات وماهو محتواه. Instagram: @coach.shaima.alabbasi (English) @shaima.alabbasi.coach (Arabic) Powered by Podeo — Listen to this episode', 'https://media.podeo.co/episodes/MzIwODg/audio.mp3',
       298, '2023-03-22T07:00:00+00:00'::timestamptz, 'https://media.podeo.co/episodes/MzIwODg/image.jpg?ivc=1715770585', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000001'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://media.podeo.co/episodes/MzIwODg/audio.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '094bf345-0fa6-5415-ad99-41ba3324506c'::uuid, p.id, 'Introduction', 'This is an intro about my podcast, explaining when episodes will be released, the language and who is it for. let me know which language you prefer by dropping me line via DM on Instagram: @coach.shaima.alabbasi (English) or @shaima.alabbasi.coach (Arabic) Instagram: @coach.shaima.alabbasi (English) @shaima.alabbasi.coach (Arabic) Powered by Podeo — Listen to this episode', 'https://media.podeo.co/episodes/MzIwODk/audio.mp3',
       212, '2023-03-21T12:00:00+00:00'::timestamptz, 'https://media.podeo.co/episodes/MzIwODk/image.jpg?ivc=1715770590', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000001'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://media.podeo.co/episodes/MzIwODk/audio.mp3'
  )
on conflict (id) do nothing;


-- Eh el 3elaka - إيه العلاقة (28 episodes)

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'f8aa3e64-da9c-5e9d-bcb0-7dbe3fbde551'::uuid, p.id, 'الحلقة ٢٨: السعادة في العلاقات', 'ازاي نعرف ننبسط في علاقتنا.', 'https://anchor.fm/s/106cad4a4/podcast/play/104877203/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-6-1%2F403113013-44100-1-73672754c07f614b.mp3',
       921, '2025-02-28T08:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/43989233/cdb13367a6aced57.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000002'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/106cad4a4/podcast/play/104877203/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-6-1%2F403113013-44100-1-73672754c07f614b.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '395e9ba1-a031-5284-a48d-d47b78c01054'::uuid, p.id, 'الحلقة ٢٧: فن التواصل (الجزء الثاني)', 'عن علم وفن التواصل مع الشريك للوصول لعلاقة ناجحة.', 'https://anchor.fm/s/106cad4a4/podcast/play/104877195/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-6-1%2F403112994-44100-1-9da82d4d8e7596d6.mp3',
       900, '2025-02-21T05:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/43989233/da2bdba900b9947e.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000002'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/106cad4a4/podcast/play/104877195/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-6-1%2F403112994-44100-1-9da82d4d8e7596d6.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '8d043d63-ddb5-523c-887c-9d56e7a750db'::uuid, p.id, 'الحلقة ٢٦ : فن التواصل (الجزء الاول)', 'عن علم و فن التواصل مع الشريك للوصول لعلاقة أنجح.', 'https://anchor.fm/s/106cad4a4/podcast/play/104877205/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-6-1%2F403113000-44100-1-25d1ed929f41a23c.mp3',
       1416, '2025-02-13T09:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/43989233/634407849ed8c2ae.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000002'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/106cad4a4/podcast/play/104877205/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-6-1%2F403113000-44100-1-25d1ed929f41a23c.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '8c7fb894-86a2-5e80-8bb3-73e6d3152ab8'::uuid, p.id, 'الحلقة ٢٥ : لغات الحب', 'نظرية لغات الحب الخمسة لجاري شابمان حتساعدنا نحس إننا دايما في حالة حب و ده حيخلينا نخانق أقل.', 'https://anchor.fm/s/106cad4a4/podcast/play/104877200/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-6-1%2F403113002-44100-1-41732d12e7348855.mp3',
       771, '2025-02-07T11:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/43989233/46bd1204714ca8c8.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000002'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/106cad4a4/podcast/play/104877200/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-6-1%2F403113002-44100-1-41732d12e7348855.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'eec048c2-c550-5858-900b-cffa2adc5a9b'::uuid, p.id, 'الحلقة ٢٤ : أنواع التعلق', 'عن نظرية التعلق وتطبيقها في العلاقات.', 'https://anchor.fm/s/106cad4a4/podcast/play/104877201/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-6-1%2F403113008-44100-1-2b4ef5dd2af092e9.mp3',
       632, '2025-01-30T06:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/43989233/5d26b3142b1187b7.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000002'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/106cad4a4/podcast/play/104877201/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-6-1%2F403113008-44100-1-2b4ef5dd2af092e9.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'ada1defa-eb39-5ca9-8967-53e881f932f0'::uuid, p.id, 'الحلقة ٢٣: مراحل العلاقات', 'من حلاوة البدايات للخلافات مراحل بيمر بيها كل الازواج في العلاقة . ازاي نقدر نفهمها و نتعامل معاها؟', 'https://anchor.fm/s/106cad4a4/podcast/play/104877202/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-6-1%2F403113015-44100-1-aea986e622718c38.mp3',
       619, '2025-01-24T12:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/43989233/49f59f95a42c5a68.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000002'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/106cad4a4/podcast/play/104877202/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-6-1%2F403113015-44100-1-aea986e622718c38.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '0c4dfd41-87a8-564e-bd9c-e677c1741ec1'::uuid, p.id, 'الحلقة ٢٢ : اختيار شريك الحياة', 'اختيار شريك الحياة هي أول خطوة في نجاح العلاقة. في الحلقة ده حنشوف ازاي نختار صح أو على الاقل نفهم اختياراتنا.', 'https://anchor.fm/s/106cad4a4/podcast/play/104877198/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-6-1%2F403113004-44100-1-b10acc06dadfc3e9.mp3',
       556, '2025-01-16T14:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/43989233/afb9708eeae17bb6.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000002'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/106cad4a4/podcast/play/104877198/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-6-1%2F403113004-44100-1-b10acc06dadfc3e9.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '17207443-4b31-575c-9f5f-68be7a938dff'::uuid, p.id, 'الحلقة ٢١: فن العلاقات الزوجية', 'الحلقة الاولى من الموسم الثالث. مقدمة عن تعريف العلاقة وأهمية الاستثمارفي العلاقات.', 'https://anchor.fm/s/106cad4a4/podcast/play/104877197/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-6-1%2F403113001-44100-1-5e3e0e23d036adf5.mp3',
       196, '2025-01-10T12:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/43989233/8c1bbf48516ec6fc.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000002'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/106cad4a4/podcast/play/104877197/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-6-1%2F403113001-44100-1-5e3e0e23d036adf5.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '8d40dfc7-580d-54a4-ad32-d94be4c39ba8'::uuid, p.id, 'الحلقة ٢٠: أزمة منتصف العمر', 'في الحلقة الاخيرة من الموسم الثاني بنتكلم عن تأثير أزمة منتصف العمر على العلاقات وكيفية المرور منها بسلام.', 'https://anchor.fm/s/106cad4a4/podcast/play/104877215/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-6-1%2F403113005-44100-1-939878de26a4f245.mp3',
       2624, '2024-11-28T06:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/43989233/673cb6e4deb3d113.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000002'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/106cad4a4/podcast/play/104877215/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-6-1%2F403113005-44100-1-939878de26a4f245.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '698e5fa9-91d8-56a8-aa7a-2ef8cefafac4'::uuid, p.id, 'الحلقة ١٩ : جوازة ترانزيت', 'علاقات كثير بتكون عن بعد خاصة في ظل الضغوطات الاقتصادية الحالية الراجل بيحتاج يسافر للعمل ويسيب اسرته. حبينا في الحلقة ده نلقي نظرة على التحديات البتواجه الازواج في التجربة ده.', 'https://anchor.fm/s/106cad4a4/podcast/play/104877213/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-6-1%2F403112999-44100-1-dbf2afab45ea492d.mp3',
       2338, '2024-09-26T07:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/43989233/d36ff6692d7443ed.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000002'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/106cad4a4/podcast/play/104877213/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-6-1%2F403112999-44100-1-dbf2afab45ea492d.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '04f7b655-1b65-5f1c-be7c-c2114d84c46d'::uuid, p.id, 'الحلقة ١٨: بنت بلدي ولا', 'عن تجربة الزواج من أجنية', 'https://anchor.fm/s/106cad4a4/podcast/play/104877216/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-6-1%2F403113017-44100-1-d4f99bf31475ee6b.mp3',
       2367, '2024-06-06T07:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/43989233/d54f3c6f0bf120db.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000002'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/106cad4a4/podcast/play/104877216/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-6-1%2F403113017-44100-1-d4f99bf31475ee6b.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '22134830-d1b5-5965-815c-ac541423c663'::uuid, p.id, 'الحلقة ١٧: الرجالة عايزين إيه؟', 'خلافات زوجية كثير بتحصل بسبب جهل الطرفين بهما عايزين إيه من بعض،فحالولنا نقرب المسافات بنقاش عن الحاجات الرجالة عايزنها من شريكة حياتهم', 'https://anchor.fm/s/106cad4a4/podcast/play/104877223/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-6-1%2F403113018-44100-1-12aa308479b78b4f.mp3',
       3600, '2024-05-23T08:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/43989233/a3dc35957da907da.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000002'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/106cad4a4/podcast/play/104877223/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-6-1%2F403113018-44100-1-12aa308479b78b4f.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '279a970e-dcc1-563e-a3f6-61754d597ff0'::uuid, p.id, 'الحلقة ١٦: سنة أولى جواز', 'السنة الأولي من الجواز بتكون نقطة تحول في حياة أى واحد، حبينا نناقش التحديات بتاعت الفطرة ده', 'https://anchor.fm/s/106cad4a4/podcast/play/104877214/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-6-1%2F403113020-44100-1-5d000aadad92d044.mp3',
       2204, '2024-05-17T08:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/43989233/d8f74df063cfc029.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000002'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/106cad4a4/podcast/play/104877214/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-6-1%2F403113020-44100-1-5d000aadad92d044.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'eb6da063-2d5a-5791-a24c-742e2b044ab8'::uuid, p.id, 'الحلقة ١٥: كل البنات حلوين', 'لما راجل يصاحب كذا مرة ومافيش ولا علاقة تكمل', 'https://anchor.fm/s/106cad4a4/podcast/play/104877226/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-6-1%2F403113022-44100-1-c56e2c4dfa3f28ae.mp3',
       3753, '2024-05-09T06:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/43989233/22855505adb3194a.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000002'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/106cad4a4/podcast/play/104877226/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-6-1%2F403113022-44100-1-c56e2c4dfa3f28ae.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'dc222084-bf4a-56c4-bc93-ebbc59f41977'::uuid, p.id, 'الحلقة ١٤: ذيل الكلب', 'الرجالة بتخون لية؟', 'https://anchor.fm/s/106cad4a4/podcast/play/104877220/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-6-1%2F403113019-44100-1-f1a31770e8b351d6.mp3',
       3131, '2024-05-02T10:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/43989233/b945811faca16c58.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000002'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/106cad4a4/podcast/play/104877220/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-6-1%2F403113019-44100-1-f1a31770e8b351d6.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '591819b1-2e7c-5a03-9be2-8272a1f0b2b2'::uuid, p.id, 'الحلقة ١٣: يا أرض اتهدي', 'في الحلقة الأولى من الموسم الثاني بنناقش الأنا المتضخمة عند الرجالة وتأثرها على الستات في العلاقة', 'https://anchor.fm/s/106cad4a4/podcast/play/104877212/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-6-1%2F403113011-44100-1-fcbe58ec35c8c9d7.mp3',
       2242, '2024-04-24T14:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/43989233/42357283dcbc360a.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000002'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/106cad4a4/podcast/play/104877212/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-6-1%2F403113011-44100-1-fcbe58ec35c8c9d7.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '6c12cfc9-6cde-533b-98b7-555f34c7b479'::uuid, p.id, 'الحلقة ١٢: سيب تليفونك', 'في الحلقة الأخيرة من الموسم الأول من بودكاست إيه العلاقة بنناقش تأثير التليفون واستخداماته المتعددة علي الأزواج والعلاقات', 'https://anchor.fm/s/106cad4a4/podcast/play/104877225/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-6-1%2F403113021-44100-1-3a6d535615ef9251.mp3',
       3627, '2024-02-07T09:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/43989233/1266946ffd1467be.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000002'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/106cad4a4/podcast/play/104877225/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-6-1%2F403113021-44100-1-3a6d535615ef9251.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '507c2b31-75ff-5fbe-80b8-4f357423fd1f'::uuid, p.id, 'الحلقة ١١ : عودة الزوج الضال', 'في الحلقة ده بنناقش ازاي اثنين اتطلقوا عشان طرف من الطرفين غلط وبعد كدا رجعوا لبعض تاني', 'https://anchor.fm/s/106cad4a4/podcast/play/104877211/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-6-1%2F403113010-44100-1-53a6cb25f5a14592.mp3',
       2253, '2024-02-01T06:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/43989233/bfa8cfbb728186d7.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000002'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/106cad4a4/podcast/play/104877211/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-6-1%2F403113010-44100-1-53a6cb25f5a14592.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '0909fc1e-7fd8-5674-85da-605e2c2b2cc1'::uuid, p.id, 'الحلقة ١٠: الفرصة الثانية', 'الحياة ممكن تضحكلنا بعد تجربة الطلاق و تدينا فرصة ثانية. في الحلقة ده بنناقش تجربة الجواز الثاني و التحديات البتواجه الازواج في التجربة ده', 'https://anchor.fm/s/106cad4a4/podcast/play/104877219/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-6-1%2F403113016-44100-1-a246c9944e9a4cca.mp3',
       2988, '2024-01-25T20:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/43989233/199b20f5a4390a5d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000002'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/106cad4a4/podcast/play/104877219/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-6-1%2F403113016-44100-1-a246c9944e9a4cca.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'b050b96d-af2b-5ac7-94b1-128d07b88926'::uuid, p.id, 'الحلقة ٩ : وأنا مال أهلي', 'الطلاق من وجهة نظر الأطفال', 'https://anchor.fm/s/106cad4a4/podcast/play/104877206/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-6-1%2F403113007-44100-1-82658ec97b5d5f36.mp3',
       1727, '2024-01-17T06:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/43989233/7acbcc809053f3e6.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000002'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/106cad4a4/podcast/play/104877206/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-6-1%2F403113007-44100-1-82658ec97b5d5f36.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '8bae6207-9df6-51ba-8317-dd5dc2292a05'::uuid, p.id, '!الحلقة ٨ : طلقني،طلقني، طلقني', 'الطلاق من وجهة نظر الست', 'https://anchor.fm/s/106cad4a4/podcast/play/104877224/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-6-1%2F403113024-44100-1-a794c6721534f91b.mp3',
       3069, '2024-01-10T06:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/43989233/7745d169d8f0f4e1.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000002'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/106cad4a4/podcast/play/104877224/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-6-1%2F403113024-44100-1-a794c6721534f91b.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '6aebe777-222f-5429-ad74-4b3ac8de6912'::uuid, p.id, '!الحلقة ٧ : إنتي طالق', 'الطلاق من وجهة نظر الراجل', 'https://anchor.fm/s/106cad4a4/podcast/play/104877210/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-6-1%2F403113003-44100-1-37bc3d1255bab7cd.mp3',
       2343, '2024-01-03T07:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/43989233/fbdf43de8f667d62.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000002'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/106cad4a4/podcast/play/104877210/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-6-1%2F403113003-44100-1-37bc3d1255bab7cd.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '828af5d3-bd78-57d4-a02f-465eeee78d53'::uuid, p.id, 'الحلقة ٦ : الدور على مين؟', 'من ضمن صراعات الأسر في الزمن ده هي الأدوار اللي بيلعبها الزوج و الزوجة و الأب و الأم في الحياة اليومية، و بيأثر جدا على العلاقة الزوجية. في الحلقة ده بناقش صراع المرأة وتغيب الرجل أو تقصيره في أداء أدواره و بنسأل الدور على مين؟', 'https://anchor.fm/s/106cad4a4/podcast/play/104877217/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-6-1%2F403113012-44100-1-b8e42d20be825b00.mp3',
       2586, '2023-12-27T08:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/43989233/634ac31438f3584a.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000002'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/106cad4a4/podcast/play/104877217/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-6-1%2F403113012-44100-1-b8e42d20be825b00.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'bb7f086c-dcc9-5cc2-a161-c6a63eed9502'::uuid, p.id, 'الحلقة ٥ : عش الزوجية', 'في الحلقة ده من بودكاست ايه العلاقة حابينا نفهم ابعاد مرحلة توضيب البيوت اللي ازواج كثير بيقعوا في مشاكل خلالها وازاي ممكن نتخطاها', 'https://anchor.fm/s/106cad4a4/podcast/play/104877208/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-6-1%2F403113006-44100-1-f8b39349f8f69150.mp3',
       1914, '2023-12-19T21:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/43989233/57ce47d42ebd7d2b.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000002'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/106cad4a4/podcast/play/104877208/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-6-1%2F403113006-44100-1-f8b39349f8f69150.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'bdbc0349-5aff-5caa-84ea-7336ed538f0e'::uuid, p.id, 'الحلقة ٤: أنت عامل إيه؟', 'في كثير من الأوقت بنشاور على الطرف الثاني في الخلافات الزوجية و بننسى نبص على نفسنا و نشوف أنا مسؤول إزاي في المشكلة ده. في الحلقة الرابعة بنناقش أهمية إن الواحد يشتغل على نفسه مش بس عشان يطورها بس عشان ده حيكون له مردود إيجابي على علاقتي بشريكي.', 'https://anchor.fm/s/106cad4a4/podcast/play/104877199/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-6-1%2F403112995-44100-1-bc0a74972752945d.mp3',
       2949, '2023-10-11T05:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/43989233/5b64c5cb0fd00286.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000002'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/106cad4a4/podcast/play/104877199/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-6-1%2F403112995-44100-1-bc0a74972752945d.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '8335f233-2085-5f5f-b304-944f854232bc'::uuid, p.id, 'الحلقة ٣ : قطر الجواز', 'في الحلقة الثالثة بنناقش التحديات البتواجه الشخص الماتجوزش و ازاي يتعامل مع المجتمع و مع نفسه', 'https://anchor.fm/s/106cad4a4/podcast/play/104877209/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-6-1%2F403113009-44100-1-223cecfdf50b831c.mp3',
       2003, '2023-10-04T05:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/43989233/438d7dc1824b2e66.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000002'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/106cad4a4/podcast/play/104877209/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-6-1%2F403113009-44100-1-223cecfdf50b831c.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '4863422f-caa7-5f9b-a696-fa506fa8b1b5'::uuid, p.id, 'الحلقة ٢: تحب و لا تتحب؟', 'هل انت الشخص البيحب ولا بيتحب أكثر في العلاقة؟ عمرك حاسيت أن عندك مشكلة و مش قادر تحس بمشاعر الحب الرومانسية مع شريكك أو شريكتك؟ في الحلقة الثانية بنناقش الأبعاد النفسية والنفس اجتماعية عند الأشخاص البتتحب أكثر ومضايقين وحاسين أن فايتهم حاجة', 'https://anchor.fm/s/106cad4a4/podcast/play/104877218/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-6-1%2F403113023-44100-1-5776a7f5ce373510.mp3',
       2520, '2023-09-27T05:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/43989233/55cb071c8d2ed479.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000002'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/106cad4a4/podcast/play/104877218/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-6-1%2F403113023-44100-1-5776a7f5ce373510.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '64d2cda6-dc52-5108-adb8-e5f99b086bb9'::uuid, p.id, 'الحلقة ١: يلا نتخانق', 'الخناق جزء من كل العلاقات. في الحقة الاولى من بودكاست ايه العلاقة حبينا نتناقش أكثر حاجة بتبوظ العلاقات...وهي الخناقات. مين بيتخانق أكثر، الستات ولا الرجالة؟ الستات بتتخانق ازاي والرجالة بتتخانق ازاي؟ ازاي نخلي الخناقة ما تكبرش؟', 'https://anchor.fm/s/106cad4a4/podcast/play/104877221/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-6-1%2F403113014-44100-1-4ceeafab774405b8.mp3',
       3205, '2023-09-18T10:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/43989233/baabfd6a7e36336f.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000002'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/106cad4a4/podcast/play/104877221/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-6-1%2F403113014-44100-1-4ceeafab774405b8.mp3'
  )
on conflict (id) do nothing;


-- المدرب المحترف (129 episodes)

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '6f5a9bb8-ed40-57bc-bb17-efdde516b63a'::uuid, p.id, 'قد يتم استبعادك لوظيفة اذا لم تكن على دراية بهذا السلوك', 'هل يتم استبعادي من التقدم على رشيقة اذا كنت كثير التنقل بين الوظائف ؟', 'https://anchor.fm/s/39ada12c/podcast/play/53963760/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2022-5-25%2F273545818-44100-1-e40952b1e0c49.m4a',
       219, '2022-06-25T12:55:02+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/53963760/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2022-5-25%2F273545818-44100-1-e40952b1e0c49.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '570d5eaa-4373-5e9d-8cf8-766d3646adbd'::uuid, p.id, 'الشهادة الاكاديمية ام الدورات التدريبية', 'من الاهم في بيئة العمل الخبرة والشهادة الاكاديمية ام الخبرة والدورات التدريبية', 'https://anchor.fm/s/39ada12c/podcast/play/48200729/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2022-1-25%2F250446558-44100-1-1e6b24ee23527.m4a',
       351, '2022-02-25T13:33:50+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/48200729/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2022-1-25%2F250446558-44100-1-1e6b24ee23527.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '9efced70-9f92-5145-adac-9fae902faa12'::uuid, p.id, 'اضافة اثرائية لكل المتابعين وبالخصوص من بدأ بانشاء قناته المعنية بمهارات التدريب والالقاء', 'اضف هذه الركيزة وستلاحظ الفارق الكبير', 'https://anchor.fm/s/39ada12c/podcast/play/30642564/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-3-3%2F171947146-44100-1-71f30381a9462.m4a',
       435, '2021-04-03T18:32:57+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/30642564/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-3-3%2F171947146-44100-1-71f30381a9462.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'a8199caf-494d-5d89-885a-789ad1bc928c'::uuid, p.id, 'ملاحظات تتعلق بنماذج برامج تدريب المدربين', 'التركيز على هذه الملاحظة كفيل باحداث نقلة نوعية في صقل مهاراتك التدريبية', 'https://anchor.fm/s/39ada12c/podcast/play/30638032/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-3-3%2F171921475-44100-1-22b979433451f.m4a',
       865, '2021-04-03T17:08:07+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/30638032/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-3-3%2F171921475-44100-1-22b979433451f.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '19388805-b4de-57f1-94b5-92afeecc2148'::uuid, p.id, 'اسهل واكثر طريقة استخداما في بدء برزنتيشن', 'هذه الطريقة الاكثر استخداما', 'https://anchor.fm/s/39ada12c/podcast/play/30582844/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-3-2%2F171699997-44100-1-ccc28fef74933.m4a',
       224, '2021-04-02T20:53:58+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/30582844/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-3-2%2F171699997-44100-1-ccc28fef74933.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '2c3a9617-0808-5689-958c-9fa9663cbbab'::uuid, p.id, 'ما بعد الحلقة الاخيرة', 'العادة تعيدني من جديد', 'https://anchor.fm/s/39ada12c/podcast/play/30476236/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-3-1%2F171266646-44100-1-8133dfac2838e.m4a',
       259, '2021-04-01T06:00:21+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/30476236/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-3-1%2F171266646-44100-1-8133dfac2838e.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'c5bc9dd2-b029-5874-bbbc-3c9a7b7ac17f'::uuid, p.id, 'قد تكون هذه الحلقة هي ختام سلسلة مهارات الحديث العام', 'نصيحتين وبعدها تمنياتنا لكم بالتقدم والنمو والازدهار', 'https://anchor.fm/s/39ada12c/podcast/play/29519462/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-2-20%2F167212622-44100-1-44fcba9d7d932.m4a',
       522, '2021-03-20T17:44:33+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/29519462/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-2-20%2F167212622-44100-1-44fcba9d7d932.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'bf0e9d64-dfb5-5b58-a2e0-aab5ad46e498'::uuid, p.id, 'عناصر مغفول عنها في معادلة النجاح', 'ما رأيك بهذه الرؤية ؟ موضوع يستحق التأمل', 'https://anchor.fm/s/39ada12c/podcast/play/29127898/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-2-16%2F165682613-44100-1-523bf60099d8.m4a',
       362, '2021-03-16T21:24:35+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/29127898/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-2-16%2F165682613-44100-1-523bf60099d8.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'a81ac8b9-ee6c-5bc4-9601-be2479fc707a'::uuid, p.id, 'ماذا لو اتفقت مع معهد او مركز تدريب لتقديم محتوى تدريبي ثم استقال الشخص الذي اتفقت معه', 'كيف تتصرف ؟', 'https://anchor.fm/s/39ada12c/podcast/play/28782039/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2021-03-12%2F17caead6abce170e8fd8d44314467eed.m4a',
       976, '2021-03-12T16:09:11+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/28782039/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2021-03-12%2F17caead6abce170e8fd8d44314467eed.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '3288a749-d815-5a86-8c0d-7019d4d7922c'::uuid, p.id, 'جمع المعلومات وتحليلها دعامة لا يمكن اغفالها قبل تقديم اي برزينتيشن', 'لجمع المعلومات فوائد جمة للمتحدث والمستمع فلا تهمل هذه الخطوة', 'https://anchor.fm/s/39ada12c/podcast/play/28372516/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-2-8%2F162770820-44100-1-545baefab5a17.m4a',
       504, '2021-03-08T17:16:37+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/28372516/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-2-8%2F162770820-44100-1-545baefab5a17.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '90dbfe5e-034b-549c-938e-fe0e2c688166'::uuid, p.id, 'عجبا من هذه الدراسة فلا تفوت فرصة الاستفادة منها في مسارعة تنمية مهاراتك وتحقيق اهدافك', 'اثر التمرين الذهني ومقارنته بالتمرين البدني', 'https://anchor.fm/s/39ada12c/podcast/play/28052501/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-2-5%2F161789819-44100-1-65d5ff7658a5c.m4a',
       321, '2021-03-05T18:15:30+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/28052501/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-2-5%2F161789819-44100-1-65d5ff7658a5c.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '7ed1a977-a071-5fbe-9c47-18d95e5f2c7e'::uuid, p.id, 'تجربة حقيقة لاحدى تدريباتي بدون اي مونتاج', 'اتمنى ان تجدوا فيها الحافز الصادق لان تبدأوا رحلتكم في عالم التدريب', 'https://anchor.fm/s/39ada12c/podcast/play/27752712/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2021-03-03%2F934883e7f102a6739939b9fc997709b5.m4a',
       497, '2021-03-03T17:21:16+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/27752712/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2021-03-03%2F934883e7f102a6739939b9fc997709b5.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '5066d3a8-c8a9-5f75-8071-b0396089cd38'::uuid, p.id, 'كل تأخيرة فيها خيرة ولكن بشرط ...', '" و عسى ان تكرهوا شيئا ويجعل الله فيه خيرا كثيرا"', 'https://anchor.fm/s/39ada12c/podcast/play/27463935/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-1-26%2F159279433-44100-1-0732c1bcc9215.m4a',
       198, '2021-02-26T18:23:06+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/27463935/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-1-26%2F159279433-44100-1-0732c1bcc9215.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '7a880877-b05c-5e40-b26b-5d263fb79e37'::uuid, p.id, 'رحلة اكتشاف الفرص', 'اكتشاف الفرص رحلة وليست خطوة', 'https://anchor.fm/s/39ada12c/podcast/play/27336835/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-1-24%2F158574086-44100-1-3dcfa05b7f67e.m4a',
       347, '2021-02-24T19:40:28+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/27336835/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-1-24%2F158574086-44100-1-3dcfa05b7f67e.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'dbdd8642-6055-5929-b3f6-5feceb8d6ca1'::uuid, p.id, 'السهل الممتنع فيما يتعلق ببناء العادات', 'تغيير العادات يتطلب خلخلة العادات المترسخة واذابتها ثم احداث التغيير المطلوب واخيرا ترسيخ العادات الجديدة', 'https://anchor.fm/s/39ada12c/podcast/play/27253365/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2021-02-23%2F70df34e453544419d2dbac5b8e969fc7.m4a',
       456, '2021-02-23T21:45:09+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/27253365/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2021-02-23%2F70df34e453544419d2dbac5b8e969fc7.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'ea5acfae-219e-547d-ac11-6301d30441cf'::uuid, p.id, 'تعرف على احدى ادوات تسريع تحقيق هدفك في احتراف التدريب', 'هذه الاداة مستخلصة من دراسة اجراها جيم كوليينز ولمزيد من المعلومات حول الدراسة الرجاء مراجعة كتاب "من جيد الى عظيم"', 'https://anchor.fm/s/39ada12c/podcast/play/26994602/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-1-20%2F157145292-44100-1-e5875e86dc58b.m4a',
       723, '2021-02-20T15:52:13+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/26994602/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-1-20%2F157145292-44100-1-e5875e86dc58b.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '808e26df-5ce0-5e85-ad4d-83cae912ce1a'::uuid, p.id, 'طريقتي الخاصة في التدرب على مهارات الالقاء', 'عادة تنجح معي هذه الطريقة بنسبة تتجاوز ال ٩٠٪؜', 'https://anchor.fm/s/39ada12c/podcast/play/26902000/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-1-18%2F156527878-44100-1-450ada85c644b.m4a',
       523, '2021-02-18T18:23:20+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/26902000/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-1-18%2F156527878-44100-1-450ada85c644b.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'cdde4a25-a43d-5e28-ba29-f1a183e3c111'::uuid, p.id, 'من الاخطاء الفادحة', 'انتبه حتى لا تقع في مثل هذا الخطأ', 'https://anchor.fm/s/39ada12c/podcast/play/26849903/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-1-17%2F156198516-44100-1-3bafc2af2f8af.m4a',
       502, '2021-02-17T17:46:10+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/26849903/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-1-17%2F156198516-44100-1-3bafc2af2f8af.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '919b4167-74c5-5fd2-9499-41a4710ac161'::uuid, p.id, 'بعيدا عن التدريب والالقاء من جانب وقريب من جانب اخر', 'التنقل الغير موجهة وبطريقة عشوائية قد يدمر حياتك المهنية', 'https://anchor.fm/s/39ada12c/podcast/play/26690851/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2021-02-14%2F59bb90f9b9f93f3ed80de64b14a573e3.m4a',
       469, '2021-02-14T15:12:45+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/26690851/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2021-02-14%2F59bb90f9b9f93f3ed80de64b14a573e3.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '1d58facd-1f67-5076-aa08-ea3d64fba698'::uuid, p.id, 'تعرف معي على تمرين بسيط وفعال لتنمية مهارة الحديث العام', 'يختبئ النجاح تحت غطاء العديد من المبادئ والمهارات البسيطة التي يستخف بها الناس بحثا عن اسرار النجاح. والحقيقة ان لا اسرار للنجاح ولكن العمل الدؤوب والمرشد النصوح يصنع الفارق بين تحقيق الرغبات من عدمها', 'https://anchor.fm/s/39ada12c/podcast/play/26499058/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-1-10%2F153861203-44100-1-3d0710d0b201e.m4a',
       413, '2021-02-10T12:30:02+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/26499058/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-1-10%2F153861203-44100-1-3d0710d0b201e.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '7391d51c-188b-5d65-99c2-bfd697494bd9'::uuid, p.id, 'تعرف على احد تطبيقات مهارات الالقاء المرتبطة بالتسويق', 'هناك بعض الحالات التي يكون فيها السؤال عن طلب عرض تقديمي ولكن الغرض الغير مباشر اهم من نفس السؤال المباشر. انتبه وتعلم كيف تجيب عن هذه النوعية من الاسئلة', 'https://anchor.fm/s/39ada12c/podcast/play/26404499/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-1-8%2F153242302-44100-1-c50b1943331a6.m4a',
       448, '2021-02-08T17:13:23+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/26404499/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-1-8%2F153242302-44100-1-c50b1943331a6.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'ebe38100-eef0-5cb1-b815-2dcd237a94d7'::uuid, p.id, 'كيف تتصرف اذا وجهت عقبة او فشل مؤقت على قارعة طريق تحقيق هدف معين', '٣ افكار لتساعدك على المضي قدما وتحقيق اهدافك', 'https://anchor.fm/s/39ada12c/podcast/play/26350962/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-1-7%2F152902728-44100-1-8cdcd74b666ad.m4a',
       399, '2021-02-07T19:42:41+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/26350962/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-1-7%2F152902728-44100-1-8cdcd74b666ad.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '8aeaaf71-8ff9-56f1-803a-54b2a56a8118'::uuid, p.id, 'تعلم كيف تغير السياق لشد اهتمام الجمهور بناء على الفئة العمرية والجنس', 'باستخدام التفكير بطريقة ماذا لو كانت الفئة من نوع معين كيف يمكن ان اشد انتباههم وربط محتوى التدريب بهذا الاهتمام', 'https://anchor.fm/s/39ada12c/podcast/play/26261462/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-1-5%2F152316496-44100-1-814362473e2c9.m4a',
       764, '2021-02-05T15:44:09+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/26261462/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-1-5%2F152316496-44100-1-814362473e2c9.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '07bf615e-ad0b-55e5-a6ee-daa2bf332d8f'::uuid, p.id, 'كيف يمكن ان تكتسب الحق في الحديث عن محتوى لا تمتلك فيه اي خبرة وتكسب المستمعين في نفس الوقت', 'عندما تمتلك رغبة في الحديث عن محتوى و يعيقك عن البدء نقص الخبرة. ماذا تصنع؟', 'https://anchor.fm/s/39ada12c/podcast/play/26142416/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-1-3%2F151567425-44100-1-0a98169931ae6.m4a',
       556, '2021-02-03T13:45:41+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/26142416/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-1-3%2F151567425-44100-1-0a98169931ae6.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '246e8cd9-a318-5473-a606-bcb653744c2b'::uuid, p.id, 'احذر من فكرة الاخطاء القاتلة في عالم التدريب', 'كيف يمكن تفادي الاخطاء القاتلة اذا كانت موجودة وماذا لو لم تكن هناك اخطاء قاتلة وهل الاخطاء هي امر سيء او امر جيد', 'https://anchor.fm/s/39ada12c/podcast/play/26116209/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-1-2%2F151382653-44100-1-350fcd4229a0b.m4a',
       570, '2021-02-02T20:15:27+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/26116209/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-1-2%2F151382653-44100-1-350fcd4229a0b.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'f973cd15-0cb8-5993-a3ba-bd8cf3fb8941'::uuid, p.id, 'اسهل طريقة لتحقيق هدف معين ان تبحث عن شخص حقق نفس الهدف واتبع استراتيجيته ثم عدل عليها الى ان تصل', 'فما هي استراتيجية افضل المتحدثين في زماننا ؟', 'https://anchor.fm/s/39ada12c/podcast/play/25688257/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-0-25%2F148673287-44100-1-c3986d2958682.m4a',
       435, '2021-01-25T12:10:12+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/25688257/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-0-25%2F148673287-44100-1-c3986d2958682.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '241ca9e2-f2ab-5e48-a6ad-f32166f98bd0'::uuid, p.id, 'تعلم كيف توسع من حصيلتك اللغوية حتى يسهل عليك التعبير عن افكارك بسلاسة', 'هناك العديد من الطرق لتنمية مفرداتك اللغوية، تعرف وتدرب عليها', 'https://anchor.fm/s/39ada12c/podcast/play/25651053/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-0-24%2F148413955-44100-1-6423f321d60a.m4a',
       431, '2021-01-24T16:37:39+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/25651053/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-0-24%2F148413955-44100-1-6423f321d60a.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '54dd2c18-7616-57f3-bf6e-093c20a39d55'::uuid, p.id, 'انتبه لنقطة مهمة عن اختيارك لاحد مساري الالقاء', 'المسار الاول: الحفظ واستظهار المحتوى كلمة بكلمة ، والمسار الثاني: الارتجال', 'https://anchor.fm/s/39ada12c/podcast/play/25529351/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-0-21%2F147608505-44100-1-de64406306b06.m4a',
       336, '2021-01-21T21:03:22+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/25529351/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-0-21%2F147608505-44100-1-de64406306b06.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'dedd055d-ad9d-509e-b90c-2ca4190ea138'::uuid, p.id, 'اهم ٣ محطات في رحلة احتراف التدريب ومهارات الالقاء', 'محطة البحث عن الشغف و محطة اكتساب مهارات الالقاء ومحطة ما بعد اكتساب مهارات الالقاء', 'https://anchor.fm/s/39ada12c/podcast/play/25428061/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2021-01-20%2F8a68208967b709cd94fc0ca8b70dbbe2.m4a',
       527, '2021-01-20T13:28:12+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/25428061/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2021-01-20%2F8a68208967b709cd94fc0ca8b70dbbe2.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '190aa64d-b51e-50a6-98ed-b9ad00bbeb48'::uuid, p.id, 'اغرب ما واجهني في بدايات رحلة تعلم مهارات الالقاء', 'السحر في البدء والنمو والتقدم في الاستمرارية', 'https://anchor.fm/s/39ada12c/podcast/play/25370529/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-0-18%2F146609459-44100-1-637e991fb514c.m4a',
       595, '2021-01-18T16:59:53+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/25370529/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-0-18%2F146609459-44100-1-637e991fb514c.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '65cfefa9-8e59-5236-96dd-9a5d64117cee'::uuid, p.id, 'تأكد من وجود هذه اللمسة في نهاية كل فقرة مركزية في حديثك لإضفاء قيمة لجمهورك', 'المعرفة بدون عمل ماهو الا قوة كامنة لذا عليك ان تتأكد ان جمهورك ينقل المعرفة من مرحلة التعلم السلبي الى التعلم النشط وذلك من خلال التطبيق العملي', 'https://anchor.fm/s/39ada12c/podcast/play/25326154/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-0-17%2F146320877-44100-1-41e79d41e6363.m4a',
       388, '2021-01-17T20:14:25+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/25326154/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-0-17%2F146320877-44100-1-41e79d41e6363.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'daf1ad53-5534-5676-8ef8-fbc8e6ff40ca'::uuid, p.id, 'تعلم فن استخدام الوقفات المفتعلة لاضفاء قيمة اضافية على مهاراتك في الالقاء', 'اتقان فن الوقفات قد يكون الفاصل ما بين حديث شيق واخر ممل', 'https://anchor.fm/s/39ada12c/podcast/play/25281573/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-0-16%2F146039892-44100-1-0063233ccdad3.m4a',
       588, '2021-01-16T15:21:49+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/25281573/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-0-16%2F146039892-44100-1-0063233ccdad3.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'f1d9ccc9-afb7-5f69-aae6-44efc62ac7c9'::uuid, p.id, 'دراسة حالة', 'تعرف على اهم ميزة في قصتنا لاحدى حالات النجاح وكيفية الاستفادة منها في مجال التدريب', 'https://anchor.fm/s/39ada12c/podcast/play/25242988/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2021-01-15%2F598eecc0ebbab647c1a68d2484953030.m4a',
       763, '2021-01-15T17:33:12+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/25242988/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2021-01-15%2F598eecc0ebbab647c1a68d2484953030.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '470bc204-5acb-5852-b16e-2d133f472157'::uuid, p.id, 'هل يتوجب عليك معرفة اجابات لكل الاسئلة المتوقعة طرحها في قاعة التدريب', 'وماذا لو سألك احد الجمهور سؤال وانت لا تعرف الاجابة. كيف تتصرف', 'https://anchor.fm/s/39ada12c/podcast/play/25240642/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-0-15%2F145791355-44100-1-4dc0608d5f368.m4a',
       610, '2021-01-15T16:37:14+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/25240642/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-0-15%2F145791355-44100-1-4dc0608d5f368.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '06c6b07c-ad08-5d01-b8cd-d3b8bff1d6f6'::uuid, p.id, 'تعرف على نموذج FEAR في صناعة بنية قصة متكاملة لاستخدامها في ايصال افكارك للمتدربين', 'القصة هي افضل وسيلة يمكن استخدامها في التدريب والتعليم. تعرف على ابسط بنية للقصة وحاول تقليدها لصناعة قصص من تجاربك الخاصة او تجارب الاخرين من حولك لتقديم الفائدة والمعرفة بشكل مبسط لجمهورك', 'https://anchor.fm/s/39ada12c/podcast/play/25189441/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-0-14%2F145471615-44100-1-77a55db98e282.m4a',
       608, '2021-01-14T15:41:23+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/25189441/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-0-14%2F145471615-44100-1-77a55db98e282.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '7fe744ab-eb00-598e-8932-de78347eb63a'::uuid, p.id, 'تعلم تفعيل وتنمية مهارات التواصل الغير لفظية', 'تعرف على اهم عناصر لغة الجسد في السيطرة على التوتر وزيادة الثقة وبناء قناة تواصل فعالة', 'https://anchor.fm/s/39ada12c/podcast/play/25092965/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-0-12%2F144871918-44100-1-521fc4bb4a19d.m4a',
       1333, '2021-01-12T16:02:53+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/25092965/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-0-12%2F144871918-44100-1-521fc4bb4a19d.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '24b21e10-2261-52d2-8f02-db0655d1a641'::uuid, p.id, 'تعرف على طريقة براين تراسي في التخلص من رهبة الجمهور ومخاوف الحديث العام وبناء الثقة', 'في هذا المقطع محورين رئيسيين: التخلص من المخاوف او الرهبة او الخجل وبناء الثقة ، والمحور الثاني: بناء ملكة الفصاحة وسلاسة التعبير', 'https://anchor.fm/s/39ada12c/podcast/play/25011422/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-0-11%2F144592635-44100-1-0fb6be2706904.m4a',
       1191, '2021-01-11T16:09:06+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/25011422/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-0-11%2F144592635-44100-1-0fb6be2706904.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '8e516369-08e0-5e3a-b977-ade136dafe0c'::uuid, p.id, 'بعض النصائح لتنمية الانضباط الذاتي للتقدم نحو تحقيق اهدافك', 'الانضباط هو الركيزة الاساسية التي مع وجودها يكون لعوامل النجاح الاخرى تأثير', 'https://anchor.fm/s/39ada12c/podcast/play/24965267/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-0-9%2F144091911-44100-1-3156bbfbbfe1e.m4a',
       541, '2021-01-09T16:45:52+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/24965267/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-0-9%2F144091911-44100-1-3156bbfbbfe1e.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'd736dcb1-e620-556a-b0a4-49cd7a456e36'::uuid, p.id, 'تعرف على عناصر جديدة من معادلة براين تراسي في مهارات الالقاء', 'تعرف على جمهورك وتعامل معهم كما تتعامل مع عملاء مشروع تجاري', 'https://anchor.fm/s/39ada12c/podcast/play/24961747/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-0-9%2F144070624-44100-1-87c8d63da48.m4a',
       391, '2021-01-09T14:42:54+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/24961747/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-0-9%2F144070624-44100-1-87c8d63da48.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'f64b03a2-48c2-5e80-abbe-46c24fb7960c'::uuid, p.id, 'تعرف على اسس الحديث الفعال وكيفية بناء الثقة واسهل طريقة للنجاح في هذا العالم', 'هذه الاسس والعوامل والطرق مستنبطة من خبرة "ديل كارنجي" الذي درب حوالي ٧٥٠ الف شخص للتمكن من مهارات الالقاء والحديث الفعال', 'https://anchor.fm/s/39ada12c/podcast/play/24927995/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-0-8%2F143858832-44100-1-f8c36b9ea19c2.m4a',
       1102, '2021-01-08T18:08:57+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/24927995/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-0-8%2F143858832-44100-1-f8c36b9ea19c2.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '6ff236c2-385b-58ce-b79e-c885a3e4d153'::uuid, p.id, 'تعرف على معادلة براين تراسي لتحقيق النجاح في امتهان حرفة التدريب وتحقيق دخل الستة ارقام سنويا', '٤ عوامل النجاح و ٣ عناصر الاقناع و ٣ مكونات للحديث العام', 'https://anchor.fm/s/39ada12c/podcast/play/24878518/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-0-7%2F143555555-44100-1-f7ad076b546ce.m4a',
       1114, '2021-01-07T15:47:09+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/24878518/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-0-7%2F143555555-44100-1-f7ad076b546ce.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '05c3eb39-06dd-569d-b97c-975751935a24'::uuid, p.id, 'خلاصة مقدمة دورة "٦ خطوات لتحقيق ايراد الستة ارقام" من خلال الحديث العام', 'هذه الخلاصة هي جزء من مقدمة لدورة اعدها الخبير في عالم التدريب براين تراسي', 'https://anchor.fm/s/39ada12c/podcast/play/24842853/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-0-6%2F143327952-44100-1-be188f92c2e3b.m4a',
       644, '2021-01-06T18:21:47+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/24842853/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-0-6%2F143327952-44100-1-be188f92c2e3b.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'f8c84f59-979a-5862-a456-2a742c65729f'::uuid, p.id, 'تعرف على جمالية وجود العقبات في حياتنا', 'بدون وجود العقبات لن تظهر جمالية امكانياتنا الكامنة.', 'https://anchor.fm/s/39ada12c/podcast/play/24798222/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-0-5%2F143073546-44100-1-c5e266b4627e4.m4a',
       741, '2021-01-05T18:19:14+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/24798222/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-0-5%2F143073546-44100-1-c5e266b4627e4.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'dd209439-b402-50ed-a22e-b78d07b93796'::uuid, p.id, 'تعرف على احدى استراتيجيات رواد الاعمال وكيفية استخدامها في تنمية مهارات الالقاء', 'التمكن من هذه الاستراتيجية سيجعل منك ماكينة في صناعة المحتوى المفيد وسيفتح لك افاق جديدة ومنظور واسع في رؤية زوايا جديدة لاي محتوى تعليمي', 'https://anchor.fm/s/39ada12c/podcast/play/24745790/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2021-01-04%2F8cb2286f22591231b6b0978d5bae0c85.m4a',
       626, '2021-01-04T14:58:10+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/24745790/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2021-01-04%2F8cb2286f22591231b6b0978d5bae0c85.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'afee9a72-f10a-5f4f-b1d2-2f761faa2f54'::uuid, p.id, 'تعرف على اهم نصائح يقدمها خبير في عالم التدريب قضى اكثر من ٣٨ سنة في هذا المجال', 'هناك خبراء في هذا المجال لهم وجهة نظر مختلفة ومعاكسة عما اشار اليه خبير التدريب براين تراسي ولكن لا مانع من التعرف على خفايا واسرار المدربين حتى نكتسب معرفه من تلك الخبرات', 'https://anchor.fm/s/39ada12c/podcast/play/24707611/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-0-3%2F142534008-44100-1-388f69fbf754.m4a',
       604, '2021-01-03T16:04:19+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/24707611/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-0-3%2F142534008-44100-1-388f69fbf754.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '5409bb34-b314-5f67-b3f5-aa34bd4c8a3c'::uuid, p.id, 'تعرف على اصناف الاشخاص من حيث الوعي ومهارات الالقاء', 'هناك اربعة اصناف من الناس في هذا الجانب. تعرف عليهم وتعلم كيف يمكنك الانتقال الى الانضمام الى افضل صنف وهم المحترفون', 'https://anchor.fm/s/39ada12c/podcast/play/24677253/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-0-2%2F142330443-44100-1-76e7724400aa6.m4a',
       248, '2021-01-02T16:04:02+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/24677253/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-0-2%2F142330443-44100-1-76e7724400aa6.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'fb7cb403-e22d-5b33-8418-64d8312deea9'::uuid, p.id, 'تعرف على اشهر الاساليب التي يمكن استخدامها لاعداد المقدمة', 'تعتبر المقدمة من اهم محطات بناء محتوى تدريبي فعال. تعرف على اشهر الاساليب ....', 'https://anchor.fm/s/39ada12c/podcast/play/24663523/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-0-2%2F142258393-44100-1-a1140f3ddb1df.m4a',
       694, '2021-01-02T04:44:29+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/24663523/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2021-0-2%2F142258393-44100-1-a1140f3ddb1df.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'd3524c3b-fcf7-5d8e-a135-f9f93d988d3a'::uuid, p.id, 'كيف تتجاوز مشكلة النسيان اثناء تقديم عرض تدريبي او برزينتيشن', 'تعرف على أسباب النسيان وما هي الحلول المقترحة', 'https://anchor.fm/s/39ada12c/podcast/play/24636623/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2021-01-01%2Fa20cc8dff28e5fc380f9e6b2d1df0ad8.m4a',
       1161, '2021-01-01T09:03:42+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/24636623/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2021-01-01%2Fa20cc8dff28e5fc380f9e6b2d1df0ad8.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '766d39b9-261d-551a-9367-428893b7a692'::uuid, p.id, 'تعلم كيف يمكن تحقيق عدة اهداف من خلال سلوك واحد', 'هذه الطريقة كفيلة بأن تعينك على تحقيق اهدافك بشكل متسارع عندما تتقن استخدامها', 'https://anchor.fm/s/39ada12c/podcast/play/24574167/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-30%2F141723683-44100-1-87c521b8939a1.m4a',
       277, '2020-12-30T16:19:57+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/24574167/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-30%2F141723683-44100-1-87c521b8939a1.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'd0604e9a-e703-5707-9936-a89e7c76e9f0'::uuid, p.id, '٦ نصائح لتنمية مهارتك في الحديث والالقاء', 'هل تجيد استخدام هذه العناصر ام لا ؟', 'https://anchor.fm/s/39ada12c/podcast/play/24572512/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-30%2F141714074-44100-1-f8965d473fd99.m4a',
       455, '2020-12-30T15:28:31+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/24572512/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-30%2F141714074-44100-1-f8965d473fd99.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'e279ce84-c498-547d-9b34-64e04b459a77'::uuid, p.id, 'تعرف على المفتاح الذي الذي يمكنك استخدامه لبناء عادات جديدة حتى لو لم تكن مستعدا نفسيا', 'شخصيا هذا الاسلوب نجح معي في رحلة التفوق الدراسي والتميز الرياضي وحاليا في تنمية مهارات الالقاء.', 'https://anchor.fm/s/39ada12c/podcast/play/24533683/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-29%2F141487224-44100-1-5a4ed0d808ef4.m4a',
       639, '2020-12-29T15:24:31+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/24533683/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-29%2F141487224-44100-1-5a4ed0d808ef4.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '0df75286-e430-5906-afde-dd2cf0967051'::uuid, p.id, 'تعرف على نموذج BCG وكيفية تصنيف الشركات بناء على الحصة السوقية مقابل النمو', 'هناك اربعة فئات حسب تصنيف نموذج Boston Consulting Group وعليك ان تبعد عن محاولة تقديم محتوى تدريبي لفئتين وتركز جهدك وطاقتك على احدى الفئتين الاخريين', 'https://anchor.fm/s/39ada12c/podcast/play/24523098/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2020-12-29%2F2e5857bffe100ad68fefa6640bb29804.m4a',
       424, '2020-12-29T07:51:04+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/24523098/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2020-12-29%2F2e5857bffe100ad68fefa6640bb29804.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '9aa46ed6-c0d5-5c94-aa7f-57d1986fe638'::uuid, p.id, 'تعرف على اهم عامل في بناء شخصية مقبولة و محبوبة رغم الاخطاء او التقصير و قريبة من الجمهور', 'يحب الجمهور الاستماع لشخص صاحب تجربة مليئة بالاخطاء عاش في تحديات وعقبات قريبة او شبيهة بالتحديات التي يواجهونها حاليا وتجاوزها دون ان يشعرهم بانه افضل منهم بأي حال من الاحوال', 'https://anchor.fm/s/39ada12c/podcast/play/24497742/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-28%2F141284185-44100-1-8da45b4b7539b.m4a',
       534, '2020-12-28T16:19:59+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/24497742/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-28%2F141284185-44100-1-8da45b4b7539b.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '53e9ef96-8b05-5d06-a15b-c4ad4f71a72a'::uuid, p.id, 'تعرف على نموذج ايزنهاور لمساعدتك على التنظيم والتركيز على اهم المهام', 'اتقان استخدام هذا النموذج سيلعب دور بارز في حياتك وسوف تشعر بوجود فائض من الوقت لديك بينما تستمتع بالتركيز على تحقيق اهدافك', 'https://anchor.fm/s/39ada12c/podcast/play/24483237/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2020-12-28%2Fd35e86a7baffef76dd1e5e11eac7d088.m4a',
       645, '2020-12-28T07:02:52+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/24483237/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2020-12-28%2Fd35e86a7baffef76dd1e5e11eac7d088.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '07c82649-84bf-5844-9299-32657a297ec8'::uuid, p.id, 'تعلم كيف تحول احلامك الى اهداف قابلة للتحقق وماذا لو لم تنجح خطة العمل ...', 'تعرف على كيفية استخدام نموذج سمارت لتحويل الاحلال الى اهداف وخطط عمل قابلة للتطبيق', 'https://anchor.fm/s/39ada12c/podcast/play/24464722/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2020-12-27%2F26de2f73a42407a968572cc1a9ebae35.m4a',
       803, '2020-12-27T17:33:12+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/24464722/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2020-12-27%2F26de2f73a42407a968572cc1a9ebae35.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '05e3a4e5-334e-5aba-950b-9fd20ea0d796'::uuid, p.id, 'ماذا لو لم اجد الخبير للتعلم منه. ماذا اصنع ؟', 'هل يمكن للقراءة ان تكون بديلا عن التعلم المباشر من الخبير', 'https://anchor.fm/s/39ada12c/podcast/play/24438780/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2020-12-26%2F44909692d5997d8368d859ac2813b538.m4a',
       594, '2020-12-26T17:57:11+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/24438780/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2020-12-26%2F44909692d5997d8368d859ac2813b538.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'a6ddf379-e07f-5fb1-9c58-3643d357fed1'::uuid, p.id, 'تعرف احد مفاتيح النجاح الذي قد يختصر عليك سنوات طويلة من المحاولة والتجربة والخطأ', 'هذا المفتاح يعتبر من الاسرار وهو الذي يختبئ خلف ستار الدورات التدريبية و الكتب والمجلات', 'https://anchor.fm/s/39ada12c/podcast/play/24435204/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-26%2F140912263-44100-1-6ad42bc72011c.m4a',
       647, '2020-12-26T15:28:12+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/24435204/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-26%2F140912263-44100-1-6ad42bc72011c.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '96f1d787-5e53-50b0-b5a0-65ee180ba777'::uuid, p.id, 'تعرف على كيفية المحافظة على استمرارية سلوك معين لتحقيق نتيجة مرغوبة', 'من خلال نظرية خاطفة حول اهم نظريات الدوافع والحوافز يمكننا استلال فائدة مهمة وهي كيف نصنع الدوافع بشكل واعي لتحقيق اهدافنا', 'https://anchor.fm/s/39ada12c/podcast/play/24411125/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-25%2F140774353-44100-1-c9833554c0809.m4a',
       593, '2020-12-25T13:50:37+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/24411125/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-25%2F140774353-44100-1-c9833554c0809.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'b03c243f-0371-5194-9aa2-567286886416'::uuid, p.id, 'تعرف على اهم العادات المشتركة للناجحين وتخلص من العادات التي تؤدي نتائج غير مرضية', 'للنجاح عادات مشتركة وكذلك للفشل عادات مشتركة. فهناك وصفة للنجاح و اخرى وصفة للفشل. لا يمكن الفشل بشكل عشوائي بل لابد من رعايته باستمرار حتى تحققه وكذلك بالنسبة للنجاح فهو نتيجة لسلسلة من الخطوات', 'https://anchor.fm/s/39ada12c/podcast/play/24373641/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2020-12-24%2F06ded6bb067e32be562c4ec99efadfb9.m4a',
       917, '2020-12-24T07:21:03+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/24373641/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2020-12-24%2F06ded6bb067e32be562c4ec99efadfb9.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '7775c056-82c6-5e73-8190-c005a82becb3'::uuid, p.id, 'تعرف على احد اساليب الاقناع وكيفية ايحاء فريق العمل بأنه صانع القرار وتحقيق النتائج المستهدفه', 'يعتبر هذا التكتيك احد اساليب البرمجة اللغوية العصبية في الاقناع', 'https://anchor.fm/s/39ada12c/podcast/play/24353720/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-23%2F140453778-44100-1-ff4ffe51ee021.m4a',
       730, '2020-12-23T18:23:06+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/24353720/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-23%2F140453778-44100-1-ff4ffe51ee021.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '18ea5368-39d4-5554-b36a-760840f74a52'::uuid, p.id, 'تعرف على مراحل بناء فريق عمل على اساس الثقة', 'تعرف على كيفية بناء فريق عمل منتج دون رقابة وماهي المراحل التي يمر بها اي فريق عمل عند تشكله', 'https://anchor.fm/s/39ada12c/podcast/play/24341339/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2020-12-23%2F08decb70d5f848f12cb9a9778758f063.m4a',
       847, '2020-12-23T12:53:04+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/24341339/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2020-12-23%2F08decb70d5f848f12cb9a9778758f063.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '1f56773d-396a-593c-a99f-759cd9717f90'::uuid, p.id, 'بعض النصائح لتحويل تدريباتك على مهارات الالقاء الى علامة تجارية لمشرع مستقبلي', 'تعرف على كيفية التفكير بطريقة استراتيجية لتحويل تدريباتك على مهارات الالقاء الى علامة تجارية لمشروع مستقبلي', 'https://anchor.fm/s/39ada12c/podcast/play/24303384/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-22%2F140151762-44100-1-0f98cebdf3a68.m4a',
       637, '2020-12-22T13:20:42+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/24303384/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-22%2F140151762-44100-1-0f98cebdf3a68.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '1ce68004-3de3-5826-88b7-0d073bb0ce65'::uuid, p.id, 'تعرف على كيفية مضاعفة قيمتك السوقية', 'هذه الوصفة هي احدى خلاصات النجاح في رفع قيمتك السوقية ومضاعفة دخلك', 'https://anchor.fm/s/39ada12c/podcast/play/24264739/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-21%2F139916438-44100-1-b011fd89c7a01.m4a',
       815, '2020-12-21T15:52:03+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/24264739/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-21%2F139916438-44100-1-b011fd89c7a01.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'aca6c6d2-5fb9-5c32-8b7e-ba66ed4022e1'::uuid, p.id, 'تعرف على انواع القوى ودورها في التأثير على الاخرين وكيفية الاستفادة منها في التدريب والالقاء', 'هل انت من النوع الاول او الثاني او الثالث او .... وما هو افضل نوع لاستخدامه في التدريب', 'https://anchor.fm/s/39ada12c/podcast/play/24263042/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-21%2F139905971-44100-1-82931dc0a7d9a.m4a',
       613, '2020-12-21T14:57:30+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/24263042/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-21%2F139905971-44100-1-82931dc0a7d9a.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '8bf34e7e-c1d8-5595-a921-3e751abefb6f'::uuid, p.id, 'اكبر عقبة في القرن الواحد والعشرين وكيفية تجاوزها', 'اذا تمكنت من اتقان هذه المهارة ستصبح مسألة تحقيق الاهداف مسألة وقت لا اكثر', 'https://anchor.fm/s/39ada12c/podcast/play/24213270/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2020-12-20%2Fe6fabaf2be84d01d1a9d7aaeb817813d.m4a',
       978, '2020-12-20T05:10:32+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/24213270/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2020-12-20%2Fe6fabaf2be84d01d1a9d7aaeb817813d.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '0abd41bd-6b29-56ad-a42e-3839e1fc26fa'::uuid, p.id, 'تخلص من هذا الداء قبل ان يفتك بك', 'اذا لم تكن ملتفت فانتبه وتخلص من هذا الداء لانة من اكبر العوائق النفسية التي تعيق النمو والتقدم', 'https://anchor.fm/s/39ada12c/podcast/play/24196029/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2020-12-19%2Fa60af6c7e1a3014366217202cd62545f.m4a',
       658, '2020-12-19T17:21:53+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/24196029/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2020-12-19%2Fa60af6c7e1a3014366217202cd62545f.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '94cb7e58-e5d1-51e4-9c70-0d22f4a36f03'::uuid, p.id, 'تعرف على اهم انواع المخاوف الخفية التي قد تعيق تقدمك وكيفية تجاوزها لاحتراف التدريب', 'هناك عدة انواع من المخاوف ولكن بعضها خفي ولذا علينا معرفتها اذا ما اردنا تجاوزها وتحقيق اهدافنا. تعال معي لنتعرف عليها وكيف نتخطاها', 'https://anchor.fm/s/39ada12c/podcast/play/24161611/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-18%2F139243170-44100-1-6bd2f26605736.m4a',
       1169, '2020-12-18T17:59:26+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/24161611/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-18%2F139243170-44100-1-6bd2f26605736.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'a86a6442-f195-5a9d-b6ea-1c8422dfc063'::uuid, p.id, 'تعرف على تمرين الرابط العجيب للتمكن من تنمية مهارة الحديث الارتجالي', 'هل تتفق معي ان احد مسؤوليات المدربين الرياضيين هو دفع الرياضيتين اثناء التدريبات الرياضية لتجاوز طاقاتهم من خلال ايجاد تحديات و عقبات جديدة باستمرار حتى تنمو عضلاتهم ويتجاوزون مستوياتهم الحالية. تمرين الرابط العجيب هو احد الطرق في ايجاد تحديات في طريق احتراف التدريب والتمكن منه يساعدك على تجاوز المرحلة التي فيها حاليا', 'https://anchor.fm/s/39ada12c/podcast/play/24158581/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-18%2F139222231-44100-1-25900b549dcba.m4a',
       726, '2020-12-18T16:43:54+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/24158581/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-18%2F139222231-44100-1-25900b549dcba.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'de420494-12d7-58f3-8f1a-6216d21f67aa'::uuid, p.id, 'كيف يمكن تحويل البدايات المتواضعة الى محطات في طريق التقدم وتنمية مهارات الالقاء', 'يمكن ان تكون بداياتك متواضعة فهذا لا يعني اي شي سيء ولكن على العكس فهو بداية تمهيد وتعبيد الطريق الذي ستسلكه. فغالبية الناس لا يبدءون وان بدأوا لا يستمرون فالمهم هو ان تبدأ والاهم ان تستمر', 'https://anchor.fm/s/39ada12c/podcast/play/24108553/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-17%2F138890109-44100-1-ed3ad4ba293d9.m4a',
       792, '2020-12-17T15:47:43+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/24108553/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-17%2F138890109-44100-1-ed3ad4ba293d9.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '184bb787-56fa-5162-9568-253e06df9eb4'::uuid, p.id, 'تعرف على شخصيات مهمة وارقام صعبة في عالم التدريب للتعلم من خبراتهم وطرقهم في التدريب', 'Eric Edmeadas. Harve Eker. Tony Robbins. Brendon Burchard.', 'https://anchor.fm/s/39ada12c/podcast/play/24060516/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-16%2F138556071-44100-1-30cf4c2402031.m4a',
       602, '2020-12-16T15:22:36+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/24060516/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-16%2F138556071-44100-1-30cf4c2402031.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '5800d143-1d34-5739-8032-987738c041ae'::uuid, p.id, 'تعرف على المرحلة الانتقالية من التدرب على الالقاء الى تجهيز برنامج محدد حسب رغبة عميل', 'اعداد شرائح الباوربوينت', 'https://anchor.fm/s/39ada12c/podcast/play/24056883/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-16%2F138532512-44100-1-fc9819ce4c5fe.m4a',
       473, '2020-12-16T13:50:31+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/24056883/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-16%2F138532512-44100-1-fc9819ce4c5fe.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '4061d5c1-3880-58c3-af21-214afa7a9beb'::uuid, p.id, 'تعرف على الطريقة التي يمكن من خلالها صناعة الحظ', 'بعد تسمع هذا المقطع فكر كيف يمكنك استخدامه في صناعة الحظ للاستفادة منه في احتراف التدريب وتحقيق اهدافك', 'https://anchor.fm/s/39ada12c/podcast/play/24024377/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-15%2F138304284-44100-1-6810c4394929.m4a',
       458, '2020-12-15T19:32:44+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/24024377/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-15%2F138304284-44100-1-6810c4394929.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '24f80f78-d7a2-52e9-9ff4-3941d20a6c46'::uuid, p.id, 'تعرف على احد مبادئ النجاح يستخدمه الاثرياء ويغفل عنه الفقراء وكيفية استخدامه في صقل مهارة الالقاء', 'يراهن نابليون هيل على ان هذا المبدأ هو احد اهم مبادئ النجاح ويعتبره روبرت كيوساكي صاحب كتاب "الاب الغني الاب الفقير" مفتاح الثراء', 'https://anchor.fm/s/39ada12c/podcast/play/23967243/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-14%2F137926972-44100-1-3d797dd46396a.m4a',
       728, '2020-12-14T17:19:29+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/23967243/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-14%2F137926972-44100-1-3d797dd46396a.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '133112a4-a43b-5324-a09e-ce39c1473473'::uuid, p.id, 'تعرف علي مبدأ باريتو وكيفية احداث طفرات نوعية في مهارات الالقاء من خلال أنشطة بسيطة', 'يعرف هذا المبدأ بمبدأ باريتو وكذلك مبدأ ٨٠/٢٠ . إتقان هذا المبدأ كفيل بصنع تغيرات وان كانت غير ملحوظة على المدى القريب الا ان النتائج على المدى البعيد مؤكدة بإذن الله', 'https://anchor.fm/s/39ada12c/podcast/play/23920492/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-13%2F137618742-44100-1-c5a463e7e2f4e.m4a',
       852, '2020-12-13T17:52:34+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/23920492/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-13%2F137618742-44100-1-c5a463e7e2f4e.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'd0635978-9af1-5950-96d0-b97bc7b91696'::uuid, p.id, 'تعلم كيفية استخدام تأثير الدومينو "Domino effect " كاستراتيجية لاحتراف التدريب', 'يعتبر تأثير الدومينو شبيه لاحد القوانين الطبيعة التي تنمو بها كرة الجليد والنار والاعاصير', 'https://anchor.fm/s/39ada12c/podcast/play/23844262/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-11%2F137111833-44100-1-eabb628cb9b4f.m4a',
       629, '2020-12-11T18:34:02+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/23844262/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-11%2F137111833-44100-1-eabb628cb9b4f.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '5ea42417-468f-5f62-a2fc-a0369963195b'::uuid, p.id, 'هل احتاج لتعلم قواعد اللغة العربية حتى اتمكن من تطوير مهارات الالقاء', 'وجهة نظر', 'https://anchor.fm/s/39ada12c/podcast/play/23781444/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-10%2F136671459-44100-1-a0fb5ff1a800b.m4a',
       389, '2020-12-10T12:10:20+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/23781444/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-10%2F136671459-44100-1-a0fb5ff1a800b.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'acee3e7d-6a88-5c41-b796-d6761fd5424c'::uuid, p.id, 'التحدي', 'وضعت نفسي في تحدي فإما ان اكسب التحدي واكسب ثقتك وتستفيد انت او اخسر واتعرض للنقد وانت تكسب ايضا', 'https://anchor.fm/s/39ada12c/podcast/play/23781054/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-10%2F136669366-44100-1-e005a8e5c7d0d.m4a',
       554, '2020-12-10T11:57:20+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/23781054/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-10%2F136669366-44100-1-e005a8e5c7d0d.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'd69695cb-5b02-5412-b4c0-5e66066e701d'::uuid, p.id, 'للتسويف اشكال يجب التعرف عليها حتى لا تقع في مصيدة "ليس الان"', 'تعرف على بعض الاعذار التي تختبئ تحت غطاء التسويف', 'https://anchor.fm/s/39ada12c/podcast/play/23725430/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-9%2F136293985-44100-1-8e5751d3e725e.m4a',
       433, '2020-12-09T08:48:19+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/23725430/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-9%2F136293985-44100-1-8e5751d3e725e.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'be7f0372-0aa6-51a7-8f32-e18f7c2f8f0d'::uuid, p.id, 'نصائح على خارطة النجاح نحو احتراف التدريب', 'تعرف على بعض النصائح الاساسية من تجربة ديل كارنجي الذي درب اكثر من ٧٥٠٠٠٠ على مهارات الالقاء والتدريب وكيفية ايجاد موضوعات للتدرب وتجاوز دائرة الارتياح', 'https://anchor.fm/s/39ada12c/podcast/play/23696750/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-8%2F136075032-44100-1-3761ad643217c.m4a',
       716, '2020-12-08T18:50:50+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/23696750/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-8%2F136075032-44100-1-3761ad643217c.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '296093d5-61e5-593b-9c11-91eab90f811a'::uuid, p.id, 'تعلم كيفية صناعة المراسي واستخدامها في قاعة التدريب', 'اعداد المدرب واعداد المادة التدريبية ومهارات المنصة هي الاركان الرئسية في العملية التدريبية. تشترك المراسي مع لغة الجسد في كونهما من مهارات المنصة', 'https://anchor.fm/s/39ada12c/podcast/play/23548706/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-7%2F135655233-44100-1-c2684cffac9ed.m4a',
       948, '2020-12-07T15:22:31+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/23548706/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-7%2F135655233-44100-1-c2684cffac9ed.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '235610a3-d602-5718-be8f-c2b342fc80e2'::uuid, p.id, 'اهم مهارة في عالم التدريب', 'لو لم تتقن من مهارات تدريب المدربين الا هذه المهارة لكفى...', 'https://anchor.fm/s/39ada12c/podcast/play/23501597/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2020-12-04%2F490d16d59e94fa45d5969361e8a99397.m4a',
       1155, '2020-12-04T12:23:31+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/23501597/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2020-12-04%2F490d16d59e94fa45d5969361e8a99397.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '4c6a2ce6-50e1-5358-91b4-9583f82f8d00'::uuid, p.id, 'تعرف على الخطأ الفادح الذي يرتكبه الكثير من الناس والذي يعيق تقدمهم حتى لا تقع فيه دون قصد', 'ماذا لو كنت صاحب كفاءة ولا يتم تقديرك بالقيمة السوقية العادلة. كيف تتصرف اذا اصبحت خارج المنافسة حتى تدخل المنافسة من جديد وترفع قيمتك السوقية', 'https://anchor.fm/s/39ada12c/podcast/play/23474194/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-3%2F134536659-44100-1-62a333a902b51.m4a',
       381, '2020-12-03T21:36:35+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/23474194/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-3%2F134536659-44100-1-62a333a902b51.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '2113485f-50cd-5aed-a9ad-39f5937fd5cc'::uuid, p.id, 'تعرف على البارادايم الخاص بك من خلال منظور فيزياء الكم وكيفية الاستفادة منه لاحتراف التدريب', 'تعرف على قصة بوب بروكتر الذي استطاع من خلال تغير البارادايم الخاص به الى تحويل دخله السنوي الى دخل شهري وما علاقة ذلك في رحلتك نحو احتراف التدريب', 'https://anchor.fm/s/39ada12c/podcast/play/23450464/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-3%2F134382523-44100-1-2d410973c387.m4a',
       616, '2020-12-03T12:53:43+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/23450464/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-3%2F134382523-44100-1-2d410973c387.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'c1143a4a-6dbb-52ea-b2db-e6b217ccd5b2'::uuid, p.id, 'هل تتبع استراتيجية المحيط الازرق ام المحيط الاحمر في المنافسة في طريق احتراف التدريب', 'تعرف على استراتيجيتي المحيط الازرق والاحمر', 'https://anchor.fm/s/39ada12c/podcast/play/23411053/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-2%2F134104033-44100-1-029565fcd1db8.m4a',
       372, '2020-12-02T17:48:06+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/23411053/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-2%2F134104033-44100-1-029565fcd1db8.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '37cb3a65-c41e-5850-a087-5f5e3c8f5bff'::uuid, p.id, 'تأكد من مسارك قبل ان تهدر طاقتك في مجال التدريب', 'هل احتراف التدريب تلبي وتشبع شغفك ام انها وسيلة فقط ويمكنك الاستغناء عنها اذا ما حصلت على وسيلة اخرى توصلك الى غايتك بشكل اسرع. بمعنى اخرى هل تهوى التدريب ام انك ترغب في دخل اضافي من خلال التدريب. اذا كانت اجابتك هي لمجرد الحصول على دخل اضافي ففرص التشتت ستصبح عالية لديك لان هناك العديد من الطرق للحصول على دخل اضافي ولربما تتوقف في منتصف الطريق عند مواجة العقبات ...', 'https://anchor.fm/s/39ada12c/podcast/play/23408436/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-2%2F134087837-44100-1-738cd92b1835a.m4a',
       661, '2020-12-02T17:01:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/23408436/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-2%2F134087837-44100-1-738cd92b1835a.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '88f972f5-1131-586c-8d71-1f8f8b2f5070'::uuid, p.id, 'تعرف على كيفية تقوية عضلات التذكر وهل يجب كتابة المحتوى التدريبي لتذكره', 'ادوات من صندوق المدرب المحترف', 'https://anchor.fm/s/39ada12c/podcast/play/23347649/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-1%2F133693598-44100-1-de9fd7e7277f2.m4a',
       1306, '2020-12-01T12:37:42+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/23347649/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-11-1%2F133693598-44100-1-de9fd7e7277f2.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'cd8d97d3-141a-538d-83eb-c8f3dbf3faa7'::uuid, p.id, 'تعلم استراتيجيات التذكر المبنية على مبادئ الذاكرة', 'اضف الى صندوق ادوات احتراف التدريب استراتيجية الغرف الرومانية للتذكر', 'https://anchor.fm/s/39ada12c/podcast/play/23164166/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-10-27%2F132445355-44100-1-6cbdad79ad92b.m4a',
       1224, '2020-11-27T04:16:48+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/23164166/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-10-27%2F132445355-44100-1-6cbdad79ad92b.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '85a52521-647f-5b86-bf73-494295c06983'::uuid, p.id, 'تعرف على الحرية المالية وعلاقتها باحتراف التدريب', 'فليكن هدفك بناء دخل غير خطي في رحلة التدريب', 'https://anchor.fm/s/39ada12c/podcast/play/23065695/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-10-24%2F131759353-44100-1-0b7835347f881.m4a',
       1199, '2020-11-24T18:31:22+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/23065695/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-10-24%2F131759353-44100-1-0b7835347f881.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '42f32e18-8a22-554a-b76f-f27686553b7d'::uuid, p.id, 'مبادئ على خارطة طريق احتراف التدريب', 'اذا كنت تحمل هذه المبادئ فأنت تسير بالاتجاه الصحيح والا فابدأ بتصحيح مسارك', 'https://anchor.fm/s/39ada12c/podcast/play/23012807/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-10-23%2F131404642-44100-1-9f3e5db9a21ea.m4a',
       787, '2020-11-23T17:36:04+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/23012807/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-10-23%2F131404642-44100-1-9f3e5db9a21ea.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '4c155b7a-161d-570f-b7c8-19d9572b4b9c'::uuid, p.id, 'تعرف على كيفية صناعة الميزة التنافسية والقوى الاربعة المؤثرة في عالم المنافسة وارتباطها بالتدريب', 'المصدر كتاب مايكل بورتز', 'https://anchor.fm/s/39ada12c/podcast/play/22925039/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-10-21%2F130805851-44100-1-ca1fe11201243.m4a',
       719, '2020-11-21T16:45:02+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/22925039/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-10-21%2F130805851-44100-1-ca1fe11201243.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '3018bc7c-2a0e-56b9-8fc1-6f0b67d6ed66'::uuid, p.id, 'ملاحظات قبل اعداد استراتيجية المنافسة في عالم التدريب', 'تعلم الطريقتين الاكثر شهرة في اختيار استراتيجية المنافسة المرتبطة بالعلامة التجارية', 'https://anchor.fm/s/39ada12c/podcast/play/22922151/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-10-21%2F130786962-44100-1-ac3becd56a583.m4a',
       517, '2020-11-21T14:58:41+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/22922151/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-10-21%2F130786962-44100-1-ac3becd56a583.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '2f67e2e9-239e-518b-a0ab-7578300a1672'::uuid, p.id, 'تعلم كيف تقرأ كتاب في ساعة وتحصل على اكثر من ٦٠٪؜ من محتوياته', 'تعلم كيفية تفعيل استخدام فصي الدماغ لتجاوز منحنى النسيان ونقل المعلومات الى الذاكرة بعيدة المدى بطريقة مقصودة باستخدام مبادئ الذاكرة والخرائط الذهنية', 'https://anchor.fm/s/39ada12c/podcast/play/22877736/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-10-20%2F130496230-44100-1-782b085b86919.m4a',
       1142, '2020-11-20T15:59:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/22877736/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-10-20%2F130496230-44100-1-782b085b86919.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'd204d0d1-5cac-5b63-b972-afba4fe4996b'::uuid, p.id, 'تعلم اهم ثلاث محطات في اي حديث او برنامج تدريبي', 'تعلم بعض الاساليب المستخدمه لبدء اي حديث ناجح. وكيفية تنويع تقديم المتن واخيرا الختام', 'https://anchor.fm/s/39ada12c/podcast/play/22875249/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-10-20%2F130480195-44100-1-4208de26a5cde.m4a',
       702, '2020-11-20T15:06:50+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/22875249/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-10-20%2F130480195-44100-1-4208de26a5cde.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'bd41098b-5718-53d2-99ba-97c7e1491e24'::uuid, p.id, 'كيف تجد موضوعا للتدرب على مهارات الالقاء', 'تعلم مهارات استخدام قاعدة ال ٥ ثواني في ايجاد محتوى مفيد للتدرب على مهارات الالقاء', 'https://anchor.fm/s/39ada12c/podcast/play/22770768/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-10-18%2F129800272-44100-1-8d137e29895a2.m4a',
       492, '2020-11-18T17:05:50+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/22770768/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-10-18%2F129800272-44100-1-8d137e29895a2.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '38c4333c-7066-5733-b778-8aeeb2fa0555'::uuid, p.id, 'احذر من دعاية "الوصفات السريعة للنجاح"', 'هل هناك طريق للوصول الى النجاح بشكل عام واحتراف التدريب بشكل خاص', 'https://anchor.fm/s/39ada12c/podcast/play/22768730/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-10-18%2F129786271-44100-1-8822fb036d939.m4a',
       556, '2020-11-18T16:07:58+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/22768730/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-10-18%2F129786271-44100-1-8822fb036d939.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '4649440f-abbf-5579-b317-b38300730c1c'::uuid, p.id, 'تعلم النموذج الذي يستخدمه المدربين المحترفين لتحقق ارباح مجزيه عن طريق عمل sales funnel', 'لاحظ التغييرات في قطاع التعليم والتدريب والتحول الى تقديم محتوى تعليمي او تدريب مجاني لبناء علاقة وثقة مع العملاء المحتملين ومن خلال تقديم هذا المحتوى المجاني المفيد يضع المدرب نفسه موضع الخبير ويقوم على المدى البعيد بتسويق منتجات اخرى', 'https://anchor.fm/s/39ada12c/podcast/play/22752436/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-10-18%2F129701158-44100-1-2088c9cd6ab99.m4a',
       424, '2020-11-18T08:51:36+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/22752436/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-10-18%2F129701158-44100-1-2088c9cd6ab99.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'd331503c-5e26-5ce7-a147-b7c9508f8d51'::uuid, p.id, 'تعرف على قانون الجذب "Law of Attraction" وكيفية استخدامه في تحقيق الاهداف واحتراف التدريب', 'قد لا يزال قانون الجذب غير واضح المعالم من ناحية علمية ولكن من الناحية التطبيقية فهو في غاية التأثير والجهل به قد يعرضك للفشل ولو بلغ بك السعي غايته', 'https://anchor.fm/s/39ada12c/podcast/play/22666331/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-10-16%2F129113876-44100-1-100ac65b8b14b.m4a',
       739, '2020-11-16T17:13:12+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/22666331/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-10-16%2F129113876-44100-1-100ac65b8b14b.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '6e0e716b-6665-5749-8cb5-8371831a74b6'::uuid, p.id, 'تعلم كيف تعيد حالة الثقة والطمأنينة والسكون في حالات التوتر والاضطراب المفاجئ', 'من خلال هذه المهارة يمكن احكام القبض والسيطرة على المشاعر الغير مرغوب فيها. تعلم كيف تعيد لنفسك حالة السكون المرغوبة ودفع عجلة الثقة للامام', 'https://anchor.fm/s/39ada12c/podcast/play/22618128/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-10-15%2F128780381-44100-1-d8c55e2b4aee6.m4a',
       962, '2020-11-15T15:25:25+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/22618128/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-10-15%2F128780381-44100-1-d8c55e2b4aee6.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '63177df3-9115-5fd3-97b6-d35ccf879e17'::uuid, p.id, 'التخطيط الاستراتيجي لاحتراف التدريب', 'تعرف على معادلة النجاح المصغرة', 'https://anchor.fm/s/39ada12c/podcast/play/22585953/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-10-14%2F128554419-44100-1-5b6a5eaf0c243.m4a',
       1036, '2020-11-14T17:16:44+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/22585953/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-10-14%2F128554419-44100-1-5b6a5eaf0c243.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '41e166cd-2926-5afb-a008-69e4e5bc1461'::uuid, p.id, 'تعرف على اداة من ادوات التفكير وكيفية استخدامها في رحلة احتراف التدريب', 'تعتبر هذه الاداة من الادوات العامة التي يمكن استخدامها في مجالات متعددة كالتدريب والالقاء او التخطيط او العصف الذهني او الاقناع وما الى ذلك...', 'https://anchor.fm/s/39ada12c/podcast/play/22545099/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2020-10-13%2F128286721-44100-2-a2dd1a2431c63.m4a',
       966, '2020-11-13T17:55:33+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/22545099/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2020-10-13%2F128286721-44100-2-a2dd1a2431c63.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '9353b723-4ef5-5eda-b2bb-0ee82e861119'::uuid, p.id, 'تعرف على عقبات جمهورك من خلال المستويات المنطقية العصبية حتى تتمكن من تقديم تدريب فعال', 'قبل تقديم اي حلول تدريبية عليك اولا ان تحدد ما هي اكبر عقبات جمهورك', 'https://anchor.fm/s/39ada12c/podcast/play/22533133/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-10-13%2F128202943-44100-1-2bf4d0afe2f75.m4a',
       833, '2020-11-13T12:26:07+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/22533133/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-10-13%2F128202943-44100-1-2bf4d0afe2f75.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '7f6b355b-8774-52aa-84e0-c0486e4e79e7'::uuid, p.id, '٤ نصائح لمضاعف نسبة التأثير والنجاح في رحلة احتراف التدريب', 'تعلم كيف استخدام بعض ادوات ادارة الاعمال في عالم التدريب والالقاء', 'https://anchor.fm/s/39ada12c/podcast/play/22507179/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-10-12%2F128002510-44100-1-30c06ebd30d9e.m4a',
       1109, '2020-11-12T21:20:31+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/22507179/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-10-12%2F128002510-44100-1-30c06ebd30d9e.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '2bf4fd90-56ea-54f6-a9b3-3f201a209df2'::uuid, p.id, 'تعلم كيف تستفيد من المستويات المنطقية العصبية في تحقيق اهدافك واتقان مهارات الالقاء و احتراف التدريب', 'تعتبر المستويات المنطقية العصبية من مفاتيح النجاح العامة لتحقيق الاهداف. تعلم كيف توجهها لاحتراف التدريب', 'https://anchor.fm/s/39ada12c/podcast/play/22441354/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2020-11-12%2F89b217a4cc82625c418f23edfbfd48fc.m4a',
       1655, '2020-11-12T12:15:36+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/22441354/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2020-11-12%2F89b217a4cc82625c418f23edfbfd48fc.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'b3b4f4ed-9004-5015-958e-7f768f92bc94'::uuid, p.id, 'تعلم كيف تستذكر المعلومات بنسبة تتجاوز ٩٠٪؜ عن طريق هرم التعلم النشط', 'ماذا لو كنت في قاعدة تدريب وفي اثناء الالقاء تعطل جهاز العرض. هل ستتوقف عن الالقاء او ستعتمد على الذاكرة؟؟ ماذا لو لم يكن لديك الوقت الكافي للتدرب على الالقاء وحفظ المعلومات، هل هناك طريقة متسارعة لاستذكار المعلومات؟؟ يمكن استخدام هذه الطريقة لاستذكار المعلومات كما يمكنك تقديم محتواك التعليمي ومساعدة الجمهور على استذكار المعلومات بنسبة تتجاوز ٧٥٪؜ دون الاعتماد على التكرار', 'https://anchor.fm/s/39ada12c/podcast/play/22392729/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-10-10%2F127230519-44100-1-f0235fb9fb1d7.m4a',
       659, '2020-11-10T18:03:16+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/22392729/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-10-10%2F127230519-44100-1-f0235fb9fb1d7.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '71d4bea9-bd08-5326-accf-6f66ac1f2b51'::uuid, p.id, 'تعلم التدريب والالقاء باستخدام اداة من ادوات الذكاء العاطفي', 'فن استخدام المشاعر في نقل التجارب والخبرات بعيدا عن ادوات الاقناع العقلية كالدراسات والاحصائيات والنظريات', 'https://anchor.fm/s/39ada12c/podcast/play/22342667/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-10-9%2F126911480-44100-1-8204aa22acc4e.m4a',
       771, '2020-11-09T19:43:39+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/22342667/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-10-9%2F126911480-44100-1-8204aa22acc4e.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'eec1ddf4-ab0d-5e21-aa7d-b3626cab843a'::uuid, p.id, 'تعلم كيف تبني ثقتك في نفسك مثل افضل المدربين العالميين وتتخلص من رهبة الجمهور تدريجيا', 'خطوات بسيطة وفعالة قابلة للتطبيق في بناء الثقة', 'https://anchor.fm/s/39ada12c/podcast/play/22245443/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-10-7%2F126277522-44100-1-54102bfcdace6.m4a',
       876, '2020-11-07T15:27:01+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/22245443/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-10-7%2F126277522-44100-1-54102bfcdace6.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '0e46597f-757c-51d5-8409-5f8cc868ae3a'::uuid, p.id, 'تعلم كيف تتخلص من التلعثم وتتمكن من الالقاء بطريقة ارتجالية', 'خلافا للنصيحة المشهورة اكتب موضوعك وتمرن مرارا على حفظه او على الاقل حفظ العناوين الرئسية ومن ثم القائه تعلم كيف تثري مفرداتك اللغوية بطريق بسيطة وتتخلص من التلعثم والتحدث بطريقة ارتجالية', 'https://anchor.fm/s/39ada12c/podcast/play/22207030/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-10-6%2F126012991-44100-1-fabed39b9fd98.m4a',
       859, '2020-11-06T16:59:11+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/22207030/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-10-6%2F126012991-44100-1-fabed39b9fd98.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'f0eeba6d-2361-5abf-94e8-8035e3d68746'::uuid, p.id, 'تعلم كيفية الاستفادة من تأثير البلاسيبو في احتراف التدريب واتقان فن الالقاء', 'اثر الايحاء والرسائل اللاواعية في تحفيز او تثبيط السلوك', 'https://anchor.fm/s/39ada12c/podcast/play/22196044/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-10-6%2F125948346-44100-1-f18485caed6a3.m4a',
       479, '2020-11-06T12:19:43+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/22196044/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-10-6%2F125948346-44100-1-f18485caed6a3.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '43797aa0-2e2f-5aa4-a1f2-e729025e5e17'::uuid, p.id, 'احتراف التدريب يحتاج الى اعداد المدرب والمحتوى وفهم الجمهور', 'تعلم كيف تغذي اي سلوك بالوقود لاستمراره في اعدادك كمدرب محترف', 'https://anchor.fm/s/39ada12c/podcast/play/22108692/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-10-5%2F125710333-44100-1-e2b8e69cf8d79.m4a',
       879, '2020-11-05T18:36:55+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/22108692/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-10-5%2F125710333-44100-1-e2b8e69cf8d79.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'cace5d46-3ddc-5fd0-8c1b-3a166ed20a6d'::uuid, p.id, 'كيفية اكتشاف القناعات المعوقة لاحتراف التدريب وتغييرها من خلال تغيير النميطات', 'تعرف على قصة روجر بانيستر وكيف حطم فكرة استحالة قطع مسافة الميل في اقل من ٤ دقائق، وكيفية الاستفادة منها في عالم التدريب والالقاء', 'https://anchor.fm/s/39ada12c/podcast/play/22047208/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-10-3%2F124974667-44100-1-a7fbdde794a73.m4a',
       802, '2020-11-03T14:15:42+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/22047208/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-10-3%2F124974667-44100-1-a7fbdde794a73.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '37a6c40d-a3aa-5558-a878-305bcd0d340b'::uuid, p.id, 'مهارة استخدام النمطيات لبناء الثقة والتخلص من الرهبة في الالقاء والتحدث كالمدربين المحترفين', 'تعلم كيف تقوم بتعديل تأثير الذكريات والمشاعر للتجارب السابقة تخييل تفاصيل التجارب المستقبلية بطريق الاتصال والانفصال', 'https://anchor.fm/s/39ada12c/podcast/play/21917278/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-9-31%2F124105866-44100-1-e777a0498f42c.m4a',
       659, '2020-11-01T09:36:18+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/21917278/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-9-31%2F124105866-44100-1-e777a0498f42c.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '638b61fe-134a-5b91-9a2e-3042c542f066'::uuid, p.id, 'احترف مهارة تدريب المدربين من الخلال الوعي الاعلى بتصنيف روبرت ديلتس', 'الناس ثلاثة اصناف حسب نظرية روبرت ديلتس: صوري وسمعي وحسي. تعلم كيف تستخدم هذا التصنيف في اتقان مهارة الالقاء المختصة بكل صنف', 'https://anchor.fm/s/39ada12c/podcast/play/21871202/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-9-30%2F123771139-44100-1-926341e6d02a9.m4a',
       761, '2020-10-31T13:15:33+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/21871202/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-9-30%2F123771139-44100-1-926341e6d02a9.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '49f5b96c-19de-527d-a8b1-9183eb770391'::uuid, p.id, 'تعلم كيف تضاعف تأثيرك على الجمهور حتى لو لم تكن تبذل جهد في اعداد المحتوى بشكل جيد', 'تعتبر الادوات المبينة في هذه الحلقة حيلة من حيل الثقة', 'https://anchor.fm/s/39ada12c/podcast/play/21862347/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-9-30%2F123720067-44100-1-744b92823d96c.m4a',
       635, '2020-10-30T11:31:52+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/21862347/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-9-30%2F123720067-44100-1-744b92823d96c.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'ffa2d59a-2e88-5130-85cb-fa0ace9b11d0'::uuid, p.id, 'خلاصة مادة تدريب المدربين ومهارات الالقاء', 'الحلقة الاخيرة من مادة اساسيات تدريب المدربين', 'https://anchor.fm/s/39ada12c/podcast/play/21777356/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-9-28%2F123059775-44100-1-58f9ea987a403.m4a',
       1016, '2020-10-28T19:03:16+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/21777356/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-9-28%2F123059775-44100-1-58f9ea987a403.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '0f2e815b-fdf1-57b8-a86b-0b9f0ca83596'::uuid, p.id, 'احترف مهارة التدريب من خلال النموذج الرباعي- المحور الثالث', 'يهدف المحور الثالث الى تحويل المعرفة الى سلوك قابل للتطبيق العملي وخلاصته الاجابة عن الكيفية', 'https://anchor.fm/s/39ada12c/podcast/play/21539753/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-9-23%2F121352040-44100-1-cada2e466bb19.m4a',
       769, '2020-10-24T16:16:37+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/21539753/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-9-23%2F121352040-44100-1-cada2e466bb19.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'fbe9fa8c-c5ea-5444-9572-744acf20a268'::uuid, p.id, 'احترف التدريب ومهارة الحديث الفعال - المحور الثاني', 'اجعل خطواتك قابلة للنجاح من خلال التكرار الموجه', 'https://anchor.fm/s/39ada12c/podcast/play/21496630/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-9-22%2F121071812-44100-1-f352b8fdb63cb.m4a',
       670, '2020-10-22T20:05:57+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/21496630/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-9-22%2F121071812-44100-1-f352b8fdb63cb.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'c6924a7a-9c9c-50a3-a871-ede14003818e'::uuid, p.id, 'المحور الثاني من ادوار المدرب في النموذج الرباعي', 'الحديث الفعال (Public Specking). خطوات عملية بسيطة للتحرر من الخجل واكتساب الثقة واحتراف العملية التدريبية', 'https://anchor.fm/s/39ada12c/podcast/play/21284334/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-9-18%2F119610179-44100-1-83478c365d47e.m4a',
       821, '2020-10-18T18:01:26+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/21284334/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-9-18%2F119610179-44100-1-83478c365d47e.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '41e9ee60-70e9-5e0e-b393-ad8eecc6aad8'::uuid, p.id, 'المحور الثاني من نموذج مكارثي 4MAT في احتراف التدريب واتقان مهارات الالقاء', 'المحور الثاني من الادوار الرئيسية الاربعة وهو مربع لماذا ؟ C2P3', 'https://anchor.fm/s/39ada12c/podcast/play/21192495/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-9-16%2F118962585-44100-1-bf0fd5ca8dc44.m4a',
       1110, '2020-10-16T14:48:13+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/21192495/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-9-16%2F118962585-44100-1-bf0fd5ca8dc44.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '3ef3bda0-e4b1-50ea-b585-9b17cadfdf35'::uuid, p.id, 'محور التحفيز باستخدام دمج اسلوب الترغيب والترهيب وتصنيف ملكليلاند في احتراف التدريب', 'احتراف التدريب مهارة قابلة للتعلم وسلسلتنا تتميز بسهولتها من خلال لعب ٤ ادوار رئيسية', 'https://anchor.fm/s/39ada12c/podcast/play/21102136/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-9-14%2F118320966-44100-1-084bb0ff2ea0e.m4a',
       317, '2020-10-14T18:35:34+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/21102136/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-9-14%2F118320966-44100-1-084bb0ff2ea0e.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '8b90ec96-9c10-579b-b0e6-1c195461a6fe'::uuid, p.id, 'تعلم كيفية استخدام نظرية ماكليلاند في مربع التحفيز وشد الانتباه', 'تعرف على اصناف الجمهور من خلال عدسة ماكليلاند', 'https://anchor.fm/s/39ada12c/podcast/play/21031787/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-9-13%2F117894765-44100-1-ba227c6d0b794.m4a',
       657, '2020-10-13T15:58:19+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/21031787/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-9-13%2F117894765-44100-1-ba227c6d0b794.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '66a842bf-ff73-5e42-8a07-368521e6b699'::uuid, p.id, 'تعلم اسرار دورة تدريب المدربين في كيفية لعب اربعة ادوار مختلفة', 'ما هي اهم الادوار التي يجب على المدرب اتقانها؟', 'https://anchor.fm/s/39ada12c/podcast/play/20981683/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-9-12%2F117576852-44100-1-022158daa4bbd.m4a',
       541, '2020-10-12T16:53:58+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/20981683/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-9-12%2F117576852-44100-1-022158daa4bbd.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '1ffa3322-75a6-53ef-98c5-efc3d310ec80'::uuid, p.id, 'تعلم ادوار المدرب الاربعة وكيفية استخدام اسلوب الثواب والعقاب في شد الانتباه', 'ادوار المتحدث: ١. محفز ٢. محاضر ٣. معلم ٤. مدرب. تدرب على استخدام اسلوب الاقتراب (المتعة/ الثواب) و الابتعاد (الالم/ العقاب) في التحفيز وشد الانتباه', 'https://anchor.fm/s/39ada12c/podcast/play/20931854/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-9-11%2F117256065-44100-1-bc1f963776041.m4a',
       491, '2020-10-11T16:53:23+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/20931854/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-9-11%2F117256065-44100-1-bc1f963776041.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '931855b0-6d2c-5881-b785-aa880ac23653'::uuid, p.id, 'تعلم مهارات الالقاء والحديث الفعال (Public Speaking ) من الصفر الى الاحتراف', 'نموذج 4MAT في احتراف التدريب، خطوات بسيطة يومية ستصنع الفارق في حياتك. تعرف على المحور الاول والثاني بشكل عام', 'https://anchor.fm/s/39ada12c/podcast/play/20899174/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-9-10%2F117001897-44100-1-556ed7005c8fa.m4a',
       894, '2020-10-10T18:38:01+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/20899174/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-9-10%2F117001897-44100-1-556ed7005c8fa.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '9139cfba-65ed-52c5-8dbb-04b69e053858'::uuid, p.id, 'نموذج 4MAT في اعداد الحديث الفعال', 'تعرف على احد نماذج الحديث الفعال من خلال توجيه الخطاب الى ٤ فئات من الجمهور - هذا المقطع فيه تسليط الضوء على الصنف الاول والثاني', 'https://anchor.fm/s/39ada12c/podcast/play/20850378/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-9-9%2F116657795-44100-1-f919610395fd3.m4a',
       618, '2020-10-09T15:38:52+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/20850378/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-9-9%2F116657795-44100-1-f919610395fd3.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '562ad879-03dc-5d0e-aa0b-87af6e256746'::uuid, p.id, 'ضاعف دخلك من خلال اكتساب مهارة الحديث الفعال في ثلاث دقائق', 'كيف اتمكن من احتراف تقديم المادة التدريبية وما هي اسرار اليوتيوبرز في اتقان مهارات الالقاء. تعلم خطوة بخطورة مادة تدريب المدربين و وظفها في مضاعفة دخلك', 'https://anchor.fm/s/39ada12c/podcast/play/20604225/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-9-5%2F115157550-44100-1-9829c9cf05465.m4a',
       306, '2020-10-05T15:00:30+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/20604225/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-9-5%2F115157550-44100-1-9829c9cf05465.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '16233112-5d2d-5269-9b8e-3f5b01725b9b'::uuid, p.id, 'بناء عادة الحديث العام', 'تحويل تمرين الثلاث دقائق من سلوك الى عادة تنصهر في مجموعة سلوكيات الروتين اليومي', 'https://anchor.fm/s/39ada12c/podcast/play/20580219/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-9-4%2F114812583-44100-1-d6293fba26b34.m4a',
       531, '2020-10-04T15:00:10+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/20580219/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-9-4%2F114812583-44100-1-d6293fba26b34.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '50301b35-56ed-5b67-81e1-319e7c24e895'::uuid, p.id, 'الخطوة الاولى لاحتراف الحديث العام', 'هذا التمرين يعتبر من الاسرار التي يخفيها اليوتيوبرز او محترفي الحديث العام او ما يعرف ب public speech والذي سيوفر عليك مبالغ طائلة لتعلمه في دورات تدريب المدربين. طبق هذا التدريب و ستنبهر من النتائج ...', 'https://anchor.fm/s/39ada12c/podcast/play/20558631/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-9-3%2F114644410-44100-1-5f1f46d9f1f0e.m4a',
       418, '2020-10-03T15:05:42+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/20558631/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-9-3%2F114644410-44100-1-5f1f46d9f1f0e.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '68deb10d-ebbf-5529-b605-800edb95e4e4'::uuid, p.id, 'تعلم مهارات الدخل العالي', 'الحلقة الاولى من سلسلة مهارات الدخل العالي (الحديث العام الفعال). مقدمة سلسلة كيف تتخلص من المخاوف وتبني الثقة خطوة خطوة و تتجاوز دائرة الارتياح', 'https://anchor.fm/s/39ada12c/podcast/play/20519000/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-9-2%2F114365455-44100-1-0b1456dec8253.m4a',
       256, '2020-10-02T19:10:38+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/20519000/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-9-2%2F114365455-44100-1-0b1456dec8253.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '5e41fe13-ca7f-5c9c-a77f-2a9f5c007987'::uuid, p.id, 'المدرب المحترف (Trailer)', '', 'https://anchor.fm/s/39ada12c/podcast/play/22878293/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-10-20%2F130500158-44100-1-1ae24c66a975c.m4a',
       55, '2020-10-01T19:10:38+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded/9576803/9576803-1601654957843-a1ba55c5f048d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000003'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/39ada12c/podcast/play/22878293/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fproduction%2F2020-10-20%2F130500158-44100-1-1ae24c66a975c.m4a'
  )
on conflict (id) do nothing;


-- Start The Conversation لنبدأ الحوار (121 episodes)

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '0f10ba08-fda1-5d75-9cad-0a3dedc0ae56'::uuid, p.id, 'الخبرة الحياتية: ختام الموسم', 'في هذه الحلقة الخاصة، تسترجع معدة ومقدمة البرنامج، منال الدباغ، مع منتجته فاطمة باعرام، رحلة وحلقات الموسم الخامس الذي ناقشنا فيه موضوع الخبرة الحياتية كنوع من أنواع المعرفة. في هذه الدردشة الختامية، نتحدث عن كيف تطور الموسم من فكرة بسيطة عن علم النفس إلى رحلة إنسانية عميقة تلامس كل شخص من زاوية مختلفة. نتذكر الحلقات التي أضافت أبعاداً جديدة، ونتحدث عن كيف أن بعض الحلقات كانت بمثابة تكملة لبعضها البعض دون تخطيط مسبق، وكيف أن الضيوف جاءوا بطريقة عضوية، وكأن الموضوع كان يفرض نفسه. كما نشارك تأملاتنا الشخصية: كيف تغيرت طريقة تفكيرنا، وكيف بدأنا نراعي تجارب الآخرين في كلامنا اليومي. في الجزء الأخير، نفتح تساؤلات عن مواضيع لم نتمكن من تغطيتها، مثل الهوية المرتبطة بالمعرفة، والإعاقات غير المرئية، والتشعب العصبي، وكيف أن هذه التجارب مهمشة في منظوماتنا. ونختم بدعوة للتواضع، واللطف، والاعتراف بأننا لا نعي بما لا نعي.', 'https://anchor.fm/s/e838a390/podcast/play/126364358/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-8-27%2F64cb2d47-43c7-f609-eb22-48be1cc43073.mp3',
       2336, '2026-09-27T10:01:31+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1790503272382-fe873c8301aed.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/126364358/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-8-27%2F64cb2d47-43c7-f609-eb22-48be1cc43073.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '55a8ddb4-7f83-5b0f-80d8-06aff79d88f2'::uuid, p.id, 'الخبرة الحياتية وانقطاع الطمث مع نوره الشيباني', 'نتحاور في هذه الحلقة من الموسم الخامس مع نوره الشيباني عن رحلتها مع مرحلة ما قبل انقطاع الطمث وانقطاع الطمث، وكيف أن هذه المرحلة الطبيعية من حياة المرأة غالباً ما تكون مهمشة وغير مفهومة، حتى من قبل الأطباء والعلم. نتطرق في هذه الحلقة إلى تجربة نوره الشخصية مع التغيرات الجسدية والنفسية المفاجئة في مرحلة انقطاع الطمث،كيف أن الأعراض مثل القلق، اضطرابات النوم، والتعب الشديد كانت غير مفهومة لها، ورحلتها من طبيب لطبيب دون أن تجد إجابة أو تشخيصاً واضحاً. نناقش أهمية الثقة بالنفس وبالجسد في هذه المرحلة، ولماذا تعتبر المعرفة العلمية في هذا المجال محدودة وغير كافية، ونعود للتفريق بين مرحلة ما قبل وبعد انقطاع الطمث وكيف يمكن للمرأة أن تتقبل هذه المرحلة وتستفيد منها بدلاً من الخوف منها، ونختم بالحديث عن تأثير هذه المرحلة على المرأة في سوق العمل والضغوط المجتمعية. هذه الحلقة دعوة لكل امرأة أن تثق بجسدها، وتصدق تجربتها، وتتحدث عن مرحلتها دون خجل، وأن تعرف أن هذه المرحلة ليست نهاية، بل بداية جديدة لفهم أعمق للذات. نوره الشيباني هي أم وابنة وامرأة عاملة، تؤمن بأن كل مرحلة في حياة المرأة تحمل معها تجربة فريدة تستحق أن نفهمها، وأن فهم الذات والتصالح مع تغيراتها جزء أساسي من كل مرحلة جديدة. تعيش أدوارًا وتجارب مختلفة بين العمل والأسرة والعلاقات، وتستمر في محاولتها لإيجاد مساحة لنفسها وسط كل ذلك. Instagram: nona_sh78', 'https://anchor.fm/s/e838a390/podcast/play/124609018/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-7-23%2F4cc875b4-cebd-7841-d905-79b3d3f30a55.mp3',
       2172, '2026-08-23T10:39:55+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1787481424659-dd74dab8c3976.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/124609018/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-7-23%2F4cc875b4-cebd-7841-d905-79b3d3f30a55.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '4992248b-5862-581c-872a-9e917dc4d4b4'::uuid, p.id, 'الخبرة الحياتية والذاكرة الشفهية مع تارا الدغيثر', 'في هذه الحلقة من الموسم الخامس نستضيف تارا الدغيثر، مؤسسة مشروع "صوت الصورة" والمهتمة بالثقافة الشفوية والتراث غير المادي، ونتحاور عن المعرفة الشفوية والتاريخ الشفهي كأحد أشكال الخبرة الحياتية التي غالباً ما يتم تهميشها. نتطرق في هذه الحلقة إلى كيف أن المعرفة التي تنتقل شفوياً بين الأجيال، خاصة عبر النساء، تعتبر شكلاً من أشكال المعرفة التي لا تقل أهمية عن المعرفة المكتوبة، لكنها غالباً ما تكون مهمشة وغير موثقة. نتحدث عن تجربة تارا الشخصية في دراستها في بريطانيا، وكيف شعرت بفجوة بين النظريات التي تدرسها وبين هويتها وتجربتها الحياتية، وكيف قادها ذلك إلى الاهتمام بتوثيق الذاكرة الشفوية. نتطرق أيضاً إلى أهمية الممارسة في نقل المعرفة، والفرق بين التاريخ والممارسة، ودور المكان في تشكيل هذه المعرفة، وأهمية الجلوس والاستماع لكبار السن قبل فوات الأوان. هذه الحلقة دعوة لإعادة النظر في مفهوم المعرفة، والاعتراف بأن الخبرة الحياتية المنقولة شفوياً هي جزء أساسي من هويتنا وتراثنا. تارا الدغيثر هي فنانة وباحثة في الصوت وقيّمة فنية، ومؤسسة أرشيف صوت الصورة. تُعرف أيضاً باسمها الفني يمامة. تستقصي ممارستها الصوت بوصفه حيّزاً مولّداً لنقل واستمرارية الذاكرة مستندةً إلى التقاليد الشفوية باعتبارها تقنيات حيّة للصمود والاستمرار. وتنطلق أعمالها من منظومات المعرفة الخليجية المتوارثة، لتطوّر أطرًا فنية ومفاهيمية تتعامل مع الصوت والأداء والاستماع الجماعي بوصفها طرائق للتذكّر والتجدد واستمرارية الثقافة. وتشكّل صوت الصورة، التي أسستها عام 2020، محوراً أساسياً في ممارستها. وهي مبادرة بحثية طويلة الأمد تُعنى بالموروثات الموسيقية والشعرية والصوتية النسائية في الخليج العربي. ومن خلال البحث الأرشيفي القائم على المجتمع، والنشر، والأداء، والدراسة الجماعية، تعمل صوت الصورة على دعم استمرارية نقل المعرفة المتوارثة وتحولها. عُرضت أعمال تارا دولياً في Tate Modern، وبينالي الشارقة 16، ودار الفنون، وبينالي الدرعية للفن المعاصر، ومدينة الفنون الدولية في باريس، ومؤسسة دلفينا، ومسرح غوركي، وOneBeat. حصلت على بكالوريوس في الاتصال الجماهيري من الجامعة الأميركية في الشارقة، وماجستير في الثقافة والنقد والتنسيق الفني من Central Saint Martins في لندن. Instagram @sawtasura', 'https://anchor.fm/s/e838a390/podcast/play/124290456/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-7-26%2Fa36b1489-5579-4591-e6b8-0a6cc38d40ed.mp3',
       2110, '2026-08-16T13:01:14+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1786885210788-b701df06fcf24.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/124290456/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-7-26%2Fa36b1489-5579-4591-e6b8-0a6cc38d40ed.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '6ff31b57-bd88-5f72-9afc-1476a610f9d5'::uuid, p.id, 'الخبرة الحياتية والاستعمار الداخلي مع هيثم الشيخ عطية', 'في هذه الحلقة من الموسم الخامس نستضيف هيثم الشيخ عطية، ونتحاور عن كيف تم تهميش الخبرة الحياتية والمعرفة الجسدية لصالح المعرفة العلمية "العقلية"، وعن علاقة ذلك بالاستعمار والرأسمالية، وكيف أثر هذا الانفصال على علاقتنا بأنفسنا وبالآخرين. نتطرق في هذه الحلقة إلى كيف بدأ الفصل بين العقل والجسد مع الثورة العلمية، وكيف استخدم الاستعمار هذه المفهومية لنشرها حول العالم، وكيف أصبح الإنسان يشك في أحاسيسه لصالح ما تمليه عليه السلطة الطبية أو العلمية. نتطرق كذلك إلى مفهوم الاحتلال الداخلي، وكيف يبدأ بسلبنا شعورنا بأن لدينا خيارات. نتحدث عن أهمية العلاقات في تشكيل هويتنا، وكيف أن الفكر الاستعماري يقوم على فكرة "أنا والآخر" المنفصلة، وعن أمثلة عملية مثل تدريب النوم، والرضاعة الصناعية، وكيف أصبحت الأمومة تُصوَّر على أنها عائق. ونختتم بالتأكيد على أهمية إعادة الاتصال بأجسادنا، والعودة إلى التساؤل كخطوة أولى نحو التحرر. هذه الحلقة دعوة لإعادة النظر في علاقتنا بمعرفتنا الجسدية، واستعادة الثقة بما نشعر به، والوعي بالأنظمة والفكر الاستعماري الذين يشكلون تصوراتنا دون أن ندرك. هيثم الشيخ عطية هو مرشد في التشافي السوماتي والرعاية الواعية للصدمات إنستغرام: haytham.ateyah', 'https://anchor.fm/s/e838a390/podcast/play/123650524/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-7-2%2F8002b166-bfc9-bd4f-de12-bfae09f0b4ba.mp3',
       2132, '2026-08-02T13:59:22+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1785679074545-e4dd7ed846ccd.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/123650524/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-7-2%2F8002b166-bfc9-bd4f-de12-bfae09f0b4ba.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '33e36b3e-fc04-5783-b42c-05078c224a93'::uuid, p.id, 'الخبرة الحياتية والحضور في التواصل الإنساني مع عمّار هوساوي', 'في هذه الحلقة من الموسم الخامس نستضيف عمّار هوساوي، ونتحاور عن مفهوم الحضور كأداة للتواصل الإنساني وكطريقة لانتاج المعرفة، وعن علاقته بالخبرة الحياتية. نتطرق في هذه الحلقة إلى كيف أن الحضور يعني التواجد في اللحظة مع الآخر، وكيف يساعدنا على تجاوز التصورات المسبقة والأحكام التي نبنيها عن الناس. نتطرق كذلك إلى الفرق بين التواصل المبني على المعطيات التاريخية والتواصل المبني على الحضور الفعلي، وكيف أن الحضور يفتح الباب لاكتشاف نسخ مختلفة من الأشخاص لم نكن نعرفها. نتحدث أيضاً عن أهمية السماح للآخر بأن يكون كما هو، وعن كيف أن إنتاج المعرفة يحدث في لحظة التواصل الحقيقي، وليس فقط من خلال المعلومات السابقة. ونختتم بالتأكيد على أهمية التمييز بين مصادر معرفتنا عن الآخرين، والوعي بأحكامنا المسبقة. هذه الحلقة دعوة للعودة إلى جوهر التواصل الإنساني، وإدراك أن الحضور هو بوابة لفهم أعمق لأنفسنا وللآخرين. عمّار هوساوي هو مبسّط وباحث في الوعي الذاتي والحقائق الإنسانية. انستغرام instagram.com/ammar_husawi? تيك توك tiktok.com/@ammar_husawi? الموقع الشخصي ammarhusawi.com', 'https://anchor.fm/s/e838a390/podcast/play/123337677/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-6-26%2F0c6fb20a-e022-bb82-9d54-c31d84ab2a5b.mp3',
       2107, '2026-07-26T11:25:44+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1785065130999-ce198bfa3b259.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/123337677/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-6-26%2F0c6fb20a-e022-bb82-9d54-c31d84ab2a5b.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '8ffba13c-efbd-5220-a72e-4c107855c6a8'::uuid, p.id, 'الخبرة الحياتية والفجوة بين العقل والقلب مع نورة كريم', 'في هذه الحلقة من الموسم الخامس نستضيف نورة كريم، ونتحاور عن الفجوة بين العقل والقلب وكيف تؤثر في حياتنا وقراراتنا، وعن أهمية الخبرة الحياتية والمعرفة القلبية في تحقيق التوازن. نتطرق في هذه الحلقة إلى كيف أن الصراعات الداخلية غالباً ما تكون نتيجة فجوة بين ما يؤمن به العقل وما يشعر به القلب، وكيف أن هذه الفجوة تؤثر في سلوكنا وقراراتنا. نتطرق كذلك إلى أهمية الحوار كأداة لتقريب المسافة بين العقل والقلب، وكيف أن المعرفة الذهنية وحدها لا تكفي إذا لم يكن القلب مقتنعاً. تشاركنا نورة تجربتها مع العملاء في الشركات وكيف أن القادة يخسرون مهارة التأثير عندما يهمشون المشاعر والمعرفة القلبية، وعن أهمية خلق مساحات آمنة للحوار، وكيف أن الموازنة بين العقل والقلب تؤدي إلى حكمة أعمق وقرارات أكثر تأثيراً. نختتم الحلقة بالتأكيد على أهمية التفكر والتأمل كوسيلة للوصول إلى الحكمة وفهم الحياة بشكل أعمق. هذه الحلقة دعوة لإعادة النظر في الفجوة بين ما نعرفه وما نشعر به، وفهم أن الخبرة الحياتية والمعرفة القلبية ليست نقاط ضعف بل مصادر قوة وتأثير. نورة كريم هي المؤسِّسة لشركة In Conversation، وكوتش تنفيذية ومدربة فرق عمل بخبرة تتجاوز 16 عامًا في تطوير الأفراد والقيادات. بدأت رحلتها كمعالجة سلوكية، قبل أن تنتقل إلى عالم الكوتشنج، حيث تعمل اليوم مع القادة والفرق والمنظمات لبناء بيئات عمل أقوى من خلال رفع جودة الحوار. بعيدًا عن العمل، نورة فنانة تشكيلية، ومقدمة بودكاست Sometimes in Life، وأم. وتصف نفسها بأنها إنسانة تحمل الكثير من الأسئلة عن الحياة، وعن الأشياء التي نصطدم بها ونحن نمضي في رحلتنا خلالها. https://www.linkedin.com/in/noorahkareem/https://www.instagram.com/noorahkareem/https://www.getinconversation.com/', 'https://anchor.fm/s/e838a390/podcast/play/123047034/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-6-19%2Ffff67421-4a24-70d3-624a-d13158a21406.mp3',
       1988, '2026-07-20T10:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1784499199490-b71e1d004acbe.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/123047034/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-6-19%2Ffff67421-4a24-70d3-624a-d13158a21406.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'd147633c-3e63-5b53-9021-055beaec4b83'::uuid, p.id, 'الخبرة الحياتية والقراءة والكتابة العلاجية مع غالية زيني', 'في هذه الحلقة من الموسم الخامس نستضيف غالية زيني، خريجة علم النفس المهتمة بالقراءة والكتابة والبيبليوثرابي (القراءة والكتابة العلاجية)، ونتحاور عن كيف تلتقي الخبرة الحياتية بالمعرفة الأكاديمية في رحلة الشفاء من خلال الكلمات. نتطرق في هذه الحلقة إلى كيف وجدت غالية في القراءة والكتابة ملاذاً آمناً خلال سنوات المراهقة، الفرق بين القراءة العادية والقراءة العلاجية (الببليوثرابي)، وكيف تتحول النوافذ إلى أبواب عندما نقرأ ونتفاعل مع النصوص. نتطرق كذلك إلى أهمية الجمع بين القراءة والكتابة معاً، ودور الأبحاث العلمية في إعطاء المصداقية والثقة للممارسات العلاجية. تشاركنا غالية مشروعها الجديد للكتابة والقراءة العلاجية وعن فئته المستهدفة، وكيف أن الخبرة الحياتية الشخصية هي الجسر الأقرب للتواصل مع هذه الفئة، والعلاقة كعنصر أساسي في البيبليوثرابي، وكونه ليس مجرد قراءة منفردة، ونختتم بأهمية عالم الخيال في تنمية التعاطف والإبداع هذه الحلقة دعوة لإعادة اكتشاف قوة الكلمات، وفهم أن القراءة والكتابة ليست مجرد هواية، بل أدوات للشفاء والتواصل والنمو. غالية زيني هي خريجة علم نفس من بريطانيا. تحب القراءة والكتابة، وتستمتع باستكشاف العلاقة بين القراءة والكتابة وعلم النفس. تحب العمل مع المراهقات وتعمل في برامجها، وخاصة "Dear Beloved"، على بناء علاقات آمنة مع الفتيات المراهقات تقوم على الثقة والأمان والدعم. في ورش عملها، تُعرّفهم على القراءة والكتابة بطرق جديدة يمكن أن تدعم نموهن وصحتهن النفسية بطرق ممتعة ومسلية. Instagram: @ghaliaswords @dearbelovedcollective', 'https://anchor.fm/s/e838a390/podcast/play/122717359/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-6-12%2F3991ed51-6a9a-fb8f-3036-c4dccffb1346.mp3',
       1902, '2026-07-12T10:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1783849871567-97446011e2777.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/122717359/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-6-12%2F3991ed51-6a9a-fb8f-3036-c4dccffb1346.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '7c151bbb-3421-5fd7-b86e-ffbba3d57c98'::uuid, p.id, 'الخبرة الحياتية والكتابة القصصية مع فاطمة باعرام', 'نستضيف في هذه الحلقة فاطمة باعرام، الكاتبة القصصية ومنتجة البرنامج التي تعمل خلف كواليس "لنبدأ الحوار" في العامين الأخيرة، ونتحاور عن اكتشافها لمفهوم الخبرة الحياتية وتأثير هذا النوع من المعرفة العميق على مسيرتها ككاتبة. نتطرق في هذه الحلقة إلى كيف وجدت فاطمة اسماً لما كانت تشعر به دائماً كقيمة جوهرية في كتابتها: الخبرة الحياتية، والفرق بين النص الجيد والنص العادي: التقنية وحدها لا تكفي، وأهمية التوازن بين المعرفة الأكاديمية والخبرة الشخصية في الكتابة، لماذا الحكايات كانت أساس التعلم البشري قبل وجود المدارس، وكيف يؤثر الجانب الجسدي والعاطفي على جودة النص. هذه الحلقة هي إعادة نظر لمصدر قوة النصوص القصصية، وفهم أن الخبرة الحياتية ليست مجرد كلمة، بل هي جوهر ما يجعل الكلمة مؤثرة. فاطمة باعرام هي كاتبة قصصية ومنتجة صوتية تقدم ورشاً في الكتابة والكتابة الإبداعية. مهتمة بالخبرة الحياتية ودورها في تشكيل النصوص الأدبية. instagram: @fatthatma storiesbyfatma.wordpress.com', 'https://anchor.fm/s/e838a390/podcast/play/122404014/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-6-5%2Fba79f83f-3037-bd06-4736-3abef68e6b70.mp3',
       1685, '2026-07-05T10:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1783244192609-0cee669d15cda.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/122404014/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-6-5%2Fba79f83f-3037-bd06-4736-3abef68e6b70.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '994fc6eb-d0cb-52ac-a2a8-e8a503348c4a'::uuid, p.id, 'الخبرة الحياتية بين العلاج النفسي والجسدي مع إبتسام بخش', 'في هذه الحلقة من الموسم الخامس، نناقش مع إبتسام بخش رحلتها مع نوعين مختلفين من العلاج: العلاج النفسي المعرفي (الذي يركز على العقل والتفكير) والعلاج الجسدي (Somatic Therapy) الذي يركز على الجسم والإحساس، ونتحاور عن كيف أن الخبرة الحياتية تتجاوز ما تقوله الأرقام والتحاليل. نتطرق في هذه الحلقة إلى قصة ابتسام مع نوبات الهلع (Panic Attacks)، الفرق بين المعرفة الذهنية (العقلية) والخبرة الجسدية (التجريبية) في العلاج، ودور العلاج النفسي المعرفي في فهم الأفكار والأنماط الذهنية، دور العلاج الجسدي (Somatic Experiencing) في إعادة الاتصال بالجسد والمشاعر المكبوتة، وكيف يعمل النوعان معاً بتكامل، لا بتعارض، والمزيد. هذه الحلقة دعوة لفهم أن الشفاء الحقيقي يحتاج إلى العقل والجسد معاً، وأن الخبرة الحياتية ليست مجرد معرفة نظرية بل تجربة نعيشها بكل كياننا. ابتسام بخش هي أخصائية استراتيجية في جامعة الملك عبد الله للعلوم والتقنية (KAUST). تستكشف العالم من خلال الكتابة والفن، ووصلت إلى قناعة أن أثمن معرفة تملكها لم تأتِ من قاعة دراسية، أو مسار مهني، أو حتى من السفر حول العالم، بل جاءت ببساطة من عيش الحياة نفسها… بحلوها ومرّها. instagram: ebtisam.bakhsh', 'https://anchor.fm/s/e838a390/podcast/play/122092386/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-5-28%2Fdfbb8927-4596-9125-581c-32e1d742c9a0.mp3',
       2114, '2026-06-28T10:27:14+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1782642231953-4593fbb7a1c99.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/122092386/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-5-28%2Fdfbb8927-4596-9125-581c-32e1d742c9a0.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'eef87197-68a4-5516-b5cf-778b531d1e4f'::uuid, p.id, 'الخبرة الحياتية والتفكير النظمي مع د. رنا باناجة', 'في هذا الحلقة من الموسم الخامس نناقش مع د. رنا باناجة، المعالجة الأسرية والأستاذة المساعدة في علم النفس، مفهوم التفكير النظمي (Systems Thinking) وعلاقته بالخبرة الحياتية، ونتحاور عن كيف أن المعرفة لا تأتي من مصدر واحد بل من تفاعل الخبرات والأبحاث والإدراك معاً. نتطرق في هذه الحلقة إلى الفرق بين التفكير الخطي (سبب ونتيجة) والتفكير النظمي (علاقات وتفاعلات)، ولماذا الخبرة الحياتية "خام" وتحتاج إلى إدراك لتصبح معرفة. كما نناقش كيف أن الأبحاث العلمية تستمد قوتها من التجربة المعاشة، وعلاقة ذلك ببحث الدكتوراه للضيفة. هذه الحلقة دعوة للتفكير بشكل أوسع، ورؤية العلاقات بين الأشياء، وفهم أن المعرفة الحقيقية تولد من التفاعل بين الخبرة والإدراك والبحث. د. رنا باناجة حاصلة على درجة الدكتوراه في العلاج الزواجي والأسري، معالجة مرخّصة، وأستاذ مساعد في قسم علم النفس. تمتلك خبرة في مجال العلاج الأسري. كما تعمل في التعليم الجامعي والإشراف الإكلينيكي والبحث العلمي وفي تصميم وتيسير تجارب مجتمعية تعزز الصحة النفسية وجودة الحياة. Instagram: dr.ranabanaja', 'https://anchor.fm/s/e838a390/podcast/play/121776780/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-5-21%2Fdd8ea1cb-7f6a-e8d1-1a9c-dae4d79b37b3.mp3',
       1561, '2026-06-21T10:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1782034509303-9fccaf648c04d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/121776780/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-5-21%2Fdd8ea1cb-7f6a-e8d1-1a9c-dae4d79b37b3.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '575fb5cc-5b04-5a4e-be00-a8108d953811'::uuid, p.id, 'الخبرة الحياتية والأمومة مع ساره العمودي', 'في حلقة هذا الأسبوع من الموسم الخامس نناقش مع ساره العمودي، الأخصائية النفسية، مفهوم الخبرة الحياتية في رحلة الأمومة، ونتحاور عن كيف تتحول المعرفة النظرية إلى حكمة عملية بعد التجربة. نتطرق في هذه الحلقة إلى قصة فقدان ساره لتوأمها بولادة مبكرة، تجاهل إشارات الجسد بسبب قلة الخبرة، كيف تختلف الثقة والهدوء مع سنوات الخبرة بالحمل والولادة، وأهمية الاستماع للخبرات. كما نتحاور حول الاكتئاب بعد الولادة والمعرفة العلمية والتجربة الشخصية، ونختتم بدعوة لتجربة الأشياء بدلاً من التفكير فيها فقط. هذه الحلقة دعوة لكل أم جديدة أن تثق بحدسها، ولكن أيضاً أن تطلب المساعدة، وأن تعرف أن الخبرة تأتي مع التجربة، ليس مع الكتب وحدها. ساره العمودي هي أخصائية نفسية، وأم لثلاثة أبناء، ومؤسسة مكتب للاستشارات النفسية والبحوث. تقدّم محتوى في الصحة النفسية والعلاقات، وتهتم ببناء وعي مجتمعي تجاه النفس والعلاقات وجودة الحياة. تيكتوك: @sarahalamoudi02 انستغرام: sarahalamoudi_psy الموقع https://salla.sa/mdrst-alh', 'https://anchor.fm/s/e838a390/podcast/play/121116719/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-5-14%2F5771ac4e-4c91-65fb-2c9c-e024910c1191.mp3',
       2475, '2026-06-14T10:05:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1782309000768-1af6a6d4fe03f.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/121116719/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-5-14%2F5771ac4e-4c91-65fb-2c9c-e024910c1191.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '1e74ab20-af1f-5798-ad95-8cd216b4173e'::uuid, p.id, 'الخبرة الحياتية وعلاقة الطبيب بالمريض مع د. سارة ملائكة', 'في حلقة هذا الأسبوع من الموسم الخامس نناقش مع د. سارة ملائكة، طبيبة الأطفال وأستاذة روماتيزم الأطفال، مفهوم الخبرة الحياتية في المجال الطبي، ونتحاور عن أهمية معرفة تاريخ المريض الإنساني إلى جانب تاريخه المرضي. نتطرق في هذه الحلقة إلى الفرق بين الطبيب الذي يعتمد على الشهادات فقط والطبيب الذي يبني علاقة إنسانية، ونلقي نظرة على تجربتها الشخصية مع مرض السكري وكيف شكلت نظرتها للمرضى، كما نسمع قصصها مع أطباء مختلفين كمريضة وكطالبة طب، وكيف ترى أن مفهوم "طبيب" له أصل من من "طبطبة"، ولماذا يحتاج المريض إلى التعاطف قبل العلاج، كما تشاركنا مواقف مؤثرة مختلفة لها خلال عملها. هذه الحلقة دعوة للأطباء والممرضين وللمرضى على حد سواء أن نرى الإنسان خلف العضو المريض، وأن نتذكر أن الخبرة الحياتية، سواء للطبيب أو للمريض، هي مصدر معرفة لا يقل أهمية عن الكتب. د. سارة ملائكة هي استشارية أطفال و روماتيزم، حاصلة على تدريبات في فرنسا وكندا، وهي أيضاً مريضة سكري منذ الطفولة، مما منحها فهماً عميقاً لمعاناة المرضى وساعدها على تطوير أسلوبها الإنساني في الطب. الأنستجرام @drsarahmalaekah و تيك توك dr.sarahmalaekah', 'https://anchor.fm/s/e838a390/podcast/play/120789200/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-4-31%2F78f2c83b-3419-751b-32dc-579d348b7371.mp3',
       2055, '2026-05-31T11:00:41+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1780224909238-73d5b40bd8b72.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/120789200/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-4-31%2F78f2c83b-3419-751b-32dc-579d348b7371.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '9bfa9c54-b0f1-5395-b8b0-8e9d2e5b8a4e'::uuid, p.id, 'الخبرة الحياتية بين المعرفة والحكمة مع أمين عطار', 'في حلقة هذا الأسبوع من الموسم الخامس نناقش مع أمين عطار، الباحث في علم النفس (ماجستير ودكتوراه)، مفهوم الخبرة الحياتية كمصدر للمعرفة، ونتحاور عن كيف تتشكل الخبرة، ومتى تكون مفيدة ومتى تصبح سلاحاً ذو حدين. نتطرق في هذه الحلقة إلى الفرق بين الخبرة الحياتية والمعرفة الأكاديمية في علم النفس، وكيف نقيس الخبرة الحياتية في البحث العلمي (كمي ونوعي)، والفرق بين "العمق" (depth) و"الشمول" (breadth) في الخبرات، كما نتطرق إلى مفهوم "الجدارات المفرطة الاستخدام" (overused competency) لنعرف متى تصبح خبرتنا عائقاً، ولماذا نميل إلى تصديق صاحب الشهادة أكثر من صاحب الخبرة الحياتية، حتى لو قالا نفس الكلام، والعلاقة بين الخبرة الحياتية والحكمة والتعاطف. هذه الحلقة دعوة للتفكير في كيفية استثمار خبراتنا الحياتية، وتحويلها من مجرد أحداث مررنا بها إلى حكمة نستفيد منها ونفيد بها الآخرين. أمين عطار هو باحث في علم النفس، حاصل على ماجستير في علم النفس، ويعمل حالياً على درجة الدكتوراه. مهتم بدراسة السلوك البشري والأفكار والمشاعر، وكيف يمكن للخبرة الحياتية أن تساهم في فهم أعمق للتجربة الإنسانية. instagram: @amen_attar', 'https://anchor.fm/s/e838a390/podcast/play/120463165/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-4-24%2Fb011e2f7-18e9-4c9e-3cd2-f1055e5871bb.mp3',
       2071, '2026-05-24T11:28:34+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1779622054663-187480f9ded13.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/120463165/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-4-24%2Fb011e2f7-18e9-4c9e-3cd2-f1055e5871bb.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '2b94487c-8261-5813-9826-308e316997d1'::uuid, p.id, 'الخبرة الحياتية والخبرة الجسدية مع هند تيشوري', 'في حلقة هذا الأسبوع من الموسم الخامس نناقش مع هند تيشوري، المعالجة الجسدية (Somatic Experiencing) ومدربة اليوجا وكوتش الحياة، مفهوم الخبرة الجسدية كجزء جوهري من الخبرة الحياتية، ونتحاور عن كيف أن أجسادنا تحمل تجاربنا وتتفاعل معها. نتطرق في هذه الحلقة إلى الفرق بين الخبرة العلمية (العقلية) والخبرة الجسدية (الحياتية)، لماذا المشاعر مثل الحزن والغضب والخوف لا يجب قمعها أو تغطيتها، كيف نتعلم "هضم" تجاربنا بدلاً من تخبئتها تحت السجادة، والفرق بين "تجاهل" المشاعر و"تأجيل" التعامل معها، وكيف نعيد الاتصال بأجسادنا عبر الملاحظة والتكرار. هذه الحلقة دعوة للعودة إلى أجسادنا، والاستماع إلى همساتها قبل أن تتحول إلى صرخات، وفهم أن الخبرة الحياتية الحقيقية تعني أن نكون حاضرين في جسدنا. هند تيشوري هي معالجة بخبرة سوماتيك إكسبيرينسينغ (SEP)، ومدربة يوجا، وكوتش حياة. تساعد الأفراد على إعادة الاتصال بأجسادهم وجهازهم العصبي لفهم تجاربهم والتعافي منها. Instagram: @the.embodimentcoach', 'https://anchor.fm/s/e838a390/podcast/play/120109028/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-4-17%2F6c2dee44-6ac4-998d-ca0a-916a6db48c3d.mp3',
       2099, '2026-05-17T10:29:03+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1779013560224-da851042879ee.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/120109028/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-4-17%2F6c2dee44-6ac4-998d-ca0a-916a6db48c3d.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '6e499f01-c9da-52ac-8ccb-703de38e45a1'::uuid, p.id, 'الخبرة الحياتية والأمومة والطفولة المبكرة مع شهد الطخيم', 'في حلقة هذا الأسبوع من الموسم الخامس نناقش مع شهد الطخيم، الكوتش المعتمد، والباحثة والمتخصصة في الطفولة المبكرة والأمومة، مفهوم الخبرة الحياتية في سياق الأمومة والطفولة المبكرة، ونتحاور عن الصراع بين حدس الأم والمعرفة العلمية والنصائح المجتمعية. نتطرق في هذه الحلقة إلى كيف تشعر الأم بأن ما يناسبها وطفلها يختلف عن النصائح الشائعة، تجربة الرضاعة الطبيعية الحصرية والتحديات التي تواجهها الأمهات، النوم المشترك مع الرضيع وبناء الأمان منذ الطفولة، والعلم وراء الرضاعة والنوم المشترك، والضجيج المجتمعي والتشويش الذي يمنع الأم من سماع حدسها، بالإضافة إلى التأثيرات الخارجية على علاقة الأم والطفل. هذه الحلقة دعوة للأمهات للثقة بحدسهن، وفهم أن الخبرة الحياتية والجسدية هي مصدر معرفة لا يقل أهمية عن المعرفة العلمية، وأن التناغم مع الطفل هو الأساس. شهد الطخيم هي كوتش معتمد، وباحثة ومتخصصة في الطفولة المبكرة والأمومة، اهتمامها نابع من تجربتها الشخصية مع الأمومة، حيث حولت حدسها وشعورها إلى مسار مهني لدعم الأمهات الأخريات في رحلتهن. instagram: @shahad.altukhaim', 'https://anchor.fm/s/e838a390/podcast/play/119761883/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-4-10%2F33f80c55-6116-af9c-93c7-62227eb5e141.mp3',
       2186, '2026-05-10T10:22:45+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1778408547945-580a382f27848.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/119761883/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-4-10%2F33f80c55-6116-af9c-93c7-62227eb5e141.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '346d3e03-cc24-5639-a290-f921cc4d7648'::uuid, p.id, 'الخبرة الحياتية والإدارة المالية والتعلم التجريبي مع شيرين توفيق', 'في حلقة هذا الأسبوع من الموسم الخامس نناقش مع شيرين توفيق، رائدة الأعمال والشريك المؤسس والرئيسة التنفيذية لشركة بالينكا (BALINCA)، مفهوم الخبرة الحياتية والتعلم التجريبي، ونتحاور عن الفرق بين التعلم النظري والتعلم من خلال التجربة العملية. نتطرق في هذه الحلقة إلى مقدار ما تعلمته شيرين أكاديمياً، مقابل ما تعلمته من الخبرات الحياتية، التعلم من خلال التجربة: مثل ركوب الدراجة ودور المعلمين والشخصيات المؤثرة في تشكيل شغفنا، وتجربة القيادة الإدارية في العمل وكيف تعلمت شيرين من ركوب الخيل وكيفية التعامل مع متلازمة المحتال، بالإضافة إلى تجربتها في القطب الجنوبي، وكيف غيرت وعيها بذاتها وقوتها. كما ناقشنا الفرق بين منطقة الراحة، منطقة النمو، ومنطقة الذعر، والتعلم متعدد الحواس وموجات الدماغ (Alpha, Beta, Gamma)، وأهمية التعليم المالي والقانوني من الصغر. هذه الحلقة دعوة لتجربة الحياة بشكل أعمق، وفهم أن الخبرات الصعبة هي التي تشكلنا وتقوينا، وأن التعلم الحقيقي يحدث عندما نخرج من منطقة راحتنا. شيرين توفيق هي المؤسسة الشريكة والرئيسة التنفيذية الحاصلة على جوائز لشركة بالينكا، الشركة التي تُحدث ثورة في التعليم المالي من خلال برامج تدريبية مبتكرة قائمة على المحاكاة. بدأت حياتها المهنية كواحدة من أوائل النساء في القطاع المصرفي السعودي، حيث اكتسبت خبرات في بنك ساب وبنك دويتشه إيه جي، ثم عملت كمستشارة في وزارة الاقتصاد والتخطيط السعودية. وهي أول سعودية تحصل على درجة الماجستير في إدارة الأعمال من جامعة وارتون، وتشغف بتمكين النساء والناس حول العالم، وتعزيز الثقافة المالية في دول الخليج. من خلال ورش العمل الفريدة لشركة بالينكا، تساعد شيرين الأفراد والمؤسسات على بناء مهارات مالية عملية، وإتقان استراتيجية الأعمال، مما يعزز اتخاذ القرارات المستنيرة والاستقلال المالي طويل المدى. حسابات مواقع التواصل الاجتماعي: @tawfiqshereen @balinca.institute - Instagram and LinkedIn www.balinca.com', 'https://anchor.fm/s/e838a390/podcast/play/119402559/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-4-3%2Fa9f03575-24e0-3c92-8027-3fd9e3492276.mp3',
       2217, '2026-05-03T10:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1777799758179-3906c412f8371.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/119402559/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-4-3%2Fa9f03575-24e0-3c92-8027-3fd9e3492276.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '3ac98acb-c4b6-5fa9-96fe-e3e48e49aa3b'::uuid, p.id, 'الخبرة الحياتية واختلاف مدارس العلاج النفسي مع خالد سندي', 'في حلقة هذا الأسبوع من الموسم الخامس نناقش مع خالد سندي، الاستشاري النفسي للعلاقات والزواج، مفهوم الخبرة الحياتية في سياق مدارس العلاج النفسي المختلفة، ونتحاور عن الصراع بين المدارس العقلانية والمدارس المشاعرية في فهم الإنسان وعلاجه. نتطرق في هذه الحلقة إلى الفرق بين مدارس العلاج النفسي العقلانية (مثل REBT و CBT) والمدارس المشاعرية (مثل Emotionally Focused Therapy)، ولماذا قد تنجح مدرسة علاجية في بيئة وتفشل في أخرى، العلاقة بين المشاعر والجهاز العصبي والهرمونات، وكيف يساعد المعالج الزوجين على فهم قصتهم بدلاً من تغييرهم. هذه الحلقة دعوة لفهم أن الإنسان ليس مجرد أفكار، وأن الخبرة الحياتية والمشاعر والجسد كلها أجزاء متكاملة في رحلة العلاج. خالد سندي هو معالج نفسي معتمد للعلاقات العاطفية والزوجية. عضو الجمعية البريطانية للعلاج المرتكز على المشاعر. Instagram: @ khalidfosendi', 'https://anchor.fm/s/e838a390/podcast/play/119062521/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-3-26%2F62d30da4-ab30-bdf7-3f74-516bb2b7da08.mp3',
       2119, '2026-04-26T11:34:35+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1777203254042-a75f4f150e681.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/119062521/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-3-26%2F62d30da4-ab30-bdf7-3f74-516bb2b7da08.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '46c51fdd-d057-5041-b2c5-a15b094844a8'::uuid, p.id, 'الخبرة الحياتية وحدود المعالج كخبير نفسي مع خديجة عالم', 'في حلقة هذا الأسبوع من الموسم الخامس، نناقش مع خديجة عالم، مفهوم الخبرة الحياتية في سياق الصحة النفسية والعلاج، ونتحاور عن العلاقة بين الخبير والعميل، وأين تقع معرفة كل منهما. نتطرق في هذه الحلقة كذلك إلى المعرفة والمعلومات، وهل الخبير النفسي "يعرف كل شيء" عن حياة العميل في سياق المعرفة كعلاقة تبادلية لا هرمية، ونتحاور حول تأثير الذكاء الاصطناعي ومواقع التواصل الاجتماعي على مفهوم الخبرة للعلاج النفسي، وكيف يختلف التشخيص حسب الثقافة والمجتمع، وأهمية كون العلاج النفسي علاقة إنسانية صحية. هذه الحلقة دعوة لإعادة النظر في علاقتنا بالخبراء، وفهم أن المعرفة متعددة المصادر، وأن الخبرة الحياتية للعميل هي جزء أساسي من عملية العلاج. خديجة عالم هي معالجة نفسية للكبار، مهتمة بربط مجالات متعددة لإثراء المعرفة ونقد المنظومة المعرفية. Instagram: @mental.weaving', 'https://anchor.fm/s/e838a390/podcast/play/118682998/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-3-19%2Fa886ddbd-3c59-6e8d-7dc5-2add29f35adb.mp3',
       2006, '2026-04-19T10:06:01+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1776603383426-2ce30b42f4962.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/118682998/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-3-19%2Fa886ddbd-3c59-6e8d-7dc5-2add29f35adb.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '0ab8b80b-4351-5372-88f0-dcaeb9f531a2'::uuid, p.id, 'الخبرة الحياتية والتعليم والتعلم في المجتمع مع د. مي عطا', 'في الحلقة الحادية عشر من الموسم الخامس، نستضيف د. مي عطا لننقاش مفهوم الخبرة الحياتية كمصدر من مصادر التعلم، ونتحاور عن الفرق بين التعليم والتعلم، وعن التعلم مدى الحياة (Lifelong Learning) وما يتجاوز التعليم النظامي. نتطرق في هذه الحلقة إلى التعلم من خلال الحركات المجتمعية (Social Movement Learning)، وكيف يمكن لأي حدث أن يتحول إلى تجربة تعليمية حقيقية عندما نمنحه الوقت للتفكير والمراجعة. كما نناقش الفرق بين التعليم المقصود وغير المقصود، الواعي وغير الواعي، وأهمية العودة إلى الطبيعة المجتمعية للتعلم بعيداً عن الفردية المطلقة. هذه الحلقة دعوة لإعادة النظر في مفهوم التعليم، والنظر إلى خبراتنا اليومية بعيون جديدة. د. مي عطا هي باحثة ومتخصصة في مجال التعليم، حاصلة على درجة الدكتوراه في تعليم الكبار والتعلم مدى الحياة (Adult Education and Lifelong Learning) من جامعة ولاية بنسلفانيا. تهتم بدراسة التعليم بعد المرحلة الأساسية، بما في ذلك التعليم العالي، والتعليم غير النظامي، والتعليم المجتمعي. الورقة البحثية التي نوقشت في الحلقة: https://rela.ep.liu.se/article/view/4334 linkedin.com/in/maialiatta/', 'https://anchor.fm/s/e838a390/podcast/play/118320426/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-3-12%2F3eeaf920-60ba-c4fa-782a-68e7340ce5c8.mp3',
       2417, '2026-04-12T10:05:41+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1775988323700-52d8323086e13.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/118320426/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-3-12%2F3eeaf920-60ba-c4fa-782a-68e7340ce5c8.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'f61c5b14-888d-52bf-88e5-a35116f1c968'::uuid, p.id, 'الخبرة الحياتية وحدودها في العلاج النفسي مع د. تالا السليمان', 'في هذه الحلقة من الموسم الخامس، نستضيف الدكتورة تالا السليمان، وهي استشارية حاصلة على دكتوراه في علم النفس الاكلينيكي وماجستير التحليل النفسي من المملكة المتحدة. نناقش معها مفهوم الخبرة الحياتية من جذوره، وكيف تبدأ منذ اللحظة الأولى في رحم الأم وتستمر لتشكل هويتنا وإحساسنا بالعالم. ونتحدث عن الفرق بين الخبرة الذاتية والخبرة العلمية، ولماذا لا يكفي أن يمر الأخصائي بتجربة معينة ليكون مؤهلاً لعلاج الآخرين، بل قد يؤدي الإسقاط الشخصي إلى ضرر أكبر من النفع. نناقش أيضًا خطر التعميم في مشاركة التجارب، وكيف أن ما نفع مع شخص قد لا ينفع مع آخر لأن كل إنسان مختلف في خلفيته وجروحه واحتياجاته. نتطرق إلى تهميش الخبرة الحياتية للمريض في العيادات، خاصة تجاه النساء في مرحلة انقطاع الدورة، ولماذا من الضروري أن نثق بأنفسنا كخبراء في حياتنا قبل أي شيء. وفي النهاية، نؤكد أن الخبرة الحياتية والعلم ليسا بديلين عن بعضهما، بل يكملان بعضهما، والإنسان أولاً وأخيراً هو محور الرحلة. instagram: @ dr.talaalsoleiman.clinpsyc', 'https://anchor.fm/s/e838a390/podcast/play/117982766/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-3-5%2F2fed2d3a-4bb7-afd3-3357-2e3424952220.mp3',
       2213, '2026-04-05T10:09:16+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1775383593393-8f6c3dd69faf6.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/117982766/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-3-5%2F2fed2d3a-4bb7-afd3-3357-2e3424952220.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '5093bfb8-9561-5681-9748-a7ef20d3443b'::uuid, p.id, 'الخبرة الحياتية والعلاج النفسي مع أمل الثبيتي', 'في حلقة هذا الأسبوع من الموسم الخامس، نستضيف أخصائية علم النفس الإكلينيكي للبالغين أمل الثبيتي، لتتحدث عن تجربتها كطالبة ماجستير في بريطانيا حيث كانت تستضيف الجامعة "خبراء من التجربة"، وهم أشخاص عاشوا الاضطراب نفسه الذي يدرسه الطلاب. تنتقل أمل للحديث عن كيف نقلت هذه التجربة إلى جدة، وأدمجت ذوي الخبرة الحياتية في تدريب طالبات علم النفس، وما الذي تعلمته من شجاعة هؤلاء الأشخاص. كما تناقش الحلقة الفرق بين قراءة الأعراض في الكتب ورؤية إنسان حي يعيشها، وكيف يتحول التشخيص إلى هوية، ولماذا "الإنسان أولًا"... متى تصبح مشاركة الخبرة الحياتية "توعية ساذجة"، وما المسؤولية الأخلاقية للمؤسسات والأفراد عند إشراك ذوي التجربة. حلقة تأخذنا من القاعة الأكاديمية إلى العيادة، إلى مسؤولية كل منا عندما يقرر أن يحكي قصته، وكيف يمكن لتجربة شخص عاش اضطراباً نفسياً أن تغير طريقة فهمنا للتشخيص والعلاج. Instagram: @Amal.psych', 'https://anchor.fm/s/e838a390/podcast/play/117630386/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-2-29%2F5dea1914-5b30-c717-3eda-e1a3be42c9f4.mp3',
       2251, '2026-03-29T10:05:43+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1774864393862-fb21536b89b51.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/117630386/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-2-29%2F5dea1914-5b30-c717-3eda-e1a3be42c9f4.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '69fd5d97-8189-565f-b688-f9f46916a397'::uuid, p.id, 'الخبرة الحياتية والتوازن بين أنواع المعرفة مع خلود العدني', 'في هذه الحلقة المميزة من الموسم الخامس، والتي تشكل الحلقة رقم 100 من البودكاست، نستضيف خلود العدني للحديث عن العلاقة بين المعرفة الذهنية والخبرة الحياتية المعاشة، وكيف يؤثر كلٌّ منهما على تجربتنا مع أنفسنا ومع الله. خلود العدني أخصائية علاج نفسي للبالغين، ومؤسسة مركز توازن، وحاصلة على الماجستير المزدوج في العلاج النفسي والعلاج بالفن البصري، وممارس معتمد لعلاج الصدمات النفسية، ودبلوم علم النفس الإسلامي من كلية كامبريدج. تشاركنا خلود تجربتها الشخصية والعملية حول ما يحدث حين تبقى المعرفة في الرأس ولا تنزل للقلب، وكيف يمكن لخبرات الحياة، سواء الصعبة أو العادية، أن تُشكّل علاقتنا بالله وبأنفسنا بطرق لا يصلها الكتاب وحده. نتناول الفرق بين أن تعرف شيئاً وأن تتذوّقه وتعيشه، وما يلزم من شجاعة وانضباط وتواضع معرفي لنبدأ هذه الرحلة. حلقة تسأل: كيف ننقل ما تعلمناه من فوق إلى تحت، من الذهن إلى الجسد، ومن النظرية إلى الحياة؟ @khoulod.aladani', 'https://anchor.fm/s/e838a390/podcast/play/115861440/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-1-22%2F6f9f250f-5616-eb24-c2e8-1ea9738264b6.mp3',
       1869, '2026-02-22T10:33:37+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1771756309818-4b83ab11c4bc1.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/115861440/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-1-22%2F6f9f250f-5616-eb24-c2e8-1ea9738264b6.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '948b6021-2cc3-5ac6-b099-ada9b2a3500c'::uuid, p.id, 'الخبرة الحياتية والفنون التعبيرية مع لجين فقيرة', 'في هذه الحلقة من الموسم الخامس، نستضيف المعالجة النفسية لُجين فقيرة للحديث عن الخبرة الذاتية الحياتية ودور الفن التعبيري في الصحة النفسية. لُجين فقيرة هي معالجة نفسية ومحاضرة جامعية، ومهتمة بالفنون التعبيرية كوسيلة للتعرف على الذات والتعبير عن التجارب الإنسانية بعمق. تشاركنا لُجين تجربتها الشخصية والعملية في استخدام الفنون التعبيرية، من صناعة الأقنعة والعمل بالطين إلى الحركة والشعر، كطريقة لاستكشاف الذات وفهم المشاعر المخبأة، بعيداً عن القوالب النظرية الجاهزة. نتناول كيف تساعد هذه الفنون الأفراد على التعبير عن تجاربهم بطرق لا يمكن للكلمات وحدها أن تصل إليها، وأهمية الاستماع للتجربة الحياتية الفردية كمصدرمعرفة حقيقي يكمل المعرفة الأكاديمية. نناقش مفاهيم مثل الفرق بين الفن العلاجي والعلاج بالفن، أهمية التواضع المعرفي عند العمل مع التجارب الإنسانية، ودور الجسد في التعبير عما يصعب على العقل صياغته. حلقة تفتح نوافذ جديدة حول كيف نفهم أنفسنا والآخرين، وكيف نحترم عمق التجربة الإنسانية. Instagram:@lujainfaqerah', 'https://anchor.fm/s/e838a390/podcast/play/115527019/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-1-15%2F77a7324c-118f-2616-b3aa-1486cf9755cb.mp3',
       2180, '2026-02-15T10:00:01+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1771149024067-8ea1a1f5bbcbc.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/115527019/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-1-15%2F77a7324c-118f-2616-b3aa-1486cf9755cb.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '04d3ffc5-8061-5863-93ff-88a01507a6d4'::uuid, p.id, 'الخبرة الحياتية وبرامج التنمية الاجتماعية مع آمنة فقيه', 'في هذه الحلقة من الموسم الخامس، نستضيف آمنة فقيه للحديث عن الخبرة الذاتية الحياتية كجزء أساسي في تصميم برامج التنمية الاجتماعية والعمل في القطاع غير الربحي. آمنة مختصة في الاستراتيجيات التعليمية، ومهتمة باستكشاف تقاطع البنية والإبداع والتنوّع العصبي داخل البيئات المؤسسية. تشاركنا آمنة تجربتها العملية والأكاديمية في إشراك المجتمعات، خاصة الفئات ذات الدخل المحدود والمجتمعات المهمّشة، في تصميم البرامج التي تستهدفهم، بدل الاكتفاء بالنظريات أو النماذجالجاهزة. نتناول الفجوة التي قد تنشأ عندما تُصمَّم البرامج من المكاتب بعيداً عن واقع الناس، وأهمية الاستماع لقصص الأفراد، وبناء الثقة، وفهم السياق اليومي لحياتهم. نناقش مفاهيم مثل المشاركة الفعالة، المرونة في تصميم البرامج، بناء الثقة مع المستفيدين، وأهمية التواضع المعرفي عند العمل مع التجارب الإنسانية، في حلقة تفتح أسئلة مختلفة حول صناعة تأثير حقيقي، مستدام،وأكثر إنسانية.', 'https://anchor.fm/s/e838a390/podcast/play/115193394/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-1-8%2F800afcc5-1fb1-c4db-2bd1-4ed0de4ddfb7.mp3',
       2042, '2026-02-08T10:00:10+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1770544868764-1475b3f0d3462.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/115193394/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-1-8%2F800afcc5-1fb1-c4db-2bd1-4ed0de4ddfb7.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '23da69e6-a3fd-5964-92fd-db3d20a3ca96'::uuid, p.id, 'الخبرة الحياتية والترابط العاطفي مع سجى العتيبي', 'في حلقة هذا الأسبوع من الموسم الخامس، نفتح حواراً شخصياً مع ضيفة الحلقة الأخصائية النفسية الإكلينيكية سجى العتيبي. تنطلق سجى من تجربتها الشخصية والمهنية لتناقش كيف يمكن للخبرة الذاتية أن تكون مدخلاً أساسياً لفهم الإنسان، لا مجرد عنصر ثانوي أمام المعرفة النظرية أو العلمية، حيث نتناول العلاقة التكاملية بين المعرفة الأكاديمية والتجربة الحياتية، وكيف تساعد النظريات النفسية مثل نظرية الترابط العاطفي (Attachment Theory) على تفسير ما نعيشه داخلياً، من مشاعر، وأنماط علاقات، واستجابات انفعالية تشكلت منذ الطفولة. فُسرت أجزاء كبيرة من قصة د.سجى وأنماط ارتباطها في نظرية غفلوا عنها معالجينها الذين عملت معهم ولكن اكتملت الخبرة الحياتية بخبرتها المهنية وشكلت اهتمامها الشخصي في البحث أكثر عن نظرية الترابط العاطفي والعلاقات التي ننمو معها ومن خلالها . تشاركنا سجى كيف قادها مسارها العلاجي والبحثي إلى إعادة قراءة تجربتها الذاتية، وفهم تأثير الترابط الآمن وغير الآمن على علاقاتنا، وتنظيمنا العاطفي، وطريقتنا في طلب القرب أو تجنبه، في حلقةثرية بالتأملات حول دور التجربة الشخصية في العلاج النفسي، وأهمية الإصغاء للقصص الفردية، وكيف يمكن للاعتراف بالخبرة الذاتية أن يخلق فهماً أعمق، أكثر إنسانية، وأكثر صدقاً في الممارسة العلاجية وفي حياتنا اليومية. Instagram: saja.psych X: Alhumyani', 'https://anchor.fm/s/e838a390/podcast/play/114854507/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-1-1%2Fc66f06f0-935d-cd5e-9d72-edab7f934263.mp3',
       2114, '2026-02-01T10:17:41+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1769940980366-8cc5c3015d534.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/114854507/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-1-1%2Fc66f06f0-935d-cd5e-9d72-edab7f934263.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '60f325e3-64cc-52ec-b2fd-0d72123e8299'::uuid, p.id, 'الخبرة الحياتية والمعرفة المهمشة في التعليم مع أ. ضحى الوزير', 'في حلقة هذا الأسبوع من الموسم الخامس، نتعمق في مفهوم "الخبرة الحياتية" مع ضيفة الحلقة أ. ضحى الوزير.ضحى هي باحثة وطالبة ماجستير في تخصص "الجندر والتنمية" بجامعة القاهرة. تشاركنا رحلتها في العودة إلى الدراسة الأكاديمية بعد أكثر من 12 عاماً من التخرج، وكيف كشف لها هذا المسار عن قيمة الخبرة الذاتية المهمشة في سياق التعليم التقليدي. نتناقش في هذه الحلقة حول فصل المعرفة "الموضوعية" عن التجربة الشخصية، ونستكشف نموذج "البنك التعليمي" لباولو فريري، الذي يعامل الطالب كوعاء فارغ يجب ملؤه، مما يتجاهل ثراء الخبرات التي يحملها. تطرح أ. ضحى أيضاً فكرة "العنف المعرفي" الذي نمارسه على أنفسنا عندما نقلل من شأن تجاربنا ومعارفنا الشخصية مقابل المعرفة الأكاديمية أو الغربية. حلقة غنية بالتساؤلات والتأملات حول دور القصص الشفاهية، والذاكرة الجماعية، والتفكير النقدي في عملية التعلم، وكيف يمكننا إعادة الخبرة الذاتية من الهامش إلى صلب العملية التعليمية والمعرفية. Researchproject “Theorizing Epistemic Violence” (V 368-G15) https://epistemicviolence.aau.at/index.php/en/project/ Instagram: beyncollective | dohaloaylwazir', 'https://anchor.fm/s/e838a390/podcast/play/114513040/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-0-25%2F975cc0a9-86b6-972b-96ab-57805a93a5cc.mp3',
       2070, '2026-01-25T10:02:18+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1769335313806-b421453a51401.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/114513040/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-0-25%2F975cc0a9-86b6-972b-96ab-57805a93a5cc.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '6641375a-662f-5456-8c61-893ce9f99531'::uuid, p.id, 'الخبرة الحياتية في عدم الإنجاب والفقد مع د. سمر البازي', 'في حلقة هذا الأسبوع من الموسم الخامس من بودكاست لنبدأ الحوار، نفتح نقاشًا عميقًا وحساسًا تجربة عدم الإنجاب والفقد غير المعترف به اجتماعيًا. ضيفة الحلقة هي د. سمر البازي، طبيبة أسنان، ومدربة حياة وفقد، ومؤسسة مجتمع زينة الحياة لدعم السيدات اللاتي لم ينجبن. تشاركنا د. سمر تجربتها الشخصية مع محاولات الإنجاب، وفقد الأطفال المتخيّلين، وفقد الحياة التي كانت تتوقعها، وكيف قادها هذا الألم للبحث، والتعلّم، وبناء مساحة دعم آمنة للنساء في الوطن العربي. حلقة صادقة، إنسانية، ومليئة بالتأمل في معنى الفقد، وأهمية تصديق المشاعر، واحترام التجربة الحياتية، وعدم اختزال الألم في نصائح أو أرقام. Instagram: @zenat.al.hayat', 'https://anchor.fm/s/e838a390/podcast/play/114167990/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-0-18%2Fd96145e0-db40-498f-434b-95a16322fd32.mp3',
       2609, '2026-01-18T10:08:10+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1768730850415-b10c84ae50397.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/114167990/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-0-18%2Fd96145e0-db40-498f-434b-95a16322fd32.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'da106625-9013-5b09-88c6-03c3f103e495'::uuid, p.id, 'الخبرة الحياتية في المسار المهني مع أ.نورا الجندي', 'في حلقة هذا الأسبوع من الموسم الخامس، نفتح نقاشا عميقا حول الخبرة الحياتية كنوع أساسي من أنواع المعرفة، ودورها في فهم التجربة الإنسانية، واتخاذ القرارات، وبناء المسار المهني. ضيفة الحلقة هي أ. نورا الجندي، وهي أستاذة جامعية تعمل بشغف على دمج التجارب العملية في رحلة الطلاب التعليمية. ترى أن القيمة الحقيقية في التعلم تنشأ من التجربة والممارسة، والتي بدأت مسيرتها في عالم الشركات والتسويق قبل أن تنتقل إلى المجال الأكاديمي. تشاركنا أ. نورا رحلتها الشخصية بين الدراسة والعمل، وكيف كشفت لها التجربة العملية عن قيمها الحقيقية، وغيرت فهمها لمعنى النجاح والمكان المناسب لها، في حلقة مليئة بالصدق، والتأمل، والأسئلة التي تهم كل شخص في مرحلة دراسة، عمل، أو إعادة اكتشاف الذات. www.noraaljindi.com https://www.linkedin.com/in/noraaljindi/', 'https://anchor.fm/s/e838a390/podcast/play/113811001/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-0-11%2F798b638e-6997-82bd-53f2-db01aef5e337.mp3',
       1783, '2026-01-11T10:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1768124396427-84c59fcacb2e9.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/113811001/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-0-11%2F798b638e-6997-82bd-53f2-db01aef5e337.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'a2a18b74-c8ea-5cb0-ace9-e0f2a3698442'::uuid, p.id, 'الخبرة الحياتية والمعرفة القلبية في المجال البحثي العلمي مع د. ود قطان', 'في الحلقة الأولى من الموسم الخامس نناقش مع د. ود قطان المعرفة القلبية كخبرة حياتية في المجال البحثي العلمي، ونتحاور عن مفهوم الخبرة الحياتية بوصفها نتاج لتجارب متراكمة. هذه الحلقة مساحة لفهم أعمق لحاجة المجال البحثي للخبرة الحياتية كمصدر للمعرفة يربط بين التجربة، الفهم، والمعنى الذي نصنعه من مساراتنا المختلفة في الحياة. د. ود قطان هي استشارية، وطبيبة نفسية، وأستاذة مساعدة في الطب النفسي بتخصص دقيق في الصحة النفسية للمرأة وعلم النفس الإسلامي، مهتمة بالفطرة (الاستعداد الفطري) وإزالة العوائق التي تحول دون ازدهارها ونموّها. موقع الدكتورة ود: https://www.hatsorveils.com/ https://dalwellbeing.com/member/wid-kattan/', 'https://anchor.fm/s/e838a390/podcast/play/113470676/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-0-4%2Fec87479c-f0ee-6030-53e2-5aa9444d62b6.mp3',
       2585, '2026-01-04T10:06:12+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1768116658299-daa1754261b27.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/113470676/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-0-4%2Fec87479c-f0ee-6030-53e2-5aa9444d62b6.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '56af82b8-53ef-593f-8a0c-8dd7d4ef5137'::uuid, p.id, 'الخبرة الحياتية: مقدمة الموسم الخامس', 'الموسم الخامس لبودكاست لنبدأ الحوار حول الخبرة الحياتية Lived Experience كنوع من أنواع المعرفة. الموسم حوار عن ما هي الخبرة الذاتية وكيف أنها نوع من أنواع المعرفة الذي هـُمِّش في ظل المعرفة العلمية والعلمية التجريبية. وأيضاً دورها في رحلة فهم أي تجربة إنسانية وبالتالي العلاج والبحث ووضع السياسات. إذا كنت مهتم بالموضوع ولك رغبة في المشاركة كضيف الرجاء التواصل معنا.', 'https://anchor.fm/s/e838a390/podcast/play/113360692/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-0-1%2Fa3b5c6f0-1faf-7dec-5fe0-c23191a83861.mp3',
       854, '2026-01-01T10:08:55+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1767261847635-6b106b0d639da.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/113360692/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-0-1%2Fa3b5c6f0-1faf-7dec-5fe0-c23191a83861.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '96be282a-06f5-55b3-b201-ed791693e29b'::uuid, p.id, 'التشعب العصبي: التوحد ليس مرضًا: رحلة وعي مع رتال', 'في هذه الحلقة الخاصة من بودكاست “لنبدأ الحوار”، نستضيف رتال في حديث عميق عن تجربتها الشخصية مع التوحد، واكتشافها لأسلوب تفكيرها وطريقتها الخاصة في التواصل. نتناول كيف يؤثر التوحد على فهم المشاعر، أنماط التفكير المختلفة، وأهمية الوضوح في التفاعل مع الآخرين. كما نسلط الضوء على دور التوتر والحالة العصبية في تحديات التواصل اليومي. حلقة مليئة بالصدق والتجربة الحية، لكل من يريد أن يفهم أكثر عن التوحد وعن طرق التواصل مع الذات والآخرين بمحبة ووعي.', 'https://anchor.fm/s/e838a390/podcast/play/102489074/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-4-11%2F8f483911-d91b-a2a2-e065-fffeca0d670b.mp3',
       2413, '2025-05-11T09:40:29+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1746956392074-53ad463b8cea9.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/102489074/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-4-11%2F8f483911-d91b-a2a2-e065-fffeca0d670b.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'bf8e0dc6-3e00-55f9-9e03-04d21083a359'::uuid, p.id, 'التشعب العصبي: رحلة في طرق التواصل والتفكير بين ياسمين مدكور ومنال الدباغ', 'في هذه الحلقة المختلفة من بودكاست “لنبدأ الحوار”، تستضيف منال الدباغ صديقتها ياسمين مدكور في حوار شخصي عميق حول تجاربهما مع التنوع العصبي. يتحدثان عن الفرق بين مفهومي التشخيص والاكتشاف في التعامل مع الاختلافات العصبية، وكيف تؤثر طريقة عمل المخ على التواصل مع الآخرين. تناقشان تحديات وضوح التواصل، فهم المشاعر، التعامل مع التوتر، وأهمية أن يفهم كل شخص نفسه وطريقته الخاصة في التفكير والتواصل. هذه الحلقة دعوة للفضول والتعاطف مع الذات والآخرين.', 'https://anchor.fm/s/e838a390/podcast/play/102147323/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-4-4%2F5e24fada-5ff9-149e-d127-bc60d9d97de8.mp3',
       2471, '2025-05-04T09:12:09+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1746350299469-b8aa95e891af.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/102147323/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-4-4%2F5e24fada-5ff9-149e-d127-bc60d9d97de8.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '1e4cb5fe-fea2-5cdb-b3c1-5487ffd29513'::uuid, p.id, 'التشعب العصبي: منار و ADHD: كيف غيّر التشخيص نظرتها للحياة؟', 'في هذه الحلقة، تشارك منار رحلتها مع اضطراب فرط الحركة وتشتت الانتباه (ADHD)، بدءًا من طفولتها وحتى تشخيصها. تتحدث بصراحة عن التحديات التي واجهتها في الدراسة والعمل، وكيف أثرت طبيعة تفكيرها على حياتها اليومية. تناقش أيضًا تجربتها مع العلاج الدوائي، وما تعلمته عن التكيف مع ADHD بوعي وإرادة. استمعوا لمعرفة كيف ساعدها فهم ذاتها في تجاوز الصعوبات وخلق استراتيجيات تعزز إنتاجيتها وجودة حياتها.', 'https://anchor.fm/s/e838a390/podcast/play/101835844/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-3-27%2Fb1b9026f-f007-5695-35bc-b4107b25955f.mp3',
       2960, '2025-04-27T10:01:49+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1745748089509-d6868bcc0617b.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/101835844/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-3-27%2Fb1b9026f-f007-5695-35bc-b4107b25955f.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '74b112a2-43c0-55d1-b829-9214cced136d'::uuid, p.id, 'التشعب العصبي: عسر الحساب مو ضعف... قصة سلمى مع الأرقام', 'في هذه الحلقة من البودكاست، نتحاور مع "سلمى" حول تجربتها الشخصية مع عسر الحساب (الديسكالكوليا) منذ الطفولة وحتى وصولها إلى مرحلة الدراسات العليا. تتحدث سلمى بصدق وعفوية عن التحديات التي واجهتها في المدرسة، وعن مشاعر الإحباط والتهميش التي رافقتها بسبب صعوبة فهم الأرقام والرياضيات. تشاركنا أيضًا لحظات التحول التي مرت بها، والدعم الذي تلقته من أسرتها وأساتذتها، وكيف أثرت هذه التجربة على هويتها واختياراتها الأكاديمية والمهنية. هذه الحلقة تسلط الضوء على أهمية الوعي بعسر الحساب وفهمه كحالة عصبية حقيقية تستحق الدعم والتفهم، لا سيما في المجتمعات التي ما زالت تفتقر لهذا الوعي', 'https://anchor.fm/s/e838a390/podcast/play/101522334/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-3-20%2Fc5548b33-33ba-7709-37c4-0ead94039709.mp3',
       2361, '2025-04-20T09:42:42+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1745142132165-bcc5007727cf6.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/101522334/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-3-20%2Fc5548b33-33ba-7709-37c4-0ead94039709.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'd4419fa2-41a7-5e1c-bdb4-03db95b03f81'::uuid, p.id, 'التشعب العصبي: كيف يؤثر التنوع العصبي على العمل والحياة مع آمنة', 'في هذه الحلقة من البودكاست، نستضيف آمنة في حديث صريح عن رحلتها مع اضطراب فرط الحركة وتشتت الانتباه (ADHD) وتأثيره على حياتها المهنية والشخصية. تتحدث آمنة عن التحديات التي واجهتها، خاصة في بيئات العمل التقليدية، وكيف أثّر ذلك على إدارتها للمهام اليومية والتركيز. تناقش الحلقة أهمية بيئات العمل الداعمة، وكيف يمكن للشركات استيعاب التنوع العصبي لتعزيز الإنتاجية والإبداع. استمعوا لمعرفة كيف غيرت آمنة نظرتها لنفسها، وما الذي تتمنى أن يفهمه أصحاب العمل عن الأشخاص الذين يفكرون بطريقة مختلفة. الضيفة: آمنة فقيه: استراتيجي تعليمي مهتمة باكتشاف تقاطع الإبداع والتنوع العصبي والهيكل التنظيمي في بيئة العمل في الشركات الاستشارية', 'https://anchor.fm/s/e838a390/podcast/play/98892049/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-1-23%2Fd5c13f0b-c863-7cf9-be8e-dd6a2eb9aa58.mp3',
       2518, '2025-02-23T09:48:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1740303876373-3c3606567b7fb.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/98892049/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-1-23%2Fd5c13f0b-c863-7cf9-be8e-dd6a2eb9aa58.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '52051258-5ad7-5010-8961-af9b70c2be66'::uuid, p.id, 'التشعب العصبي: اكتشاف الذات، التعايش والتكيف مع ADHD مع ريما', 'في هذه الحلقة من البودكاست، نستضيف ريما، خريجة علم النفس، في حديث صريح عن تجربتها مع اضطراب فرط الحركة وتشتت الانتباه (ADHD). تشارك ريما رحلتها منذ تشخيصها الأولي بالاكتئاب خلال فترة جائحة كورونا، وحتى اكتشافها لتنوعها العصبي، وتأثير ذلك على حياتها الأكاديمية والمهنية والشخصية. تناقش الحلقة تحديات التركيز، إدارة المهام، والبحث عن بيئة عمل داعمة، بالإضافة إلى نقاط القوة المرتبطة بالتنوع العصبي وكيفية الاستفادة منها. استمعوا لمعرفة كيف غيّر التشخيص طريقة تعامل ريما مع نفسها وحياتها اليومية!', 'https://anchor.fm/s/e838a390/podcast/play/98565717/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-1-16%2Ff913d5f3-ce6e-ecf7-88b0-2223ab9380f3.mp3',
       2507, '2025-02-16T09:50:11+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1739699305996-29fada0edde23.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/98565717/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-1-16%2Ff913d5f3-ce6e-ecf7-88b0-2223ab9380f3.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '2cdd21fd-a8b0-5d1b-9eff-4e5bd918b250'::uuid, p.id, 'التشعب العصبي: القبول والرحلة مع ADHD مع ضحى الوزير', 'في هذه الحلقة، تشاركنا ضحى الوزير رحلتها مع اضطراب فرط الحركة وتشتت الانتباه (ADHD)، بداية من طفولتها حيث كانت الطالبة المثالية التي تخفي جوانب من شخصيتها، إلى لحظة التشخيص كشخص بالغ، وما تبع ذلك من مراحل رفض وتقبل وفهم أعمق لنفسها. نتحدث عن تحديات التنظيم، الحساسية العالية، وتعدد الاهتمامات، ونناقش كيف تؤثر نظرة المجتمع على فهمنا لأنفسنا، وكيف يمكن للقبول أن يكون مفتاحًا للراحة والتغيير. كما تتحدث ضحى عن تجربتها في مشاركة احتياجاتها الأكاديمية بعد العودة للدراسة، ومدى تأثير بيئة داعمة على رحلتها التعليمية. إذا كنت تتساءل عن أهمية القبول الذاتي، أو تبحث عن طرق لفهم علاقتك بالتنظيم والمشاعر، أو ترغب في الاستماع إلى تجربة صادقة عن التعامل مع التعددية في الحياة والعمل، فهذه الحلقة لك!', 'https://anchor.fm/s/e838a390/podcast/play/98232398/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-1-9%2F55653362-87df-c5ea-6c89-88a98890490a.mp3',
       2658, '2025-02-09T09:31:47+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1739093446060-a7b2a2dc711c4.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/98232398/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-1-9%2F55653362-87df-c5ea-6c89-88a98890490a.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '1dcc78b0-219b-5a23-b18c-0635cbd35951'::uuid, p.id, 'التشعب العصبي: العمل والتنوع العصبي مع يارا', 'في هذه الحلقة، نتحاور مع يارا حول تجربتها مع اضطراب فرط الحركة وتشتت الانتباه (ADHD)، من لحظة تشخيص ابنها إلى اكتشافها تشخيصها الشخصي بعد سنوات. تناقشنا في الفروقات بين تشخيص الأطفال والبالغين، والرحلة نحو فهم الذات والتعامل مع تحديات العمل من منظور شخص عصبي التنوع. تتطرق يارا إلى تجربتها في بيئات العمل المختلفة، وكيف أثرت نظرة المدراء وزملاء العمل على تجربتها، بالإضافة إلى أهمية توفير بيئة أكثر مرونة تتناسب مع احتياجات الأفراد ذوي التنوع العصبي. كما تناقشنا في كيفية دعم أصحاب العمل والموارد البشرية لموظفيهم، وأهمية الوعي والتواصل في خلق بيئات عمل أكثر شمولية. إذا كنت مهتماً بفهم كيفية تأثير التنوع العصبي في بيئات العمل، أو تبحث عن نصائح حول كيفية طلب التسهيلات التي تحتاجها، فهذه الحلقة لك!', 'https://anchor.fm/s/e838a390/podcast/play/97896445/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-1-2%2Ff9ebe4a9-07ac-ecf8-ded2-529fcf41f0d1.mp3',
       2041, '2025-02-02T12:53:42+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1738501024080-d7ee833b5d66f.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/97896445/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-1-2%2Ff9ebe4a9-07ac-ecf8-ded2-529fcf41f0d1.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '71591eab-7d45-5fd5-84f4-7ae06a2cbccd'::uuid, p.id, 'التشعب العصبي: ADHD & Identity with Khayra B.', 'In this episode, we sit down with Khayra B. to explore the lived experience of ADHD, identity, and the challenges and strengths that come with neurodivergence. Khayra shares her journey of being diagnosed as a child, growing up in a neurodivergent family, and navigating a world designed for neurotypicals. We discuss masking, overcompensation, representation, and the importance of self-awareness in embracing one’s unique way of thinking. Join us as we challenge stereotypes, celebrate neurodivergence, and reflect on what it truly means to “know yourself.” Whether you have ADHD, love someone who does, or are just curious about different ways of thinking, this conversation is for you.', 'https://anchor.fm/s/e838a390/podcast/play/97578994/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-0-26%2Ffc74e8c5-a4af-cc7f-780d-7211d6b84a8f.mp3',
       2446, '2025-01-26T12:44:57+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1737895431202-b28e86448e344.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/97578994/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-0-26%2Ffc74e8c5-a4af-cc7f-780d-7211d6b84a8f.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'df0e7fa6-df69-5786-af10-2b31dca90823'::uuid, p.id, 'التشعب العصبي: مقدمة منتصف الموسم', 'أهلًا وسهلًا بكم في الجزء الثاني من الموسم الرابع! 💛🌿 في هذه الحلقة، أعود إليكم بحماس كبير بعد فترة انقطاع، لأشارككم رحلتي في البحث عن أشخاص رائعين لديهم تجارب مع التنوع العصبي ويرغبون في مشاركتها. كان من المهم بالنسبة لي أن أخلق مساحة آمنة للحكايات التي قد يكون من الصعب التحدث عنها، خاصة بسبب نظرة المجتمع والخوف من الوصم. أؤمن تمامًا أن التنوع العصبي ليس مرضًا، بل طريقة جميلة وفريدة يعمل بها الدماغ. في هذه الحلقة، أتحدث عن الصعوبات التي يواجهها البعض في التعبير عن تجاربهم، وعن أهمية أن نكون أكثر لطفًا مع أنفسنا ومع من حولنا. 🌸 إذا كنتَ/كنتِ ممن لديهم تجربة ذاتية مع التشعب العصبي، أو حتى مجرد فضول لمعرفة المزيد، فهذه الحلقة لك. وأنا دائمًا أرحب بكل من يرغب في مشاركة قصته، لأنني أؤمن أن كل قصة تستحق أن تُسمع. ✨ استمعوا، شاركونا أفكاركم، وإن أحببتم، تواصلوا معي—لأننا معًا نصنع مساحة أكثر فهمًا وتقبّلًا. 💛', 'https://anchor.fm/s/e838a390/podcast/play/97253332/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-0-19%2Fac137383-c69a-b313-3dad-376efb95b47a.mp3',
       373, '2025-01-19T12:20:34+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_nologo/38860260/b7138163bc72da2e.jpeg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/97253332/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-0-19%2Fac137383-c69a-b313-3dad-376efb95b47a.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'e5e1cd6c-9cff-5e43-b812-f431256719e4'::uuid, p.id, '(ADHD) التشعب العصبي: الصحة النفسية وفرط الحركة وتشتت الانتباه', 'في هذه الحلقة نستمع لحكاية تالا السليمان، حاصلة على دكتوراه في علم النفس الاكلينيكي و ماجستير التحليل النفسي من المملكة المتحدة. حكينا مع تالا عن: - التشعب العصبي لل ADHD - تعاملها مع تحديات ال ADHD و الدكتوراه - تعرفها على نقاط قوتها وكيفية طلب الدعم من أصدقائها - أهمية التعاطف والاحتواء #لنبدأ_الحوار #التشعب_العصبي #ADHD #بودكاست نحب نسمع أرائكم واقتراحاتكم: Host: ⁠⁠⁠@manal.aldabbagh⁠⁠⁠ Instagram: ⁠⁠⁠@start.the.conversation.podcast⁠⁠⁠ Website: ⁠⁠⁠⁠ manalaldabbagh.com ⁠⁠⁠⁠ Email: ⁠ podcast@manalaldabbagh.com', 'https://anchor.fm/s/e838a390/podcast/play/83815599/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2024-2-11%2F96037efe-9d5c-0fd6-70e9-07bae3637a92.mp3',
       3039, '2024-03-11T03:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1710153658216-4da1dc0771286.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/83815599/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2024-2-11%2F96037efe-9d5c-0fd6-70e9-07bae3637a92.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'eeeee8ad-303a-51b2-a220-8f396d53d6e9'::uuid, p.id, '(ADHD) التشعب العصبي: الفن وفرط الحركة وتشتت الانتباه', 'في هذه الحلقة نستمع لحكاية تارا الدغيثر. حكينا مع تارا عن: - التشعب العصبي لل ADHD - تعاملها مع تحديات ال ADHD و ال Autism - تعرفها على نقاط قوتها وكيفية التكيف مع الحياة - أهمية التعاطف والاحتواء #لنبدأ_الحوار #التشعب_العصبي #Dyslexia #بودكاست نحب نسمع أرائكم واقتراحاتكم: Host: ⁠⁠⁠@manal.aldabbagh⁠⁠⁠ Instagram: ⁠⁠⁠@start.the.conversation.podcast⁠⁠⁠ Website: ⁠⁠⁠⁠ manalaldabbagh.com ⁠⁠⁠⁠ Email: ⁠ podcast@manalaldabbagh.com', 'https://anchor.fm/s/e838a390/podcast/play/83446902/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2024-2-1%2Fed5340ff-7c9d-1b2e-fbec-663863c164e5.mp3',
       3344, '2024-03-04T03:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1709322987037-bf25a509d0236.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/83446902/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2024-2-1%2Fed5340ff-7c9d-1b2e-fbec-663863c164e5.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'd069695a-0331-5595-b318-37491ab70a0b'::uuid, p.id, '(Dyslexia) التشعب العصبي: العمل والدكتوراه وصعوبة التعلم', 'في هذه الحلقة نستمع لحكاية منار. حكينا مع منار عن: - أعراض ال Dyslexia لديها منذ الصغر - تعاملها مع تحديات ال Dyslexia - تعرفها على نقاط قوتها وكيفية التكيف مع بيئة العمل - أهمية التعاطف والاحتواء #لنبدأ_الحوار #التشعب_العصبي #Dyslexia #بودكاست نحب نسمع أرائكم واقتراحاتكم: Host: ⁠⁠⁠@manal.aldabbagh⁠⁠⁠ Instagram: ⁠⁠⁠@start.the.conversation.podcast⁠⁠⁠ Website: ⁠⁠⁠⁠ manalaldabbagh.com ⁠⁠⁠⁠ Email: ⁠ podcast@manalaldabbagh.com', 'https://anchor.fm/s/e838a390/podcast/play/83152832/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2024-1-25%2Fb789759f-cb9f-c414-0bff-a39752b795f7.mp3',
       2907, '2024-02-26T03:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1708847654066-dc27e5bd11d99.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/83152832/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2024-1-25%2Fb789759f-cb9f-c414-0bff-a39752b795f7.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '05d75a3e-de21-51b1-a76b-1070d3b2c557'::uuid, p.id, '(Dyslexia) التشعب العصبي: صعوبة التعلم والفن', 'في هذه الحلقة نستمع لحكاية لِــيــنــه. حكينا مع لِــيــنــه عن: - تعاملها مع Dyslexia - تعرفها على نقاط قوتها وكيفية التعامل مع الظروف المختلفة - أهمية التعاطف والاحتواء #لنبدأ_الحوار #التشعب_العصبي #Dyslexia #بودكاست نحب نسمع أرائكم واقتراحاتكم: Host: ⁠⁠⁠@manal.aldabbagh⁠⁠⁠ Instagram: ⁠⁠⁠@start.the.conversation.podcast⁠⁠⁠ Website: ⁠⁠⁠⁠manalaldabbagh.com⁠⁠⁠⁠ Email: ⁠podcast@manalaldabbagh.com', 'https://anchor.fm/s/e838a390/podcast/play/82839286/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2024-1-18%2Ff556fdfd-12e3-4ddb-fa26-4b150e1a351e.mp3',
       2726, '2024-02-19T04:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1708270434756-bdd39371137a7.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/82839286/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2024-1-18%2Ff556fdfd-12e3-4ddb-fa26-4b150e1a351e.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '8f7d3858-e6d5-528e-b2e3-df2f3c4dfd02'::uuid, p.id, '(ADHD) التشعب العصبي: تشخيصها وتعاملها مع العمل', 'في هذه الحلقة نستمع لحكاية سارة الملحان. حكينا مع سارة عن: - ما هو التشعب العصبي؟ (فرط الحركة وتشتت الانتباه) - تشخيصها وسنين المعاناة - تعرفها على نقاط قوتها وكيفية التعامل مع الظروف المختلفة - أهمية الانضمام والتعرف على الأشخاص المختلفين مثلها #لنبدأ_الحوار #التشعب_العصبي #ADHD #بودكاست نحب نسمع أرائكم واقتراحاتكم: Host: ⁠⁠⁠@manal.aldabbagh⁠⁠⁠ Instagram: ⁠⁠⁠@start.the.conversation.podcast⁠⁠⁠ Website: ⁠⁠⁠⁠manalaldabbagh.com⁠⁠⁠⁠ Email: ⁠podcast@manalaldabbagh.com', 'https://anchor.fm/s/e838a390/podcast/play/82556672/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2024-1-12%2Fb57af3c8-d313-0a0f-7be7-51f5fc60d5be.mp3',
       2662, '2024-02-12T08:49:41+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1707727489826-60f6a3b00e015.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/82556672/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2024-1-12%2Fb57af3c8-d313-0a0f-7be7-51f5fc60d5be.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'af9ed0be-1cec-5620-8382-5788dc2371a8'::uuid, p.id, '(ADHD) التشعب العصبي: مفاتيح إحداث الفرق', 'في هذه الحلقة نستمع لحكاية توفيق بامطرف، رياضي فضولي، متعدد المواهب، إنسان استباقي وعاطفي. حكينا مع توفيق عن: - طريقة تشخيصه الطريفة بفرط الحركة وتشتت الانتباه. - طريقة تفكيره من بعد التشخيص ومنظوره لحياته. - مفاتيح إحداث الفرق. #لنبدأ_الحوار #التشعب_العصبي #ADHD #بودكاست نحب نسمع أرائكم واقتراحاتكم: Host: ⁠⁠⁠@manal.aldabbagh⁠⁠⁠ Instagram: ⁠⁠⁠@start.the.conversation.podcast⁠⁠⁠ Website: ⁠⁠⁠ manalaldabbagh.com ⁠⁠⁠ Email: podcast@manalaldabbagh.com', 'https://anchor.fm/s/e838a390/podcast/play/82213464/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2024-1-4%2F5737c6c0-4a13-9faa-52f2-0a3413090f1b.mp3',
       3202, '2024-02-05T03:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1707053401080-914c8ca20e6b3.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/82213464/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2024-1-4%2F5737c6c0-4a13-9faa-52f2-0a3413090f1b.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '1ef11066-7195-56e1-ac91-841a4df2f0b8'::uuid, p.id, '(Dyslexia) !التشعب العصبي: المُعلمة وصعوبة التعلم؟', 'في هذه الحلقة نستمع لحكاية مروة صعيدي، مرشدة سياحية مرخصة من وزارة السياحة أستمتع بتعريف الزوار بالثقافة السعودية و مدن السعودية. حكينا مع مروة عن: - مشاكلها مع التعلم والمذاكرة. - طريقة تعامل المعلمين معاها أيام الدراسة. - كيف غيرت عملها طبقا لفهم التشعب العصبي. في كل حلقة نستمع لضيوفنا ونتعرف على تجربتهم في التشخيص، والتكيف مع أنفسهم والحياة بعد فهمهم لنوع التشعب العصبي الذي يمروا به. #لنبدأ_الحوار #التشعب_العصبي #dyslexia #بودكاست نحب نسمع أرائكم واقتراحاتكم: Host: ⁠⁠ @ manal.aldabbagh⁠⁠ Instagram: ⁠⁠ @ start.the.conversation.podcast⁠⁠ Website: ⁠⁠manalaldabbagh.com⁠⁠ Email: podcast@manalaldabbagh.com', 'https://anchor.fm/s/e838a390/podcast/play/81630071/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2024-0-22%2F90582ddd-f084-1f3c-456f-cefec65bd3cb.mp3',
       2459, '2024-01-29T07:17:09+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1705947550161-b6055baaa8063.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/81630071/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2024-0-22%2F90582ddd-f084-1f3c-456f-cefec65bd3cb.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'bcb918c4-76de-52c4-8f0b-a3e8dc8aa7a4'::uuid, p.id, '(ADHD) التشعب العصبي: فرط الحركة وتشتت الانتباه', 'في هذه الحلقة نستمع لحكاية إسراء جعفر متخصصة في اضطرابات الاكل وصورة الجسد، معالجة نفسية تحت التدريب. حكينا مع إسراء عن: - ما هو التشعب العصبي؟ (فرط الحركة وتشتت الانتباه) - أعراض فرط الحركة وتشتت الانتباه لدى السيدات. - تأثير ال ADHD على حياتك. - استخدام الأقنعة والتخفي؟ - صعوبات ال ADHD تختلف من شخص لأخر. - كيف فهمنا للجهاز العصبي بيسهل طرق تعاملنا مع ال ADHD. في الموسم الرابع من بودكاست لنبدأ الحوار، نناقش موضوع التشعب العصبي واختلافاته وكيف يختلف من شخص لأخر. في كل حلقة نستمع لضيوفنا ونتعرف على تجربتهم في التشخيص، والتكيف مع أنفسهم والحياة بعد فهمهم لنوع التشعب العصبي الذي يمرروا به. #لنبدأ_الحوار #التشعب_العصبي #dyslexia #بودكاست نحب نسمع أرائكم واقتراحاتكم: Host: ⁠⁠ @ manal.aldabbagh⁠⁠ Instagram: ⁠⁠ @ start.the.conversation.podcast⁠⁠ Website: ⁠⁠manalaldabbagh.com⁠⁠ Email: podcast@manalaldabbagh.com', 'https://anchor.fm/s/e838a390/podcast/play/81336977/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2024-0-16%2F1d70f910-77fe-2a81-6de6-28fe4ae059df.mp3',
       3025, '2024-01-22T07:19:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1705389719684-15803d3d891a1.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/81336977/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2024-0-16%2F1d70f910-77fe-2a81-6de6-28fe4ae059df.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '83a72afc-dd90-53de-a3d5-3e1a8747edef'::uuid, p.id, '(Dyslexia) !التشعب العصبي: عسر التعلم؟', 'في هذه الحلقة نستمع لحكاية منال الدباغ مقدمة بودكاست لنبدأ الحوار ومدربة ومُثقفة وعي جسدي وميسرة للحركة الواعية. حكينا مع منال عن: - ما هو التشعب العصبي؟ (Dyslexia) - كيف اختلفت نظرتك للحياة بعد التشخيص؟ - هل أعراض ال Dyslexia اعتيادية وسهل تمييزها؟ - القدرات الحسية الأخرى لل Dyslexic (توصيل النقاط وربط الأحداث). - كيف أثر فهمك لجهازك العصبي على تعاملك مع ال Dyslexia؟ - لماذا لا نسمع عن ال Dyslexia مثل ال ADHD؟ في الموسم الرابع من بودكاست لنبدأ الحوار، نناقش موضوع التشعب العصبي واختلافاته وكيف يختلف من شخص لأخر. في كل حلقة نستمع لضيوفنا ونتعرف على تجربتهم في التشخيص، والتكيف مع أنفسهم والحياة بعد فهمهم لنوع التشعب العصبي الذي يمروا به. #لنبدأ_الحوار #التشعب_العصبي #dyslexia #بودكاست نحب نسمع أرائكم واقتراحاتكم: Host: ⁠ @ manal.aldabbagh⁠ Instagram: ⁠ @ start.the.conversation.podcast⁠ Website: ⁠manalaldabbagh.com⁠ Email: podcast@manalaldabbagh.com', 'https://anchor.fm/s/e838a390/podcast/play/80466632/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-11-26%2F41e7c8ba-eb08-7e8c-4847-c8ebf516020d.mp3',
       2800, '2024-01-15T09:14:55+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1705310090575-fbc4d7c29d90c.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/80466632/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-11-26%2F41e7c8ba-eb08-7e8c-4847-c8ebf516020d.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'aebd2d79-1973-5825-a445-3db1720bc801'::uuid, p.id, 'التشعب العصبي: التوحد عند النساء', 'في هذه الحلقة نستمع لحكاية ياسمين مدكور وهي معالجة نفسية بتوجه جسدي ومعالجة جنس بتوجه جسدي. حكينا مع ياسمين عن: - ما هو التشعب العصبي؟ (التوحد) - التوحد عند السيدات. - هل التشعب العصبي يكون واضح على الشخص؟ - استخدام الأقنعة والتخفي؟ - صعوبات التوحد تختلف من شخص لأخر. - كيف فهمنا للجهاز العصبي بيسهل طرق تعاملنا مع التوحد؟ في الموسم الرابع من بودكاست لنبدأ الحوار، نناقش موضوع التشعب العصبي واختلافاته وكيف يختلف من شخص لأخر. في كل حلقة نستمع لضيوفنا ونتعرف على تجربتهم في التشخيص، والتكيف مع أنفسهم والحياة بعد فهمهم لنوع التشعب العصبي الذي يمروا به. #لنبدأ_الحوار #التشعب_العصبي #التوحد #بودكاست نحب نسمع أرائكم واقتراحاتكم: Host: ⁠ @ manal.aldabbagh⁠ Instagram: ⁠ @ start.the.conversation.podcast⁠ Website: ⁠manalaldabbagh.com⁠ Email: podcast@manalaldabbagh.com', 'https://anchor.fm/s/e838a390/podcast/play/80431646/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-11-25%2F971940fc-d0ed-307b-1400-22d4f8218beb.mp3',
       2386, '2024-01-08T21:25:56+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1703485930844-232bb17bf3f0b.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/80431646/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-11-25%2F971940fc-d0ed-307b-1400-22d4f8218beb.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '26024c1d-a87e-5e94-a797-82031466f1fc'::uuid, p.id, 'الموسم الرابع: التشعب العصبي', 'في الموسم الرابع من بودكاست لنبدأ الحوار، نناقش موضوع التشعب العصبي واختلافاته وكيف يختلف من شخص لأخر. في كل حلقة نستمع لضيوفنا ونتعرف على تجربتهم في التشخيص، والتكيف مع أنفسهم والحياة بعد فهمهم لنوع التشعب العصبي الذي يمروا به. #لنبدأ_الحوار #التشعب_العصبي #بودكاست نحب نسمع أرائكم واقتراحاتكم: Host: @ manal.aldabbagh Instagram: @ start.the.conversation.podcast Website: manalaldabbagh.com Email: podcast@manalaldabbagh.com', 'https://anchor.fm/s/e838a390/podcast/play/80582294/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-11-29%2F0bece373-2566-15ed-e971-100b8cf4fb57.mp3',
       448, '2024-01-01T18:15:57+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1703854819725-4632c4c02189b.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/80582294/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-11-29%2F0bece373-2566-15ed-e971-100b8cf4fb57.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '6e15c23b-1a86-534e-b4b3-ebe03a96434e'::uuid, p.id, 'حوار مع عائشة فخرو. عن منظور نظرية البولفيجال والتواصل الجسدي في منظومة العلاج النفسي', 'يمكنكم الاستماع لبودكاست The Human Connection (Polyvagal Informed Conversations) من خلال منصة البودكاست المفضلة لكم أو مشاهدة الحلقات على قناتي على YouTube. ⁠⁠YouTube⁠⁠ ⁠⁠Spotify⁠ يمكنك التواصل مع عائشة من خلال: https://www.aishafakhro.com/ https://www.instagram.com/aishafakhro/ https://insightstherapy.org/insights-...', 'https://anchor.fm/s/e838a390/podcast/play/75346019/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-8-1%2F345316769-44100-2-e669b713955f3.m4a',
       4551, '2023-09-01T11:49:55+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1693568463447-437bc5d9381ac.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75346019/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-8-1%2F345316769-44100-2-e669b713955f3.m4a'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'e04a3200-91f2-5269-82ff-efcee0732edd'::uuid, p.id, 'حوار مع انيسه الشريف - الوالدية وبرنامج تنشئة عبر التواصل ومنظور البوليفيجال', 'يمكنكم الاستماع لبودكاست The Human Connection (Polyvagal Informed Conversations) من خلال منصة البودكاست المفضلة لكم أو مشاهدة الحلقات على قناتي على YouTube. ⁠YouTube⁠ ⁠Spotify⁠', 'https://anchor.fm/s/e838a390/podcast/play/75345742/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-8-1%2Fffdc7942-a74b-b421-4c8a-a73b907c5923.mp3',
       4150, '2023-09-01T11:38:28+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1693643089486-4f1ff83e594b1.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75345742/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-8-1%2Fffdc7942-a74b-b421-4c8a-a73b907c5923.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '249c0886-cff6-5964-b252-11beafdb9e9f'::uuid, p.id, 'الاستدامة والاستشارات البيئية', 'ضيفة هذه الحلقة هبة الصديقي. في هذه الحلقة تناقشة مع هبة في الاستشارات البيئية البصمة الكربونية الاستدامة الفردية تحديث: منذ تسجيل هذه الحلقة ، غيرت هبة اسم الشركة من تاء تكعيب إلى شركة جرين تيك أوفر للاستشارات البيئية GreenTakeover-ksa.com مع الحفاظ على اتباع العناصر الأساسية لنشر الوعي البيئي - تعليم تمكين تفعيل الموسم الثالث من إعداد و تقديم منال الدباغ، تحرير المحتوى والانتاج الصوتي عبدالله غانم. بودكاست [لنبدأ الحوار] من إنتاج [اركاست] يفتح باب الحوار في مواضيع مختلفة محد اتكلم فيها أو ما اخدت مساحة كافية من الحوار. الفكرة الاساسية انه كيف نقدر نعيش بكليتنا مش كأجزاء متفرقة و نفهم نفسنا ونقدر نتعامل مع اللي حولنا. نحب نسمع ارائكم و اقتراحاتكم: انستجرام الشخصي: instagram.com/manal.aldabbagh انستجرام البودكاست: instagram.com/start.the.conversation.podcast ايميل: manal@manalaldabbagh.com الموقع الإلكتروني: manalaldabbagh.com', 'https://anchor.fm/s/e838a390/podcast/play/75296689/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159589-48000-1-001d23e68596c892.mp3',
       2241, '2022-11-07T11:02:44+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/0ae84b88b0781df4.jpeg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296689/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159589-48000-1-001d23e68596c892.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '418979ad-0f91-54ec-84b9-2fc7620d7cbe'::uuid, p.id, 'التغير المناخي وCOP 27', 'ضيفة هذه الحلقة ندى زاهر. في هذه الحلقة تناقشة مع ندى في العمارة المستدامة مصادر الطاقة المتجددة التغير المناخي المقارنة بين اعادة تدوير البلاستيك وعدم تدويره مؤتمر COP 27 الموسم الثالث من إعداد و تقديم منال الدباغ، تحرير المحتوى والانتاج الصوتي عبدالله غانم. بودكاست [لنبدأ الحوار] من إنتاج [اركاست] يفتح باب الحوار في مواضيع مختلفة محد اتكلم فيها أو ما اخدت مساحة كافية من الحوار. الفكرة الاساسية انه كيف نقدر نعيش بكليتنا مش كأجزاء متفرقة و نفهم نفسنا ونقدر نتعامل مع اللي حولنا. نحب نسمع ارائكم و اقتراحاتكم: انستجرام الشخصي: instagram.com/manal.aldabbagh انستجرام البودكاست: instagram.com/start.the.conversation.podcast ايميل: manal@manalaldabbagh.com الموقع الإلكتروني: manalaldabbagh.com', 'https://anchor.fm/s/e838a390/podcast/play/75296657/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159567-48000-1-ad0f6b77dfa27f2b.mp3',
       1534, '2022-10-30T10:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/dba78bc2e9588a13.jpeg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296657/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159567-48000-1-ad0f6b77dfa27f2b.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '62e905d7-1aef-5da2-8b05-e52ca5f74ef0'::uuid, p.id, 'الاستدامة النفسية والموضة', 'ضيفة هذه الحلقة مي قاسم. في هذه الحلقة تناقشة مع مي عن مفهوم الاستدامة النفسية وربطها بالموضة تطبيق الاستدامة للعاملين تتبع العلامات التجارية المستدامة التوعية بالأمراض النفسية من خلال الموضة انستجرام: instagram.com/scarabaeusacer الموسم الثالث من إعداد و تقديم منال الدباغ، تحرير المحتوى والانتاج الصوتي عبدالله غانم. بودكاست [لنبدأ الحوار] من إنتاج [اركاست] يفتح باب الحوار في مواضيع مختلفة محد اتكلم فيها أو ما اخدت مساحة كافية من الحوار. الفكرة الاساسية انه كيف نقدر نعيش بكليتنا مش كأجزاء متفرقة و نفهم نفسنا ونقدر نتعامل مع اللي حولنا. نحب نسمع ارائكم و اقتراحاتكم: انستجرام الشخصي: instagram.com/manal.aldabbagh انستجرام البودكاست: instagram.com/start.the.conversation.podcast ايميل: manal@manalaldabbagh.com الموقع الإلكتروني: manalaldabbagh.com', 'https://anchor.fm/s/e838a390/podcast/play/75296652/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159556-48000-1-301b5fc575441e13.mp3',
       1765, '2022-10-23T10:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/c53a21d154dceb10.jpeg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296652/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159556-48000-1-301b5fc575441e13.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'a14d50dd-7166-5638-9beb-18b04c6d65e4'::uuid, p.id, 'Preloved Luxury Fashion', 'Our guest today is Sara Teymoor. We spoke with Sara about: - Circular economy. - Changing shopping behavior. - Reusing luxurious products. Amused Instagram: instagram.com/amusedco Sara''s Linkedin: linkedin.com/in/sarateymoor/ This season is produced by arcast. Manal''s Instagram: instagram.com/manal.aldabbagh Podcast Instagram: instagram.com/start.the.conversation.podcast Email: manal@manalaldabbagh.com Website: manalaldabbagh.com', 'https://anchor.fm/s/e838a390/podcast/play/75296668/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159571-48000-1-1faaa2d09f97d00c.mp3',
       2397, '2022-10-16T10:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/15f23ca418abf004.jpeg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296668/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159571-48000-1-1faaa2d09f97d00c.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '665725a3-3a56-597e-9731-f87ad0ef146b'::uuid, p.id, 'الاستدامة والغذاء', 'ضيفة هذه الحلقة ياسمين حمزة. في هذه الحلقة تناقشة مع ياسمين عن مفهوم الاستدامة في مجال المطاعم أهمية التسوق المحلي اعادة تدوير مخلفات الطعام لسماد انستجرام: instagram.com/indulgethyself الموسم الثالث من إعداد و تقديم منال الدباغ، تحرير المحتوى والانتاج الصوتي عبدالله غانم. بودكاست [لنبدأ الحوار] من إنتاج [اركاست] يفتح باب الحوار في مواضيع مختلفة محد اتكلم فيها أو ما اخدت مساحة كافية من الحوار. الفكرة الاساسية انه كيف نقدر نعيش بكليتنا مش كأجزاء متفرقة و نفهم نفسنا ونقدر نتعامل مع اللي حولنا. نحب نسمع ارائكم و اقتراحاتكم: انستجرام الشخصي: instagram.com/manal.aldabbagh انستجرام البودكاست: instagram.com/start.the.conversation.podcast ايميل: manal@manalaldabbagh.com الموقع الإلكتروني: manalaldabbagh.com', 'https://anchor.fm/s/e838a390/podcast/play/75296660/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159566-48000-1-6f111a73b5322941.mp3',
       1549, '2022-10-09T10:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/340df607bc0dda3a.jpeg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296660/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159566-48000-1-6f111a73b5322941.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '414903db-7918-53da-b6cb-2ab1c5524f9a'::uuid, p.id, 'الاستدامة البيئية والاقتصاد', 'ضيفة هذه الحلقة نادية العامودي. نادية هي المدير التنفيذي للاستراتيجية والتميز التشغيلي في المركز الوطني للرقابة على الالتزام البيئي ، تعمل في حماية البيئة ومهتمة جدا بالاستدامة والاقتصاد والمعرفة، ابتكرت فعالية قهوة معرفة فعالية معرفية تعقد كل اسبوعين لتبادل المعارف على اختلافها في هذه الحلقة تناقشة مع نادية عن مفهوم الاستدامة اقتصاديا تطبيق الاستدامة بمفهومها الواسع تجاه موارد الحياه الطبيعية أهمية السلوك الفردي في تغير مؤشرات الاستدامة الجمعية أهمية ان يبدأ الانسان من نفسه للتواصل مع نادية تويتر: twitter.com/n_amoudi الموسم الثالث من إعداد و تقديم منال الدباغ، تحرير المحتوى والانتاج الصوتي عبدالله غانم. بودكاست [لنبدأ الحوار] من إنتاج [اركاست] يفتح باب الحوار في مواضيع مختلفة محد اتكلم فيها أو ما اخدت مساحة كافية من الحوار. الفكرة الاساسية انه كيف نقدر نعيش بكليتنا مش كأجزاء متفرقة و نفهم نفسنا ونقدر نتعامل مع اللي حولنا. نحب نسمع ارائكم و اقتراحاتكم: انستجرام الشخصي: instagram.com/manal.aldabbagh انستجرام البودكاست: instagram.com/start.the.conversation.podcast ايميل: manal@manalaldabbagh.com الموقع الإلكتروني: manalaldabbagh.com', 'https://anchor.fm/s/e838a390/podcast/play/75296687/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159587-48000-1-8de6a3fff70602ae.mp3',
       2269, '2022-10-02T06:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/67762bb1b6b9d916.jpeg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296687/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159587-48000-1-8de6a3fff70602ae.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '8df1ee60-9fa9-52a9-bb87-e496e7ccf709'::uuid, p.id, 'مقدمة الموسم الثالث - الجزء الثاني', 'السلام عليكم ورحمة الله وبركاته واهلا بكم فالجزء الثاني من الموسم الثالث من بودكاست لنبدأ الحوار اللي بنتكلم فيه عن الاستدامة استمعتم فالبداية لأجزاء من الحلقات القادمة في هذا الموسم، وكيف قمنا مع ضيوفنا بتغطية مجالات مختلفة والطرق المختلفة التي يستخدمونها لتحقيق الاستدامة في اعمالهم في هذا الجزء ركزنا على الاستدامة من منظور بيئي وشخصي وجهود العالم العربي لتحقيق اهداف التنمية المستدامة انتظروا الحلقات الجديدة كل يوم اثنين ابتداء من أكتوبر، ويمكنكم الاستماع لها على منصة البودكاست المفضلة لديكم الموسم الثالث من إعداد و تقديم منال الدباغ، تحرير المحتوى والانتاج الصوتي عبدالله غانم. بودكاست [لنبدأ الحوار] من إنتاج [اركاست] يفتح باب الحوار في مواضيع مختلفة محد اتكلم فيها أو ما اخدت مساحة كافية من الحوار. الفكرة الاساسية انه كيف نقدر نعيش بكليتنا مش كأجزاء متفرقة و نفهم نفسنا ونقدر نتعامل مع اللي حولنا. نحب نسمع ارائكم و اقتراحاتكم: انستجرام الشخصي: instagram.com/manal.aldabbagh انستجرام البودكاست: instagram.com/start.the.conversation.podcast ايميل: manal@manalaldabbagh.com الموقع الإلكتروني: manalaldabbagh.com', 'https://anchor.fm/s/e838a390/podcast/play/75296649/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159553-48000-1-8d25f52705b92780.mp3',
       239, '2022-09-22T14:10:24+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/d07607c695cf6704.jpeg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296649/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159553-48000-1-8d25f52705b92780.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '8355399f-56b0-51db-92e1-b0f863912c4a'::uuid, p.id, 'الاستدامة والتنمية الاجتماعية - مع رنا الغامدي', '<p dir=''rtl''>ضيفة هذه الحلقة هي رنا الغامدي، تخرجت رنا من كلية العلوم الطبية بجامعة الملك سعود بتخصص الصحة العامة و التغذية الاكلينكية ، حصلت على درجة الماجستير في نفس المجال من جامعة لوفبرو البريطانية . عملت رنا لعدة سنوات في هذا المجال في عدة مستشفيات بالمنطقة الشرقية ومن ثم انتقلت إلى إدارة حماية البيئة بارامكو السعودية. كمنسقة للعديد من برامج التوعية البيئية. <p dir=''rtl''><b>في هذه الحلقة تحدثت مع رنا عن:</b> <ul dir=''rtl''><li>التغيرات التي يمر بها العالم و التغير في نمط حياة الانسان عبر السنين.</li><li>أهمية المحافظة على الموارد البشرية وتنميتها و تقوية الاقتصاد وتنوعه.</li><li>تحقيق التنمية الاجتماعية.</li></ul><p dir=''rtl''><b>للتواصل مع رنا: انستجرام: </b><a href=''https://www.linkedin.com/in/rana-al-ghamdi-587ba135/''>linkedin.com/ranaalghamdi</a><b> </b> <b>الموسم الثالث من إعداد و تقديم منال الدباغ، تحرير المحتوى والانتاج الصوتي عبدالله غانم. بودكاست </b><a href=''https://manalaldabbagh.com/podcast/''><b>[لنبدأ الحوار]</b></a><b> من إنتاج</b><a href=''http://instagram.com/arcastfm/''><b> [اركاست] </b></a><b>يفتح باب الحوار في مواضيع مختلفة محد اتكلم فيها أو ما اخدت مساحة كافية من الحوار. الفكرة الاساسية انه كيف نقدر نعيش بكليتنا مش كأجزاء متفرقة و نفهم نفسنا ونقدر نتعامل مع اللي حولنا.</b> <b>نحب نسمع ارائكم و اقتراحاتكم: انستجرام الشخصي: </b><a href=''https://www.instagram.com/manal.aldabbagh/''>instagram.com/manal.aldabbagh<b> </b></a><b>انستجرام البودكاست: </b><a href=''https://www.instagram.com/start.the.conversation.podcast/''>instagram.com/start.the.conversation.podcast</a><b> ايميل: </b>manal@manalaldabbagh.com<b> الموقع الإلكتروني: </b><a href=''https://manalaldabbagh.com/''>manalaldabbagh.com </a>', 'https://anchor.fm/s/e838a390/podcast/play/75296656/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159568-44100-1-a1a45e64675c23ed.mp3',
       1986, '2021-12-18T22:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1693860973381-46a1200733dc1.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296656/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159568-44100-1-a1a45e64675c23ed.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'c88f55d9-676e-5d20-966c-53465dddc8db'::uuid, p.id, 'الاستدامة والرضاعة الطبيعية - مع موديا بترجي', '<p dir=''rtl''>ضيفة هذه الحلقة هي دكتورة موديا بترجي، حاصلة على شهادة الدكتوراة في إدارة الصحة، متخصصة في الرضاعة الطبيعة وعضو سابق في البورد العالمي للرضاعة الطبيعية. أحد مؤسسي جمعية البداية للرضاعة الطبيعية وتوعية المرأة الصحية. والان قائمة على الجمعية في دورها كمديرة تنفيذية. <p dir=''rtl''><b>في هذه الحلقة تحدثت مع موديا عن:</b> <ul dir=''rtl''><li>فهم الرضاعة الطبيعية.</li><li>مفهوم الساعة الذهبية.</li><li>حالات استخدام الحليب الصناعي.</li><li> كتاب &quot;فن يتلاشى&quot;.</li></ul><p dir=''rtl''><b>للتواصل مع موديا: انستجرام: </b><a href=''https://www.instagram.com/modiabatterjee/''>instagram.com/modiabatterjee</a><b> </b> <b>الموسم الثالث من إعداد و تقديم منال الدباغ، تحرير المحتوى والانتاج الصوتي عبدالله غانم. بودكاست </b><a href=''https://manalaldabbagh.com/podcast/''><b>[لنبدأ الحوار]</b></a><b> من إنتاج</b><a href=''http://instagram.com/arcastfm/''><b> [اركاست] </b></a><b>يفتح باب الحوار في مواضيع مختلفة محد اتكلم فيها أو ما اخدت مساحة كافية من الحوار. الفكرة الاساسية انه كيف نقدر نعيش بكليتنا مش كأجزاء متفرقة و نفهم نفسنا ونقدر نتعامل مع اللي حولنا.</b> <b>نحب نسمع ارائكم و اقتراحاتكم: انستجرام الشخصي: </b><a href=''https://www.instagram.com/manal.aldabbagh/''>instagram.com/manal.aldabbagh<b> </b></a><b>انستجرام البودكاست: </b><a href=''https://www.instagram.com/start.the.conversation.podcast/''>instagram.com/start.the.conversation.podcast</a><b> ايميل: </b>manal@manalaldabbagh.com<b> الموقع الإلكتروني: </b><a href=''https://manalaldabbagh.com/''>manalaldabbagh.com </a>', 'https://anchor.fm/s/e838a390/podcast/play/75296714/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159630-44100-1-7411b7b1380bc5e2.mp3',
       2187, '2021-12-04T22:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1693860920358-e46a19280550a.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296714/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159630-44100-1-7411b7b1380bc5e2.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '9fae3f1f-dbb3-53d7-8473-0823f506aa1d'::uuid, p.id, 'الاستدامة وتحقيق الذات مع لمى سندي', '<div dir=''rtl''>ضيفة هذه الحلقة هي لمى سندي، اخصائية نفسية مساعده في مجال الأطفال والمراهقين. مهتمة بنشر التوعية والتثقيف النفسي للمجتمع. </div><div dir=''rtl''><strong>في هذه الحلقة تحدثت مع لمى عن: </strong> </div><ul dir=''rtl''><li>كيفية ربط تحقيق الذات بالإستدامة (اي خطوات الإستمرار و الكفاح من اجل تحقيق هدف طويل المدى).</li><li>الإستفادة من الموارد و الإمكانيات المتاحة حولي حتى مع وجود عقبات وتحديات.</li><li>تحقيق و تقدير الذات تعتبرمن الحاجات النفسية المهمة للإنسان (هرم - أبراهام ماسلو).</li><li>تجنب موضوع المقارنة و النقد و عكسه بشكل ايجابي على الذات كنوع من الدافعية و التحفيز (مقارنة نفسي بنفسي سابقا .. و تطوير جوانب الإحتياج لتحقيق النجاح).</li></ul><div dir=''rtl''><strong>للتواصل مع لمى: انستجرام: </strong><a href=''https://www.instagram.com/lamasendi/''>instagram.com/lamasendi</a><strong> </strong> <strong>الموسم الثالث من إعداد و تقديم منال الدباغ، تحرير المحتوى والانتاج الصوتي عبدالله غانم. بودكاست </strong><a href=''https://manalaldabbagh.com/podcast/''><strong>[لنبدأ الحوار]</strong></a><strong> من إنتاج</strong><a href=''http://instagram.com/arcastfm/''><strong> [اركاست] </strong></a><strong>يفتح باب الحوار في مواضيع مختلفة محد اتكلم فيها أو ما اخدت مساحة كافية من الحوار. الفكرة الاساسية انه كيف نقدر نعيش بكليتنا مش كأجزاء متفرقة و نفهم نفسنا ونقدر نتعامل مع اللي حولنا.</strong> <strong>نحب نسمع ارائكم و اقتراحاتكم: انستجرام الشخصي: </strong><a href=''https://www.instagram.com/manal.aldabbagh/''>instagram.com/manal.aldabbagh<strong> </strong></a><strong>انستجرام البودكاست: </strong><a href=''https://www.instagram.com/start.the.conversation.podcast/''>instagram.com/start.the.conversation.podcast</a><strong> ايميل: </strong>manal@manalaldabbagh.com<strong> الموقع الإلكتروني: </strong><a href=''https://manalaldabbagh.com/''>manalaldabbagh.com </a> </div>', 'https://anchor.fm/s/e838a390/podcast/play/75296655/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159572-44100-1-b0abde35735f35c7.mp3',
       1290, '2021-11-27T22:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1693860735218-a8ac3847f72a2.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296655/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159572-44100-1-b0abde35735f35c7.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'e8a76e80-9c56-5f39-8971-cd2dfb052c14'::uuid, p.id, 'الاستدامة وبيئة العمل والتعليم - مع سارة زيني', '<div dir=''rtl''>ضيفة هذه الحلقة هي سارة زيني، شريك مؤسس لشركة إمكان التعليمية. قامت بقيادة العديد من المشاريع التي اشتملت على تقييم المدارس، تطوير استراتيجية التغيير مع تقديم الدعم اللازم للتطبيق. قامت سارة أيضا بقيادة مشروع تطوير البوابة العربية العالمية بالشراكة مع الشركة السويدية (كنسكابسكولان) وذلك لتقديم محتوى عربي رقمي بجودة عالية للمدارس المهتمة بالتعليم الالكتروني وتفريد التدريس بناء على قدرات الطلاب. عملت سارة على تدريب وتطوير قدرات العديد من الإدارات المدرسية والمعلمات في مجال القيادة التعليمية وتطوير المحتوى. تشتمل خبراتها على قيادة أعمال شركة إمكان في مشروع تطوير المعايير المهنية للمعلم في السعودية حيث قامت بإدارة العديد من ورش العمل الوطنية وتحليل الاستبيانات والمذكرات الاستشارية الخطية المقدمة من قبل الخبراء العالميين، المعلمين والمعلمات، ومدراء المناطق في المملكة وذلك لتطوير استراتيجية تطبيق المعايير المهنية. شاركت سارة أيضا في كتابة العروض التي تم تقديمها لمنظمتين تعليمية في أستراليا وأوروبا لعرض التجربة السعودية في تطوير معايير المعلم. حصلت سارة على زمالة من الأمم المتحدة لتحالف الحضارات لتمثيلها للمملكة العربية السعودية كما أنها كاتبة في قضايا تطوير التعليم منذ عام 2009. عملت سابقًا كمحاضرة في جامعة الملك عبدالعزيز في قسم المناهج وطرق التدريس ومعلمة تربية خاصة للطلاب ذوي الإعاقات السمعية. حصلت سارة على درجة الماجستير في تطوير التعليم الدولي تخصص مناهج وطرق تدريس من جامعة كولومبيا في أمريكا، وبكالوريوس تربية خاصة -تخصص صعوبات تعلم- من جامعة دار الحكمة بجدة. </div><div dir=''rtl''><strong>في هذه الحلقة تحدثت مع سارة عن: </strong> </div><ul dir=''rtl''><li>التعليم وطرق النهوض به.</li><li>تكييف ظروف العمل مع الحياة وليس العكس.</li><li>المرونة الضرورية لراحة فريق العمل وتلبية احتياجاتهم.</li><li>الانتاجية وارتباطها بالمراحل العمرية المختلفة.</li><li>الصحة هي رأس المال.</li></ul><div dir=''rtl''><strong>للتواصل مع سارة: لينكد ان:</strong> <a href=''https://www.linkedin.com/in/sara-zaini-a3ab3710/''>linkedin.com/sara</a><strong> </strong> <strong>الموسم الثالث من إعداد و تقديم منال الدباغ، تحرير المحتوى والانتاج الصوتي عبدالله غانم. بودكاست </strong><a href=''https://manalaldabbagh.com/podcast/''><strong>[لنبدأ الحوار]</strong></a><strong> من إنتاج</strong><a href=''http://instagram.com/arcastfm/''><strong> [اركاست] </strong></a><strong>يفتح باب الحوار في مواضيع مختلفة محد اتكلم فيها أو ما اخدت مساحة كافية من الحوار. الفكرة الاساسية انه كيف نقدر نعيش بكليتنا مش كأجزاء متفرقة و نفهم نفسنا ونقدر نتعامل مع اللي حولنا.</strong> <strong>نحب نسمع ارائكم و اقتراحاتكم: انستجرام الشخصي: </strong><a href=''https://www.instagram.com/manal.aldabbagh/''>instagram.com/manal.aldabbagh<strong> </strong></a><strong>انستجرام البودكاست: </strong><a href=''https://www.instagram.com/start.the.conversation.podcast/''>instagram.com/start.the.conversation.podcast</a><strong> ايميل: </strong>manal@manalaldabbagh.com<strong> الموقع الإلكتروني: </strong><a href=''https://manalaldabbagh.com/''>manalaldabbagh.com </a> </div>', 'https://anchor.fm/s/e838a390/podcast/play/75296663/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159575-44100-1-274d117fb06b66de.mp3',
       2648, '2021-11-20T22:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1693860697251-5b56299a2727c.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296663/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159575-44100-1-274d117fb06b66de.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'a5393ad5-ca74-5421-823a-fc1e67ca3920'::uuid, p.id, 'الاستدامة والتغذية الرياضية والعلاجية - مع سندس ملائكة', '<p dir=''rtl''>ضيفة هذه الحلقة هي سندس ملائكة<b>،</b> باحثة دكتوراة في تخصص النشاط البدني والعلوم الصحية بجامعة لفبرا بريطانيا، درست الماجستير في تخصص التغذية الرياضية وفسيولوجية الجهد البدني من جامعة كولومبيا بأمريكا ومحاضرة بقسم التغذية الإكلينيكية بجامعة الملك عبدالعزيز. مهتمة بنشر الوعي بأسلوب بسيط وعملي عبر مواقع التواصل الاجتماعي وتوفر برامج تعليمية باللغة العربية لتحسين طبيعة وأسلوب الأكل وعلاقتنا معاه. <b>في هذه الحلقة تحدثت مع سندس عن:</b> <ul dir=''rtl''><li>الخيار الأسرع ولكن ما فائدته إذا هو خيار غير مستدام؟</li><li>الاستمتاع بالأكل</li><li>العمل على تحسين جودة الغذاء</li><li>التمرين ووذع الأهداف</li></ul> <p dir=''rtl''><b>للتواصل مع سندس: انستجرام</b>: <a href=''https://www.instagram.com/sundosmalaikah/''>instagram.com/sundosmalaikah</a> <b>الموقع الإلكتروني: </b><a href=''https://courses.sundosmalaikah.com/''>courses.sundosmalaikah.com</a> <p dir=''rtl''><b>الموسم الثالث من إعداد و تقديم منال الدباغ، تحرير المحتوى والانتاج الصوتي عبدالله غانم. بودكاست </b><a href=''https://manalaldabbagh.com/podcast/''><b>[لنبدأ الحوار]</b></a><b> من إنتاج</b><a href=''http://instagram.com/arcastfm/''><b> [اركاست] </b></a><b>يفتح باب الحوار في مواضيع مختلفة محد اتكلم فيها أو ما اخدت مساحة كافية من الحوار. الفكرة الاساسية انه كيف نقدر نعيش بكليتنا مش كأجزاء متفرقة و نفهم نفسنا ونقدر نتعامل مع اللي حولنا.</b> <b>نحب نسمع ارائكم و اقتراحاتكم: انستجرام الشخصي: </b><a href=''https://www.instagram.com/manal.aldabbagh/''>instagram.com/manal.aldabbagh<b> </b></a><b>انستجرام البودكاست: </b><a href=''https://www.instagram.com/start.the.conversation.podcast/''>instagram.com/start.the.conversation.podcast</a><b> ايميل: </b>manal@manalaldabbagh.com<b> الموقع الإلكتروني: </b><a href=''https://manalaldabbagh.com/''>manalaldabbagh.com </a>', 'https://anchor.fm/s/e838a390/podcast/play/75296661/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159577-44100-1-86459bb425fbca89.mp3',
       2147, '2021-11-13T22:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1693860765656-197c32aa7f0e5.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296661/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159577-44100-1-86459bb425fbca89.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'aa2a324f-738f-5153-8bdc-3c0e34e945bc'::uuid, p.id, 'الاستدامة والتخطيط المهني للأمهات - مع عائشة العُمري', '<p dir=''rtl''>ضيفة هذه الحلقة هي عائشة العُمري، أكاديمية و كاتبة و أم مهتمة بالتخطيط المهني والإنتاجية المستدامة للأمهات الشابات في مرحلة الأمومة المبكرة. <p dir=''rtl''><b>في هذه الحلقة تحدثت مع عائشة عن:</b> <ul dir=''rtl''><li>الإنتاجية المستدامة للأمهات.</li><li>التخطيط المهني.</li><li>الأمومة المبكرة</li></ul><p dir=''rtl''><b>للتواصل مع عائشة: انستجرام:</b> <a href=''https://www.instagram.com/happycareerlady/''>instagram.com/happycareerlady</a> <b>الموقع الشخصي:</b> <a href=''https://www.happycareerlady.com/''>happycareerlady.com</a><b> </b> <b>الموسم الثالث من إعداد و تقديم منال الدباغ، تحرير المحتوى والانتاج الصوتي عبدالله غانم. بودكاست </b><a href=''https://manalaldabbagh.com/podcast/''><b>[لنبدأ الحوار]</b></a><b> من إنتاج</b><a href=''http://instagram.com/arcastfm/''><b> [اركاست] </b></a><b>يفتح باب الحوار في مواضيع مختلفة محد اتكلم فيها أو ما اخدت مساحة كافية من الحوار. الفكرة الاساسية انه كيف نقدر نعيش بكليتنا مش كأجزاء متفرقة و نفهم نفسنا ونقدر نتعامل مع اللي حولنا.</b> <b>نحب نسمع ارائكم و اقتراحاتكم: انستجرام الشخصي: </b><a href=''https://www.instagram.com/manal.aldabbagh/''>instagram.com/manal.aldabbagh<b> </b></a><b>انستجرام البودكاست: </b><a href=''https://www.instagram.com/start.the.conversation.podcast/''>instagram.com/start.the.conversation.podcast</a><b> ايميل: </b>manal@manalaldabbagh.com<b> الموقع الإلكتروني: </b><a href=''https://manalaldabbagh.com/''>manalaldabbagh.com </a>', 'https://anchor.fm/s/e838a390/podcast/play/75296651/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159563-44100-1-d909cd231482d8e9.mp3',
       1853, '2021-11-06T22:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1693860582590-7efee91110127.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296651/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159563-44100-1-d909cd231482d8e9.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'b3bc8cf7-95d3-564f-976e-c0d9f0786816'::uuid, p.id, 'الاستدامة والتبسيط (Minimalizm) - مع أماني أبو داود', '<p dir=''rtl''>ضيفة هذه الحلقة هي أماني أبو داود<b>،</b> مدمنة إنجاز سابقة، صانعة محتوى، صاحبة حساب تبسيط . <b>في هذه الحلقة تحدثت مع أماني عن:</b> <ul dir=''rtl''><li>قيمة الذات.</li><li>التعريف الصحيح للزهد والتبسيط.</li><li>الاحتراق الذاتي.</li><li>شراء وتوفير احتياجات المولود الجديد.</li></ul><p dir=''rtl''><b>مصادر ذكرت في الحلقة:</b> <ul><li><a href=''https://www.youtube.com/watch?v=24IDJfPCHZM''>30 days minimalism</a></li><li><a href=''https://www.netflix.com/search?q=minimalism&amp;jbv=80114460''>Minimalism documentary on Netflix</a></li></ul><p dir=''rtl''><b>للتواصل مع أماني: </b>انستجرام: <a href=''https://www.instagram.com/tabseet/''>instagram.com/tabseet</a><b> </b> <b>الموسم الثالث من إعداد و تقديم منال الدباغ، تحرير المحتوى والانتاج الصوتي عبدالله غانم. بودكاست </b><a href=''https://manalaldabbagh.com/podcast/''><b>[لنبدأ الحوار]</b></a><b> من إنتاج</b><a href=''http://instagram.com/arcastfm/''><b> [اركاست] </b></a><b>يفتح باب الحوار في مواضيع مختلفة محد اتكلم فيها أو ما اخدت مساحة كافية من الحوار. الفكرة الاساسية انه كيف نقدر نعيش بكليتنا مش كأجزاء متفرقة و نفهم نفسنا ونقدر نتعامل مع اللي حولنا.</b> <b>نحب نسمع ارائكم و اقتراحاتكم: انستجرام الشخصي: </b><a href=''https://www.instagram.com/manal.aldabbagh/''>instagram.com/manal.aldabbagh<b> </b></a><b>انستجرام البودكاست: </b><a href=''https://www.instagram.com/start.the.conversation.podcast/''>instagram.com/start.the.conversation.podcast</a><b> ايميل: </b>manal@manalaldabbagh.com<b> الموقع الإلكتروني: </b><a href=''https://manalaldabbagh.com/''>manalaldabbagh.com </a>', 'https://anchor.fm/s/e838a390/podcast/play/75296662/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159581-44100-1-b7a35f5ad401ea1b.mp3',
       1851, '2021-10-30T22:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1693860544130-75a1d05550e.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296662/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159581-44100-1-b7a35f5ad401ea1b.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '796c3265-ed14-5a3f-ab61-1c755b492bd1'::uuid, p.id, 'الاستدامة والجسد والروح - مع ريم طيبة', '<p dir=''rtl''>ضيفة هذه الحلقة هي ريم طيبة<b>،</b> فيزيائية في مجال الطاقة العالية و فيزياء الجزيئات وتعمل مع منظمة سيرن للأبحاث النووية. انسانة طموحة و تميل إلى الجانب الإبداعى بقدر الجانب العلمي. <b>في هذه الحلقة تحدثت مع ريم عن: </b> <ul dir=''rtl''><li>عامل الزمن و تأثيره الكبير في الاستدامة.</li><li>أهمية الربط بين الجسد والعقل والروح.</li><li>قصر الوقت في نظر الزمن و طول الوقت في نظر الروح.</li><li>الوقت في الصباح الباكر وكيف انه تحس انه لك في حياة أخرى.</li></ul> <p dir=''rtl''><b>للتواصل مع ريم: </b>انستجرام:<a href=''https://www.instagram.com/thinqyourreality/''>instagram.com/thinqyourreality</a><b> </b> <b>الموسم الثالث من إعداد و تقديم منال الدباغ، تحرير المحتوى والانتاج الصوتي عبدالله غانم. بودكاست </b><a href=''https://manalaldabbagh.com/podcast/''><b>[لنبدأ الحوار]</b></a><b> من إنتاج</b><a href=''http://instagram.com/arcastfm/''><b> [اركاست] </b></a><b>يفتح باب الحوار في مواضيع مختلفة محد اتكلم فيها أو ما اخدت مساحة كافية من الحوار. الفكرة الاساسية انه كيف نقدر نعيش بكليتنا مش كأجزاء متفرقة و نفهم نفسنا ونقدر نتعامل مع اللي حولنا.</b> <b>نحب نسمع ارائكم و اقتراحاتكم: انستجرام الشخصي: </b><a href=''https://www.instagram.com/manal.aldabbagh/''>instagram.com/manal.aldabbagh<b> </b></a><b>انستجرام البودكاست: </b><a href=''https://www.instagram.com/start.the.conversation.podcast/''>instagram.com/start.the.conversation.podcast</a><b> ايميل: </b>manal@manalaldabbagh.com<b> الموقع الإلكتروني: </b><a href=''https://manalaldabbagh.com/''>manalaldabbagh.com </a>', 'https://anchor.fm/s/e838a390/podcast/play/75296666/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159585-44100-1-ff9fec952ca4b98d.mp3',
       1500, '2021-10-22T22:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1693860487367-cc47387807891.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296666/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159585-44100-1-ff9fec952ca4b98d.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '5be7705a-7431-5a59-ba36-5e59b42c8ddc'::uuid, p.id, 'الاستدامة في مؤتمر الإيمْبُدِيمْينت بالعربي', '<p dir=''rtl''>جسدنا يتحدّث طوال الوقت سواءً إلى عالمنا الداخلي أو مع عالمنا الخارجي، فمصطلح إيمْبُدِيمْينت الّذي هو بالأساس كلمة إنجليزيّة (Embodiment) وبالعربيّ معناه “التّجسّد” ولكن تم الحفاظ عليه كما هو للتّعبير عن المعنى دون تعديل. فمؤتمر إيمْبُدِيمْينت بالعربي سيساعدك في استكشاف أو معرفة تواجدك كإنسانٍ بشكلٍ متكاملٍ سواءً جسدًا أو روحًا أو عقلًا، وكيفية دمج عالمك الداخلي الخاص بك مع عالمك الخارجي وكل ما حوله، حتى تكون أكثر ما تكون قريبًا من ذاتك الأصليّة. وتأمل مؤسّستا إيمْبُدِيمْينت بالعربيّ منال الدّبّاغ وياسمين مدكور أن يكون المؤتمر مساحةً لانعكاساتنا شديدة الخصوصية والعمق بتاريخنا وثقافتنا العربيّة. <b>في هذه الحلقة تحدثت مع ياسمين عن:</b> <ul dir=''rtl''><li>كيف حققنا الاستدامة في بناء المؤتمر.</li><li>الخطوات التي اتخذناها لتحقيق المؤتمر.</li><li>عامل الاستمتاع وأهميته.</li></ul><p dir=''rtl''><b>يمكنك شراء نسخة من جلسات المؤتمر الآن: </b><a href=''https://embodimentinarabic.com/''>embodimentinarabic.com </a><b>الاستماع لحلقة ياسمين عن الاستدامة والجهاز العصبي: </b><a href=''https://podcasts.apple.com/us/podcast/%D8%A7%D9%84%D8%A7%D8%B3%D8%AA%D8%AF%D8%A7%D9%85%D8%A9-%D9%88-%D8%A7%D9%84%D8%AC%D9%87%D8%A7%D8%B2-%D8%A7%D9%84%D8%B9%D8%B5%D8%A8%D9%8A-%D9%85%D8%B9-%D9%8A%D8%A7%D8%B3%D9%85%D9%8A%D9%86-%D9%85%D8%AF%D9%83%D9%88%D8%B1/id1493325453?i=1000536607063''>Apple Podcast</a> <p dir=''rtl''><b>للتواصل مع ياسمين: انستجرام: </b><a href=''https://www.instagram.com/thesomatictherapist/''>instagram.com/thesomatictherapist</a><b> الموقع الالكتروني: </b><a href=''https://www.yasminemadkour.com/''>yasminemadkour.com</a><b> </b> <p dir=''rtl''><b>الموسم الثالث من إعداد و تقديم منال الدباغ، تحرير المحتوى والانتاج الصوتي عبدالله غانم. بودكاست </b><a href=''https://manalaldabbagh.com/podcast/''><b>[لنبدأ الحوار]</b></a><b> من إنتاج</b><a href=''http://instagram.com/arcastfm/''><b> [اركاست] </b></a><b>يفتح باب الحوار في مواضيع مختلفة محد اتكلم فيها أو ما اخدت مساحة كافية من الحوار. الفكرة الاساسية انه كيف نقدر نعيش بكليتنا مش كأجزاء متفرقة و نفهم نفسنا ونقدر نتعامل مع اللي حولنا.</b> <b>نحب نسمع ارائكم و اقتراحاتكم: انستجرام الشخصي: </b><a href=''https://www.instagram.com/manal.aldabbagh/''>instagram.com/manal.aldabbagh<b> </b></a><b>انستجرام البودكاست: </b><a href=''https://www.instagram.com/start.the.conversation.podcast/''>instagram.com/start.the.conversation.podcast</a><b> ايميل: </b>manal@manalaldabbagh.com<b> الموقع الإلكتروني: </b><a href=''https://manalaldabbagh.com/''>manalaldabbagh.com </a>', 'https://anchor.fm/s/e838a390/podcast/play/75296653/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159565-44100-1-1ceca285f4c2a172.mp3',
       1643, '2021-10-15T22:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1693860436481-fa4492b7e35b9.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296653/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159565-44100-1-1ceca285f4c2a172.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '29151d4c-f938-5cf8-a6cd-0d141778264c'::uuid, p.id, 'الاستدامة والهندسة البيئية - مع نوف أبوراس', '<p dir=''rtl''>ضيفة هذه الحلقة هي نوف أبوراس<b>،</b> نوف هي طالبة دراسات عليا في جامعة تكساس في أوستن. قبل هذا المنصب ، عملت كمصممة للطاقة ، وخبيرة إستراتيجية للتكنولوجيا ، ومحللة للسياسة العامة ، ومهندسة بيئية في المملكة العربية السعودية. عملت أيضًا كمفاوض في الوفد السعودي إلى اتفاقية الأمم المتحدة بشأن تغير المناخ ، وعضوًا في المجموعة الاستشارية للتوقعات بموجب اتفاقية الأمم المتحدة الإطارية بشأن تغير المناخ لبناء قدرات إعداد التقارير في الدول النامية. وهي مراجع معتمد لعمليات الجرد الوطنية لانبعاثات غازات الدفيئة المقدمة إلى اتفاقية الأمم المتحدة الإطارية بشأن تغير المناخ. رائدة أعمال اجتماعية. أسست Kurt لدعم النساء المحرومات ليتقن الخياطة لإنتاج الملابس كوسيلة لمحاربة الفقر بشكل مستدام. <b>في هذه الحلقة تحدثت مع نوف عن:</b> <ul dir=''rtl''><li>المفاهيم الخاطئة حول النفط والغاز.</li><li>الهندسة و الاسترتيجيات البيئية.</li><li>كيف نوصل الطاقة لناس اكتر؟</li><li>كيف نحقق استدامة التنمية و الطاقة؟</li><li>مسؤليتنا في استخدام الموارد.</li></ul><p dir=''rtl''> <b>الحلقة من الموسم الأول مع نوف عن ريادة الاعمال الاجتماعية: </b><a href=''https://podcasts.apple.com/us/podcast/4-%D9%85%D8%B9-%D9%86%D9%88%D9%81-%D8%A3%D8%A8%D9%88%D8%B1%D8%A7%D8%B3-%D8%B9%D9%86-%D8%B1%D9%8A%D8%A7%D8%AF%D8%A9-%D8%A7%D9%84%D8%A3%D8%B9%D9%85%D8%A7%D9%84-%D8%A7%D9%84%D8%A7%D8%AC%D8%AA%D9%85%D8%A7%D8%B9%D9%8A%D8%A9/id1493325453?i=1000463048003''>Apple Podcast</a> <p dir=''rtl''><b>للتواصل مع نوف: تويتر: </b><a href=''https://twitter.com/noufaburas''>twitter.com/noufaburas</a><b> لينكدان: </b><a href=''https://www.linkedin.com/in/nouf-aburas-bb636377/''>linkedin.com/nouf-aburas</a> <b>ايميل: </b>aburas.nouf@gmail.com<b> </b> <b>الموسم الثالث من إعداد و تقديم منال الدباغ، تحرير المحتوى والانتاج الصوتي عبدالله غانم. بودكاست </b><a href=''https://manalaldabbagh.com/podcast/''><b>[لنبدأ الحوار]</b></a><b> من إنتاج</b><a href=''http://instagram.com/arcastfm/''><b> [اركاست] </b></a><b>يفتح باب الحوار في مواضيع مختلفة محد اتكلم فيها أو ما اخدت مساحة كافية من الحوار. الفكرة الاساسية انه كيف نقدر نعيش بكليتنا مش كأجزاء متفرقة و نفهم نفسنا ونقدر نتعامل مع اللي حولنا.</b> <b>نحب نسمع ارائكم و اقتراحاتكم: انستجرام الشخصي: </b><a href=''https://www.instagram.com/manal.aldabbagh/''>instagram.com/manal.aldabbagh<b> </b></a><b>انستجرام البودكاست: </b><a href=''https://www.instagram.com/start.the.conversation.podcast/''>instagram.com/start.the.conversation.podcast</a><b> ايميل: </b>manal@manalaldabbagh.com<b> الموقع الإلكتروني: </b><a href=''https://manalaldabbagh.com/''>manalaldabbagh.com</a>', 'https://anchor.fm/s/e838a390/podcast/play/75296695/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159612-44100-1-dc926f9866330aac.mp3',
       2075, '2021-10-09T22:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1693860393224-a7c1ee3e3f45e.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296695/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159612-44100-1-dc926f9866330aac.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '65b89aef-4aef-5a3b-b76b-470cb216e0c8'::uuid, p.id, 'الاستدامة و التنمية الذاتية - مع مريم ضياء', '<p dir=''rtl''>ضيفة هذه الحلقة هي مريم ضياء<b>،</b> بدأت صفحتها على الإنستغرام &quot;Sustainable Fashion Egypt&quot; في اواخر سنة ٢٠٢٠ لأنها كانت تفتقد للمحتوى العربي المبسط عن الاستدامة. بدأت مريم رحلتها الخاصة في الاستدامة بعد مشاهدة فيلم وثائقي عن صناعة الموضة السريعة و كيفية معاملة العمال والعاملات في المصانع. بدأت مريم تبحث في مجال الموضة المستدامة والاستدامة بصفة عامة ولكن كانت معظم المصادر باللغة الانجليزية والالمانية، لذلك بدأت صفحتها التي تجمع فيها ما بين محتوى عن الاستدامة والتنمية الذاتية. <b>في هذه الحلقة تحدثت مع مريم عن:</b> <ul dir=''rtl''><li>كيف تحقق مريم الاستدامة في حياتها؟</li><li> الاستدامة و الظروف الشخصية.</li><li>الموضة السريعة.</li></ul><p dir=''rtl''> <b>انضم إلى مؤتمر الإيمْبُدِيمْينت بالعربي من خلال الرابط (التسجيل مجاني): </b><a href=''https://embodimentinarabic.com/''>https://embodimentinarabic.com/</a> <p dir=''rtl''><b>للتواصل مع مريم: انستجرام: </b><a href=''https://www.instagram.com/sustainablefashionegypt/?hl=en''>instagram.com/sustainablefashionegypt</a><b> </b> <b>الموسم الثالث من إعداد و تقديم منال الدباغ، تحرير المحتوى والانتاج الصوتي عبدالله غانم. بودكاست </b><a href=''https://manalaldabbagh.com/podcast/''><b>[لنبدأ الحوار]</b></a><b> من إنتاج</b><a href=''http://instagram.com/arcastfm/''><b> [اركاست] </b></a><b>يفتح باب الحوار في مواضيع مختلفة محد اتكلم فيها أو ما اخدت مساحة كافية من الحوار. الفكرة الاساسية انه كيف نقدر نعيش بكليتنا مش كأجزاء متفرقة و نفهم نفسنا ونقدر نتعامل مع اللي حولنا.</b> <b>نحب نسمع ارائكم و اقتراحاتكم: انستجرام الشخصي: </b><a href=''https://www.instagram.com/manal.aldabbagh/''>instagram.com/manal.aldabbagh<b> </b></a><b>انستجرام البودكاست: </b><a href=''https://www.instagram.com/start.the.conversation.podcast/''>instagram.com/start.the.conversation.podcast</a><b> ايميل: </b>manal@manalaldabbagh.com<b> الموقع الإلكتروني: </b><a href=''https://manalaldabbagh.com/''>manalaldabbagh.com</a>', 'https://anchor.fm/s/e838a390/podcast/play/75296659/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159574-44100-1-3feeb389a5932bca.mp3',
       1855, '2021-10-02T22:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1693860353202-61203d34aac9c.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296659/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159574-44100-1-3feeb389a5932bca.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '82ed5eae-f14f-56d6-b63a-9a202ac2a4e6'::uuid, p.id, 'الاستدامة و الجهاز العصبي - مع ياسمين مدكور', '<p dir=''rtl''>ضيفة هذه الحلقة هي <b>ياسمين مدكور،</b> معالجة نفسية بتوجه جسدي ومعالجة جنس بتوجه جسدي تحت التدريب. رسالتها هي مساعدة الناس على النمو إلى أقصى إمكاناتهم. إمكانية الشفاء والازدهار والتحول إلى ذواتهم الحقيقية. وذلك للحصول على فرصتهم في البقاء على قيد الحياة والشعور بأنهم على قيد الحياة ... ليصبحوا أكثر مما هم عليه حقًا. <b>في هذه الحلقة تحدثت مع ياسمين عن:</b> <ul dir=''rtl''><li>كيف تحقق ياسمين الاستدامة في حياتها؟</li><li> الاستدامة من منظور الجهاز العصبي تعتمد على طاقة التحمل.</li><li>ما هي الصدمات (الإصابات) وعلاقاتها باستدامة الجهاز العصبي؟ </li><li>أهمية تجهيز انفسنا و البيئة من حولنا بمصادر و أُناس داعمين لمواجهة الصدمات.</li></ul><p dir=''rtl''> <b>انضم إلى مؤتمر الإيمْبُدِيمْينت بالعربي من خلال الرابط (التسجيل مجاني): </b><a href=''https://embodimentinarabic.com/''>https://embodimentinarabic.com/</a> <p dir=''rtl''><b>للتواصل مع ياسمين: انستجرام: </b><a href=''https://www.instagram.com/thesomatictherapist/''>instagram.com/thesomatictherapist</a> <b> الموقع الالكتروني: </b><a href=''https://www.yasminemadkour.com/''>yasminemadkour.com</a><b> </b> <b>الموسم الثالث من إعداد و تقديم منال الدباغ، تحرير المحتوى والانتاج الصوتي عبدالله غانم. بودكاست </b><a href=''https://manalaldabbagh.com/podcast/''><b>[لنبدأ الحوار]</b></a><b> من إنتاج</b><a href=''http://instagram.com/arcastfm/''><b> [اركاست] </b></a><b>يفتح باب الحوار في مواضيع مختلفة محد اتكلم فيها أو ما اخدت مساحة كافية من الحوار. الفكرة الاساسية انه كيف نقدر نعيش بكليتنا مش كأجزاء متفرقة و نفهم نفسنا ونقدر نتعامل مع اللي حولنا.</b> <b>نحب نسمع ارائكم و اقتراحاتكم: انستجرام الشخصي: </b><a href=''https://www.instagram.com/manal.aldabbagh/''>instagram.com/manal.aldabbagh<b> </b></a><b>انستجرام البودكاست: </b><a href=''https://www.instagram.com/start.the.conversation.podcast/''>instagram.com/start.the.conversation.podcast</a><b> ايميل: </b>manal@manalaldabbagh.com<b> الموقع الإلكتروني: </b><a href=''https://manalaldabbagh.com/''>manalaldabbagh.com</a>', 'https://anchor.fm/s/e838a390/podcast/play/75296704/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159622-44100-1-dbebe09e6e97231b.mp3',
       1806, '2021-09-25T21:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1693860310566-18067ede83302.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296704/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159622-44100-1-dbebe09e6e97231b.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '6bf88661-2a66-5646-b88c-f9e8f524ecac'::uuid, p.id, 'مقدمة الموسم الثالث', '<p dir=''rtl''>الهدف هو توسيع مفهوم الاستدامة كمفهوم حياة مستمر. توجه الموسم يرتكز على &quot;أحب الأعمال الى الله ادومها وان قل&quot; - &quot;قليل دائم خير من كثير منقطع&quot;. <p dir=''rtl''>يتناول الموسم الاستدامة الذاتية وفي العلاقات الاجتماعية والعمل والبيئة. <p dir=''rtl''><b>الموسم الثالث من إعداد و تقديم منال الدباغ، تحرير المحتوى والانتاج الصوتي عبدالله غانم. بودكاست </b><a href=''https://manalaldabbagh.com/podcast/''><b>[لنبدأ الحوار]</b></a><b> من إنتاج</b><a href=''http://instagram.com/arcastfm/''><b> [اركاست] </b></a><b>يفتح باب الحوار في مواضيع مختلفة محد اتكلم فيها أو ما اخدت مساحة كافية من الحوار. الفكرة الاساسية انه كيف نقدر نعيش بكليتنا مش كأجزاء متفرقة و نفهم نفسنا ونقدر نتعامل مع اللي حولنا.</b> <b>نحب نسمع ارائكم و اقتراحاتكم: انستجرام الشخصي: </b><a href=''https://www.instagram.com/manal.aldabbagh/''><b>instagram.com/manal.aldabbagh </b></a><b>انستجرام البودكاست: </b><a href=''https://www.instagram.com/start.the.conversation.podcast/''><b>instagram.com/start.the.conversation.podcast</b></a><b> ايميل: manal@manalaldabbagh.com الموقع الإلكتروني: </b><a href=''https://manalaldabbagh.com''><b>manalaldabbagh.com</b></a>', 'https://anchor.fm/s/e838a390/podcast/play/75296681/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159619-44100-1-58569465745cad7c.mp3',
       354, '2021-09-18T22:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/1dcf6cbe626e0488.jpeg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296681/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159619-44100-1-58569465745cad7c.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '9022fd1a-512b-5750-be85-75645fcfa5d1'::uuid, p.id, 'نهاية الموسم الثاني', '<p dir=''rtl''>ختام الموسم الثاني شكرا لكل المستمعين والمشاركين في البودكاست، حقيقي ما كنت اقدر اكمل البودكاست بدون دعمكم. احب اعرف ايش اكثر حلقة لامستكم وعجبتكم، تواصلوا معي وخبروني ايش تحبوا يكون موضوع البودكاست للموسم الثالث باذن الله. كل عام وانتم بخير ورمضان كريم للجميع. <b>شكرا </b> <p dir=''rtl''><b> للتواصل Contact info </b> <p dir=''rtl''><b>منال الدباغ Manal Aldabbagh </b> <b>IG </b><a href=''https://www.instagram.com/manal.aldabbagh/''><b>@manal.aldabbagh</b></a> <b>manal@manalaldabbagh.com </b> <a href=''http://www.manalaldabbagh.com''><b>www.manalaldabbagh.com</b></a><b> </b> <p dir=''rtl''><b>تصميم الشعار </b> <a href=''https://www.graphicreatives.com/''><b>GraPhi</b></a><b> </b> <p dir=''rtl''><b>التدقيق الصوتي </b> <b> Ahmed Elsaady </b> <a href=''http://arcast.fm/''><b>arcast.fm</b></a> <b> </b>', 'https://anchor.fm/s/e838a390/podcast/play/75296694/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159626-44100-1-ad3f0ce877ec4a1d.mp3',
       830, '2021-04-11T12:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/2c203743dfa4a232.jpeg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296694/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159626-44100-1-ad3f0ce877ec4a1d.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'b2663de4-b321-5a16-bc7b-31088edb1f7f'::uuid, p.id, 'الوالدية مع سمر زيني', '<p dir=''rtl''>د. سمر زيني ام لثلاثة ابناء (بنت و ولدين) حاصلة على درجة الدكتوراة علم نفس تربوي تخصص دقيق تعليم خاص. الوالدية بالنسبة لسمر متغيرة ولها معاني عديدة. الوالدية والتربية رحلة صعبة ونحتاج آخرين يساعدونا، كيف نعمل دائرة الدعم ومين يكون داخل الدائرة دي. كيف ايام نحتاج نتكلم احد لمن نكون مضغوطين ومساحة التحمل شبه معدومة. طلب المساعدة والعناية بالذات من اهم الامور اللي تساعدنا في رحلة الوالدية. <b>شكرا </b> <p dir=''rtl''><b> للتواصل Contact info </b> <p dir=''rtl''><b>منال الدباغ Manal Aldabbagh </b> <b>IG </b><a href=''https://www.instagram.com/manal.aldabbagh/''><b>@manal.aldabbagh</b></a> <b>manal@manalaldabbagh.com </b> <a href=''http://www.manalaldabbagh.com''><b>www.manalaldabbagh.com</b></a><b> </b> <p dir=''rtl''><b>تصميم الشعار </b> <a href=''https://www.graphicreatives.com/''><b>GraPhi</b></a><b> </b> <p dir=''rtl''><b>التدقيق الصوتي </b> <b> Ahmed Elsaady </b> <a href=''http://arcast.fm/''><b>arcast.fm</b></a> <b> </b>', 'https://anchor.fm/s/e838a390/podcast/play/75296664/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159576-44100-1-5197f1bbdd61d7b4.mp3',
       2165, '2021-04-04T15:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1694764917973-8394a4c37448f.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296664/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159576-44100-1-5197f1bbdd61d7b4.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'f2574573-9846-599b-a86b-a2a74ba0208d'::uuid, p.id, 'الوالدية مع شفاء دردس', '<p dir=''rtl''>شفاء دردس ام لولدين، ماجد ابن محتضن و كريم ابن بيولوجي. ناشطة اجتماعية رحلة شفاء مع الوالدية مختلفة عن العادة لان صارت ام في خلال فترة بسيطة، شهر واحد من تقديم طلب الاحتضان الى ان صار ماجد معهم في البيت. تحكي شفاء عن سبب اختيارها مع زوجها فايز للاحتضان لاول طفل. العاطفة والامومة اللي شفاء شعرت فيها من اول ما شافت ماجد وعمرة عدة اشهر، كيف قدرت ترضعة علشان تكمل الاجرات للاحتضان. الوالدية مع ابن محتضن وابن بيولوجي تفرق فقط في طريقة وصول الطفل. ضرورة الوعي في التعامل مع الابن المحتضن ومراعاة التجارب اللي مر بها لانه الانتقال من الام البيولوجية للام المحتضنة يعتبر صدمة للطفل ويجب الاهتمام بها. للتواصل مع شفاء والمدونة لمزيد من التفاصيل <a href=''http://120milliliterstohome.com/en/the-beginning/''>http://120milliliterstohome.com/en/the-beginning/</a> دارك كافية Dark cafe <a href=''http://l.mwz.tw/_3MtH2BdX''> انستجرام</a> <b>شكرا </b> <p dir=''rtl''><b> للتواصل Contact info </b> <p dir=''rtl''><b>منال الدباغ Manal Aldabbagh </b> <b>IG </b><a href=''https://www.instagram.com/manal.aldabbagh/''><b>@manal.aldabbagh</b></a> <b>manal@manalaldabbagh.com </b> <a href=''http://www.manalaldabbagh.com/''><b>www.manalaldabbagh.com</b></a><b> </b> <p dir=''rtl''><b>تصميم الشعار </b> <a href=''https://www.graphicreatives.com/''><b>GraPhi</b></a><b> </b> <p dir=''rtl''><b>التدقيق الصوتي </b> <b> Ahmed Elsaady </b> <a href=''http://arcast.fm/''><b>arcast.fm</b></a> <b> (</b>7fd01afba41de1c1097) Episode is <b>Live</b> Published: <b>Mar. 21, 2021 @12AM</b> <a href=''https://www.buzzsprout.com/764552/episodes/8175993#''>Edit</a> <b>Unpublish</b> <a href=''https://www.buzzsprout.com/764552/episodes/8175993-/transcript/new''>Add a Transcript</a> Get episode better indexed by search engines. <a href=''https://www.buzzsprout.com/764552/episodes/8175993-/chapters''>Add Chapter Markers</a> Listeners can tap through &amp; see what’s coming up. <a href=''https://www.buzzsprout.com/764552/episodes/8175993/soundbites/new''>Create a Visual Soundbite</a> Best way to share to social media for engagement. Share Episode On <a href=''http://www.facebook.com/sharer.php?u=https://www.buzzsprout.com/764552/8175993''>Facebook</a> <a href=''http://twitter.com/share?text=Listening+to+%22%D8%A7%D9%84%D9%88%D8%A7%D9%84%D8%AF%D9%8A%D8%A9+%D9%85%D8%B9+%D9%81%D8%A7%D9%8A%D8%B2+%D8%A7%D9%84%D9%83%D8%A8%D8%B1%D8%A7%22+at+&amp;url=https%3A%2F%2Fwww.buzzsprout.com%2F764552%2F8175993''>Twitter</a> <a href=''https://www.linkedin.com/sharing/share-offsite/?url=https%3A%2F%2Fwww.buzzsprout.com%2F764552%2F8175993''>LinkedIn</a> More Options <a href=''https://www.buzzsprout.com/764552/episodes/8175993#''>Email Link to Episode</a> <a href=''https://www.buzzsprout.com/764552/episodes/8175993#''>Copy</a> <a href=''https://www.buzzsprout.com/764552/episodes/8175993#''>Direct Link to MP3</a> <a href=''https://www.buzzsprout.com/764552/episodes/8175993#''>Copy</a> <a href=''https://stats.mohtwize.net/redirect.mp3?fileURL=/www.buzzsprout.com/764552/8175993-.mp3?blob_id=36919032&amp;download=true''>Download MP3</a> <a…', 'https://anchor.fm/s/e838a390/podcast/play/75296676/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159590-44100-1-7e670629f2378c7b.mp3',
       2915, '2021-03-27T21:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1694764805653-515f9d402339.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296676/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159590-44100-1-7e670629f2378c7b.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '325ddabd-0514-57e9-bffa-ab405f31b3ca'::uuid, p.id, 'الوالدية مع فايز الكبرا', '<p dir=''rtl''>فايز والد لولدين، ماجد طفل محتضن و كريم طفل بيولوجي . يشاركنا فايز رحلة الوالدية اللي بدات من قرار احتضان طفل وكيف كان اسرع من ما كان متوقع، كيف القرار دا غير حياته، كيف دوره كأب وكيف بيوازن بين العمل والعناية بولديه. رحلة الاحتضان مع المجتمع واهمية التوعية بكيفية التعامل مع الاطفال المحتضنين. تطلعات فايز لعلاقته مع ولدية لمن يكبروا. للتواصل مع فايز تويتر @FayezAlkabra <a href=''https://www.instagram.com/fayez1987/''>انستجرام</a> سناب تشات Fayez.87 دارك كافية Dark cafe <a href=''http://l.mwz.tw/_3MtH2BdX''> انستجرام</a> <b>شكرا </b> <p dir=''rtl''><b> للتواصل Contact info </b> <p dir=''rtl''><b>منال الدباغ Manal Aldabbagh </b> <b>IG </b><a href=''https://www.instagram.com/manal.aldabbagh/''><b>@manal.aldabbagh</b></a> <b>manal@manalaldabbagh.com </b> <a href=''http://www.manalaldabbagh.com/''><b>www.manalaldabbagh.com</b></a><b> </b> <p dir=''rtl''><b>تصميم الشعار </b> <a href=''https://www.graphicreatives.com/''><b>GraPhi</b></a><b> </b> <p dir=''rtl''><b>التدقيق الصوتي </b> <b> Ahmed Elsaady </b> <a href=''http://arcast.fm/''><b>arcast.fm</b></a> <b> (</b>7fd01afba41de1c1097)', 'https://anchor.fm/s/e838a390/podcast/play/75296669/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159584-44100-1-5615e5743096736f.mp3',
       2242, '2021-03-20T21:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/76ba23713b8018d2.jpeg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296669/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159584-44100-1-5615e5743096736f.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'cc9f1c83-ebd5-5481-83f1-c70b9634676d'::uuid, p.id, 'الوالدية مع مريم أسعد', '<p dir=''rtl''>مريم ام لثلاث اطفال ملهمين اثنين منهم لديهم مرض السكري من النوع الاول. زوجة رجل رائع ومساند. درست تمريض لكن هدفها الان زيادة الوعي والابحاث عن السكري من النوع الاول. تحكي لنا مريم عن رحلتها مع تشخيص ابنائها، كيف تأثيرة على حياة الاسرة والامور اللي كانت تحتاجها بعد التشخيص. اهمية وجود مسح عن نسبة مرض السكري في المملكة وابحاث تفسر اسبابة في المنطقة. اهمية الدعم النفسي لوالدين الاطفال المشخصين بمرض السكري من النوع الاول ووجود جمعيات تقدم الدعم التعايش مع مرض السكري من النوع الاول مع الاطفال عبارة عن تجارب الى ان يجد الفرد ما يساعدة ويوضح كيف طبيعة المرض. حلم مريم انه يوجد مكان او منصة تدعم الاهل مبني على اسس وبحوث علمية للتواصل مع مريم <a href=''https://twitter.com/Type1S''>تويتر</a> <b>شكرا </b> <p dir=''rtl''><b> للتواصل Contact info </b> <p dir=''rtl''><b>منال الدباغ Manal Aldabbagh </b> <b>IG </b><a href=''https://www.instagram.com/manal.aldabbagh/''><b>@manal.aldabbagh</b></a> <b>manal@manalaldabbagh.com </b> <a href=''http://www.manalaldabbagh.com''><b>www.manalaldabbagh.com</b></a><b> </b> <p dir=''rtl''><b>كتابة محتوى </b> <b>Manal Almutairi</b> <a href=''mailto:manalcreative@outlook.sa''><b>manalcreative@outlook.sa</b></a> <p dir=''rtl''><b>تصميم الشعار </b> <a href=''https://www.graphicreatives.com/''><b>GraPhi</b></a><b> </b> <p dir=''rtl''><b>التدقيق الصوتي </b> <b> Ahmed Elsaady </b> <a href=''http://arcast.fm/''><b>arcast.fm</b></a> <b> </b> (40e1aa9a29131c766586)', 'https://anchor.fm/s/e838a390/podcast/play/75296671/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159586-44100-1-e2f16ebefaffa8ba.mp3',
       2376, '2021-03-13T21:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1694764837214-79e0658b931ea.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296671/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159586-44100-1-e2f16ebefaffa8ba.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'cfb8a99a-6f43-589f-8ea7-405fe639554f'::uuid, p.id, 'الوالدية مع مودة الوزير', '<p dir=''rtl''><b>مودة الوزير لايف كوتش ام لثلاث أبناء..</b> <p dir=''rtl''><b>سألنا مودة إيش تعني لك الوالدية .. جاوبت بأمور عميقة جداً أولها هي &quot;الحب&quot;</b> <p dir=''rtl''><b>كيف الأب والأم أشخاص مختلفين بكل شي يحاولوا بهالرحلة أن يكون كل طريقة وأسلوب يستخدموه مع أبنائهم أساسة يكون الحب</b> <p dir=''rtl''><b>لأن فيه فرق بين أننا نبغى أبنائنا يكونوا نفس ما أحنا حابين .. وبين أننا نوجههم ثم نخلي لهم فرصة الأختيار.</b> <p dir=''rtl''><b>شبهت مودة رحلة الوالدية بمكونات الطبخة الي نبغى نسويها ونخليها تمام التمام .. ثم نكتشف أن ممكن في أحد المكونات زدنا فيه أو نقصنا .. &quot;معليش&quot; نرجع المرة الثانية نغير في هالمكونات لحد تضبط لنا الطبخة، كذلك الوالدية كل محطة فيها تجربة وكل تجربة تخلينا نغير طريقتنا وفق خبرتنا بالمحطة الي قبلها .. بس خلونا نبدأ من الأساس لو نجعل (الحب الحقيقي) هو شعار هالرحلة ياترى مو بتكون أجمل!</b> <p dir=''rtl''>للتواصل مع مودة <a href=''https://www.instagram.com/memyselfandi_lifecoaching/''>انستجرام </a> واتساب 00971509422258 دارك كافية Dark cafe <a href=''http://l.mwz.tw/_3MtH2BdX''> انستجرام </a> <b>شكرا </b> <p dir=''rtl''><b> للتواصل Contact info </b> <p dir=''rtl''><b>منال الدباغ Manal Aldabbagh </b> <b>IG </b><a href=''https://www.instagram.com/manal.aldabbagh/''><b>@manal.aldabbagh</b></a> <b>manal@manalaldabbagh.com </b> <a href=''http://www.manalaldabbagh.com''><b>www.manalaldabbagh.com</b></a><b> </b> <p dir=''rtl''><b>كتابة محتوى </b> <b>Manal Almutairi</b> <a href=''mailto:manalcreative@outlook.sa''><b>manalcreative@outlook.sa</b></a> <p dir=''rtl''><b>تصميم الشعار </b> <a href=''https://www.graphicreatives.com/''><b>GraPhi</b></a><b> </b> <p dir=''rtl''><b>التدقيق الصوتي </b> <b> Ahmed Elsaady </b> <a href=''http://arcast.fm/''><b>arcast.fm</b></a> <b> (</b>7fd01afba41de1c1097)', 'https://anchor.fm/s/e838a390/podcast/play/75296697/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159610-44100-1-274723414c3d0a1f.mp3',
       2283, '2021-03-07T06:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1694764718124-353d497983bba.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296697/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159610-44100-1-274723414c3d0a1f.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '7f4644bf-c720-5c1b-bad2-9142def1bb3a'::uuid, p.id, 'الوالدية مع كوثر جدة', '<b> </b> <p dir=''rtl''><b>(رحلة الوالدية دايما تعلمنا أننا نتعلم من أباء وأمهات ممكن يكونوا لديهم ثقافة مختلفة، نمط حياة مختلفة، لأن هالشي راح يثري الوالدين بالكثير من الخبرات).</b> <p dir=''rtl''><b>مثل خبرة كوثر من تونس..</b> <p dir=''rtl''><b>كوثر راح تخبرنا في رحلتها مع الوالدية كيف الوالدين يتعلمون من بعض وأهم فكرة لازم ماتروح من بالهم أن ممكن الي يمرون فيه بتجربتهم فيه آباء وأمهات كثير يمرون فيه مثلهم.</b> <p dir=''rtl''><b>كوثر ام لطفلين تنقل خبرتها لنا: كيف الوالدين يعيشون رحلة الوالدية ما بين دور الموجهين للطفل، والمراقبين، والأهم كيف يوصلون للتوازن ما بين الكفتين .</b> <b> </b> <p dir=''rtl''> للتواصل مع كوثر <a href=''https://www.facebook.com/Kawthar.Jeddah.BIM.Tunisia''>Facebook</a> <a href=''https://www.linkedin.com/in/kawthar-jeddah-bim-tunisia/?fbclid=IwAR1Kvt75T5tilisFTSDMHZiNVTgXIGSSkef35SUEAL2ldkD4V2HoHhPptZw''>LinkedIn</a> <b>شكرا </b> <p dir=''rtl''><b> للتواصل Contact info </b> <p dir=''rtl''><b>منال الدباغ Manal Aldabbagh </b> <b>IG </b><a href=''https://www.instagram.com/manal.aldabbagh/''><b>@manal.aldabbagh</b></a> <b>manal@manalaldabbagh.com </b> <a href=''http://www.manalaldabbagh.com''><b>www.manalaldabbagh.com</b></a><b> </b> <p dir=''rtl''><b>كتابة محتوى </b> <b>Manal Almutairi</b> <a href=''mailto:manalcreative@outlook.sa''><b>manalcreative@outlook.sa</b></a> <p dir=''rtl''><b>تصميم الشعار </b> <a href=''https://www.graphicreatives.com/''><b>GraPhi</b></a><b> </b> <p dir=''rtl''><b>التدقيق الصوتي </b> <b> Ahmed Elsaady </b> <a href=''http://arcast.fm/''><b>arcast.fm</b></a> <b> </b>', 'https://anchor.fm/s/e838a390/podcast/play/75296665/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159582-44100-1-b5e59c7fdf68a89f.mp3',
       2006, '2021-02-27T21:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1694764687182-089f6da4abb4d.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296665/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159582-44100-1-b5e59c7fdf68a89f.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'e9edf6e0-1a37-53d5-9665-2b47ae79933a'::uuid, p.id, 'الوالدية مع غيداء الرقيعي', '<p dir=''rtl''><b>في الطفولة كانت الوالدية حلم والآن أصبحت واقع..</b> <p dir=''rtl''><b>ولكن ما بين الحلم والحقيقة تغيرت أشياء كثير ..</b> <p dir=''rtl''><b>في تجربة الأم غيدا نتعلم كيف الأم تتعامل مع تأنيب الضمير أو جلد الذات أكثر وتقدر تحدد اذا فعلا الموضوع يستاهل أولا ..</b> <p dir=''rtl''><b>خصوصا لما يكون أحد الابناء محتاج لرعاية واهتمام ومتابعة خاصة ..</b> <p dir=''rtl''><b>هنا حتى أحكام الآخرين الأم تتصالح معها وتفهمها أكثر ..</b> <p dir=''rtl''><b>رحلة الوالدية مع الطفل المختلف فرصة عظيمة للوالدين لتهذيب أنفسهم، للتحسين المستمر، للتعلم أكثر..</b> <p dir=''rtl''><b>كيف الوالدين يبحثون عن تجارب مشابهة عشان يتعلمون ولكن الأهم إيمانهم ان تجربتهم راح تكون مختلفة لأنها خاصة فيهم فقط .</b> <p dir=''rtl''><b>أم التوحدي راين توصل رسالة لكل والدين لديهم ابن مختلف .. ترى رحلة الوالدية بالرغم انها تحتاج جهد ولكن فيها جانب روحاني يقوي الوالدين أكثر ..</b> <p dir=''rtl''> <b>تابعوا بودكاست غيداء </b> <p dir=''rtl''><a href=''https://podcasts.apple.com/sa/podcast/%D8%A7%D9%84%D8%B3%D8%A7%D9%84%D9%81%D8%A9/id1519035601''><b>السالفة </b></a> <p dir=''rtl''><b>شكرا </b> <p dir=''rtl''><b> للتواصل Contact info </b> <p dir=''rtl''><b>منال الدباغ Manal Aldabbagh </b> <b>IG </b><a href=''https://www.instagram.com/manal.aldabbagh/''><b>@manal.aldabbagh</b></a> <b>manal@manalaldabbagh.com </b> <a href=''http://www.manalaldabbagh.com/''><b>www.manalaldabbagh.com</b></a><b> </b> <b> </b> <p dir=''rtl''><b>كتابة محتوى </b> <b>Manal Almutairi</b> <b>manalcreative@outlook.sa</b> <b> </b> <p dir=''rtl''><b>تصميم الشعار </b> <a href=''https://www.graphicreatives.com/''><b>GraPhi</b></a><b> </b> <b> </b> <p dir=''rtl''><b>التدقيق الصوتي </b> <b> Ahmed Elsaady </b> <a href=''http://arcast.fm/''><b>arcast.fm</b></a> <b> </b>', 'https://anchor.fm/s/e838a390/podcast/play/75296691/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159601-44100-1-9fed665ec95dd2a8.mp3',
       2558, '2021-02-21T06:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1694764649790-84bdbbb566d91.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296691/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159601-44100-1-9fed665ec95dd2a8.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'ae6a189a-251b-5a19-bf42-8e23ecc65f87'::uuid, p.id, 'الوالدية مع محمد شبيب', '<p dir=''rtl''>رحلة محمد مع الوالدية وعلاقتها مع الحيوانات الاليفة ؟ كيف تبني جرو قبل ولادة ابنته الاولى بعدة شهور ساعد محمد انه يحس بالمسؤولية تجاة كائن اخر ويعطيه فترة تدريب بسيطة لتحمل مسؤلية الاب. السبب الرئيسي من اهتمام محمد بتربية كلب مع بنته الصغيرة وكيف علاقتها بالكلب زوس. <b>شكرا </b> <p dir=''rtl''><b> للتواصل Contact info </b> <p dir=''rtl''><b>منال الدباغ Manal Aldabbagh </b> <b>IG </b><a href=''https://www.instagram.com/manal.aldabbagh/''><b>@manal.aldabbagh</b></a> <b>manal@manalaldabbagh.com </b> <a href=''http://www.manalaldabbagh.com''><b>www.manalaldabbagh.com</b></a><b> </b> <p dir=''rtl''><b>كتابة محتوى </b> <b>Manal Almutairi</b> <a href=''mailto:manalcreative@outlook.sa''><b>manalcreative@outlook.sa</b></a> <p dir=''rtl''><b>تصميم الشعار </b> <a href=''https://www.graphicreatives.com/''><b>GraPhi</b></a><b> </b> <p dir=''rtl''><b>التدقيق الصوتي </b> <b> Ahmed Elsaady </b> <a href=''http://arcast.fm/''><b>arcast.fm</b></a> <b> </b>', 'https://anchor.fm/s/e838a390/podcast/play/75296677/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159592-44100-1-13eb69a917a18d9c.mp3',
       2553, '2021-02-13T21:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1694764619683-25a75fdef973b.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296677/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159592-44100-1-13eb69a917a18d9c.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'ad4a08db-dc2e-5346-ab87-afc0a682ff9a'::uuid, p.id, 'الوالدية مع ندى العادل', '<p dir=''rtl''>تشاركنا ندى رحلتها مع الوالدية ومرض السكر عند الاطفال الوالدية بالنسبة لندى هو مصدر الهام، دور الام مع ابنائها وبناتها الكبار هو دور المسير. كيف اليقظة الذهنية واليوجا اثرت في علاقتها مع الوالدية. تجربة ندى كام لثلاث ابناء تم تشخيصهم بمرض السكري. ضرورة نشر الوعي والدعم للوالدين الذي تم تشخيص اطفالهم بمرض السكر. <b> للتواصل مع ندى العادل </b><a href=''https://www.instagram.com/nada.aladel/''><b>انستجرام</b></a> <p dir=''rtl''>شكرا للتواصل <b>IG </b><a href=''https://www.instagram.com/manal.aldabbagh/''><b>@manal.aldabbagh</b></a><b> manal@manalaldabbagh.com</b> <a href=''http://www.manalaldabbagh.com/''><b>www.manalaldabbagh.com</b></a><b> </b> <p dir=''rtl''><b>تصميم الشعار </b> <a href=''https://www.graphicreatives.com/''><b>GraPhi</b></a><b> </b> <p dir=''rtl''><b>التدقيق الصوتي </b> <b> Ahmed Elsaady </b> <a href=''http://arcast.fm/''><b>arcast.fm</b></a> <b> </b>', 'https://anchor.fm/s/e838a390/podcast/play/75296682/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159597-44100-1-c43fcced71512c3e.mp3',
       2382, '2021-02-06T21:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1694764579037-548b832e7b22.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296682/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159597-44100-1-c43fcced71512c3e.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '340aeeb4-b5ef-5e1e-a16d-fd59d14eea6d'::uuid, p.id, 'كتب عن الوالدية', 'الكتب المذكورة في الحلقة <h1><a href=''https://www.amazon.com/Beyond-Behaviors-Compassion-Understand-Behavioral/dp/1683731190''>Beyond Behaviors: Using Brain Science and Compassion to Understand and Solve Children&apos;s Behavioral Challenges</a></h1> <h1><a href=''https://www.amazon.com/dp/B07QFMGLTR/ref=dp-kindle-redirect?_encoding=UTF8&amp;btkr=1''>The Power of Showing Up: How Parental Presence Shapes Who Our Kids Become and How Their Brains Get Wired</a></h1> <h1><a href=''https://www.amazon.com/Brainstorm-power-purpose-teenage-brain/dp/1922247456/ref=tmm_pap_swatch_0?_encoding=UTF8&amp;qid=&amp;sr=''>Brainstorm: The Power and Purpose of the Teenage Brain</a></h1> <h1><a href=''https://www.amazon.com/Wintering-Power-Retreat-Difficult-Times/dp/0593189485/ref=sr_1_2?crid=26ACS1SBE32TJ&amp;dchild=1&amp;keywords=wintering+katherine+may&amp;qid=1609069222&amp;s=books&amp;sprefix=wintering%2Cstripbooks%2C304&amp;sr=1-2''>Wintering: The Power of Rest and Retreat in Difficult Times</a></h1> كتاب مهم نسيت اتكلم عنه <h1><a href=''https://storeheba.hariri.cc/vZZYxZ''>كيف تتحدث عن كل ما يخص الجنس مع الأبناء</a></h1> <b> شكرا </b> <b> للتواصل Contact info </b> <b>منال الدباغ Manal Aldabbagh </b> <b>IG </b><a href=''https://www.instagram.com/manal.aldabbagh/''><b>@manal.aldabbagh</b></a> <b>manal@manalaldabbagh.com </b> <a href=''http://www.manalaldabbagh.com''><b>www.manalaldabbagh.com</b></a><b> </b> <b> </b>', 'https://anchor.fm/s/e838a390/podcast/play/75296685/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159607-44100-1-8efb770659f90580.mp3',
       1657, '2020-12-27T11:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/57e5ecf7dfc1b624.jpeg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296685/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159607-44100-1-8efb770659f90580.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '194b7b83-1228-540a-bd9c-4b03a6e141b4'::uuid, p.id, 'الوالدية مع نورة الفضل', '<b>نورة الفضل </b> <b>ام لثلاث بنات، مدربة يوجا، متخصصة في اليوجا للسيدات </b> <b>مرشدة للنساء، ميسرة برنامج Celebration Day for Girls لتوعية الفتيات بكل ما يتعلق بالبلوغ والدورة الشهرية نورة تتحدث عن تجربتها مع بناتها وكيف بحثها عن كيف تثقف بنتها الاولى قبل البلوغ ادى الى تعلمها وجعلها ميسرة لبرنامج Celebration Day for Girls. كيف فهم الام العميق بما يحصل خلال الدورة الشهرية بمراحلها المختلفة يؤثر بالايجاب على علاقتها ببناتها.</b> <b> اهمية فترة الراحة والتواصل مع الذات للام. </b> <b>اهمية القصص ووجود افراد مشاركيين وومعاونين للاهل. </b> <b>الفرق بين الوقت النوعي والوقت الكمي مع الابناء. </b> <b>لازم يكون في حوار مع البنات عن وقت البلوغ واهميتة وان الحوار يكون مفتوح بعييد عن العيب والعار، وانه نفهم انه دورة الحياة طبيعة بشرية فيها ايام نكون نشيطين وفي ايام نحتاج قدر اكبر من الراحة، نتقبل فيها الاختلافات. </b> <b> شكرا </b> <b> للتواصل Contact info </b> <b>منال الدباغ Manal Aldabbagh </b> <b>IG </b><a href=''https://www.instagram.com/manal.aldabbagh/''><b>@manal.aldabbagh</b></a> <b>manal@manalaldabbagh.com </b> <a href=''http://www.manalaldabbagh.com''><b>www.manalaldabbagh.com</b></a><b> </b> <b>كتابة محتوى </b> <b>Manal Almutairi</b> <a href=''mailto:manalcreative@outlook.sa''><b>manalcreative@outlook.sa</b></a> <b>تصميم الشعار </b> <a href=''https://www.graphicreatives.com/''><b>GraPhi</b></a><b> </b> <b>التدقيق الصوتي </b> <b> Ahmed Elsaady </b> <a href=''http://arcast.fm/''><b>arcast.fm</b></a> <b> </b>', 'https://anchor.fm/s/e838a390/podcast/play/75296715/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159635-44100-1-c77f5d49d53db940.mp3',
       2203, '2020-12-19T21:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1694764530501-992755112c6b9.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296715/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159635-44100-1-c77f5d49d53db940.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'f402930b-d9e4-5a78-aa2d-bf07f38d62ab'::uuid, p.id, 'الوالدية مع سارة خاشقجي', 'العمل والوالدية، اهمية تعاون اصحاب العمل مع الوالدين، العلاقة مع الابناء هي اهم شي، كيف نقدر نتأقلم مع الحياة، اهمية الاستشارات النفسية لدعم الوالدين سارة خاشقجي <b>أم لأربعة اطفال و كاتبة</b> <b>Instagram Blogger</b> للتواصل مع سارة <a href=''https://www.instagram.com/saraekhashoggi/''>Instagram</a> <b>شكرا </b> <b> للتواصل Contact info </b> <b>منال الدباغ Manal Aldabbagh </b> <b>IG </b><a href=''https://www.instagram.com/manal.aldabbagh/''><b>@manal.aldabbagh</b></a> <b>manal@manalaldabbagh.com </b> <a href=''http://www.manalaldabbagh.com''><b>www.manalaldabbagh.com</b></a><b> </b> <b>كتابة محتوى </b> <b>Manal Almutairi</b> <a href=''mailto:manalcreative@outlook.sa''><b>manalcreative@outlook.sa</b></a> <b>تصميم الشعار </b> <a href=''https://www.graphicreatives.com/''><b>GraPhi</b></a><b> </b> <b>التدقيق الصوتي </b> <b> Ahmed Elsaady </b> <a href=''http://arcast.fm/''><b>arcast.fm</b></a> <b> </b>', 'https://anchor.fm/s/e838a390/podcast/play/75296672/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159588-44100-1-11b533be90fc956b.mp3',
       2302, '2020-12-12T21:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1694764497174-f75e1225080db.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296672/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159588-44100-1-11b533be90fc956b.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'bd1e1d29-7d66-5a12-988a-fa7a82eec1cf'::uuid, p.id, 'الوالدية مع بسمة بنت بدر', '<b>حقيقة رحلة الوالدية منذ أول خطوة فيها الخطوة التي تكون أشبه بسباق الماراثون تبدأ بحماس وشغف ريثما تصبح مُنهك بتلك العقبات التي تمر بها ثم ترى نفسك أنك استطعت تجاوزها ! ثم تعود لالتقاط أنفاسك من جديد وتتقدم خطوة خطوة بعد يقينك أن هذا الطريق لا ينتهي لأنه جزء منك من ذاتك وقطعة منك تريد ان توصلها لبر الأمان لتفرح معهم بالفور! </b> <b>هم أبنائك المتباينون في اختلاف قدراتهم وميولهم المختلفون بطريقة تعاملنا معهم ... </b> <b>كيف نمر بهذا السباق وكيف نرى هذه العقبات وكيف نحسن من نظرتنا لهذه الرحلة.. اللطف قد يكون اهم جزء في الوالدية </b> <b>هذا كل ما أخبرتنا عنه الأم بسمة حين شاركت أبنائها الخمسة في تلك الرحلة -رحلة الوالدية-</b> <b>بسمه بنت بدر</b> <b>ام لخمسة ابناء بين سن 17-3</b> مؤسسة مدونة<b> Ya Mama </b> <b>كوتش معتمد من </b> <b>Erickson certified coach </b> <b>Peaceful parent coach </b> <b>.</b> <b>@ya_mama_ksa </b> <b>Www.Yamaamaa.com </b> <b>شكرا </b> <b> للتواصل Contact info </b> <b>منال الدباغ Manal Aldabbagh </b> <b>IG </b><a href=''https://www.instagram.com/manal.aldabbagh/''><b>@manal.aldabbagh</b></a> <b>manal@manalaldabbagh.com </b> <a href=''http://www.manalaldabbagh.com''><b>www.manalaldabbagh.com</b></a><b> </b> <b>كتابة محتوى </b> <b>Manal Almutairi</b> <a href=''mailto:manalcreative@outlook.sa''><b>manalcreative@outlook.sa</b></a> <b>تصميم الشعار </b> <a href=''https://www.graphicreatives.com/''><b>GraPhi</b></a><b> </b> <b>التدقيق الصوتي </b> <b> Ahmed Elsaady </b> <a href=''http://arcast.fm/''><b>arcast.fm</b></a> <b> </b>', 'https://anchor.fm/s/e838a390/podcast/play/75296708/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159624-44100-1-1605c4c424947602.mp3',
       2310, '2020-12-05T21:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1694764457107-7f63ec645308a.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296708/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159624-44100-1-1605c4c424947602.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '96f10a1a-0e7f-510c-8239-40e85923fbc4'::uuid, p.id, 'الوالدية مع نورة القصبي', '<b>لما تكون تجربة الوالدية للأم بمثابة طريق خاص وفرصة (للوعي) بذاتها وبالاخرين والحياة بشكل عام، لأنها تجمع ما بين المشاعر والمعتقدات والتجارب السابقة للوالدين يكتشفوا انفسهم من خلال هالرحلة مثل لما يكتشفوا ابنائهم.</b> <b>لما تكون تجربة الوالدية فرصة لمراجعة الذات والتقصير الذي قد يقع ..</b> <b>ولأننا خلال هالرحلة مانقدر نصدر احكام او نقول لازم هالشي صحيح وراح ننفذه، لأنها ببساطة ممارسة عامة وأسلوب حياة أكثر من كونها معايير معينة ومفاهيم لازم نطبقها !</b> <b>لان هالرحلة هي &quot;سعي&quot; مع انسان مثلنا لديه مشاعر واحاسيس لديه احتياجات، أكيد هالرحلة ستحتوي على الكثير والكثير..</b> <b>كل هذا راح تسمعوه في تجربة الام نورة القصبي ...</b> <b>نورة القصبي </b> <b>أم لريم وإيمان</b> <b>محبة للقراءة </b> <b>وهاوية لكل ما يخص الأمومة والتربية </b> <b>أسست </b><a href=''https://www.instagram.com/dhammah_app/''><b>تطبيق ضمة</b></a><b> </b> <b>منصة تساعد المربيين للبحث عن قصص أطفال وتقييمها والذي جمع بين اهتماماتها التربية والقراءة.</b> <b> شكرا </b> <b> للتواصل Contact info </b> <b>منال الدباغ Manal Aldabbagh </b> <b>IG </b><a href=''https://www.instagram.com/manal.aldabbagh/''><b>@manal.aldabbagh</b></a> <b>manal@manalaldabbagh.com </b> <a href=''http://www.manalaldabbagh.com''><b>www.manalaldabbagh.com</b></a><b> </b> <b>كتابة محتوى </b> <b>Manal Almutairi</b> <a href=''mailto:manalcreative@outlook.sa''><b>manalcreative@outlook.sa</b></a> <b>تصميم الشعار </b> <a href=''https://www.graphicreatives.com/''><b>GraPhi</b></a><b> </b> <b>التدقيق الصوتي </b> <b> Ahmed Elsaady </b> <a href=''http://arcast.fm/''><b>arcast.fm</b></a> <b> </b>', 'https://anchor.fm/s/e838a390/podcast/play/75296702/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159623-44100-1-af7be2a1f1d8b06d.mp3',
       1619, '2020-11-28T21:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1694764411168-732482aa9c241.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296702/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159623-44100-1-af7be2a1f1d8b06d.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '650f15ab-1868-5a19-bff2-f08921b31ddf'::uuid, p.id, 'الوالدية مع هتون الطوخي', '<b>عندما يكون للأم تجربة مختلفة في رحلة الوالدية، تجربة فريدة من نوعها</b> <b> تنقل لنا هتون الأم رسالة من خلال تجربتها ان وجود طفل من الأب يضيف على الاسرة تنوع جميل ويميزها في رحلتها ..</b> <b>ويزيد هذه الرحلة تفرد حين يكون الحب أول محطة تبدأ به .</b> <b>وبعيد عن معايير المجتمع الغير صحية -احياناً - كيف هالرحلة تنجح بوجود أطراف عديدة في المساهمة بالتربية.</b> <b> ولكن بإضافة قيمة العدل والمساواة في ممارسة التربية بين الأبناء يكون للوالدية معنى أسمى.</b> <b>هم ثلاثة أخوه تحدثكم هتون عن أجمل محطات رحلتها في الوالدية معهم .</b> <b>هتون مجدي الطوخي Hatoon Majdi Altoukhi </b> <b>ام عاملة لطفلين و زوجة اب لولدي حمودي، شغوفة بالطبخ و بالذات الطبخ العائلي لما اولادي يوقفوا معايا في المطبخ، تجربتي القاسية في طفولتي و نشأتي خلتني اتمسك ببيتي و اولادي و هما رقم واحد بالنسبالي</b> <a href='' https://instagram.com/cooking.on.the.go?igshid=179zgjwyf19o5''>Instagram</a> <b>شكرا </b> <b> للتواصل Contact info </b> <b>منال الدباغ Manal Aldabbagh </b> <b>IG </b><a href=''https://www.instagram.com/manal.aldabbagh/''><b>@manal.aldabbagh</b></a> <b>manal@manalaldabbagh.com </b> <a href=''http://www.manalaldabbagh.com''><b>www.manalaldabbagh.com</b></a><b> </b> <b>كتابة محتوى </b> <b>Manal Almutairi</b> <a href=''mailto:manalcreative@outlook.sa''><b>manalcreative@outlook.sa</b></a> <b>تصميم الشعار </b> <a href=''https://www.graphicreatives.com/''><b>GraPhi</b></a><b> </b> <b>التدقيق الصوتي </b> <b> Ahmed Elsaady </b> <a href=''http://arcast.fm/''><b>arcast.fm</b></a> <b> </b> <b> </b> <b> </b>', 'https://anchor.fm/s/e838a390/podcast/play/75296710/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159631-44100-1-8d8a3100e163d159.mp3',
       1778, '2020-11-21T21:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1694764375370-05c6713f3d055.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296710/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159631-44100-1-8d8a3100e163d159.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '3b60ba31-553e-59ae-8a42-de495a508481'::uuid, p.id, 'الوالدية: عمار صبان', '<b>عمار صبان، صانع محتوى ترفيهي هادف، كاتب سيناريو، محرك دمى، ممثل أصوات .</b> <b>اصطحبنا الاستاذ عمار في تجربته للوالدية مع أبنائه لدروس كثيرة أهمها، كيف أدوار الأبوة تختلف في كل مرحلة يعيشها الأبناء، فمثلاً في بداية عمر الأبناء يصبح دور الأب هو المانح للامان والحماية، ومن ثم الأب - المعلم-، وفي مرحلة من الوالدية يتغير دور الاب الى (الصديق)، الي ابناءة مهما كبروا يرجعون له في الاستشارة وطلب النصيحة..</b> <b>وخلال هالأدوار كلها يمنح الأب لأبنائه حرية الاختيار لأنها حياتهم ومسؤوليتهم وحدهم، طبعا هذا ما يتعارض مع دور الأب بل واجبه إتجاه أبنائه، لأنه سيبقى الشخص القريب الي موجود بأي وقت الأبناء هم بحاجته.</b> <b>وخلال هالرحلة فيه حاجات كثيرة تجعل صورة الاب جميلة في نظر أبنائه منها ( ثقافة الاعتذار).</b> <b>أحد الجوانب العميقة والمميزة في رحلة الوالدية هي حين تتحول اصوات الوالدين المستمرة الي اتخذوها في ممارسة التربية والتوجيه لابنائهم؛ لموجة داخلي لدى الأبناء يعتمدونه في تقييم أنفسهم بين فعل ما هو صواب وخطأ.</b> <b>وفي النهاية رحلة الوالدية في تربية الأبناء هي بحد ذاتها رحلة لتهذيب النفس للوالدين بصبرهم وتغيير نظرتهم للحياة بطريقة أكثر حُب ايجابية.</b> عمار صبان <a href=''https://www.instagram.com/thirtiwan/''>Instagram</a> <b>شكرا </b> <b> للتواصل Contact info </b> <b>منال الدباغ Manal Aldabbagh </b> <b>IG </b><a href=''https://www.instagram.com/manal.aldabbagh/''><b>@manal.aldabbagh</b></a> <b>manal@manalaldabbagh.com </b> <a href=''http://www.manalaldabbagh.com''><b>www.manalaldabbagh.com</b></a><b> </b> <b>كتابة محتوى </b> <b>Manal Almutairi</b> <a href=''mailto:manalcreative@outlook.sa''><b>manalcreative@outlook.sa</b></a> <b>تصميم الشعار </b> <a href=''https://www.graphicreatives.com/''><b>GraPhi</b></a><b> </b> <b>التدقيق الصوتي </b> <b> Ahmed Elsaady </b> <a href=''http://arcast.fm/''><b>arcast.fm</b></a> <b> </b>', 'https://anchor.fm/s/e838a390/podcast/play/75296678/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159595-44100-1-6e5eac9e90d5c881.mp3',
       2497, '2020-11-14T21:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1694764336682-e2ac2be4f40d8.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296678/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159595-44100-1-6e5eac9e90d5c881.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'e0a5953f-1635-58c2-8c3b-2f821e6f5e36'::uuid, p.id, 'الوالدية: د. هيا زيدان', 'الدكتورة هيا زيدان هي أم وأستاذة جامعية. مهتمة بعلم النفس وصحة المجتمع ، و شغوفة بصحة الأم العقلية والعافية ، وتمكين الأمهات من الازدهار. هيا كأم تقول كيف التجربة الشخصية للوالدية لها دور في تشكيل بقية التجارب في الحياة. نقصد بالتجربة " الواقعية" وفي أرض الميدان والبعيد عن المثالية .. ومن أول يوم في هالتجربة الي الله يهبها كنعمة للأم ولكن؛ قد تكون تكون خايفة أكثر من شعورها بالسعادة . بس كيف هالخوف يجعل الام أكثر اهتمام واطلاع وحذر؟ .. بالتأكيد ان الشعور الفطري للانثى في الامومة يساعدها في خوض هذه التجربة ومن زاوية اخرى من هالتجربة، كيف الاخرين يصدرون الاحكام من خلال موقف لحظي بين الوالدين وابنائهم. الخطأ مش دايماً على الوالدين الاحرى مافيه شي خطأ وصحيح في تجربة الوالدية هي رحلة بتكون أجمل لو ما نصدر الأحكام. وعشان كذا حلو ان الوالدين يعيشوا هالتجربة بدون لوم وجلد الذات .. وايضا يقدر الوالدين يصنعون لهم مصفوفة اولويات خاصة فيهم وتتناسب مع ظروفهم وطبيعتهم في تجربة الوالدية مع ابنائهم . لكن انتبة! الوالدية تجربة لا تستطيع تكوين صورة ذهنية متكاملة عنها إلا بعد الدخول في هالتجربة وخوضها في أرض الواقع فلا تستعجل في وضع اهداف مثل ايش بتسوي وايش الي مراح تسوية، خوض هالتجربة بحُب ! للتواصل Contact info منال الدباغ Manal Aldabbagh IG manal@manalaldabbagh.com كتابة محتوى Manal Almutairi تصميم الشعار التدقيق الصوتي Ahmed Elsaady', 'https://anchor.fm/s/e838a390/podcast/play/75296686/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159602-44100-1-cb1de92900cf83fd.mp3',
       2116, '2020-11-07T21:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1694764306659-9f3dea8e5e3dd.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296686/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159602-44100-1-cb1de92900cf83fd.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'bf61e229-bde7-5789-bb09-4a908b165da0'::uuid, p.id, 'الوالدية: فائز مليباري', '<b>الاب فايز…….. والد لعبادة وملك..</b> <b>رحلة فايز مع الوالدية وكيف أنها بالنسبة له بدأت من أول يوم في ولادة أول طفل.</b> <b>دور &quot;الاب&quot; في الوالدية لايقتصر على الماديات فقط، هي أعمق من كذا والأجمل كيف الاب يستمتع مع طفلة حتى لحظاته الحميمية</b> <b>وبكذا تكون رابطة الاب مع ابنائه ليست رابطة بيولوجية فقط..</b> <b>باستطاعة الأب أن يجمع في الوالدية بين الهيبة والاحترام من قبل أبنائه له وبين عيش التفاصيل الصغيرة والبسيطة معهم..</b> <b>هالتفاصيل الي ممكن احنا ننقلها من تربية آباءَنا لنا الى ابنائنا لكن بشكل جديد يناسب زمانُهم الحاضر.</b> <b>الأب في رحلة الوالدية عوناً لأبنائه أكثر من محاسب.</b> <b>عندما يمر أحد الأبناء بظرف صحي نقدر نحول هالذكريات الى شي جميل اكثر من كونه شيء مؤلم لهم..</b> <b>الأبناء تختلف ميولهم لأحد الوالدين بحسب تغيراتهم البيولوجية ولازم نعطيهم حرية الاختيار..</b> <b>مع اختلاف الزمن قد يختلف تربية البنت عن الولد، وليست طبقاً لما تعلمة الوالدين من أسرهم سابقاً.</b> <b>الوالدية ليست &quot;خطة مكتوبة&quot; هي تجارب فيها الصح والخطأ ولكن احنا علينا أن نُسَلم إلى أن هالرحلة فيها تسخير وتوفيق من الله.</b> <b>في وقتنا الحاضر .. التعليم عن بعد هو أكبر تحدي في رحلة الوالدية</b> للتواصل مع فائز مليباري <a href=''https://www.instagram.com/dentographer/''>Instagram</a> <b>شكرا</b> <b>للتواصل Contact info</b> <b>منال الدباغ Manal Aldabb</b>', 'https://anchor.fm/s/e838a390/podcast/play/75296719/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159636-44100-1-a374c9400479c2f0.mp3',
       2033, '2020-10-31T21:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1694764260813-52a543f2db977.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296719/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159636-44100-1-a374c9400479c2f0.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '72955f04-ab41-525b-af7f-c52133250cd3'::uuid, p.id, 'الوالدية: د.رنا باناجة', '<p dir=''rtl''><b>د. رنا باناجة، معالجة اسرية حاصلة على الدكتوراه وتعمل في المجال الاكاديمي </b> <p dir=''rtl''><b>سألنا الدكتورة رنا ايش الوالدية بالنسبة لك فأعطتنا بحر من خبرتها كأم لثلاث أبناء أنجبت الطفل الأخير وهي تدرس الدكتوراه، ومابين الغربة والتربية ثم العودة للوطن كانت هناك قصة…</b> <ul dir=''rtl''><li><b>كيف الصورة الذهنية السابقة عن الوالدية الي عند رنا تغيرت أثناء خوضها التجربة بالواقع..</b></li><li><b>في كتب قرأناها عن الوالدية، وفي نصائح كثير سمعناها من غيرنا لكن والاهم؛ هل هي فعلاً تناسب الجميع في ممارسة الوالدية</b></li><li><b>ايش هي السعادة الجوهرية في رحلة والوالدية، ماهي الصفحة البيضاء الي استخدمتها رنا في ممارستها للوالدية مع ابنائها..</b></li></ul><p dir=''rtl''><b>عنصر الفكاهة والمرح قد يكون أجمل شيء في ممارسة الوالدية.</b> <p dir=''rtl''> <b> للتواصل مع د.رنا باناجة </b><a href=''https://www.instagram.com/dr.ranabanaja''>https://www.instagram.com/dr.ranabanaja</a> <p dir=''rtl''><b> للتواصل Contact info </b> <p dir=''rtl''><b>منال الدباغ Manal Aldabbagh </b> <b>IG </b><a href=''https://www.instagram.com/manal.aldabbagh/''><b>@manal.aldabbagh</b></a> <b>manal@manalaldabbagh.com </b> <a href=''http://www.manalaldabbagh.com/''><b>www.manalaldabbagh.com</b></a><b> </b> <p dir=''rtl''><b>كتابة محتوى </b> <p dir=''rtl''><b>منال المطيري </b> <b> </b> <p dir=''rtl''><b>تصميم الشعار </b> <a href=''https://www.graphicreatives.com/''><b>GraPhi</b></a><b> </b> <p dir=''rtl''><b>التدقيق الصوتي </b> <b> Ahmed Elsaady </b> <a href=''http://arcast.fm/''><b>arcast.fm</b></a> <b> </b>', 'https://anchor.fm/s/e838a390/podcast/play/75296693/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159604-44100-1-0b5069a770a67465.mp3',
       2378, '2020-10-24T21:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/38860260-1694764193022-1ab413748a90c.jpg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296693/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159604-44100-1-0b5069a770a67465.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'd21e7656-4665-529c-8f3c-e785bfaa2845'::uuid, p.id, 'الوالدية: منال الدباغ', '<b>هدف هذه المقدمة من سلسلة الوالدية في اني اخذكم معي أنا منال الدباغ وقبل مشاركة ضيوفنا بتجاربهم في الحلقات القادمة من خلال تجربتي الخاصة في الوالدية كأم لطفلين ومربية مريت بتجارب حلوة استمتعت فيها وعقبات تعلمت منها في التربية، منها تكتشفون قد إيش إحنا كمربين نشترك في نقاط عديدة اتجاهاتنا ومخاوفنا وطريقتنا ومعتقداتنا فيما يخص هالموضوع، لكن المهم في بودكاست الوالدية إننا نسلط الضوء على هذا الموضوع من تعاريف وجهات نظر مختلفة له و ان شاء الله قد يفتح لنا افاق جديدة تجاه الوالدية. أتمنى لكم تستمتعون بهذه الرحلة مثل ما أنا والضيوف استمتعنا. </b> <b> </b>', 'https://anchor.fm/s/e838a390/podcast/play/75296658/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159579-44100-1-b4313493f66bd41b.mp3',
       977, '2020-10-17T21:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/59c69cffcfb30d76.jpeg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296658/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159579-44100-1-b4313493f66bd41b.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '65ce9ec5-e534-507f-8c9a-d1061e5fd297'::uuid, p.id, 'د.ود قطان عن طيف العافية والمرض', 'طيف العافية و المرض، العلاج النفسي و دور الطبيب النفسي و الإخصائيين النفسيين، العلاج الجسدي و العلاج النفسي، التمكين (الكوتشين) ، الإجابية المزيفة، اهمية طلب المساعدة من المختص المناسب ، تعريف العافية، التأمل و الإيعاء. د. ود قطان استشارية في الطب النفسي و استاذ مساعد في جامعة الملك عبدالعزيز، متخصصة في الصحة النفسية ، مرخصة في العلاج المعرفي السلوكي والتمكين الشخصي وفي تعليم وتيسير منهج د. برنيه براون The Daring Way. تحب الكتابة و لها إصدار جديد، مجموعة شعرية باللغة الإنجليزية بعنوان So Many Hats or Veils. شكرا Thank you للتواصل Contact info منال الدباغ Manal Aldabbagh IG @manal.aldabbagh manal@manalaldabbagh.com www.manalaldabbagh.com تصميم الشعار <a href=''https://www.graphicreatives.com/''>GraPhi</a> التدقيق الصوتي Sound Editing عبدالله غانم www.<a href=''http://arcast.fm/''>arcast.fm</a> Email: <a href=''mailto:a.ghanem@arcast.fm''>a.ghanem@arcast.fm</a>', 'https://anchor.fm/s/e838a390/podcast/play/75296721/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159638-44100-1-15e1706fc5b6147a.mp3',
       2908, '2020-06-16T15:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/c930e3c3b53202fd.jpeg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296721/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159638-44100-1-15e1706fc5b6147a.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '9bbf8b39-4f38-5491-95c7-230a431ed318'::uuid, p.id, 'د.أضواء خضري عن تأخر الحمل وخطوات العلاج', 'E25 د.أضواء خضري تأخر الحمل، انواعة، متى يعتبر تأخر حمل و يحتاج العلاج، خطوات العلاج و تدرج السلم العلاجي، اهمية ، .وجود الزوجين في خطوات العلاج، دور الداية و بعض الممارسات الخاطئة لبعض الاشخاص، التلقيح الصناعي، تجميد البويضات، علاقة وضع الرحم، وهل فكرة الرحم القلوب صحيحة، بعض الافكار الخاطئة ، لاسباب تأخر الحمل ، حبوب منع الحمل، آهمية الدعم النفسي، دور او تأثير القلق و التوتر على تأخر الحمل و العقم. تحديد جنس المولود. د.أضواء خضري استشارية نساء و ولادة، حاصلة على الزمالة المندية في العقم واطفال انابين و جراحة مناظير عيادة مستشفى شرق جدة Instagram and Twitter @dr_adwaa شكرا Thank you للتواصل Contact info منال الدباغ Manal Aldabbagh IG @manal.aldabbagh manal@manalaldabbagh.com www.manalaldabbagh.com تصميم الشعار <a href=''https://www.graphicreatives.com/''>GraPhi</a> التدقيق الصوتي Sound Editing عبدالله غانم www.<a href=''http://arcast.fm/''>arcast.fm</a> Email: <a href=''mailto:a.ghanem@arcast.fm''>a.ghanem@arcast.fm</a>', 'https://anchor.fm/s/e838a390/podcast/play/75296718/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159627-48000-1-c8a6c72e2e140a47.mp3',
       3575, '2020-05-31T09:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/a0e4b1728d5d0aea.jpeg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296718/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159627-48000-1-c8a6c72e2e140a47.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'd711b2d7-d681-5b5f-bba0-0094c17d07c8'::uuid, p.id, 'خلود العدني عن الصدمات والشعور بالامان', 'تعريف الصدمات (Trauma) الشعور بالأمان، العلاج من الصدمات،انواع الصدمات، الشعور بالأمان خبرة داخلية مختلفة من شخص لاخر ، (developmental trauma) الشعور بعدم الأمان قد يكون غير منطقي، الصدمات في طور النمو أهمية التعبير عن المشاعر و تقبلها، اهمية التواصل الإنساني للشعور , بالأمان. التعامل مع الاطفال و مساعدتهم للتعامل مع (triggers) مشاعرهم ، التعامل مع المحفزات كتب مذكورة في الحلقة <a href=''https://www.amazon.com/Beyond-Behaviors-Compassion-Understand-Behavioral/dp/1683731190''>Beyond Behaviors: Using Brain Science and Compassion to Understand and Solve Children&apos;s Behavioral Challenges</a> <a href=''https://www.amazon.com/Boy-Who-Raised-Psychiatrists-Notebook-What/dp/0465094457/ref=tmm_pap_swatch_0?_encoding=UTF8&amp;qid=1590428741&amp;sr=8-1''>The Boy Who Was Raised as a Dog: And Other Stories from a Child Psychiatrist&apos;s Notebook--What Traumatized Children Can Teach Us About Loss, Love, and Healing</a> <a href=''https://www.amazon.com/Body-Keeps-Score-Healing-Trauma/dp/0670785938/ref=tmm_hrd_swatch_0?_encoding=UTF8&amp;qid=1590428714&amp;sr=8-1''>The Body Keeps the Score: Brain, Mind, and Body in the Healing of Trauma</a> <a href=''https://www.amazon.com/Born-Love-Empathy-Essential-Endangered-ebook/dp/B003D20RRI/ref=sr_1_1?dchild=1&amp;keywords=born+to+love&amp;qid=1590434889&amp;sr=8-1''>Born for Love: Why Empathy Is Essential--and Endangered</a> خلود العدني حاصلة على ماجستر في الإرشاد النفسي و العلاج بالفن، أخصائية علاج صدمات، مؤسسة مركز توازن للإرشاد النفسي، ام لطفلين. مركز توازن <a href=''http://www.tawazonspace.com/index.html''>http://www.tawazonspace.com/index.html</a> <a href=''https://www.instagram.com/tawazonspace/''>Instagram</a> للتواصل مع خلود <a href=''https://www.instagram.com/khoulod.aladani/''>Instagram</a> Email khoulod@tawazonspace.com شكرا Thank you للتواصل Contact info منال الدباغ Manal Aldabbagh IG @manal.aldabbagh manal@manalaldabbagh.com www.manalaldabbagh.com تصميم الشعار <a href=''https://www.graphicreatives.com/''>GraPhi</a> التدقيق الصوتي Sound Editing عبدالله غانم www.<a href=''http://arcast.fm/''>arcast.fm</a> Email: <a href=''mailto:a.ghanem@arcast.fm''>a.ghanem@arcast.fm</a>', 'https://anchor.fm/s/e838a390/podcast/play/75296713/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159621-44100-1-8b8aa5ac3078891d.mp3',
       3267, '2020-05-25T18:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/4a819233c1973526.jpeg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296713/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159621-44100-1-8b8aa5ac3078891d.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '96f90361-91b7-51d0-a0fe-4335b1d7c711'::uuid, p.id, 'د.ياسر الدباغ عن الصحة النفسية', 'في الحلقة الاثر النفسي في ظل جائحة كوفيد 19, الصحة النفسية في ظل رؤية 2030, نظرة المجتمع للصحة النفسية، الوصمة الإجتماعية تجاة الصحة النفسية، االتحليل النفسي: تعريفة و المجهودات لنشرة بصورة اكبر في المملكة، التدليس و التضليل في ممارسات تدعي الحلول للصحة النفسية والأثر السلبي لها، اليوجا والرياضة وعلاقتها بالصحة النفسية، الإيعاء (Mindfulness)، العلاج الدوائي، مدارس العلاج النفسي، علاقة النفس و الجسد العواطف و المشاعر، الوعي بمايحدث داخلنا وخبرتنا الداخلية، EMDR, Epigenetics.(الفوق جينية) عن د.ياسر الداغ إستشاري طب نفسي اطفال ومراهقين، استشاري تخليل نفسي، و المديرالتنفيذي لمركز الابحاث في مستشفى الملك فهدالتخصصي في الدمام تويتر @yasseraddabbagh Blog: doctoraddabbagh.ca شكرا Thank you للتواصل Contact info منال الدباغ Manal Aldabbagh IG @manal.aldabbagh manal@manalaldabbagh.com www.manalaldabbagh.com تصميم الشعار <a href=''https://www.graphicreatives.com/''>GraPhi</a> التدقيق الصوتي Sound Editing عبدالله غانم www.<a href=''http://arcast.fm/''>arcast.fm</a> Email: <a href=''mailto:a.ghanem@arcast.fm''>a.ghanem@arcast.fm</a>', 'https://anchor.fm/s/e838a390/podcast/play/75296720/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159637-44100-1-ff1f87baadeb9475.mp3',
       3336, '2020-05-16T16:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/3070ce60ddbdf4ae.jpeg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296720/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159637-44100-1-ff1f87baadeb9475.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '3c07c293-906e-5679-92e5-54095474830c'::uuid, p.id, 'مع رزانا البنوي عن القلب في القران', 'في الحلقة قلب قران، عن آيات القلب في القران الكريم. حالات القلب في السلام و الحرب، مكانة القلب في حياتنا، اهمية ، التفكر والتدبر في القران، الذكاء القلبي، اهمية القلب في الادارة، القلب يختزن الذاكرة، The Anatomy of Peace: Resolving the Heart of Conflict <a href=''https://www.amazon.com/Anatomy-Peace-Resolving-Heart-Conflict/dp/1626564310''>https://www.amazon.com/Anatomy-Peace-Resolving-Heart-Conflict/dp/1626564310</a> The Heart&apos;s Code: Tapping the Wisdom and Power of Our Heart Energy <a href=''https://www.amazon.com/Hearts-Code-Tapping-Wisdom-Energy/dp/0767900952''>https://www.amazon.com/Hearts-Code-Tapping-Wisdom-Energy/dp/0767900952</a> The Instinct to Heal: Curing Depression, Anxiety and Stress Without Drugs and Without Talk Therapy <a href=''https://www.amazon.com/Instinct-Heal-Depression-Anxiety-Without/dp/1594861587''>https://www.amazon.com/Instinct-Heal-Depression-Anxiety-Without/dp/1594861587</a> Margret Wheatley <a href=''https://margaretwheatley.com/''>https://margaretwheatley.com/</a> Green Deen: What Islam Teaches about Protecting the Planet <a href=''https://www.amazon.com/Green-Deen-Teaches-Protecting-Planet-ebook/dp/B00F9FMYDM/ref=sr_1_1?dchild=1&amp;keywords=Green+Deen&amp;qid=1589027982&amp;s=books&amp;sr=1-1''>https://www.amazon.com/Green-Deen-Teaches-Protecting-Planet-ebook/dp/B00F9FMYDM/ref=sr_1_1?dchild=1&amp;keywords=Green+Deen&amp;qid=1589027982&amp;s=books&amp;sr=1-1</a> Philip Shepherd <a href=''https://philipshepherd.com/''>https://philipshepherd.com/</a> عن رزانا البنوي متخصصة في التطوير القيادي و علم النفس مؤسسة حساب و مشروع قلب قران @qlbquran @rozanaalbanawi شكرا Thank you للتواصل Contact info منال الدباغ Manal Aldabbagh IG @manal.aldabbagh manal@manalaldabbagh.com www.manalaldabbagh.com تصميم الشعار <a href=''https://www.graphicreatives.com/''>GraPhi</a> التدقيق الصوتي Sound Editing عبدالله غانم www.<a href=''http://arcast.fm/''>arcast.fm</a> Email: <a href=''mailto:a.ghanem@arcast.fm''>a.ghanem@arcast.fm</a>', 'https://anchor.fm/s/e838a390/podcast/play/75296667/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159578-44100-1-45c67c652799ee23.mp3',
       2676, '2020-05-09T13:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/ba5db177a1e65648.jpeg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296667/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159578-44100-1-45c67c652799ee23.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'a2e224e5-8056-586a-8f0c-6379d481b4ed'::uuid, p.id, 'زهرة النفيلي عن السلام الداخلي', 'في الحلقة ما هو السلام الداخلي، بعض الافكار المغلوطة، بعض الطرق الموصلة للسلام الداخلي و اهمية الممارسة, ماهي القيم و علاقتها بالسلام الداخلي، اهمية و دور التنفس مصادر مذكورة في الحلقة The Happiness Trap <a href=''https://www.amazon.com/Happiness-Trap-Struggling-Start-Living/dp/1590305841''>https://www.amazon.com/Happiness-Trap-Struggling-Start-Living/dp/1590305841</a> عن زهرة النفيلي أخصائية علم نفس أرشادي أسري زواجي. ماجستير في علم النفس الإرشادي للاسرة و الزوجين من الولايات المتحدة الامريكية. اخصائية معتمدة من الجمعية الامريكية للمعالجين الزوجيين والاسرية AAMFT شكرا Thank you للتواصل Contact info منال الدباغ Manal Aldabbagh IG @manal.aldabbagh manal@manalaldabbagh.com www.manalaldabbagh.com تصميم الشعار <a href=''https://www.graphicreatives.com/''>GraPhi</a> التدقيق الصوتي Sound Editing عبدالله غانم www.<a href=''http://arcast.fm/''>arcast.fm</a> Email: <a href=''mailto:a.ghanem@arcast.fm''>a.ghanem@arcast.fm</a>', 'https://anchor.fm/s/e838a390/podcast/play/75296684/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159608-44100-1-e9eebcca297b9e49.mp3',
       1947, '2020-05-03T08:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/b40da27b9dc3c6ef.jpeg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296684/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159608-44100-1-e9eebcca297b9e49.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'dc1619ad-94b9-5d5a-b8f0-49cff0a998df'::uuid, p.id, 'مع ندى العادل عن التيقظ الذهني', 'ندى العادل عن التيقظ الذهني ، رحلة ندى مع اليوجا و التيقظ الذهني ، ماهو التيقظ الذهني؟ الفرق بين التيقظ الذهني و التأمل، برنامج اليقظة الذهنية لتخفيف الضغوط، اهمية الممارسة لتحقيق , مسؤلية الفرد في التأكد من المختص ، متى ينصح بالبرنامج ، الاهداف مصادر و مراجع كتاب اليقظة الذهنية ترجمة: د.سامي العرجان و أ. فاطمة الشيخي Full Catastrophe Living <a href=''https://www.amazon.com/Full-Catastrophe-Living-Revised-Illness/dp/0345536932''>https://www.amazon.com/Full-Catastrophe-Living-Revised-Illness/dp/0345536932</a> ندى ساعية في عالم اليوغا والتيقظ الذهني. اليوغا هي شغفها حيث لا يوجد فيها وضعية مثالية، وليس لها نهاية. تؤمن ندى بأنه على الفرد إيجاد السلام في داخله وفي جسمه الذهني. قررت أن تأخذ هده الرحلة في الهند حيث تدربت هناك لمدة ٢٠٠ ساعة لتحصل على شهادة تعليم الهاتا يوغا عام ٢٠١٧، وأصبحت بذلك مدربة يوغا معتمدة.و معلمة معتمدة في اليقظة الذهنية حيث تقدم برنامج اليقظة الذهنية للتخفيف من الضغوط ٨ اسابيع . .بالنسبة لها التنفس هو دائماً الحل. وهي الآن في رحلة مليئة بالتركيز الذهني والعمل الجسدي. شكرا Thank you للتواصل Contact info منال الدباغ Manal Aldabbagh IG @manal.aldabbagh manal@manalaldabbagh.com www.manalaldabbagh.com تصميم الشعار <a href=''https://www.graphicreatives.com/''>GraPhi</a> التدقيق الصوتي Sound Editing عبدالله غانم www.<a href=''http://arcast.fm/''>arcast.fm</a> Email: <a href=''mailto:a.ghanem@arcast.fm''>a.ghanem@arcast.fm</a>', 'https://anchor.fm/s/e838a390/podcast/play/75296699/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159609-44100-1-54d94f85ee0b85c7.mp3',
       2626, '2020-04-27T12:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/215a650a13175b16.jpeg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296699/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159609-44100-1-54d94f85ee0b85c7.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'd72acfca-e441-5b34-b7e5-a501387989ed'::uuid, p.id, 'Mark & Daniela on The Embodiment Conference', 'In the episode: COVID Calm Clinics, how the embodiment conference start, the vision driving the conference, the embodiment circles online, the importance of relationships and connections, social entrepreneurship, ethics of marketing, applying to be a speaker at the conference, value-driven work, do what you love. About Daniela Welzel Daniela organized the Embodiment Conference in 2018 and was involved in several online conferences, summits, and online courses in the organizational team. Currently, she is the conference manager for TEC2020 and the course manager of the Embodied Facilitator Course. She teaches workshops and courses on embodied self-defense, mindfulness, and offers individual coaching. About Mark Walsh Mark Walsh has dedicated his life to embodied learning. He founded the <a href=''http://embodiedfacilitator.com/''>Embodied Facilitator Course</a> (EFC), <a href=''https://www.embodiedyogaprinciples.com/''>Embodied Yoga Principles</a> (EYP), and Europe’s first embodied business training company, <a href=''http://www.integrationtraining.co.uk/''>Integration Training</a>. More recently, he founded <a href=''https://embodiedfacilitator.com/the-embodiment-podcast/''>The Embodiment Podcast</a>, and in 2018, launched the ground-breaking <a href=''https://embodiedfacilitator.com/embodiment-conference-2020/''>Embodiment Conference</a>, The Embodiment Conference 2020 <a href=''https://theembodimentconference.org/''>https://theembodimentconference.org/</a> The Embodiment Circle Online <a href=''https://embodimentcircle.com/''>https://embodimentcircle.com/</a> Embodied Facilitator Course <a href=''https://embodiedfacilitator.com/''>https://embodiedfacilitator.com/</a> Foundation of Embodiment for Facilitators <a href=''https://embodiedfacilitator.com/fec/''>https://embodiedfacilitator.com/fec/</a> Books Resources The Embodiment Book <a href=''https://www.theembodimentbook.com/about-mark/''>https://www.theembodimentbook.com/about-mark/</a> Centering: why mindfulness alone isn&apos;t enough (Get for Free when you register for the Embodiment Conference) <a href=''https://embodiedfacilitator.com/product/centring-why-mindfulness-alone-isnt-enough-e-book/''>https://embodiedfacilitator.com/product/centring-why-mindfulness-alone-isnt-enough-e-book/</a> شكرا Thank you للتواصل Contact info منال الدباغ Manal Aldabbagh IG @manal.aldabbagh manal@manalaldabbagh.com www.manalaldabbagh.com تصميم الشعار <a href=''https://www.graphicreatives.com/''>GraPhi</a> التدقيق الصوتي Sound Editing عبدالله غانم www.<a href=''http://arcast.fm/''>arcast.fm</a> Email: <a href=''mailto:a.ghanem@arcast.fm''>a.ghanem@arcast.fm</a>', 'https://anchor.fm/s/e838a390/podcast/play/75296709/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159617-44100-1-52a20ea734d62819.mp3',
       2958, '2020-04-22T10:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/1041647edfcb1839.jpeg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296709/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159617-44100-1-52a20ea734d62819.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'e2119295-1c97-51ab-afb5-ba5707b4c17a'::uuid, p.id, 'with David Berceli on TRE and our Nervous System', 'TRE and the Nervous System In the episode: What is TRE (Tension and trauma release exercises) How to restore safety, the importance of relationship, our collective nervous system, downregulating in the time of COVID19, how we are dealing with our nervous system, the role of the body in healing. About Dr. David Berceli David Berceli, Ph.D., is an international expert in the areas of trauma intervention and conflict resolution. He is the creator of Tension &amp; Trauma Releasing Exercises (TRE). This revolutionary technique is designed to help release the deep tension created in the body during a traumatic experience or through chronic stress. For more info <a href=''https://traumaprevention.com/''>https://traumaprevention.com/</a> Online TRE Sessions <a href=''https://traumaprevention.com/event/categories/online-tre-sessions/''>https://traumaprevention.com/event/categories/online-tre-sessions/</a> TRE on YouTube <a href=''https://www.youtube.com/channel/UCY0BSkFcY0DqIcRRQiJKyUg/videos''>https://www.youtube.com/channel/UCY0BSkFcY0DqIcRRQiJKyUg/videos</a> شكرا Thank you للتواصل Contact info منال الدباغ Manal Aldabbagh IG @manal.aldabbagh manal@manalaldabbagh.com www.manalaldabbagh.com تصميم الشعار <a href=''https://www.graphicreatives.com/''>GraPhi</a> التدقيق الصوتي Sound Editing عبدالله غانم www.<a href=''http://arcast.fm/''>arcast.fm</a> Email: <a href=''mailto:a.ghanem@arcast.fm''>a.ghanem@arcast.fm</a>', 'https://anchor.fm/s/e838a390/podcast/play/75296711/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159616-44100-1-303b0037b8850c53.mp3',
       3259, '2020-04-16T08:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/763e27ed0b177ec5.jpeg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296711/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159616-44100-1-303b0037b8850c53.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '112add05-4041-55ff-a26b-2d0ba2a1bfba'::uuid, p.id, 'with Rachel Blackman on Creativity and Self Care', 'In the episode What is recoursing? The importance of taking care of our nervous system. The role of creativity in the time of crisis. Resting is a necessity, not a luxury. Having a circle of support. Dare not to do something perfectly. Rachel Blackman Somatic and creativity Educator, Coach, and Mentor. Senior teacher at the Embodiment Facilitator Course and The Somatic School. Feldenkrais practitioner in training. Artist, actor Theater maker. Artistic Director of Still Point Theater. Contact Rachel <a href=''https://www.vibrantbody.co.uk/?fbclid=IwAR2eCgHeDV4aGUqvUI9FC-pTJihUJnfHtWa_HWr-kxC2UcHVt71OlHbVHB8#/''>Website</a> <a href=''https://www.vibrantbody.co.uk/store/p32/feldiathome.html#/''>Feldenkrais at home - online Awareness Through Movement Classes </a> <a href=''https://www.vibrantbody.co.uk/resources.html#/''>Resources</a> A somatic meditation for bringing the self to quiet: <a href=''https://www.vibrantbody.co.uk/store/p5/somameditation1darkness.html#/''>https://www.vibrantbody.co.uk/store/p5/somameditation1darkness.html#/</a> Use the Coupon DARK! at check out to get it free شكرا Thank you للتواصل Contact info منال الدباغ Manal Aldabbagh IG @manal.aldabbagh manal@manalaldabbagh.com www.manalaldabbagh.com تصميم الشعار <a href=''https://www.graphicreatives.com/''>GraPhi</a> التدقيق الصوتي Sound Editing عبدالله غانم www.<a href=''http://arcast.fm/''>arcast.fm</a> Email: <a href=''mailto:a.ghanem@arcast.fm''>a.ghanem@arcast.fm</a>', 'https://anchor.fm/s/e838a390/podcast/play/75296703/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159613-44100-1-3e051bd7b005f218.mp3',
       2789, '2020-04-12T19:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/f3b0bf461e15fe39.jpeg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296703/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159613-44100-1-3e051bd7b005f218.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '72bca371-7234-53d8-874c-b46f3436d28c'::uuid, p.id, 'with Philip Shepherd on Radical Wholeness', 'E16 Philip Shepherd Radical Wholeness In the episode Reuniting the thinking of the brain with the deep, present, and calm intelligence of the body. Gentleness and beauty. The hero vs. the Tyrant. Surrendering and sensitivity to what is. Free Audio Exercise <a href=''https://philipshepherd.com/''>https://philipshepherd.com/</a> The Embodiment Manifesto <a href=''https://philipshepherd.com/manifesto/''>https://philipshepherd.com/manifesto/</a> About Philip Shepherd Philip Shepherd is recognized as an international authority on embodiment. His unique techniques have been developed to transform our disconnected experience of self and world, and are based on the vision articulated in his celebrated books, <a href=''https://philipshepherd.com/book/''><em>New Self, New World </em></a>(2010) and <a href=''https://philipshepherd.com/radical-wholeness-2/''><em>Radical Wholeness</em></a> (Nov 2017)<em>.</em> He developed the practices of TEPP (The Embodied Presence Process) Connect with Philip <a href=''https://philipshepherd.com/''>https://philipshepherd.com/</a> Instagram <a href=''https://www.instagram.com/philipshepherd/''>https://www.instagram.com/philipshepherd/</a> YouTube <a href=''https://www.youtube.com/channel/UC4Y1JwpGhFJvU0kp8V26RkA''>https://www.youtube.com/channel/UC4Y1JwpGhFJvU0kp8V26RkA</a> شكرا للتواصل Contact info منال الدباغ Manal Aldabbagh IG @manal.aldabbagh manal@manalaldabbagh.com <a href=''http://www.manalaldabbagh.com ''>www.manalaldabbagh.com </a> تصميم الشعار <a href=''https://www.graphicreatives.com/''>GraPhi</a> التدقيق الصوتي Sound Editing عبدالله غانم www.<a href=''http://arcast.fm/''>arcast.fm</a> Email: <a href=''mailto:a.ghanem@arcast.fm''>a.ghanem@arcast.fm</a>', 'https://anchor.fm/s/e838a390/podcast/play/75296722/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159634-44100-1-dc572b946203381f.mp3',
       3097, '2020-04-08T21:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/74b3dffe2553d9c4.jpeg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296722/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159634-44100-1-dc572b946203381f.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'acc3d191-4516-554e-bc67-83569df3254e'::uuid, p.id, 'كيف حالكم ؟', 'اخبار البودكاست و الحلقات المقبلة والسبب انهه بتكون فيه حلقات باللغة الإنجليزية اكتر. فرص للتواصل مع الآخرين The Embodiment Circle <a href=''https://embodimentcircle.com/embodiment-circle-online/''>https://embodimentcircle.com/embodiment-circle-online/</a> Women&apos;s Circle <a href=''https://bit.ly/dropinclasses''>https://bit.ly/womenscirclesaudi</a> Open Classes with Manal <a href=''https://bit.ly/dropinclasses''>https://bit.ly/dropinclasses</a> شكرا للتواصل Contact info منال الدباغ Manal Aldabbagh IG @manal.aldabbagh manal@manalaldabbagh.com www.manalaldabbagh.com', 'https://anchor.fm/s/e838a390/podcast/play/75296698/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159625-44100-1-3a72d75a7ef4d00a.mp3',
       936, '2020-04-07T13:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/70cb4ff228390c09.jpeg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296698/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159625-44100-1-3a72d75a7ef4d00a.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '6e07d131-5323-5939-b3e2-67e7439fa0bd'::uuid, p.id, 'مع أيمن عن اليوجا أسلوب حياة', 'E15 مع ايمن موضوع الحلقة : اليوجا اسلوب حياة في الحلقة: كيف اليوجا تكون نمط و اسلوب حياة، ممارس اليوجا لا ينحصر في شكل او عمل معين. حصر الناس بنمط معين حسب شغلهم. من نحن يعتمد على ما نمارسة، الوعي بما نمارسة كتب مذكورة في الحلقة Celestine Prophecy, An Adventure <a href=''https://www.amazon.com/Celestine-The-Prophecy-An-Adventure/dp/B00292HMTE/ref=sr_1_2?crid=76L7I4NPA4GE&amp;dchild=1&amp;keywords=celestine+prophecy&amp;qid=1585917327&amp;s=books&amp;sprefix=cele%2Caudible%2C1194&amp;sr=1-2''>https://www.amazon.com/Celestine-The-Prophecy-An-Adventure/dp/B00292HMTE/ref=sr_1_2?crid=76L7I4NPA4GE&amp;dchild=1&amp;keywords=celestine+prophecy&amp;qid=1585917327&amp;s=books&amp;sprefix=cele%2Caudible%2C1194&amp;sr=1-2</a> عن أيمن مدرب مدربين يوجا سعودي معتمد للتواصل @ayman.yoga شكرا للتواصل Contact info منال الدباغ Manal Aldabbagh IG @manal.aldabbagh manal@manalaldabbagh.com www.manalaldabbagh.com تصميم الشعار <a href=''https://www.graphicreatives.com/''>GraPhi</a> التدقيق الصوتي Sound Editing عبدالله غانم www.<a href=''http://arcast.fm/''>arcast.fm</a> Email: <a href=''mailto:a.ghanem@arcast.fm''>a.ghanem@arcast.fm</a>', 'https://anchor.fm/s/e838a390/podcast/play/75296705/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159615-44100-1-6e7a793a4196e217.mp3',
       2999, '2020-04-04T21:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/02e79a5db3086b43.jpeg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296705/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159615-44100-1-6e7a793a4196e217.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '013931a9-44da-5f93-830c-6362743fe08a'::uuid, p.id, 'Paul Linden on Being in Movement', 'E14 Paul Linden Episode topic: Being In Movement. In the episode: Centering, being kind. Love and power. Being open. Smallfying. Recourse: Being In Movement <a href=''https://www.being-in-movement.com/''>https://www.being-in-movement.com/</a> Paul on The Embodiment Podcast <a href=''https://www.youtube.com/watch?v=3mGSkQZgOGU&amp;t=2s''>https://www.youtube.com/watch?v=3mGSkQZgOGU&amp;t=2s</a> Paul Linden Coaching <a href=''https://www.youtube.com/watch?v=cDGqgiTKd0s''>https://www.youtube.com/watch?v=cDGqgiTKd0s</a> Online Training <a href=''https://embodiedfacilitator.com/product/paul-lindens-being-in-movement-mindbody-training/''>https://embodiedfacilitator.com/product/paul-lindens-being-in-movement-mindbody-training/</a> About Paul Linden Specialist in body and movement awareness education. His work focuses on the interplay between self-exploration and effective action. Paul received his B.A. in Philosophy from Reed College and his Ph.D. in Physical Education from Ohio State University. He is an instructor of the Feldenkrais Method® of body awareness education. شكرا للتواصل Contact info منال الدباغ Manal Aldabbagh IG @manal.aldabbagh manal@manalaldabbagh.com <a href=''http://www.manalaldabbagh.com ''>www.manalaldabbagh.com</a> تصميم الشعار Logo Design <a href=''https://www.graphicreatives.com/''>GraPhi</a> التدقيق الصوتي Sound Editing عبدالله غانم www.<a href=''http://arcast.fm/''>arcast.fm</a> Email: <a href=''mailto:a.ghanem@arcast.fm''>a.ghanem@arcast.fm</a>', 'https://anchor.fm/s/e838a390/podcast/play/75296701/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159599-44100-1-3f2a9e21bd1ffe1b.mp3',
       3450, '2020-03-26T21:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/30cb43967876cc01.jpeg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296701/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159599-44100-1-3f2a9e21bd1ffe1b.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'eef8f591-0f98-5fbc-a928-0624a2aabfd1'::uuid, p.id, 'with Helen Terry on Nia Technique and Ease', 'E13 Helen Terry Episode Topic: Nia Technique and Ease In the Episode: Nia technique, an embodiment practice. Sensations are the language of the body. How to choose being with ease. Traveling and how to deal with jetlag. Sensing feet to self regulate. Soma Ranch Resources: <a href=''https://nianow.com/''>Nia Technique </a> <a href=''https://www.niatv.fit/''>Nia TV </a> About Helen Terry <a href=''https://nianow.com/helen-terry''>Helen on Nia Now </a> <a href=''http://www.somaranch.com/''>Soma Ranch </a> <a href=''https://www.youtube.com/user/somaranch''>Helen on YouTube </a> Connect with Helen Email helen@somaranch.com Instegram @somarach شكرا للتواصل Contact info منال الدباغ Manal Aldabbagh IG @manal.aldabbagh manal@manalaldabbagh.com <a href=''http://www.manalaldabbagh.com ''>www.manalaldabbagh.com</a> تصميم الشعار Logo Design <a href=''https://www.graphicreatives.com/''>GraPhi</a> التدقيق الصوتي Sound Editing عبدالله غانم www.<a href=''http://arcast.fm/''>arcast.fm</a> Email: <a href=''mailto:a.ghanem@arcast.fm''>a.ghanem@arcast.fm</a>', 'https://anchor.fm/s/e838a390/podcast/play/75296679/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159591-44100-1-60f6500083eecb0c.mp3',
       3567, '2020-03-21T21:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/670212b2819faab3.jpeg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296679/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159591-44100-1-60f6500083eecb0c.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '8994852d-583d-5956-900d-174e6832b786'::uuid, p.id, 'مع ريم فلبي عن رعاية الذات و الطبيعة', 'E12 مع ريم فلبي عن رعاية الذات والطبيعة موضوع الحلقة اهمية رعاية الذات حتى نستطيع ان نعطي و نقوم بدورنا تجاه الآخرين في الحلقة كيف اعرف ايش يملي كوبي؟ رعاية الذات كأسلوب حياة وليس رفاهية، الطبيعة و كيف اصغر الأمور تعمل فرق كبير، كيف ما نحتاج اشياء كتير حتى نكون سعيدين، كيف كل شخص مختلف و حتى احنا نختلف من وقت آخر و اهمية انه نعرف ايش اللي يفيدنا الآن. مذكور في الحلقة كتب <a href=''https://www.amazon.com/Life-What-You-Make-Fulfillment/dp/0307464725/ref=sr_1_1?dchild=1&amp;keywords=life+is+what+you+make+it&amp;qid=1584098799&amp;sr=8-1''>Life Is What You Make It: Find Your Own Path to Fulfillment </a> <a href=''https://www.amazon.com/Gifts-Imperfection-Think-Supposed-Embrace/dp/159285849X/ref=sr_1_1_sspa?crid=6J6AF7T30B0H&amp;dchild=1&amp;keywords=the+gifts+of+imperfection&amp;qid=1584098734&amp;sprefix=the+gifts+of+im%2Caps%2C273&amp;sr=8-1-spons&amp;psc=1&amp;spLa=ZW5jcnlwdGVkUXVhbGlmaWVyPUEzQUNTMURGU1BDS0JLJmVuY3J5cHRlZElkPUEwNDE2OTk1MUY5UzYzTEw3OU9UNSZlbmNyeXB0ZWRBZElkPUEwNTgzMDQxMU1QTkQ1SE1VTlIyVCZ3aWRnZXROYW1lPXNwX2F0ZiZhY3Rpb249Y2xpY2tSZWRpcmVjdCZkb05vdExvZ0NsaWNrPXRydWU=''>The Gifts of Imperfection: Let Go of Who You Think You&apos;re Supposed to Be and Embrace Who You Are</a> <a href=''https://www.amazon.com/Untethered-Soul-Journey-Beyond-Yourself/dp/1572245379/ref=sr_1_3?dchild=1&amp;keywords=the+untethered+soul&amp;qid=1584179055&amp;sr=8-3''>The Untethered Soul: The Journey Beyond Yourself</a> ضيفة الحلقة ريم فلبي امرأة سعودية لديها اولويات تحرص على جعلها نمط حياة، محبة جدا للطبيعة والإكتشاف و تعلم مهارات جديدة. أم لطفلين و حريصة على ان تعطي نفسها وعائلتها الصغيرة تجارب و فرص لإكتشاف العالم شكرا للتواصل Contact info منال الدباغ Manal Aldabbagh IG @manal.aldabbagh manal@manalaldabbagh.com <a href=''http://www.manalaldabbagh.com ''>www.manalaldabbagh.com</a> تصميم الشعار Logo Design <a href=''https://www.graphicreatives.com/''>GraPhi</a> التدقيق الصوتي Sound Editing عبدالله غانم www.<a href=''http://arcast.fm/''>arcast.fm</a> Email: <a href=''mailto:a.ghanem@arcast.fm''>a.ghanem@arcast.fm</a>', 'https://anchor.fm/s/e838a390/podcast/play/75296712/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159618-44100-1-a5f196dc57d5855b.mp3',
       3078, '2020-03-14T21:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/3974e00181273d6f.jpeg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296712/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159618-44100-1-a5f196dc57d5855b.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '8362ebba-b9e8-5aac-89a2-d2526df8fa5d'::uuid, p.id, 'مع د.روان قاري عن الصحة الجنسية عند النساء', 'الصحة الجنسيه عند النساء مع د.روان قاري موضوع الحلقة الصحة الجنسية عند النساء، اهمية الوعي الجنسي، بعض المشاكل اللي تواجهها بعض النساء.، الفتور الجنسي التشنج المهبلي اللاإرادي، :مراجع في الحلقة كتاب التغلب التام على التشنج المهبلي <a href=''https://www.amazon.com/Completely-Overcome-Vaginismus-Book-Set/dp/0973572809/ref=sr_1_1?crid=QZK49M2RMZ80&amp;keywords=completely+overcome+vaginismus&amp;qid=1583568387&amp;sprefix=completely+overcome%2Caps%2C405&amp;sr=8-1''>Completely Overcome Vaginismus </a> <a href=''https://www.amazon.com/When-Sex-Hurts-Womans-Banishing/dp/0738213985/ref=sr_1_1?keywords=when+sex+hurts&amp;qid=1583568418&amp;sr=8-1''>When Sex Hurts </a> <a href=''https://www.amazon.com/Becoming-Orgasmic-Sexual-Personal-Program/dp/0671761773/ref=sr_1_1?crid=2QOUDK6D6J0H6&amp;keywords=becoming+organsmic&amp;qid=1583568445&amp;sprefix=becoming+orgas%2Caps%2C430&amp;sr=8-1''>Becoming Orgasmic</a> <a href=''https://www.amazon.com/Love-Female-Orgasm-Extraordinary-Guide/dp/1569242763/ref=sr_1_1?keywords=i+love+female+orgasm&amp;qid=1583568475&amp;sr=8-1''> I Love Female Orgasm</a> :ضيفة الحلقه د.رروان قاري استشاري نساء و ولادة بجامعة الملك عبدالعزيز بجدة حاصلة على البورد الكندي و متخصصة في صحة المرأة الجنسية و علاج اضراباتها :للتواصل <a href=''https://www.instagram.com/dr.rawangari/''>@dr.rawangari </a> شكرا للتواصل Contact info منال الدباغ Manal Aldabbagh IG @manal.aldabbagh manal@manalaldabbagh.com <a href=''http://www.manalaldabbagh.com ''>www.manalaldabbagh.com</a> تصميم الشعار Logo Design GraPhi التدقيق الصوتي Sound Editing عبدالله غانم www.arcast.fm Email: a.ghanem@arcast.fm', 'https://anchor.fm/s/e838a390/podcast/play/75296673/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159583-44100-1-2788693daf3847ed.mp3',
       2987, '2020-03-08T05:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/6971e5cf09ebd157.jpeg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296673/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159583-44100-1-2788693daf3847ed.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '87822cc1-ab9d-52f1-9e3d-615fc25eb0ba'::uuid, p.id, 'with Dr.Jamie Marich on Trauma informed Yoga', 'E10 Dr. Jamie Marich Episode Topic: Trauma and being trauma informed practitioner. In the episode: What is trauma? Trauma and body. Different types of trauma. How to recognize trauma and how to be trauma informed. The window of tolerance. Dancing Mindfulness. Resources: <a href=''https://www.elephantjournal.com/2015/01/an-open-letter-from-a-trauma-therapist-to-yoga-teachers-12-simple-ways-to-make-your-classes-more-trauma-informed/''>An Open Letter from a Trauma Therapist to Yoga Teachers: 12 Simple Ways to Make Your Classes More Trauma-Informed.</a> <a href=''https://www.traumamadesimple.com/''>Trauma made Simple </a> <a href=''https://www.dancingmindfulness.com/''>Dancing Mindfulness </a> <a href=''https://www.youtube.com/watch?v=acbou5JrjZQ&amp;list=PLyzJYMPJ1gAZKBUIYfjzr8mNMCBGm3PfH''>Yoga Nidra playlist on YouTube </a> <a href=''https://www.instituteforcreativemindfulness.com/''>The Institute for Creative Mindfulness</a> <a href=''https://www.youtube.com/watch?v=LbBLpri2ocs&amp;list=PLyzJYMPJ1gAbxUPJK07-_IFnVtyhLOVWk&amp;index=4 ''>Manal Aldabbagh interview on Dancing Mindfulness </a> About Dr. Jaime Marich <a href=''https://www.drjamiemarich.com/''>https://www.drjamiemarich.com/</a> YouTube Channel <a href=''https://www.youtube.com/channel/UCaON5f-W7kWBixxZEkhYicw''>https://www.youtube.com/channel/UCaON5f-W7kWBixxZEkhYicw</a> Instegram @jamiem شكرا للتواصل Contact info منال الدباغ Manal Aldabbagh IG @manal.aldabbagh manal@manalaldabbagh.com <a href=''http://www.manalaldabbagh.com ''>www.manalaldabbagh.com</a> تصميم الشعار Logo Design <a href=''https://www.graphicreatives.com/''>GraPhi</a> التدقيق الصوتي Sound Editing عبدالله غانم www.<a href=''http://arcast.fm/''>arcast.fm</a> Email: <a href=''mailto:a.ghanem@arcast.fm''>a.ghanem@arcast.fm</a>', 'https://anchor.fm/s/e838a390/podcast/play/75296688/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159600-44100-1-9eb90e43eaa0404c.mp3',
       2870, '2020-02-29T21:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/c0eaa2449d35f702.jpeg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296688/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159600-44100-1-9eb90e43eaa0404c.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'd614c26a-8b1e-5397-95b1-97476e23b4ac'::uuid, p.id, 'مع دانية بابكير عن الوعي بالوعي', 'E09 موضوع الحلقة : الوعي بالوعي في الحلقة: اهمية الوعي و بعض الممارسات الخاطئة، اهمية الشخص يفهم نفسه، العلاقات الزوجية و العائلية،لا يوجد شى اسمه الشفاء التام احترامنا لعقلنا و جسدنا و مراحل الحياه للتغير pop psychology تاثير الحلو السريعه او ما يطلق عليه ال مراجع في الحلقة: كتب <a href=''https://www.jarir.com/arabic-books-459427.html''>السماح بالرحيل </a> <a href=''https://jamalon.com/ar/4101364.html''>الإنسان يبحث عن معنى</a> <a href=''https://www.amazon.com/Dance-Intimacy-Womans-Courageous-Relationships/dp/006091646X/ref=sr_1_1?crid=22PAS2OAJWNLA&amp;keywords=the+dance+of+intimacy+by+harriet+lerner&amp;qid=1582308891&amp;sprefix=the+dance+of+in%2Caps%2C505&amp;sr=8-1''>The Dance of Intimacy: A Woman&apos;s Guide to Courageous Acts of Change in Key Relationships</a> <a href=''https://www.amazon.com/Mans-Search-Meaning-Viktor-Frankl/dp/0807014273/ref=sr_1_1?crid=3L573LD17JT40&amp;keywords=a+man%27s+search+for+meaning+by+viktor+frankl&amp;qid=1582362243&amp;sprefix=a+man%27s+%2Caps%2C683&amp;sr=8-1''>Man&apos;s Search for Meaning</a> <a href=''https://www.amazon.com/Letting-David-Hawkins-M-D-Ph-D/dp/1401945015/ref=sr_1_1?crid=2PYICK0KXEZ5&amp;keywords=let+go+david+hawkins&amp;qid=1582362293&amp;sprefix=let+go+dav%2Caps%2C404&amp;sr=8-1''>Letting Go: The Pathway of Surrender</a> ضيفة الحلقة: دانية بابكير أخصائيه نفسيه و مرشده زواج و عائله ماجستير ارشاد زواج و عائله، جامعه سيراكيوز للتواصل @danyababkair <a href=''https://www.danyababkair.com/''>https://www.danyababkair.com/</a> <a href=''https://linktr.ee/danya.babkair''>https://linktr.ee/danya.babkair</a> للتواصل Contact info منال الدباغ Manal Aldabbagh IG @manal.aldabbagh manal@manalaldabbagh.com <a href=''http://www.manalaldabbagh.com ''>www.manalaldabbagh.com</a>', 'https://anchor.fm/s/e838a390/podcast/play/75296716/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159628-44100-1-8e8b16f78e66ddac.mp3',
       3081, '2020-02-23T03:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/00d2b9ac0d985b22.jpeg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296716/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159628-44100-1-8e8b16f78e66ddac.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'db781421-418a-519a-85aa-15f52a342290'::uuid, p.id, '8-with Ched Lee on Leadership Embodiment', 'E08 Ched Lee Episode topic Leadership Embodiment In the episode: What is Leadership Embodiment? Wendy Palmer. Mindfulness and coaching. Corporate environment. Life journey. Practice practice practice. <b>References: </b> Leadership Embodiment <a href=''http://www.leadershipembodiment.com/''>http://www.leadershipembodiment.com/</a> Wendy Palmer on YouTube <a href=''https://www.youtube.com/watch?v=O-yPDozALwg&amp;t=7s''>https://www.youtube.com/watch?v=O-yPDozALwg&amp;t=7s</a> <b>Books </b> <a href=''https://www.amazon.com/Silent-Pulse-Search-Perfect-Rhythm/dp/142360122X/ref=sr_1_4?crid=2YY5QPPXG209I&amp;keywords=silent+pulse&amp;qid=1581678426&amp;sprefix=silent+pulse%2Caps%2C517&amp;sr=8-4''>The Silent Pulse</a> <a href=''https://www.amazon.com/Intuitive-Body-Discovering-Conscious-Embodiment/dp/1583942122/ref=sr_1_2?crid=2VKR4RGRTUNE8&amp;keywords=leadership+embodiment+wendy+palmer&amp;qid=1581678397&amp;sprefix=leadership+embodi%2Caps%2C503&amp;sr=8-2''>The Intuitive Body </a> <a href=''https://www.amazon.com/Leadership-Embodiment-Wendy-Palmer-ebook/dp/B00GBJWX68/ref=sr_1_1?crid=2VKR4RGRTUNE8&amp;keywords=leadership+embodiment+wendy+palmer&amp;qid=1581678397&amp;sprefix=leadership+embodi%2Caps%2C503&amp;sr=8-1''>Leadership Embodiment </a> <b>To connect with Ched. </b> ched@leadershipembodimentasia.com <a href=''https://www.leadershipembodimentasia.com/''>Leadership Embodiment Asia </a> <a href=''https://www.linkedin.com/in/chedlee/''>Linkedin</a> <a href=''https://www.instagram.com/leadershipembodiment.ched/''>Instagram</a> شكرا Thank you للتواصل Contact info منال الدباغ Manal Aldabbagh IG @manal.aldabbagh manal@manalaldabbagh.com <a href=''http://www.manalaldabbagh.com ''>www.manalaldabbagh.com</a> تصميم الشعار Logo Design <a href=''https://www.graphicreatives.com/''>GraPhi</a> التدقيق الصوتي Sound Editing عبدالله غانم <a href=''http:www.arcast.fm ''> www.arcast.fm </a> Email: <a href=''mailto:a.ghanem@arcast.fm''>a.ghanem@arcast.fm</a>', 'https://anchor.fm/s/e838a390/podcast/play/75296700/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159598-44100-1-3f7408c30f70e14f.mp3',
       3344, '2020-02-16T03:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/563d97b10051d4f1.jpeg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296700/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159598-44100-1-3f7408c30f70e14f.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '71e213ea-552c-591a-aab4-5f6694d3fd40'::uuid, p.id, '7-و الوعي الجسدي (Embodiment) التجسيد', 'E07 : موضوع الحلقة (التجسيد) Embodiment تعريف الوعي و الذكاء الجسدي ،تواصل الجسد والعقل كيف نتحرك و نمشي يؤثر على نشعر و نفكر :في الحلقة اهمية التواصل مع الجسد لانه جزء من ذاتنا كيف نبدأ نعرف نفسنا عن طريق الجسد تجربه الوعي الجسدي والعودة لنقطة الوسط كيف نرجع لنفسنا مراجع <a href=''http://www.manalaldabbagh.com/awareness/''>http://www.manalaldabbagh.com/awareness/</a> The Embodiment Book <a href=''https://www.theembodimentbook.com/''>https://www.theembodimentbook.com/</a> Leadership Embodiment <a href=''https://www.youtube.com/watch?v=O-yPDozALwg&amp;t=5s''>https://www.youtube.com/watch?v=O-yPDozALwg&amp;t=5s</a> Nia <a href=''https://nianow.com/''>https://nianow.com/</a> Nia 5 Stages <a href=''https://www.youtube.com/watch?v=oK_efIKsFWU''>https://www.youtube.com/watch?v=oK_efIKsFWU</a> شكرا للتواصل Contact info منال الدباغ Manal Aldabbagh IG @manal.aldabbagh manal@manalaldabbagh.com <a href=''http://www.manalaldabbagh.com ''>www.manalaldabbagh.com</a> تصميم الشعار <a href=''https://www.graphicreatives.com/''>GraPhi</a> التدقيق الصوتي عبدالله غانم www.<a href=''http://arcast.fm/''>arcast.fm</a> Email: <a href=''mailto:a.ghanem@arcast.fm''>a.ghanem@arcast.fm</a>', 'https://anchor.fm/s/e838a390/podcast/play/75296680/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159603-44100-1-1e5ec6c940f1d469.mp3',
       1712, '2020-02-09T03:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/fab6bdde09fb10e5.jpeg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296680/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159603-44100-1-1e5ec6c940f1d469.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '24d71d76-5cd6-52d9-800f-2d28d7c89927'::uuid, p.id, '6- - مع رزانا البنوي عن تشخيص اكريتا و الولادة', 'رزانا البنوي (موضوع الحلقة: الحمل و الولادة و تشخيص الاكريتا (التصاق المشيمة في الحلقة اهمية طرح التساؤلات والبحث للوصول للإختيار المناسب، اهمية ايجاد دعم خارجي، الوعي ب و معرفة الأبعاد الحاصلة من اختياراتنا، عدم اطلاق الأحكام على اختيارات الآخرين، الاختيار الحقيقي ينبع من معرفة جميع الابعاد مراجع: National Accreta Foundation <a href=''https://www.preventaccreta.org/''>https://www.preventaccreta.org/ </a> @preventaccreta <a href=''https://www.instagram.com/preventaccreta/''>https://www.instagram.com/preventaccreta/ </a> للتواصل رزانا البنوي <a href=''https://www.instagram.com/stories/rozanaalbanawi/''>https://www.instagram.com/stories/rozanaalbanawi/ </a> شكرا للتواصل Contact info منال الدباغ Manal Aldabbagh IG @manal.aldabbagh manal@manalaldabbagh.com <a href=''http://www.manalaldabbagh.com ''>www.manalaldabbagh.com</a> تصميم الشعار <a href=''https://www.graphicreatives.com/''>GraPhi</a> التدقيق الصوتي نورة الدوسري <a href=''https://www.instagram.com/nourahaldwsari/''>@nourahaldwsari </a>', 'https://anchor.fm/s/e838a390/podcast/play/75296683/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159594-44100-1-d04fa231837a1148.mp3',
       3147, '2020-02-02T03:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/85cf424fb56dfb11.jpeg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296683/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159594-44100-1-d04fa231837a1148.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '2755c2c7-3dbe-5c95-82e1-7d537a84c110'::uuid, p.id, '5-الوعي الاستهلاكي و الشرائي', 'موضوع الحلقة هل بنوقف نفكر قبل ما نشتري او بنشتري بدون تفكير اذا نحتاج او لا و ايش تأثيرة على البيئة والمجتمع؟ في الحلقة كيف نقدر نحسن اختياراتنا تجربتي سنة بدون شراء كيف نقدر نعرف مصادر الأغراض اللي بنشتريها ذكر في الحلقة <a href=''http://www.manalaldabbagh.com/a-year-of-no-shopping/''>تجربتي: سنة بدون شراء </a> <a href=''http://www.manalaldabbagh.com/my-ethical-shopping-spree/''>مواقع تجارة من مصادر اخلاقية و عادلة </a> <a href=''https://goodonyou.eco/''>تطبيق معرفة مصدر ، دورة التصنيع للملابس </a> <a href=''https://goodonyou.eco/''>Good On You </a> <a href=''https://bcorporation.net/''>اعتماد الشركات ذات فائدة </a>B Corporation كتب ذات صلة <a href=''https://www.amazon.com/Yvon-Chouinard-Responsible-Company-Paperback/dp/B01GMHTHCQ/ref=sr_1_2?keywords=the+responsible+company&amp;qid=1579423916&amp;sr=8-2''>The Responsible Company</a> <a href=''https://www.amazon.com/Corp-Handbook-Second-Business-Force/dp/1523097531/ref=sr_1_1?keywords=B+corp&amp;qid=1579423997&amp;sr=8-1''>The B Corp Handbook, Second Edition: How You Can Use Business as a Force for Good</a> <a href=''https://www.amazon.com/Start-Something-Matters-Blake-Mycoskie/dp/0812981448/ref=sr_1_1?crid=304GF6G3LGM5&amp;keywords=start+something+that+matters&amp;qid=1579424040&amp;sprefix=start+something+%2Caps%2C429&amp;sr=8-1''>Start Something That Matters </a> شكرا للتواصل Contact info منال الدباغ Manal Aldabbagh IG @manal.aldabbagh manal@manalaldabbagh.com <a href=''http://www.manalaldabbagh.com ''>www.manalaldabbagh.com</a> تصميم الشعار <a href=''https://www.graphicreatives.com/''>GraPhi</a> التدقيق الصوتي نورة الدوسري <a href=''https://www.instagram.com/nourahaldwsari/''>@nourahaldwsari</a>', 'https://anchor.fm/s/e838a390/podcast/play/75296696/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159620-44100-1-2e22a11bdbdf821e.mp3',
       1118, '2020-01-26T03:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/c6b95c2e4a67cd6a.jpeg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296696/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159620-44100-1-2e22a11bdbdf821e.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '860e59ac-7693-53b3-b7eb-545d1186e769'::uuid, p.id, '4-مع نوف أبوراس عن ريادة الأعمال الاجتماعية', 'نوف ابوراس محبة للعمل الإجتماعي و مهتمة بالقضايا الإجتماعية. موضوع الحلقة: ريادة الأعمال الإجتماعية، تجربة العمل الإجتماعي، الإنسانية في التعامل اساس كل نشاط في الحلقة: تجربة نوف مع كرت و جنة، ضرورة الاستماع لاحتياجات الافراد المراد مساعدتهم و عدم الظن باحتياجاتهم بناء على تجربتنا. القصص المتعددة و ليس القصة الواحدة. قصص ملهمة من مخيم الأزرق لللاجئين بالاردن. الكتب المذكورة <a href=''https://www.amazon.com/Blue-Sweater-Bridging-Between-Interconnected/dp/1605294764/ref=sr_1_1?keywords=blue+sweater&amp;qid=1579421000&amp;s=books&amp;sr=1-1''>The Blue Sweater: Bridging the Gap Between Rich and Poor in an Interconnected World</a> <a href=''https://www.amazon.com/Poor-Economics-Radical-Rethinking-Poverty/dp/1610390938/ref=sr_1_2?crid=27S5NSDCST1YZ&amp;keywords=poor+economics&amp;qid=1579421039&amp;s=books&amp;sprefix=poor+econo%2Cstripbooks%2C-1&amp;sr=1-2''>Poor Economics: A Radical Rethinking of the Way to Fight Global Poverty</a> <a href=''https://www.amazon.com/Power-Unreasonable-People-Entrepreneurs-Markets/dp/1422104060/ref=sr_1_1?crid=GTWJO1X7W5TI&amp;keywords=the+power+of+unreasonable+people&amp;qid=1579421123&amp;s=books&amp;sprefix=power+unreas%2Cstripbooks%2C394&amp;sr=1-1''>The Power of Unreasonable People: How Social Entrepreneurs Create Markets That Change the World</a> <a href=''https://www.amazon.com/Common-Wealth-Economics-Crowded-Planet/dp/1594201277/ref=sr_1_5?keywords=common+wealth&amp;qid=1579421186&amp;s=books&amp;sr=1-5''>Common Wealth: Economics for a Crowded Planet</a> <a href=''https://www.instagram.com/kurtstore/''><b>متجر كُرَت للعطاء المستدام</b> </a> <a href=''https://www.instagram.com/jonnahstore/''>Jonnah جنة صنع بيدلاجئين في مخيم الأزرق </a> شكرا للتواصل Contact info منال الدباغ Manal Aldabbagh IG @manal.aldabbagh manal@manalaldabbagh.com <a href=''http://www.manalaldabbagh.com ''>www.manalaldabbagh.com</a> تصميم الشعار <a href=''https://www.graphicreatives.com/''>GraPhi</a> التدقيق الصوتي نورة الدوسري <a href=''https://www.instagram.com/nourahaldwsari/''>@nourahaldwsari</a>', 'https://anchor.fm/s/e838a390/podcast/play/75296707/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159611-44100-1-1f80b2a81f14d526.mp3',
       3243, '2020-01-19T08:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/5544b47d958d0752.jpeg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296707/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159611-44100-1-1f80b2a81f14d526.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '4ebd3ccc-cd25-537a-9140-1b97ee005bc8'::uuid, p.id, '3-مع سارة الرحيمي عن ريادة الأعمال و الاسرة', 'سارة الرحيمي رائدة اعمال، مؤسسة حياه اورجانيكس، شغوفه بالإبداع و تعلم مهارات جديدة و أم لثلاثة اطفال. موضوع الحلقة: ريادة الأعمال و خاصة المشاريع الصغيرة. في الحلقة: تجربة بداية مشروع، العوامل اللي بتساعد، شعور الأم و هي مشغولة في العمل مع اطفالها، الإحتياج للتعلم و الإبداع و كيف يعطي دفعه للإنجاز، دائرة الأصدقاء و حاجة الإنسان انه يتكلم مع افراد يسمعوه. الكتب اللي سارة بتقرأها. Books <a href=''https://www.amazon.com/Building-StoryBrand-Clarify-Message-Customers/dp/0718033329/ref=sr_1_3?crid=3GD5M6HAHLAIA&amp;keywords=story+brand+book+donald+miller&amp;qid=1578744497&amp;sprefix=story+brand+%2Caps%2C501&amp;sr=8-3''><b>Building a StoryBrand: Clarify Your Message So Customers Will Listen</b></a> <a href=''https://www.amazon.com/Free-Focus-Productivity-System-Achieve/dp/0801075262/ref=sr_1_2?crid=FC814N3PL4ZO&amp;keywords=free+to+focus+-+michael+hyatt&amp;qid=1578744532&amp;sprefix=free+to+focus%2Caps%2C435&amp;sr=8-2''><b>Free to Focus: A Total Productivity System to Achieve More by Doing Less Hardcover </b></a> Podcast <a href=''https://www.amyporterfield.com/amy-porterfield-podcast/''><b>Amy Porterfield</b></a><b> </b> شكرا للتواصل Contact info منال الدباغ Manal Aldabbagh IG @manal.aldabbagh manal@manalaldabbagh.com <a href=''http://www.manalaldabbagh.com ''>www.manalaldabbagh.com</a> تصميم الشعار <a href=''https://www.graphicreatives.com/''>GraPhi</a> التدقيق الصوتي نورة الدوسري <a href=''https://www.instagram.com/nourahaldwsari/''>@nourahaldwsari</a>', 'https://anchor.fm/s/e838a390/podcast/play/75296717/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159632-44100-1-8dcd105644aeb72a.mp3',
       2813, '2020-01-12T03:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/97bd1510a981ad26.jpeg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296717/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159632-44100-1-8dcd105644aeb72a.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select 'd51d24fa-a581-5366-be33-b10fdb672a00'::uuid, p.id, '2-مع هديل القاضي عن الزراعة العضوية', 'مشروع لحب الأرض، الزراعة العضوية: فوائدها، اهميتها و المردود الصحي و البيئي و الإنساني منها كيف نقدر نساعد المزارعين و كيف اختياراتنا تؤثر على البيئة والمجتمع الكينوا و الرز الحساوي لحب الأرض <a href=''https://www.instagram.com/_fortheloveofearth_/?hl=en''>https://www.instagram.com/_fortheloveofearth_/?hl=en</a> إدارة الإنتاج العضوي في وزارة الزراعة <a href=''https://www.mewa.gov.sa/ar/Ministry/Agencies/AgencyofAgriculture/OrganicCompain/Pages/default.aspx''>https://www.mewa.gov.sa/ar/Ministry/Agencies/AgencyofAgriculture/OrganicCompain/Pages/default.aspx</a> الجمعية السعودية للزراعة العضوية <a href=''https://www.instagram.com/saudi_organic/?hl=en''>https://www.instagram.com/saudi_organic/?hl=en</a> شكرا للتواصل Contact info منال الدباغ Manal Aldabbagh IG @manal.aldabbagh manal@manalaldabbagh.com <a href=''http://www.manalaldabbagh.com ''>www.manalaldabbagh.com</a> تصميم الشعار <a href=''https://www.graphicreatives.com/''>GraPhi</a> التدقيق الصوتي نورة الدوسري <a href=''https://www.instagram.com/nourahaldwsari/''>@nourahaldwsari</a>', 'https://anchor.fm/s/e838a390/podcast/play/75296706/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159605-44100-1-788742af1ad76aad.mp3',
       3602, '2020-01-05T15:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/b8307d2811ef078f.jpeg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296706/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159605-44100-1-788742af1ad76aad.mp3'
  )
on conflict (id) do nothing;

insert into public.episodes
  (id, podcast_id, title, description, audio_url, duration_seconds, published_at, image_url, plays_count)
select '7cdf51e4-912b-5484-b8f4-cc51982e4b8a'::uuid, p.id, '1-عن البودكاست و الهدف منه', 'تعريف بالبودكاست كيف بدأ، ايش الهدف و الأثر الي احب يتركه عند المستمعين المواضيع و الضيوف في الحلقات القادمه كيف ابغى اكون في 2020 روابط مذكورة في الحلقة <a href=''http://www.manalaldabbagh.com/reading-100-books-in-2017/''>كيف قرأت 100 كتاب في سنة </a> روابط الكتب المذكورة <ul><li><a href=''https://www.amazon.com/Beyond-Behaviors-Compassion-Understand-Behavioral/dp/1683731190/ref=sr_1_3?keywords=beyond+behaviors&amp;qid=1577537514&amp;sr=8-3''>Beyond Behaviors: Using Brain Science and Compassion to Understand and Solve Children&apos;s Behavioral Challenges</a></li><li><a href=''https://www.amazon.com/Nurturing-Resilience-Developmental-Trauma-Integrative/dp/1623172039/ref=sr_1_2?crid=TAGW7W7MGWD2&amp;keywords=nurturing+resilience+kathy+kain&amp;qid=1577537594&amp;sprefix=nurturing%2Caps%2C321&amp;sr=8-2''>Nurturing Resilience: Helping Clients Move Forward from Developmental Trauma--An Integrative Somatic Approach</a></li><li><a href=''https://www.amazon.com/Embodiment-Moving-mindfulness-Mark-Walsh-ebook/dp/B081Y6SWY7/ref=sr_1_2?crid=1OYUBW9U5MXYP&amp;keywords=embodiment&amp;qid=1577537632&amp;sprefix=embodi%2Caps%2C329&amp;sr=8-2''>Embodiment - Moving beyond mindfulness </a></li><li><a href=''https://www.amazon.com/Who-Do-Choose-Leadership-Restoring/dp/1523083638/ref=sr_1_1?crid=15R02SV53CPHT&amp;keywords=who+do+we+choose+to+be&amp;qid=1577537671&amp;sprefix=who+do+we+%2Caps%2C306&amp;sr=8-1''>Who Do We Choose To Be?: Facing Reality, Claiming Leadership, Restoring Sanity</a></li><li><a href=''https://www.amazon.com/Radical-Wholeness-Embodied-Present-Ordinary/dp/1623171776/ref=sr_1_1?keywords=Radical+wholeness&amp;qid=1577822593&amp;sr=8-1''>Radical Wholeness </a></li><li> <a href=''https://www.amazon.com/Integral-Transformation-What-Works/dp/B077XFHY8N/ref=sr_1_1?crid=3JDGJIKBA1X3I&amp;keywords=integral+transformation&amp;qid=1577822629&amp;sprefix=Integral+trans%2Caps%2C440&amp;sr=8-1''>Integral Transformation </a></li><li><a href=''https://www.amazon.com/Leadership-Dojo-Foundation-Exemplary-Leader/dp/B00U7U1J4Y/ref=sr_1_1?keywords=leadership+dojo&amp;qid=1577822681&amp;s=audible&amp;sr=1-1''>Leadership Dojo </a></li></ul> شكرا للتواصل Contact info منال الدباغ Manal Aldabbagh IG @manal.aldabbagh manal@manalaldabbagh.com <a href=''http://www.manalaldabbagh.com ''>www.manalaldabbagh.com</a> <a href=''https://www.graphicreatives.com/''>GraPhi</a> :تصميم الشعار التدقيق الصوتي: نورة الدوسري', 'https://anchor.fm/s/e838a390/podcast/play/75296670/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159596-44100-1-9e19a17feb774d7b.mp3',
       983, '2020-01-01T05:00:00+00:00'::timestamptz, 'https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_episode/38860260/a901848a6b84cb21.jpeg', 0
from public.podcasts p
where p.id = 'c0a20000-0000-4000-8000-000000000004'::uuid
  and not exists (
    select 1 from public.episodes e
    where e.podcast_id = p.id and e.audio_url = 'https://anchor.fm/s/e838a390/podcast/play/75296670/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-7-31%2F345159596-44100-1-9e19a17feb774d7b.mp3'
  )
on conflict (id) do nothing;


-- 5) Refresh counters -----------------------------------------------------

update public.podcasts p
set episodes_count = (select count(*)::int from public.episodes e where e.podcast_id = p.id)
where p.id in ('e9eda82d-8d29-5399-bdb2-294066ca2613'::uuid, 'c0a20000-0000-4000-8000-000000000001'::uuid, 'c0a20000-0000-4000-8000-000000000002'::uuid, 'c0a20000-0000-4000-8000-000000000003'::uuid, 'c0a20000-0000-4000-8000-000000000004'::uuid);

commit;
