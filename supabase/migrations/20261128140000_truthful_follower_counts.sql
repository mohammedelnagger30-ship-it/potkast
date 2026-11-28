-- Replace invented/summed follower numbers with sourced, single-platform counts.
--
-- The old seed data used `.example.com` links and "realistic" made-up numbers.
-- Another migration summed X + Instagram + YouTube for the same person, which
-- double-counts one human. This migration clears every number and restores only
-- counts that have a named public source. Presenters with no source now have no
-- number instead of a fabricated one.

BEGIN;

ALTER TABLE public.hosts
  ADD COLUMN IF NOT EXISTS followers_source_url text,
  ADD COLUMN IF NOT EXISTS followers_source_label text,
  ADD COLUMN IF NOT EXISTS followers_verified_at timestamptz;

UPDATE public.hosts
SET followers_count = 0,
    followers_source_url = NULL,
    followers_source_label = NULL,
    followers_verified_at = NULL;

-- أحمد الشقيري — largest official page: Facebook.
UPDATE public.hosts
SET followers_count = 20711341,
    followers_source_url = 'https://www.facebook.com/AhmadAlShugairi/',
    followers_source_label = 'صفحته الرسمية على فيسبوك',
    followers_verified_at = now()
WHERE slug = 'ahmed-al-shugairi';

-- ياسر الحزيمي — official Instagram @ybh.100.
UPDATE public.hosts
SET followers_count = 5000000,
    followers_source_url = 'https://www.instagram.com/ybh.100/',
    followers_source_label = 'حسابه الرسمي على إنستغرام',
    followers_verified_at = now()
WHERE slug = 'yasser-hizimi';

-- بدر صالح — YouTube only, to avoid counting the same audience three times.
UPDATE public.hosts
SET followers_count = 2600000,
    followers_source_url = 'https://www.youtube.com/@BaderSaleh',
    followers_source_label = 'قناته الرسمية على يوتيوب',
    followers_verified_at = now()
WHERE slug = 'bader-saleh';

-- مشهور الدبيان — verified X account.
UPDATE public.hosts
SET followers_count = 1900000,
    followers_source_url = 'https://x.com/dubayan',
    followers_source_label = 'حسابه الرسمي على إكس',
    followers_verified_at = now()
WHERE slug = 'mashhoor-aldubayan';

-- د. خالد المنيف — official Instagram @khalids225.
UPDATE public.hosts
SET followers_count = 71300,
    followers_source_url = 'https://www.instagram.com/khalids225/',
    followers_source_label = 'حسابه الرسمي على إنستغرام',
    followers_verified_at = now()
WHERE slug = 'khaled-almuneef';

-- سجى الجلعود — official X account.
UPDATE public.hosts
SET followers_count = 5000,
    followers_source_url = 'https://x.com/SajaAljulaud',
    followers_source_label = 'حسابها الرسمي على إكس',
    followers_verified_at = now()
WHERE slug = 'saja-aljulaud';

-- هشام عصمت — official YouTube channel (also curated client-side).
UPDATE public.hosts
SET followers_count = 38600,
    followers_source_url = 'https://www.youtube.com/@DrHeshamEsmat',
    followers_source_label = 'قناته الرسمية على يوتيوب',
    followers_verified_at = now()
WHERE slug = 'hesham-esmat';

COMMIT;
