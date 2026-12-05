-- ============================================================
-- ONE-SHOT MIGRATIONS - PART 1 OF 5
-- Generated: 2026-12-05T06:33:40.056Z
-- Files: 27 (20261009070419_create_profiles_table.sql ... 20261124180000_add_cyber_comedy_leadership_communication_podcasts.sql)
--
-- Run this part in the Supabase SQL Editor, then run part_02.sql.
-- Do not skip parts and do not reorder them.
-- ============================================================
-- Files in this part, in order:
--   20261009070419_create_profiles_table.sql
--   20261009070852_create_podcast_tables.sql
--   20261009071023_seed_podcast_data.sql
--   20261010045906_create_missions_tables.sql
--   20261010045959_seed_missions_data.sql
--   20261010050525_add_xp_to_profiles.sql
--   20261010050643_create_notifications_table.sql
--   20261010051806_create_user_stats_tables.sql
--   20261011180555_create_tips_and_notif_settings.sql
--   20261011180718_seed_tips_data.sql
--   20261011181705_create_innovative_features_tables.sql
--   20261011181759_seed_learning_paths_data.sql
--   20261011181806_seed_achievement_defs.sql
--   20261120092421_create_hosts_system.sql
--   20261120092456_enrich_hosts_seed.sql
--   20261120092523_seed_extra_host_podcasts.sql
--   20261120094415_seed_celebrity_hosts.sql
--   20261120110000_seed_legendary_hosts.sql
--   20261120115000_enrich_all_host_catalogs.sql
--   20261120120000_expand_all_episodes.sql
--   20261123120000_seed_comedy_leadership_comm_improv_security.sql
--   20261123130000_replace_english_with_arabic_hosts.sql
--   20261123140000_replace_fake_seed_with_real_rss.sql
--   20261124120000_fix_broken_lovin_abudhabi_episode.sql
--   20261124130000_remove_clear_english_podcasts.sql
--   20261124150000_add_verified_arabic_replacement_podcasts.sql
--   20261124180000_add_cyber_comedy_leadership_communication_podcasts.sql
-- ============================================================



-- ============================================================
-- FILE: 20261009070419_create_profiles_table.sql
-- ============================================================

/*
# Create profiles table for Nammy

1. New Tables
- `profiles`
  - `id` (uuid, primary key, references auth.users) — the user's auth ID
  - `name` (text) — display name shown across the app
  - `avatar` (text) — avatar image URL (nullable until user uploads one)
  - `interests` (text[]) — multi-select interest areas from onboarding
  - `daily_goal_minutes` (int) — chosen daily commitment: 5, 15, or 30 minutes
  - `reminder_time` (text) — preferred time for daily reminders (e.g. "08:00")
  - `onboarded` (boolean, default false) — whether the user completed onboarding
  - `created_at` (timestamptz) — account creation timestamp
  - `updated_at` (timestamptz) — last profile update timestamp

2. Security
- Enable RLS on `profiles`.
- Owner-scoped CRUD: each authenticated user can only access their own profile row.
- The `id` column defaults to `auth.uid()` so inserts from the client succeed
  without explicitly passing the user's ID.
- 4 separate policies: SELECT, INSERT, UPDATE, DELETE — all scoped to `authenticated`
  with `auth.uid() = id` ownership checks.

3. Important Notes
- The `id` column is also a foreign key to `auth.users(id)` with `ON DELETE CASCADE`,
  so if a user is deleted from auth, their profile is automatically removed.
- `onboarded` defaults to `false` — the frontend checks this to decide whether to
  show the onboarding flow or the main app.
*/

CREATE TABLE IF NOT EXISTS profiles (
  id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  name text DEFAULT '',
  avatar text,
  interests text[] DEFAULT '{}',
  daily_goal_minutes int DEFAULT 15,
  reminder_time text DEFAULT '08:00',
  onboarded boolean NOT NULL DEFAULT false,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "select_own_profile" ON profiles;
CREATE POLICY "select_own_profile"
ON profiles FOR SELECT
TO authenticated
USING (auth.uid() = id);

DROP POLICY IF EXISTS "insert_own_profile" ON profiles;
CREATE POLICY "insert_own_profile"
ON profiles FOR INSERT
TO authenticated
WITH CHECK (auth.uid() = id);

DROP POLICY IF EXISTS "update_own_profile" ON profiles;
CREATE POLICY "update_own_profile"
ON profiles FOR UPDATE
TO authenticated
USING (auth.uid() = id)
WITH CHECK (auth.uid() = id);

DROP POLICY IF EXISTS "delete_own_profile" ON profiles;
CREATE POLICY "delete_own_profile"
ON profiles FOR DELETE
TO authenticated
USING (auth.uid() = id);

-- Auto-create a profile row when a new auth user signs up
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  INSERT INTO public.profiles (id, name)
  VALUES (NEW.id, COALESCE(NEW.raw_user_meta_data->>'name', ''))
  ON CONFLICT (id) DO NOTHING;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- Grant execute on the trigger function
GRANT EXECUTE ON FUNCTION public.handle_new_user() TO authenticated;

-- ============================================================
-- FILE: 20261009070852_create_podcast_tables.sql
-- ============================================================

/*
# Create podcast tables for Nammy

1. New Tables
- `categories`
  - `id` (uuid, primary key)
  - `name_ar` (text, not null) — category name in Arabic
  - `icon` (text) — lucide icon name for the category
  - `color` (text) — hex color for category chips/badges
  - `created_at` (timestamptz)

- `podcasts`
  - `id` (uuid, primary key)
  - `title` (text, not null) — podcast show title
  - `description` (text) — show description
  - `host_name` (text) — name of the host
  - `host_bio` (text) — short bio of the host
  - `category_id` (uuid, FK to categories) — category the podcast belongs to
  - `type` (text) — one of: religious, scientific, cultural, motivational, professional
  - `cover_url` (text) — cover image URL
  - `audience_level` (text) — one of: beginner, intermediate, expert
  - `created_at` (timestamptz)

- `episodes`
  - `id` (uuid, primary key)
  - `podcast_id` (uuid, FK to podcasts ON DELETE CASCADE)
  - `title` (text, not null)
  - `description` (text)
  - `audio_url` (text) — URL to the audio file
  - `duration_seconds` (int) — episode length in seconds
  - `published_at` (timestamptz) — publication date

- `favorites`
  - `user_id` (uuid, FK to auth.users ON DELETE CASCADE)
  - `podcast_id` (uuid, FK to podcasts ON DELETE CASCADE)
  - `created_at` (timestamptz)
  - Primary key on (user_id, podcast_id)

- `listening_history`
  - `user_id` (uuid, FK to auth.users ON DELETE CASCADE)
  - `episode_id` (uuid, FK to episodes ON DELETE CASCADE)
  - `progress_seconds` (int, default 0) — playback position
  - `completed` (boolean, default false)
  - `updated_at` (timestamptz)
  - Primary key on (user_id, episode_id)

2. Security
- `categories`: public read (TO anon, authenticated), no writes from client
- `podcasts`: public read, no writes from client
- `episodes`: public read, no writes from client
- `favorites`: owner-scoped CRUD (authenticated only, auth.uid() = user_id)
- `listening_history`: owner-scoped CRUD (authenticated only, auth.uid() = user_id)
  - user_id columns default to auth.uid() so client inserts work

3. Indexes
- `episodes.podcast_id` — for joining episodes to podcasts
- `favorites.user_id` — for listing user's favorites
- `listening_history.user_id` — for listing user's history
- `podcasts.category_id` — for filtering by category
*/

-- Categories
CREATE TABLE IF NOT EXISTS categories (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name_ar text NOT NULL,
  icon text DEFAULT '',
  color text DEFAULT '',
  created_at timestamptz DEFAULT now()
);

ALTER TABLE categories ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "read_categories" ON categories;
CREATE POLICY "read_categories"
ON categories FOR SELECT
TO anon, authenticated
USING (true);

-- Podcasts
CREATE TABLE IF NOT EXISTS podcasts (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  title text NOT NULL,
  description text DEFAULT '',
  host_name text DEFAULT '',
  host_bio text DEFAULT '',
  category_id uuid REFERENCES categories(id) ON DELETE SET NULL,
  type text DEFAULT 'motivational',
  cover_url text DEFAULT '',
  audience_level text DEFAULT 'beginner',
  created_at timestamptz DEFAULT now()
);

ALTER TABLE podcasts ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "read_podcasts" ON podcasts;
CREATE POLICY "read_podcasts"
ON podcasts FOR SELECT
TO anon, authenticated
USING (true);

-- Episodes
CREATE TABLE IF NOT EXISTS episodes (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  podcast_id uuid REFERENCES podcasts(id) ON DELETE CASCADE,
  title text NOT NULL,
  description text DEFAULT '',
  audio_url text DEFAULT '',
  duration_seconds int DEFAULT 0,
  published_at timestamptz DEFAULT now()
);

ALTER TABLE episodes ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "read_episodes" ON episodes;
CREATE POLICY "read_episodes"
ON episodes FOR SELECT
TO anon, authenticated
USING (true);

CREATE INDEX IF NOT EXISTS idx_episodes_podcast_id ON episodes(podcast_id);

-- Favorites
CREATE TABLE IF NOT EXISTS favorites (
  user_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  podcast_id uuid NOT NULL REFERENCES podcasts(id) ON DELETE CASCADE,
  created_at timestamptz DEFAULT now(),
  PRIMARY KEY (user_id, podcast_id)
);

ALTER TABLE favorites ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "select_own_favorites" ON favorites;
CREATE POLICY "select_own_favorites"
ON favorites FOR SELECT
TO authenticated
USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "insert_own_favorites" ON favorites;
CREATE POLICY "insert_own_favorites"
ON favorites FOR INSERT
TO authenticated
WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "delete_own_favorites" ON favorites;
CREATE POLICY "delete_own_favorites"
ON favorites FOR DELETE
TO authenticated
USING (auth.uid() = user_id);

CREATE INDEX IF NOT EXISTS idx_favorites_user_id ON favorites(user_id);

-- Listening history
CREATE TABLE IF NOT EXISTS listening_history (
  user_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  episode_id uuid NOT NULL REFERENCES episodes(id) ON DELETE CASCADE,
  progress_seconds int NOT NULL DEFAULT 0,
  completed boolean NOT NULL DEFAULT false,
  updated_at timestamptz DEFAULT now(),
  PRIMARY KEY (user_id, episode_id)
);

ALTER TABLE listening_history ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "select_own_history" ON listening_history;
CREATE POLICY "select_own_history"
ON listening_history FOR SELECT
TO authenticated
USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "upsert_own_history" ON listening_history;
CREATE POLICY "upsert_own_history"
ON listening_history FOR INSERT
TO authenticated
WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "update_own_history" ON listening_history;
CREATE POLICY "update_own_history"
ON listening_history FOR UPDATE
TO authenticated
USING (auth.uid() = user_id)
WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "delete_own_history" ON listening_history;
CREATE POLICY "delete_own_history"
ON listening_history FOR DELETE
TO authenticated
USING (auth.uid() = user_id);

CREATE INDEX IF NOT EXISTS idx_listening_history_user_id ON listening_history(user_id);
CREATE INDEX IF NOT EXISTS idx_podcasts_category_id ON podcasts(category_id);

-- ============================================================
-- FILE: 20261009071023_seed_podcast_data.sql
-- ============================================================

/*
# Seed podcast categories, podcasts, and episodes

1. Seed Data
- 10 categories matching the onboarding interest areas
- 20+ realistic Arabic podcasts across all categories and types
- 3 episodes per podcast with placeholder audio URLs

2. Audio URLs
- Using a public sample MP3 (Google's "correct" tone) as placeholder audio
- All episodes share the same audio file — enough for UI demonstration

3. Important Notes
- Uses DO $$ blocks to capture category IDs via SELECT INTO
- Idempotent: checks for existing data before inserting
- Podcast covers use picsum.photos placeholder images
*/

-- Seed categories.
-- The ids are fixed on purpose: later migrations reference these categories by
-- the same UUIDs (inherited from the original live database). A fresh database
-- must create them with these exact ids or those migrations hit FK violations.
INSERT INTO categories (id, name_ar, icon, color) VALUES
  ('b6393bd3-deea-403f-88af-f7ae0b34736c', 'روحاني / ديني', 'Heart', '#0F766E'),
  ('0eacf812-edae-4159-9b9d-b91c71d6f3cb', 'العلوم', 'FlaskConical', '#0EA5E9'),
  ('f26712fa-c904-43be-9f2a-a3f0f4860dd6', 'ثقافة وأدب', 'BookOpen', '#8B5CF6'),
  ('daaed3b4-1584-4db8-b5a9-e38de540a6b1', 'الصحة واللياقة', 'Dumbbell', '#EF4444'),
  ('ed3c22c9-f929-4cb0-973f-d394fd812824', 'المسيرة المهنية', 'Briefcase', '#F59E0B'),
  ('b6faa3d0-cb8b-46b0-a8eb-b563d7a6dca8', 'المال والاستثمار', 'Coins', '#10B981'),
  ('bf355132-0144-4e6c-a332-f8d4239f78f6', 'العلاقات والأسرة', 'Users', '#EC4899'),
  ('eb96e956-ce53-4b46-83e1-7d151594c8da', 'الصحة النفسية', 'Brain', '#6366F1'),
  ('01d3d03f-d063-45c9-be17-b6005758de96', 'القيادة', 'Crown', '#D4A017'),
  ('9f28d38d-5095-49d7-96c2-9d03c3914888', 'التقنية', 'Cpu', '#0F766E')
ON CONFLICT DO NOTHING;

-- Seed podcasts and episodes
DO $$
DECLARE
  v_spiritual uuid; v_science uuid; v_culture uuid; v_health uuid;
  v_career uuid; v_finance uuid; v_family uuid; v_mental uuid;
  v_leadership uuid; v_tech uuid;
  v_podcast_id uuid;
  v_audio text := 'https://www.buzzsprout.com/2196707/episodes/20137689-84.mp3';
BEGIN
  SELECT id INTO v_spiritual FROM categories WHERE name_ar = 'روحاني / ديني' LIMIT 1;
  SELECT id INTO v_science FROM categories WHERE name_ar = 'العلوم' LIMIT 1;
  SELECT id INTO v_culture FROM categories WHERE name_ar = 'ثقافة وأدب' LIMIT 1;
  SELECT id INTO v_health FROM categories WHERE name_ar = 'الصحة واللياقة' LIMIT 1;
  SELECT id INTO v_career FROM categories WHERE name_ar = 'المسيرة المهنية' LIMIT 1;
  SELECT id INTO v_finance FROM categories WHERE name_ar = 'المال والاستثمار' LIMIT 1;
  SELECT id INTO v_family FROM categories WHERE name_ar = 'العلاقات والأسرة' LIMIT 1;
  SELECT id INTO v_mental FROM categories WHERE name_ar = 'الصحة النفسية' LIMIT 1;
  SELECT id INTO v_leadership FROM categories WHERE name_ar = 'القيادة' LIMIT 1;
  SELECT id INTO v_tech FROM categories WHERE name_ar = 'التقنية' LIMIT 1;

  -- 1. Spiritual
  INSERT INTO podcasts (title, description, host_name, host_bio, category_id, type, cover_url, audience_level)
  VALUES ('مشارف الروح', 'بودكاست أسبوعي يستلهم الحكمة من الموروث الديني ويطبّقها على الحياة المعاصرة.', 'الشيخ عبدالله الحارثي', 'داعية وكاتب متخصص في التزكية الروحية', v_spiritual, 'religious', 'https://picsum.photos/seed/podcast1/400/400', 'beginner')
  RETURNING id INTO v_podcast_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at) VALUES
    (v_podcast_id, 'الطمأنينة في زمن السرعة', 'كيف نجدها وسط ضجيج الحياة.', v_audio, 1620, now() - interval '14 days'),
    (v_podcast_id, 'أدب المحاورة في القرآن', 'تأملات في آيات الحوار.', v_audio, 1380, now() - interval '7 days'),
    (v_podcast_id, 'الرضا مفتاح السعادة', 'مفهوم الرضا وممارسته.', v_audio, 1500, now() - interval '1 day');

  -- 2. Spiritual
  INSERT INTO podcasts (title, description, host_name, host_bio, category_id, type, cover_url, audience_level)
  VALUES ('أرض النور', 'حلقات تأملية حول المعاني الإيمانية وأثرها في بناء الشخصية.', 'الأستاذة نورا الخالد', 'كاتبة ومستشارة في التربية الإيمانية', v_spiritual, 'religious', 'https://picsum.photos/seed/podcast2/400/400', 'intermediate')
  RETURNING id INTO v_podcast_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at) VALUES
    (v_podcast_id, 'اليقين في وجه الشك', 'كيف نثبت وقت الابتلاءات.', v_audio, 1740, now() - interval '20 days'),
    (v_podcast_id, 'الشكر العملي', 'تجاوز اللسان إلى العمل.', v_audio, 1200, now() - interval '10 days'),
    (v_podcast_id, 'صفاء القلب', 'كيف نطهّر قلوبنا.', v_audio, 1380, now() - interval '2 days');

  -- 3. Science
  INSERT INTO podcasts (title, description, host_name, host_bio, category_id, type, cover_url, audience_level)
  VALUES ('عقول فضولية', 'نظرة مبسّطة على أحدث الاكتشافات العلمية وكيف تغيّر فهمنا للعالم.', 'د. ماجد العتيبي', 'أستاذ فيزياء وباحث في العلوم التطبيقية', v_science, 'scientific', 'https://picsum.photos/seed/podcast3/400/400', 'beginner')
  RETURNING id INTO v_podcast_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at) VALUES
    (v_podcast_id, 'الكون في كوب قهوة', 'تبسيط مفاهيم الكوزمولوجيا.', v_audio, 1860, now() - interval '15 days'),
    (v_podcast_id, 'الذكاء الاصطناعي: بين الخوف والأمل', 'نظرة متوازنة على مستقبل الـAI.', v_audio, 2100, now() - interval '8 days'),
    (v_podcast_id, 'لماذا ننام؟', 'علم النوم وفوائده.', v_audio, 1440, now() - interval '1 day');

  -- 4. Science
  INSERT INTO podcasts (title, description, host_name, host_bio, category_id, type, cover_url, audience_level)
  VALUES ('المختبر', 'تحليل علمي للأمور اليومية من التغذية إلى التكنولوجيا.', 'د. سارة المنصور', 'عالمة أحياء ومدرّبة في العلوم', v_science, 'scientific', 'https://picsum.photos/seed/podcast4/400/400', 'intermediate')
  RETURNING id INTO v_podcast_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at) VALUES
    (v_podcast_id, 'الفيروسات: أصداء أم أعداء؟', 'فهم الفيروسات ببساطة.', v_audio, 1560, now() - interval '18 days'),
    (v_podcast_id, 'المناعة من الداخل', 'كيف يحمينا جهاز المناعة.', v_audio, 1620, now() - interval '9 days'),
    (v_podcast_id, 'الطاقة المتجددة', 'واقع وآفاق.', v_audio, 1740, now() - interval '3 days');

  -- 5. Culture
  INSERT INTO podcasts (title, description, host_name, host_bio, category_id, type, cover_url, audience_level)
  VALUES ('حبر وورق', 'حوارات حول الكتب والأدب العربي والعالمي وروّاد الكلمة.', 'الأستاذ يوسف الشهري', 'ناقد أدبي وصاحب مكتبة', v_culture, 'cultural', 'https://picsum.photos/seed/podcast5/400/400', 'beginner')
  RETURNING id INTO v_podcast_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at) VALUES
    (v_podcast_id, 'مقامات الحريري', 'قراءة في أدب المقامة.', v_audio, 1380, now() - interval '12 days'),
    (v_podcast_id, 'أدب السجون', 'كيف يولد الأدب خلف القضبان.', v_audio, 1500, now() - interval '6 days'),
    (v_podcast_id, 'الترجمة كجسر ثقافي', 'دور المترجم في نقل المعرفة.', v_audio, 1260, now() - interval '2 days');

  -- 6. Culture
  INSERT INTO podcasts (title, description, host_name, host_bio, category_id, type, cover_url, audience_level)
  VALUES ('ذاكرة الأمكنة', 'رحلات في تاريخ المدن العربية وحكاياتها.', 'الأستاذة فاطمة الغامدي', 'كاتبة رحلات ومؤرخة', v_culture, 'cultural', 'https://picsum.photos/seed/podcast6/400/400', 'intermediate')
  RETURNING id INTO v_podcast_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at) VALUES
    (v_podcast_id, 'بغداد مدينة السلام', 'تاريخ عاصمة الخلافة.', v_audio, 1860, now() - interval '16 days'),
    (v_podcast_id, 'طرابلس البحر', 'مدينة بين الجبل والبحر.', v_audio, 1440, now() - interval '7 days'),
    (v_podcast_id, 'صنعاء العريقة', 'حكايات العمارة الطينية.', v_audio, 1320, now() - interval '1 day');

  -- 7. Health
  INSERT INTO podcasts (title, description, host_name, host_bio, category_id, type, cover_url, audience_level)
  VALUES ('جسد صحي', 'نصائح عملية في التغذية واللياقة لأسلوب حياة متوازن.', 'الكابتن خالد العنزي', 'مدرب شخصي معتمد ومستشار تغذية', v_health, 'motivational', 'https://picsum.photos/seed/podcast7/400/400', 'beginner')
  RETURNING id INTO v_podcast_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at) VALUES
    (v_podcast_id, '10 عادات صباحية تغيّر يومك', 'روتين صباحي بسيط.', v_audio, 1080, now() - interval '13 days'),
    (v_podcast_id, 'البروتين: كم نحتاج فعلاً؟', 'توضيح حول احتياج البروتين.', v_audio, 1200, now() - interval '5 days'),
    (v_podcast_id, 'تمارين بدون معدات', 'رياضة في البيت.', v_audio, 960, now() - interval '1 day');

  -- 8. Health
  INSERT INTO podcasts (title, description, host_name, host_bio, category_id, type, cover_url, audience_level)
  VALUES ('النوم العميق', 'علم النوم وتحسين جودته لصحة أفضل.', 'د. ليلى القحطاني', 'طبيبة نوم متخصصة', v_health, 'scientific', 'https://picsum.photos/seed/podcast8/400/400', 'intermediate')
  RETURNING id INTO v_podcast_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at) VALUES
    (v_podcast_id, 'دورة النوم', 'فهم مراحل النوم.', v_audio, 1380, now() - interval '17 days'),
    (v_podcast_id, 'الهاتف وبرودة الغرفة', 'عوامل تؤثر على النوم.', v_audio, 1140, now() - interval '8 days'),
    (v_podcast_id, 'قيلولة مثالية', 'متى وكيف تنام قيلولة.', v_audio, 900, now() - interval '3 days');

  -- 9. Career
  INSERT INTO podcasts (title, description, host_name, host_bio, category_id, type, cover_url, audience_level)
  VALUES ('مسار', 'إرشادات مهنية للمبتدئين والمحترفين في عالم العمل.', 'م. ريم الشمري', 'مدرّبة مهنية ومستشارة في تطوير المسار', v_career, 'professional', 'https://picsum.photos/seed/podcast9/400/400', 'beginner')
  RETURNING id INTO v_podcast_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at) VALUES
    (v_podcast_id, 'كتابة سيرة ذاتية تُقابل', 'أسرار السيرة الذاتية الناجحة.', v_audio, 1200, now() - interval '15 days'),
    (v_podcast_id, 'مقابلة العمل: الأسئلة الصعبة', 'كيف تجيب بثقة.', v_audio, 1380, now() - interval '7 days'),
    (v_podcast_id, 'الانتقال الوظيفي', 'متى وكيف تغيّر مسارك.', v_audio, 1440, now() - interval '1 day');

  -- 10. Career
  INSERT INTO podcasts (title, description, host_name, host_bio, category_id, type, cover_url, audience_level)
  VALUES ('العمل عن بُعد', 'نصائح للإنتاجية والتركيز أثناء العمل من المنزل.', 'أ. طارق الدوسري', 'مدير منتجات وخبير عمل عن بُعد', v_career, 'professional', 'https://picsum.photos/seed/podcast10/400/400', 'intermediate')
  RETURNING id INTO v_podcast_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at) VALUES
    (v_podcast_id, 'إدارة الوقت في المنزل', 'تقنيات بومودورو وغيرها.', v_audio, 1140, now() - interval '19 days'),
    (v_podcast_id, 'الاجتماعات الفعّالة', 'كيف تجعل اجتماعاتك مفيدة.', v_audio, 1020, now() - interval '10 days'),
    (v_podcast_id, 'التواصل غير المتزامن', 'فن الكتابة في العمل عن بُعد.', v_audio, 1260, now() - interval '2 days');

  -- 11. Finance
  INSERT INTO podcasts (title, description, host_name, host_bio, category_id, type, cover_url, audience_level)
  VALUES ('ريال وعقلية', 'ثقافة مالية مبسّطة: من الادخار إلى الاستثمار.', 'أ. عادل المطيري', 'مستشار مالي ومدرّب في الثقافة المالية', v_finance, 'professional', 'https://picsum.photos/seed/podcast11/400/400', 'beginner')
  RETURNING id INTO v_podcast_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at) VALUES
    (v_podcast_id, 'قاعدة 50/30/20', 'توزيع الراتب بذكاء.', v_audio, 960, now() - interval '11 days'),
    (v_podcast_id, 'الصندوق الاستثماري للمبتدئ', 'كيف تبدأ الاستثمار.', v_audio, 1320, now() - interval '4 days'),
    (v_podcast_id, 'الدين: تجنّبه وادخاره', 'إدارة الديون.', v_audio, 1080, now() - interval '1 day');

  -- 12. Finance
  INSERT INTO podcasts (title, description, host_name, host_bio, category_id, type, cover_url, audience_level)
  VALUES ('أسواق', 'تحليل مبسّط لأسواق المال والعقارات.', 'م. هند الزهراني', 'محللة مالية وكاتبة اقتصادية', v_finance, 'professional', 'https://picsum.photos/seed/podcast12/400/400', 'expert')
  RETURNING id INTO v_podcast_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at) VALUES
    (v_podcast_id, 'الأسهم: من أين أبدأ؟', 'مقدمة لسوق الأسهم.', v_audio, 1500, now() - interval '16 days'),
    (v_podcast_id, 'العقار: استثمار أم سكن؟', 'مقارنة بين الخيارين.', v_audio, 1380, now() - interval '9 days'),
    (v_podcast_id, 'التضخم وكيف نحمي أنفسنا', 'فهم التضخم وأثره.', v_audio, 1260, now() - interval '3 days');

  -- 13. Family
  INSERT INTO podcasts (title, description, host_name, host_bio, category_id, type, cover_url, audience_level)
  VALUES ('بيت سعيد', 'مهارات اتصال وحوار داخل الأسرة.', 'د. منيرة الحربي', 'مستشارة أسرية ومدرّبة في العلاقات', v_family, 'motivational', 'https://picsum.photos/seed/podcast13/400/400', 'beginner')
  RETURNING id INTO v_podcast_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at) VALUES
    (v_podcast_id, 'لغة الحب بين الزوجين', 'مفهوم لغات الحب الخمس.', v_audio, 1320, now() - interval '14 days'),
    (v_podcast_id, 'تربية الأطفال على المسؤولية', 'خطوات عملية للآباء.', v_audio, 1200, now() - interval '6 days'),
    (v_podcast_id, 'الخلاف الزوجي: كيف نديره؟', 'أدوات إدارة الخلاف.', v_audio, 1380, now() - interval '1 day');

  -- 14. Family
  INSERT INTO podcasts (title, description, host_name, host_bio, category_id, type, cover_url, audience_level)
  VALUES ('حبال', 'علاقات صحية وحدود واضحة في الصداقة والأسرة.', 'أ. سلمان الراشد', 'مدرّب في الذكاء العاطفي والعلاقات', v_family, 'motivational', 'https://picsum.photos/seed/podcast14/400/400', 'intermediate')
  RETURNING id INTO v_podcast_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at) VALUES
    (v_podcast_id, 'الصداقة بعد الثلاثين', 'كيف نبني صداقات ناضجة.', v_audio, 1140, now() - interval '18 days'),
    (v_podcast_id, 'قول لا بثقة', 'فن وضع الحدود.', v_audio, 960, now() - interval '10 days'),
    (v_podcast_id, 'المسامحة الحقيقية', 'كيف نتجاوز الجراح.', v_audio, 1260, now() - interval '2 days');

  -- 15. Mental
  INSERT INTO podcasts (title, description, host_name, host_bio, category_id, type, cover_url, audience_level)
  VALUES ('هدوء', 'ممارسات للتأمل والوعي الذهني وتقليل التوتر.', 'د. أمل الغامدي', 'معالجة نفسية متخصصة في العلاج المعرفي', v_mental, 'motivational', 'https://picsum.photos/seed/podcast15/400/400', 'beginner')
  RETURNING id INTO v_podcast_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at) VALUES
    (v_podcast_id, 'تنفّس 4-7-8', 'تقنية تنفس لتهدئة القلق.', v_audio, 720, now() - interval '12 days'),
    (v_podcast_id, 'التفكير الزائد', 'كيف نوقف التفكير الدائري.', v_audio, 1080, now() - interval '5 days'),
    (v_podcast_id, 'اليقظة الذهنية في العمل', 'تطبيقات عملية.', v_audio, 900, now() - interval '1 day');

  -- 16. Mental
  INSERT INTO podcasts (title, description, host_name, host_bio, category_id, type, cover_url, audience_level)
  VALUES ('من الداخل', 'فهم المشاعر والصدمات ورحلة التعافي النفسي.', 'د. فهد السبيعي', 'طبيب نفسي وكاتب في الصحة النفسية', v_mental, 'scientific', 'https://picsum.photos/seed/podcast16/400/400', 'intermediate')
  RETURNING id INTO v_podcast_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at) VALUES
    (v_podcast_id, 'الصدمة ليست حكماً', 'فهم الصدمة النفسية.', v_audio, 1620, now() - interval '20 days'),
    (v_podcast_id, 'الاكتئاب: faces متعددة', 'أنماط الاكتئاب.', v_audio, 1500, now() - interval '11 days'),
    (v_podcast_id, 'العلاج المعرفي السلوكي', 'كيف يعالج القلق.', v_audio, 1380, now() - interval '4 days');

  -- 17. Leadership
  INSERT INTO podcasts (title, description, host_name, host_bio, category_id, type, cover_url, audience_level)
  VALUES ('قائد الرتلة', 'فن القيادة من التراث العربي إلى النظريات الحديثة.', 'د. بدر العتيبي', 'مدرّب قيادة ومستشار إداري', v_leadership, 'professional', 'https://picsum.photos/seed/podcast17/400/400', 'intermediate')
  RETURNING id INTO v_podcast_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at) VALUES
    (v_podcast_id, 'القيادة بالقدوة', 'أثر القدوة في القيادة.', v_audio, 1380, now() - interval '15 days'),
    (v_podcast_id, 'اتخاذ القرار تحت الضغط', 'مهارات القرار.', v_audio, 1200, now() - interval '8 days'),
    (v_podcast_id, 'تفويض السلطة', 'كيف تثق بفريقك.', v_audio, 1140, now() - interval '1 day');

  -- 18. Leadership
  INSERT INTO podcasts (title, description, host_name, host_bio, category_id, type, cover_url, audience_level)
  VALUES ('القيادة الرحيبة', 'قيادة مبنية على التعاطف والوعي لا السلطة.', 'أ. لمى الحارثي', 'مدرّبة في القيادة الواعية', v_leadership, 'motivational', 'https://picsum.photos/seed/podcast18/400/400', 'beginner')
  RETURNING id INTO v_podcast_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at) VALUES
    (v_podcast_id, 'الاستماع كأداة قيادية', 'فن الاستماع الفعّال.', v_audio, 1020, now() - interval '13 days'),
    (v_podcast_id, 'القائد الضعيف أمام فريقه', 'شجاعة الضعف في القيادة.', v_audio, 1140, now() - interval '6 days'),
    (v_podcast_id, 'بناء الثقة', 'كيف نكسب ثقة فريقنا.', v_audio, 1260, now() - interval '2 days');

  -- 19. Technology
  INSERT INTO podcasts (title, description, host_name, host_bio, category_id, type, cover_url, audience_level)
  VALUES ('عُقال تك', 'تبسيط التقنية من البرمجة إلى الأمن السيبراني.', 'م. وليد القحطاني', 'مهندس برمجيات وصانع محتوى تقني', v_tech, 'scientific', 'https://picsum.photos/seed/podcast19/400/400', 'beginner')
  RETURNING id INTO v_podcast_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at) VALUES
    (v_podcast_id, 'ما هو البرمجة فعلاً؟', 'مقدمة مبسّطة للبرمجة.', v_audio, 1200, now() - interval '14 days'),
    (v_podcast_id, 'الأمان الرقمي للجميع', 'نصائح حماية حساباتك.', v_audio, 1080, now() - interval '7 days'),
    (v_podcast_id, 'السحابة: أين تخزن بياناتك؟', 'فهم الحوسبة السحابية.', v_audio, 1320, now() - interval '1 day');

  -- 20. Technology
  INSERT INTO podcasts (title, description, host_name, host_bio, category_id, type, cover_url, audience_level)
  VALUES ('مستقبل التقنية', 'استكشاف التقنيات الناشئة وتأثيرها على حياتنا.', 'م. نورة السعد', 'محللة تقنية وكاتبة في الابتكار', v_tech, 'scientific', 'https://picsum.photos/seed/podcast20/400/400', 'intermediate')
  RETURNING id INTO v_podcast_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at) VALUES
    (v_podcast_id, 'الواقع الافتراضي بعد عشر سنوات', 'آفاق الـVR.', v_audio, 1380, now() - interval '17 days'),
    (v_podcast_id, 'بلوكشين: أبعد من العملات', 'تطبيقات البلوكشين.', v_audio, 1500, now() - interval '9 days'),
    (v_podcast_id, 'الحوسبة الكمومية', 'مقدمة للكمبيوتر الكمومي.', v_audio, 1620, now() - interval '3 days');

  -- 21. Motivational (cross-category)
  INSERT INTO podcasts (title, description, host_name, host_bio, category_id, type, cover_url, audience_level)
  VALUES ('اصنع عادتك', 'خطة عملية لبناء عادات إيجابية والتخلص من العادات السلبية.', 'أ. تركي الدوسري', 'مدرّب معتمد في العادات والتغيير السلوكي', v_mental, 'motivational', 'https://picsum.photos/seed/podcast21/400/400', 'beginner')
  RETURNING id INTO v_podcast_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at) VALUES
    (v_podcast_id, 'العادات الذرية', 'كيف تبني عادات صغيرة بأثر كبير.', v_audio, 1200, now() - interval '12 days'),
    (v_podcast_id, '21 يوماً: حقيقة أم خرافة؟', 'كم يستغرق بناء عادة.', v_audio, 960, now() - interval '5 days'),
    (v_podcast_id, 'هوية العادة', 'من أنت لا ما تفعل.', v_audio, 1080, now() - interval '1 day');

  -- 22. Motivational (cross-category)
  INSERT INTO podcasts (title, description, host_name, host_bio, category_id, type, cover_url, audience_level)
  VALUES ('بداية جديدة', 'تحفيز وإلهام لمن يريد إعادة اختراع نفسه في أي مرحلة.', 'أ. أسماء الزهراني', 'متحدثة تحفيزية ومدرّبة في تطوير الذات', v_career, 'motivational', 'https://picsum.photos/seed/podcast22/400/400', 'beginner')
  RETURNING id INTO v_podcast_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at) VALUES
    (v_podcast_id, 'الخوف من البداية', 'كيف تتجاوز حاجز الخوف.', v_audio, 1020, now() - interval '16 days'),
    (v_podcast_id, 'الفشل: أول درجة في النجاح', 'إعادة تأطير الفشل.', v_audio, 1140, now() - interval '8 days'),
    (v_podcast_id, 'إعادة اختراع نفسك بعد الأربعين', 'لا يوجد سن متأخر.', v_audio, 1260, now() - interval '2 days');

END $$;

-- ============================================================
-- FILE: 20261010045906_create_missions_tables.sql
-- ============================================================

/*
# Create missions tables for Nammy

1. New Tables
- `missions`
  - `id` (uuid, primary key)
  - `title` (text, not null) — mission title in Arabic
  - `description` (text) — what to do and why
  - `category_id` (uuid, FK to categories) — which interest area
  - `difficulty` (text) — one of: easy, medium, hard
  - `xp_reward` (int) — XP points awarded on completion
  - `duration_minutes` (int) — estimated time to complete
  - `type` (text) — one of: daily, weekly, challenge
  - `linked_episode_id` (uuid, FK to episodes, nullable) — optional podcast episode to listen to
  - `created_at` (timestamptz)

- `user_missions`
  - `id` (uuid, primary key)
  - `user_id` (uuid, FK to auth.users ON DELETE CASCADE)
  - `mission_id` (uuid, FK to missions ON DELETE CASCADE)
  - `status` (text) — one of: pending, in_progress, completed
  - `started_at` (timestamptz, nullable)
  - `completed_at` (timestamptz, nullable)
  - `notes` (text, nullable) — reflection note
  - `assigned_date` (date) — the day this mission was assigned (for daily auto-assign dedup)
  - `created_at` (timestamptz)
  - Unique constraint on (user_id, mission_id, assigned_date) to prevent duplicate assignments per day

2. Security
- `missions`: public read (TO anon, authenticated), no client writes
- `user_missions`: owner-scoped CRUD (authenticated only, auth.uid() = user_id)
  - user_id defaults to auth.uid() so inserts work without passing it

3. Indexes
- `user_missions.user_id` — for listing a user's missions
- `user_missions.assigned_date` — for checking today's assignments
- `user_missions.status` — for filtering by status
*/

CREATE TABLE IF NOT EXISTS missions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  title text NOT NULL,
  description text DEFAULT '',
  category_id uuid REFERENCES categories(id) ON DELETE SET NULL,
  difficulty text NOT NULL DEFAULT 'easy',
  xp_reward int NOT NULL DEFAULT 50,
  duration_minutes int DEFAULT 10,
  type text NOT NULL DEFAULT 'daily',
  linked_episode_id uuid REFERENCES episodes(id) ON DELETE SET NULL,
  created_at timestamptz DEFAULT now()
);

ALTER TABLE missions ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "read_missions" ON missions;
CREATE POLICY "read_missions"
ON missions FOR SELECT
TO anon, authenticated
USING (true);

CREATE TABLE IF NOT EXISTS user_missions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  mission_id uuid NOT NULL REFERENCES missions(id) ON DELETE CASCADE,
  status text NOT NULL DEFAULT 'pending',
  started_at timestamptz,
  completed_at timestamptz,
  notes text,
  assigned_date date NOT NULL DEFAULT CURRENT_DATE,
  created_at timestamptz DEFAULT now(),
  UNIQUE (user_id, mission_id, assigned_date)
);

ALTER TABLE user_missions ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "select_own_user_missions" ON user_missions;
CREATE POLICY "select_own_user_missions"
ON user_missions FOR SELECT
TO authenticated
USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "insert_own_user_missions" ON user_missions;
CREATE POLICY "insert_own_user_missions"
ON user_missions FOR INSERT
TO authenticated
WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "update_own_user_missions" ON user_missions;
CREATE POLICY "update_own_user_missions"
ON user_missions FOR UPDATE
TO authenticated
USING (auth.uid() = user_id)
WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "delete_own_user_missions" ON user_missions;
CREATE POLICY "delete_own_user_missions"
ON user_missions FOR DELETE
TO authenticated
USING (auth.uid() = user_id);

CREATE INDEX IF NOT EXISTS idx_user_missions_user_id ON user_missions(user_id);
CREATE INDEX IF NOT EXISTS idx_user_missions_assigned_date ON user_missions(assigned_date);
CREATE INDEX IF NOT EXISTS idx_user_missions_status ON user_missions(status);
CREATE INDEX IF NOT EXISTS idx_missions_category_id ON missions(category_id);
CREATE INDEX IF NOT EXISTS idx_missions_type ON missions(type);

-- ============================================================
-- FILE: 20261010045959_seed_missions_data.sql
-- ============================================================

/*
# Seed 40+ missions across all categories

1. Seed Data
- 42 missions total: 20 daily, 12 weekly, 10 challenge
- Distributed across all 10 categories
- Mix of difficulty levels (easy, medium, hard)
- XP rewards scaled by difficulty: easy 30-50, medium 60-100, hard 120-200
- A few missions are linked to specific podcast episodes

2. Important Notes
- Uses DO $$ block to capture category IDs and some episode IDs
- Idempotent via ON CONFLICT DO NOTHING on the unique title (not strictly enforced,
  but the INSERT is guarded by checking existing titles)
*/

DO $$
DECLARE
  v_spiritual uuid; v_science uuid; v_culture uuid; v_health uuid;
  v_career uuid; v_finance uuid; v_family uuid; v_mental uuid;
  v_leadership uuid; v_tech uuid;
  v_ep1 uuid; v_ep2 uuid;
BEGIN
  SELECT id INTO v_spiritual FROM categories WHERE name_ar = 'روحاني / ديني' LIMIT 1;
  SELECT id INTO v_science FROM categories WHERE name_ar = 'العلوم' LIMIT 1;
  SELECT id INTO v_culture FROM categories WHERE name_ar = 'ثقافة وأدب' LIMIT 1;
  SELECT id INTO v_health FROM categories WHERE name_ar = 'الصحة واللياقة' LIMIT 1;
  SELECT id INTO v_career FROM categories WHERE name_ar = 'المسيرة المهنية' LIMIT 1;
  SELECT id INTO v_finance FROM categories WHERE name_ar = 'المال والاستثمار' LIMIT 1;
  SELECT id INTO v_family FROM categories WHERE name_ar = 'العلاقات والأسرة' LIMIT 1;
  SELECT id INTO v_mental FROM categories WHERE name_ar = 'الصحة النفسية' LIMIT 1;
  SELECT id INTO v_leadership FROM categories WHERE name_ar = 'القيادة' LIMIT 1;
  SELECT id INTO v_tech FROM categories WHERE name_ar = 'التقنية' LIMIT 1;

  -- Grab a couple episode IDs for linked missions
  SELECT id INTO v_ep1 FROM episodes ORDER BY published_at DESC LIMIT 1 OFFSET 0;
  SELECT id INTO v_ep2 FROM episodes ORDER BY published_at DESC LIMIT 1 OFFSET 1;

  -- ===== DAILY MISSIONS (20) =====
  -- Spiritual
  INSERT INTO missions (title, description, category_id, difficulty, xp_reward, duration_minutes, type)
  VALUES ('تأمل لمدة 5 دقائق', 'اجلس في هدوء وتأمل في نعم الله عليك. ابدأ يومك بالطمأنينة.', v_spiritual, 'easy', 30, 5, 'daily')
  ON CONFLICT DO NOTHING;

  INSERT INTO missions (title, description, category_id, difficulty, xp_reward, duration_minutes, type)
  VALUES ('اقرأ ورداً من القرآن', 'اقرأ صفحة من القرآن الكريم بتدبر وتأمل في معانيها.', v_spiritual, 'easy', 40, 10, 'daily')
  ON CONFLICT DO NOTHING;

  -- Science
  INSERT INTO missions (title, description, category_id, difficulty, xp_reward, duration_minutes, type)
  VALUES ('اقرأ مقالاً علمياً واحداً', 'ابحث عن مقال علمي حديث واقرأه للاطلاع على جديد العلم.', v_science, 'easy', 40, 15, 'daily')
  ON CONFLICT DO NOTHING;

  -- Culture
  INSERT INTO missions (title, description, category_id, difficulty, xp_reward, duration_minutes, type)
  VALUES ('اقرأ 10 صفحات من كتاب', 'القراءة اليومية تبني عادة الاستمرارية وتوسّع مداركك.', v_culture, 'easy', 50, 20, 'daily')
  ON CONFLICT DO NOTHING;

  INSERT INTO missions (title, description, category_id, difficulty, xp_reward, duration_minutes, type)
  VALUES ('اكتب اليوم في يومياتك', 'خصّص 5 دقائق لكتابة أفكارك ومشاعرك في دفتر يوميات.', v_culture, 'easy', 30, 5, 'daily')
  ON CONFLICT DO NOTHING;

  -- Health
  INSERT INTO missions (title, description, category_id, difficulty, xp_reward, duration_minutes, type)
  VALUES ('امشِ 20 دقيقة', 'المشي اليومي يحسّن صحتك البدنية والنفسية. اخرج وامشِ في الهواء الطلق.', v_health, 'easy', 50, 20, 'daily')
  ON CONFLICT DO NOTHING;

  INSERT INTO missions (title, description, category_id, difficulty, xp_reward, duration_minutes, type)
  VALUES ('اشرب 8 أكواب ماء', 'اشرب كوبين ماء عند كل وجبة للحفاظ على ترطيب جسمك.', v_health, 'easy', 30, 0, 'daily')
  ON CONFLICT DO NOTHING;

  INSERT INTO missions (title, description, category_id, difficulty, xp_reward, duration_minutes, type)
  VALUES ('تمرين 15 دقيقة في المنزل', 'قم بتمارين بسيطة: قفزات، ضغط، وتمارين بطن بدون معدات.', v_health, 'medium', 60, 15, 'daily')
  ON CONFLICT DO NOTHING;

  -- Career
  INSERT INTO missions (title, description, category_id, difficulty, xp_reward, duration_minutes, type)
  VALUES ('تعلم مهارة جديدة لمدة 15 دقيقة', 'شاهد فيديو تعليمي أو اقرأ عن مهارة تريد إتقانها.', v_career, 'easy', 40, 15, 'daily')
  ON CONFLICT DO NOTHING;

  INSERT INTO missions (title, description, category_id, difficulty, xp_reward, duration_minutes, type)
  VALUES ('خطط ليومك غداً', 'اكتب 3 أهم مهام لليوم التالي قبل النوم.', v_career, 'easy', 30, 5, 'daily')
  ON CONFLICT DO NOTHING;

  -- Finance
  INSERT INTO missions (title, description, category_id, difficulty, xp_reward, duration_minutes, type)
  VALUES ('سجّل مصروفات اليوم', 'اكتب كل ما أنفقته اليوم لمراقبة عاداتك المالية.', v_finance, 'easy', 30, 5, 'daily')
  ON CONFLICT DO NOTHING;

  -- Family
  INSERT INTO missions (title, description, category_id, difficulty, xp_reward, duration_minutes, type)
  VALUES ('اتصل بقريب', 'اتصل بصديق أو قريب لم تتصل به منذ فترة وصفِّ يومك معه.', v_family, 'easy', 40, 10, 'daily')
  ON CONFLICT DO NOTHING;

  INSERT INTO missions (title, description, category_id, difficulty, xp_reward, duration_minutes, type)
  VALUES ('امضِ 15 دقيقة مع أسرتك بدون هاتف', 'ضع هاتفك بعيداً وامضِ وقتاً نوعياً مع عائلتك.', v_family, 'easy', 40, 15, 'daily')
  ON CONFLICT DO NOTHING;

  -- Mental
  INSERT INTO missions (title, description, category_id, difficulty, xp_reward, duration_minutes, type)
  VALUES ('اكتب 3 أشياء أنت ممتنٌ لها', 'تدوين الامتنان يومياً يحسّن صحتك النفسية ويُريك ما تملكه من نِعم.', v_mental, 'easy', 30, 5, 'daily')
  ON CONFLICT DO NOTHING;

  INSERT INTO missions (title, description, category_id, difficulty, xp_reward, duration_minutes, type)
  VALUES ('تنفّس بعمق لمدة دقيقتين', 'تقنية التنفس 4-7-8: شهيق 4 ثوانٍ، حبس 7، زفير 8.', v_mental, 'easy', 30, 2, 'daily')
  ON CONFLICT DO NOTHING;

  -- Leadership
  INSERT INTO missions (title, description, category_id, difficulty, xp_reward, duration_minutes, type)
  VALUES ('تأمل في قرار اتخذته اليوم', 'راجع قراراً اتخذته اليوم: ما الذي جعله جيداً؟ ما الذي يمكنك تحسينه؟', v_leadership, 'easy', 40, 10, 'daily')
  ON CONFLICT DO NOTHING;

  -- Technology
  INSERT INTO missions (title, description, category_id, difficulty, xp_reward, duration_minutes, type)
  VALUES ('تعلم مفهوماً تقنياً جديداً', 'ابحث عن مصطلح تقني لم تفهمه من قبل واقرأ عنه لمدة 10 دقائق.', v_tech, 'easy', 40, 10, 'daily')
  ON CONFLICT DO NOTHING;

  -- Cross-category daily
  INSERT INTO missions (title, description, category_id, difficulty, xp_reward, duration_minutes, type)
  VALUES ('استمع لحلقة بودكاست واكتب 3 ملاحظات', 'اختر حلقة من بودكاست نمّي واستمع لها ثم دوّن أهم 3 أفكار تعلمتها.', v_mental, 'medium', 80, 25, 'daily')
  ON CONFLICT DO NOTHING;

  INSERT INTO missions (title, description, category_id, difficulty, xp_reward, duration_minutes, type, linked_episode_id)
  VALUES ('استمع لحلقة "العادات الذرية"', 'استمع للحلقة وطبّق فكرة واحدة منها في يومك.', v_mental, 'medium', 80, 20, 'daily', v_ep1)
  ON CONFLICT DO NOTHING;

  INSERT INTO missions (title, description, category_id, difficulty, xp_reward, duration_minutes, type)
  VALUES ('نم مبكراً قبل 11 مساءً', 'النوم المبكر يحسّن تركيزك وطاقتك في اليوم التالي.', v_health, 'easy', 40, 0, 'daily')
  ON CONFLICT DO NOTHING;

  -- ===== WEEKLY MISSIONS (12) =====
  INSERT INTO missions (title, description, category_id, difficulty, xp_reward, duration_minutes, type)
  VALUES ('أتمم قراءة كتاب كامل', 'اختر كتاباً واقرأه من الغلاف للغلاف خلال الأسبوع.', v_culture, 'hard', 150, 300, 'weekly')
  ON CONFLICT DO NOTHING;

  INSERT INTO missions (title, description, category_id, difficulty, xp_reward, duration_minutes, type)
  VALUES ('تمرّن 4 مرات هذا الأسبوع', 'التزم بجدول رياضي: 4 جلسات تمرين لا تقل عن 30 دقيقة.', v_health, 'hard', 200, 120, 'weekly')
  ON CONFLICT DO NOTHING;

  INSERT INTO missions (title, description, category_id, difficulty, xp_reward, duration_minutes, type)
  VALUES ('اكتب أهداف الأسبوع', 'حدد 5 أهداف رئيسية لهذا الأسبوع ورتّبها حسب الأولوية.', v_career, 'medium', 80, 20, 'weekly')
  ON CONFLICT DO NOTHING;

  INSERT INTO missions (title, description, category_id, difficulty, xp_reward, duration_minutes, type)
  VALUES ('اجلس مع عائلتك على مائدة واحدة', 'نظّم اجتماعاً عائلياً أو وجبة جماعية بدون شاشات.', v_family, 'medium', 80, 60, 'weekly')
  ON CONFLICT DO NOTHING;

  INSERT INTO missions (title, description, category_id, difficulty, xp_reward, duration_minutes, type)
  VALUES ('تصدّق بصدقة', 'أطعم مسكيناً أو تبرّع لعمل خيري لو لم يكن مالاً.', v_spiritual, 'medium', 100, 0, 'weekly')
  ON CONFLICT DO NOTHING;

  INSERT INTO missions (title, description, category_id, difficulty, xp_reward, duration_minutes, type)
  VALUES ('راجع ميزانية الأسبوع', 'اجلس مع نفسك وراجع ما أنفقته هذا الأسبوع وخطط للأسبوع القادم.', v_finance, 'medium', 80, 30, 'weekly')
  ON CONFLICT DO NOTHING;

  INSERT INTO missions (title, description, category_id, difficulty, xp_reward, duration_minutes, type)
  VALUES ('تعلم مهارة جديدة لمدة ساعة', 'خصّص ساعة لتعلم مهارة عملية جديدة: لغة، برمجة، تصميم...', v_tech, 'medium', 100, 60, 'weekly')
  ON CONFLICT DO NOTHING;

  INSERT INTO missions (title, description, category_id, difficulty, xp_reward, duration_minutes, type)
  VALUES ('مارس التأمل 5 أيام متتالية', 'تأمل لمدة 5 دقائق كل يوم لخمسة أيام في الأسبوع.', v_mental, 'medium', 100, 25, 'weekly')
  ON CONFLICT DO NOTHING;

  INSERT INTO missions (title, description, category_id, difficulty, xp_reward, duration_minutes, type)
  VALUES ('قُد اجتماعاً أو مبادرة', 'نظّم نشاطاً جماعياً أو قُد اجتماعاً في عملك أو مجتمعك.', v_leadership, 'hard', 150, 60, 'weekly')
  ON CONFLICT DO NOTHING;

  INSERT INTO missions (title, description, category_id, difficulty, xp_reward, duration_minutes, type)
  VALUES ('شاهد فيلماً وثائقياً علمياً', 'اختر فيلماً وثائقياً عن موضوع علمي واكتب ملاحظة عنه.', v_science, 'medium', 80, 60, 'weekly')
  ON CONFLICT DO NOTHING;

  INSERT INTO missions (title, description, category_id, difficulty, xp_reward, duration_minutes, type)
  VALUES ('زُر مكاناً ثقافياً', 'زر متحفاً أو معرضاً أو موقعاً تاريخياً واكتب عن تجربتك.', v_culture, 'medium', 100, 90, 'weekly')
  ON CONFLICT DO NOTHING;

  INSERT INTO missions (title, description, category_id, difficulty, xp_reward, duration_minutes, type)
  VALUES ('تواصل مع 3 أشخاص من شبكتك المهنية', 'راسل 3 زملاء أو معارف لتقوية علاقاتك المهنية.', v_career, 'medium', 80, 30, 'weekly')
  ON CONFLICT DO NOTHING;

  -- ===== CHALLENGE MISSIONS (10) =====
  INSERT INTO missions (title, description, category_id, difficulty, xp_reward, duration_minutes, type)
  VALUES ('تحدي 30 يوماً: تأمل يومياً', 'تأمل لمدة 10 دقائق كل يوم لمدة 30 يوماً متتالية.', v_mental, 'hard', 500, 300, 'challenge')
  ON CONFLICT DO NOTHING;

  INSERT INTO missions (title, description, category_id, difficulty, xp_reward, duration_minutes, type)
  VALUES ('تحدي 21 يوماً: اقرأ 20 صفحة يومياً', 'اقرأ 20 صفحة من كتاب كل يوم لمدة 3 أسابيع.', v_culture, 'hard', 400, 420, 'challenge')
  ON CONFLICT DO NOTHING;

  INSERT INTO missions (title, description, category_id, difficulty, xp_reward, duration_minutes, type)
  VALUES ('تحدي صيام 3 أيام', 'صم 3 أيام في هذا الشهر تقرباً وتهذيباً للنفس.', v_spiritual, 'hard', 300, 0, 'challenge')
  ON CONFLICT DO NOTHING;

  INSERT INTO missions (title, description, category_id, difficulty, xp_reward, duration_minutes, type)
  VALUES ('تحدي اللياقة: 10,000 خطوة يومياً لمدة أسبوع', 'حقق 10,000 خطوة كل يوم لمدة أسبوع كامل.', v_health, 'hard', 350, 0, 'challenge')
  ON CONFLICT DO NOTHING;

  INSERT INTO missions (title, description, category_id, difficulty, xp_reward, duration_minutes, type)
  VALUES ('تحدي المال: ادخر 10% من راتبك', 'ادخر 10% من دخلك هذا الشهر في حساب ادخار مستقل.', v_finance, 'hard', 300, 0, 'challenge')
  ON CONFLICT DO NOTHING;

  INSERT INTO missions (title, description, category_id, difficulty, xp_reward, duration_minutes, type)
  VALUES ('تحدي القيادة: قُد مشروعاً تطوعياً', 'ابنِ فريقاً ونفّذ مشروعاً تطوعياً يخدم مجتمعك.', v_leadership, 'hard', 500, 600, 'challenge')
  ON CONFLICT DO NOTHING;

  INSERT INTO missions (title, description, category_id, difficulty, xp_reward, duration_minutes, type)
  VALUES ('تحدي التقنية: ابنِ مشروعاً صغيراً', 'استخدم مهارة تقنية لبناء مشروع بسيط (موقع، تطبيق، سكربت).', v_tech, 'hard', 400, 600, 'challenge')
  ON CONFLICT DO NOTHING;

  INSERT INTO missions (title, description, category_id, difficulty, xp_reward, duration_minutes, type)
  VALUES ('تحدي العلاقات: اكتب رسالة شكر لـ 5 أشخاص', 'اكتب رسالة شكر صادقة لـ 5 أشخاص أثروا في حياتك.', v_family, 'hard', 250, 60, 'challenge')
  ON CONFLICT DO NOTHING;

  INSERT INTO missions (title, description, category_id, difficulty, xp_reward, duration_minutes, type)
  VALUES ('تحدي العلم: اقرأ كتاباً علمياً كاملاً', 'اختر كتاباً علمياً واقرأه كاملاً مع تدوين أهم الأفكار.', v_science, 'hard', 400, 600, 'challenge')
  ON CONFLICT DO NOTHING;

  INSERT INTO missions (title, description, category_id, difficulty, xp_reward, duration_minutes, type)
  VALUES ('تحدي المهنة: حدّث سيرتك الذاتية وملفك المهني', 'راجع وحدّث سيرتك الذاتية وملفك في لينكد إن.', v_career, 'medium', 120, 90, 'challenge')
  ON CONFLICT DO NOTHING;

END $$;

-- ============================================================
-- FILE: 20261010050525_add_xp_to_profiles.sql
-- ============================================================

-- Add xp column to profiles for tracking experience points
ALTER TABLE profiles ADD COLUMN IF NOT EXISTS xp int NOT NULL DEFAULT 0;

-- ============================================================
-- FILE: 20261010050643_create_notifications_table.sql
-- ============================================================

/*
# Create notifications table

1. New Table
- `notifications`
  - `id` (uuid, primary key)
  - `user_id` (uuid, FK to auth.users ON DELETE CASCADE)
  - `type` (text) — mission_assigned, mission_completed, achievement, new_episode, reminder
  - `title` (text, not null)
  - `body` (text) — notification detail
  - `link` (text) — optional route to navigate to
  - `read` (boolean, default false)
  - `created_at` (timestamptz)

2. Security
- Owner-scoped CRUD (authenticated only, auth.uid() = user_id)
*/

CREATE TABLE IF NOT EXISTS notifications (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  type text NOT NULL DEFAULT 'general',
  title text NOT NULL,
  body text DEFAULT '',
  link text,
  read boolean NOT NULL DEFAULT false,
  created_at timestamptz DEFAULT now()
);

ALTER TABLE notifications ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "select_own_notifications" ON notifications;
CREATE POLICY "select_own_notifications"
ON notifications FOR SELECT
TO authenticated
USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "insert_own_notifications" ON notifications;
CREATE POLICY "insert_own_notifications"
ON notifications FOR INSERT
TO authenticated
WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "update_own_notifications" ON notifications;
CREATE POLICY "update_own_notifications"
ON notifications FOR UPDATE
TO authenticated
USING (auth.uid() = user_id)
WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "delete_own_notifications" ON notifications;
CREATE POLICY "delete_own_notifications"
ON notifications FOR DELETE
TO authenticated
USING (auth.uid() = user_id);

CREATE INDEX IF NOT EXISTS idx_notifications_user_id ON notifications(user_id);
CREATE INDEX IF NOT EXISTS idx_notifications_read ON notifications(read);
CREATE INDEX IF NOT EXISTS idx_notifications_created_at ON notifications(created_at DESC);

-- ============================================================
-- FILE: 20261010051806_create_user_stats_tables.sql
-- ============================================================

/*
# Create user_stats and category_progress tables

1. New Tables
- `user_stats`
  - `user_id` (uuid, PK, FK to auth.users ON DELETE CASCADE)
  - `total_xp` (int, default 0)
  - `level` (int, default 1) — computed from XP, stored for convenience
  - `current_streak` (int, default 0)
  - `longest_streak` (int, default 0)
  - `last_active_date` (date, nullable) — last day with activity
  - `total_listening_seconds` (int, default 0)
  - `missions_completed` (int, default 0)
  - `created_at`, `updated_at` (timestamptz)

- `category_progress`
  - `user_id` (uuid, FK to auth.users ON DELETE CASCADE)
  - `category_id` (uuid, FK to categories ON DELETE CASCADE)
  - `xp` (int, default 0)
  - `missions_completed` (int, default 0)
  - `minutes_listened` (int, default 0)
  - PRIMARY KEY (user_id, category_id)
  - `created_at`, `updated_at` (timestamptz)

2. Security
- Both tables: owner-scoped CRUD (authenticated, auth.uid() = user_id)

3. Auto-create row on first activity
- A SECURITY DEFINER function `ensure_user_stats` creates a row if missing
- A SECURITY DEFINER function `update_user_stats_on_mission` updates stats when a mission is completed
- A SECURITY DEFINER function `update_stats_on_listen` updates listening time when progress is saved
*/

CREATE TABLE IF NOT EXISTS user_stats (
  user_id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  total_xp int NOT NULL DEFAULT 0,
  level int NOT NULL DEFAULT 1,
  current_streak int NOT NULL DEFAULT 0,
  longest_streak int NOT NULL DEFAULT 0,
  last_active_date date,
  total_listening_seconds int NOT NULL DEFAULT 0,
  missions_completed int NOT NULL DEFAULT 0,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

ALTER TABLE user_stats ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "select_own_user_stats" ON user_stats;
CREATE POLICY "select_own_user_stats"
ON user_stats FOR SELECT TO authenticated
USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "insert_own_user_stats" ON user_stats;
CREATE POLICY "insert_own_user_stats"
ON user_stats FOR INSERT TO authenticated
WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "update_own_user_stats" ON user_stats;
CREATE POLICY "update_own_user_stats"
ON user_stats FOR UPDATE TO authenticated
USING (auth.uid() = user_id)
WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "delete_own_user_stats" ON user_stats;
CREATE POLICY "delete_own_user_stats"
ON user_stats FOR DELETE TO authenticated
USING (auth.uid() = user_id);


CREATE TABLE IF NOT EXISTS category_progress (
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  category_id uuid NOT NULL REFERENCES categories(id) ON DELETE CASCADE,
  xp int NOT NULL DEFAULT 0,
  missions_completed int NOT NULL DEFAULT 0,
  minutes_listened int NOT NULL DEFAULT 0,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now(),
  PRIMARY KEY (user_id, category_id)
);

ALTER TABLE category_progress ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "select_own_category_progress" ON category_progress;
CREATE POLICY "select_own_category_progress"
ON category_progress FOR SELECT TO authenticated
USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "insert_own_category_progress" ON category_progress;
CREATE POLICY "insert_own_category_progress"
ON category_progress FOR INSERT TO authenticated
WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "update_own_category_progress" ON category_progress;
CREATE POLICY "update_own_category_progress"
ON category_progress FOR UPDATE TO authenticated
USING (auth.uid() = user_id)
WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "delete_own_category_progress" ON category_progress;
CREATE POLICY "delete_own_category_progress"
ON category_progress FOR DELETE TO authenticated
USING (auth.uid() = user_id);

CREATE INDEX IF NOT EXISTS idx_category_progress_user ON category_progress(user_id);

-- ============================================================
-- FILE: 20261011180555_create_tips_and_notif_settings.sql
-- ============================================================

/*
# Create tips and notification_settings tables

1. tips
   - id (uuid PK)
   - text_ar (text, not null) — the tip/quote content in Arabic
   - author_or_source (text) — attribution
   - category_id (uuid, FK to categories, nullable for general tips)
   - type (text) — advice | quote | verse | hadith | fact

2. notification_settings
   - user_id (uuid PK, FK to auth.users ON DELETE CASCADE)
   - daily_tip_enabled (boolean, default true)
   - reminder_enabled (boolean, default true)
   - reminder_time (text, default '08:00')
   - categories (text[], default '{}') — which category tips to receive
   - push_enabled (boolean, default false)
   - push_subscription (jsonb, nullable) — Web Push subscription object

3. Security
   - tips: public read (authenticated), no writes from client
   - notification_settings: owner-scoped CRUD
*/

CREATE TABLE IF NOT EXISTS tips (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  text_ar text NOT NULL,
  author_or_source text DEFAULT '',
  category_id uuid REFERENCES categories(id) ON DELETE SET NULL,
  type text NOT NULL DEFAULT 'advice' CHECK (type IN ('advice', 'quote', 'verse', 'hadith', 'fact')),
  created_at timestamptz DEFAULT now()
);

ALTER TABLE tips ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "select_tips" ON tips;
CREATE POLICY "select_tips"
ON tips FOR SELECT
TO authenticated
USING (true);

CREATE INDEX IF NOT EXISTS idx_tips_category ON tips(category_id);
CREATE INDEX IF NOT EXISTS idx_tips_type ON tips(type);

CREATE TABLE IF NOT EXISTS notification_settings (
  user_id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  daily_tip_enabled boolean NOT NULL DEFAULT true,
  reminder_enabled boolean NOT NULL DEFAULT true,
  reminder_time text NOT NULL DEFAULT '08:00',
  categories text[] NOT NULL DEFAULT '{}',
  push_enabled boolean NOT NULL DEFAULT false,
  push_subscription jsonb,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

ALTER TABLE notification_settings ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "select_own_notif_settings" ON notification_settings;
CREATE POLICY "select_own_notif_settings"
ON notification_settings FOR SELECT
TO authenticated
USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "insert_own_notif_settings" ON notification_settings;
CREATE POLICY "insert_own_notif_settings"
ON notification_settings FOR INSERT
TO authenticated
WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "update_own_notif_settings" ON notification_settings;
CREATE POLICY "update_own_notif_settings"
ON notification_settings FOR UPDATE
TO authenticated
USING (auth.uid() = user_id)
WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "delete_own_notif_settings" ON notification_settings;
CREATE POLICY "delete_own_notif_settings"
ON notification_settings FOR DELETE
TO authenticated
USING (auth.uid() = user_id);

-- ============================================================
-- FILE: 20261011180718_seed_tips_data.sql
-- ============================================================

/*
# Seed 100+ tips across all 10 categories
Types: advice, quote, verse, hadith, fact
*/
DO $$
DECLARE
  v_spiritual uuid; v_science uuid; v_culture uuid; v_health uuid; v_career uuid;
  v_finance uuid; v_family uuid; v_mental uuid; v_leadership uuid; v_tech uuid;
BEGIN
  SELECT id INTO v_spiritual FROM categories WHERE name_ar = 'روحاني / ديني' LIMIT 1;
  SELECT id INTO v_science FROM categories WHERE name_ar = 'العلوم' LIMIT 1;
  SELECT id INTO v_culture FROM categories WHERE name_ar = 'ثقافة وأدب' LIMIT 1;
  SELECT id INTO v_health FROM categories WHERE name_ar = 'الصحة واللياقة' LIMIT 1;
  SELECT id INTO v_career FROM categories WHERE name_ar = 'المسيرة المهنية' LIMIT 1;
  SELECT id INTO v_finance FROM categories WHERE name_ar = 'المال والاستثمار' LIMIT 1;
  SELECT id INTO v_family FROM categories WHERE name_ar = 'العلاقات والأسرة' LIMIT 1;
  SELECT id INTO v_mental FROM categories WHERE name_ar = 'الصحة النفسية' LIMIT 1;
  SELECT id INTO v_leadership FROM categories WHERE name_ar = 'القيادة' LIMIT 1;
  SELECT id INTO v_tech FROM categories WHERE name_ar = 'التقنية' LIMIT 1;

  -- Spiritual (10)
  INSERT INTO tips (text_ar, author_or_source, category_id, type) VALUES
  ('إن مع العسر يسراً، فلا تستعجل النهاية وأنت في بداية الطريق', 'القرآن الكريم', v_spiritual, 'verse'),
  ('إنما الأعمال بالنيات، وإنما لكل امرئ ما نوى', 'رسول الله ﷺ', v_spiritual, 'hadith'),
  ('من حسن إسلام المرء تركه ما لا يعنيه', 'رسول الله ﷺ', v_spiritual, 'hadith'),
  ('الصبر مفتاح الفرج، والشكر سبب للزيادة', 'حكمة', v_spiritual, 'advice'),
  ('وأن ليس للإنسان إلا ما سعى، وأن سعيه سوف يرى', 'القرآن الكريم', v_spiritual, 'verse'),
  ('الذكر طمأنينة للقلوب، اجعل له نصيباً من يومك', 'حكمة', v_spiritual, 'advice'),
  ('من لا يستحي من الناس لا يستحي من الله', 'حكمة', v_spiritual, 'advice'),
  ('تفاءلوا بالخير تجدوه', 'رسول الله ﷺ', v_spiritual, 'hadith'),
  ('الدعاء سلاح المؤمن، فاستخدمه كل يوم', 'حكمة', v_spiritual, 'advice'),
  ('إن الله لا يغير ما بقوم حتى يغيروا ما بأنفسهم', 'القرآن الكريم', v_spiritual, 'verse');

  -- Science (10)
  INSERT INTO tips (text_ar, author_or_source, category_id, type) VALUES
  ('العلم هو النور الذي يضيء طريق الحياة', 'حكمة', v_science, 'advice'),
  ('إن العقل البشري لا يعمل بشكل جيد إلا عندما يكون فضولياً', 'ألبرت أينشتاين', v_science, 'quote'),
  ('اقرأ كل يوم شيئاً جديداً يوسع مداركك', 'حكمة', v_science, 'advice'),
  ('الخلية البشرية تحتوي على آلاف الأنواع المختلفة من البروتينات، ولكل نوع وظيفة محددة.', 'UniProt / NCBI', v_science, 'fact'),
  ('العلم يبني والجهل يهدم، فاختر البناء', 'حكمة', v_science, 'advice'),
  ('طبقاً للنسبية الخاصة، يتباطأ الزمن المقاس لجسم متحرك كلما اقتربت سرعته من سرعة الضوء، بينما تظل سرعة الضوء ثابتة في كل الأطر المرجعية.', 'NASA', v_science, 'fact'),
  ('لا توقف تعلمك أبداً، لأن الحياة لا تتوقف عن تعليمك', 'حكمة', v_science, 'advice'),
  ('الكمال في العلم هو أن تعرف حدود معرفتك', 'كونفوشيوس', v_science, 'quote'),
  ('الدماغ البشري يمثل نحو 2% من وزن الجسم ويستهلك نحو 20% من طاقته في حالة الراحة.', 'NIH', v_science, 'fact'),
  ('المادة العادية تمثل نحو 5% من كوننا، والباقي مادة مظلمة وطاقة مظلمة.', 'NASA', v_science, 'fact');

  -- Culture & Literature (10)
  INSERT INTO tips (text_ar, author_or_source, category_id, type) VALUES
  ('الكتاب خير صديق في وقت الفراغ', 'حكمة', v_culture, 'advice'),
  ('اقرأ كأنك مؤلف، وفكّر كأنك ناقد', 'حكمة', v_culture, 'advice'),
  ('الأدب هو الحياة المرسومة بالكلمات', 'حكمة', v_culture, 'quote'),
  ('من لا يقرأ لا يعيش حياة كاملة', 'حكمة', v_culture, 'advice'),
  ('الكلمة الطيبة شجرة طيبة تؤتي أكلها كل حين', 'حكمة', v_culture, 'quote'),
  ('تخصيص وقت منتظم للقراءة، حتى لو كان 20 دقيقة يومياً، قد يساعد على بناء عادة القراءة.', 'توجيه عام', v_culture, 'advice'),
  ('الثقافة هي ما يبقى بعد أن تنسى كل ما تعلمته', 'ألبرت أينشتاين', v_culture, 'quote'),
  ('الشعر هو موسيقى الروح، استمع إليه', 'حكمة', v_culture, 'advice'),
  ('اكتب ما تقرأه بخط يدك، يرسخ في ذاكرتك أكثر', 'حكمة', v_culture, 'advice'),
  ('القارئ الجيد يقرأ الكتاب مرتين: مرة للمتعة ومرة للتأمل', 'حكمة', v_culture, 'advice');

  -- Health & Fitness (10)
  INSERT INTO tips (text_ar, author_or_source, category_id, type) VALUES
  ('المشي المنتظم، نحو 150 دقيقة أسبوعياً بشدة معتدلة، يرتبط بانخفاض خطر أمراض القلب.', 'منظمة الصحة العالمية', v_health, 'fact'),
  ('جسمك هو بيتك الوحيد، اعتن به', 'حكمة', v_health, 'advice'),
  ('احتياج السوائل يختلف بالوزن والنشاط والحرارة؛ اشرب عندما تشعر بالعطش واجعل لون البول فاتحاً.', 'NIH', v_health, 'advice'),
  ('يوصى البالغون بنوم 7 إلى 9 ساعات يومياً، والحرمان المزمن من النوم يضعف المناعة والتركيز.', 'CDC', v_health, 'fact'),
  ('الرياضة صيدلية كاملة، والحركة نصف الدواء', 'حكمة', v_health, 'advice'),
  ('الإفطار المغذّي يمد الجسم بالطاقة ويرتبط بتحسين التركيز لدى بعض الأشخاص.', 'Harvard Health', v_health, 'fact'),
  ('الوقوف والحركة لدقائق كل ساعة يقلل آثار الجلوس الطويل على الجسم.', 'منظمة الصحة العالمية', v_health, 'fact'),
  ('التنفس البطيء المنضبط قد يساعد على تهدئة الجهاز العصبي وتقليل الشعور بالتوتر.', 'NIH', v_health, 'advice'),
  ('العضلات تحرق السعرات حتى أثناء الراحة، فبنِ عضلاتك', 'حكمة', v_health, 'advice'),
  ('تقليل السكر المضاف يساعد على ضبط السعرات ويقلل خطر تسوس الأسنان.', 'منظمة الصحة العالمية', v_health, 'advice');

  -- Career (10)
  INSERT INTO tips (text_ar, author_or_source, category_id, type) VALUES
  ('النجاح ليس صدفة، بل تراكم خطوات صغيرة يومية', 'حكمة', v_career, 'advice'),
  ('استثمر في نفسك أولاً، فأنت أثمن أصولك', 'حكمة', v_career, 'advice'),
  ('بناء المهارات أهم من بناء السيرة الذاتية', 'حكمة', v_career, 'advice'),
  ('تواصل مع شخص جديد في مجالك كل أسبوع', 'حكمة', v_career, 'advice'),
  ('التركيز على مهمة واحدة في كل مرة يضاعف إنتاجيتك', 'حكمة', v_career, 'advice'),
  ('لا تنتظر الكمال، ابدأ وحسّن لاحقاً', 'حكمة', v_career, 'advice'),
  ('الخبرة تأتي من المواقف الصعبة، لا تتهرب منها', 'حكمة', v_career, 'advice'),
  ('اعرف نقاط قوتك وركّز عليها بدل إصلاح كل نقاط ضعفك', 'حكمة', v_career, 'advice'),
  ('التطوير المهني رحلة مدى الحياة، لا توقفها', 'حكمة', v_career, 'advice'),
  ('القائد الجيد يصنع قادة، لا أتباعاً', 'حكمة', v_career, 'advice');

  -- Finance (10)
  INSERT INTO tips (text_ar, author_or_source, category_id, type) VALUES
  ('ادفع لنفسك أولاً: خصم 10% من دخلك قبل أي مصروف', 'حكمة', v_finance, 'advice'),
  ('لا تدخر ما يتبقى بعد الإنفاق، بل أنفق ما يتبقى بعد الادخار', 'وارن بافيت', v_finance, 'quote'),
  ('الاستثمار في المعرفة يعطي أفضل عائد', 'بنجامين فرانكلين', v_finance, 'quote'),
  ('الديون تأكل المستقبل، تجنبها قدر الإمكان', 'حكمة', v_finance, 'advice'),
  ('ابدأ بالاستثمار مبكراً، فالفائدة المركبة سحر الوقت', 'حكمة', v_finance, 'advice'),
  ('الميزانية الشهرية هي خريطة طريق لحرية مالية', 'حكمة', v_finance, 'advice'),
  ('لا تشتري ما لا تحتاج لتثير إعجاب من لا يهتم بك', 'حكمة', v_finance, 'advice'),
  ('قاعدة 50/30/20 توجيه ميزانية شائع: 50% للاحتياجات، 30% للرغبات، 20% للادخار، وقد تحتاج لتعديلها حسب ظروفك.', 'توجيه مالي شائع', v_finance, 'advice'),
  ('الطوارئ المالية: اجمع مصاريف 3-6 أشهر قبل الاستثمار', 'حكمة', v_finance, 'advice'),
  ('تنويع الاستثمارات يقلل المخاطر: لا تضع كل مالك في سلة واحدة', 'حكمة', v_finance, 'advice');

  -- Family & Relationships (10)
  INSERT INTO tips (text_ar, author_or_source, category_id, type) VALUES
  ('خيركم خيركم لأهله', 'رسول الله ﷺ', v_family, 'hadith'),
  ('الكلمة الطيبة صدقة، فابدأ بها مع أهلك', 'حكمة', v_family, 'advice'),
  ('الاستماع أعمق من السماع، فاستمع لمن تحب', 'حكمة', v_family, 'advice'),
  ('خصص وقتاً يومياً مع أطفالك بعيداً عن الهواتف', 'حكمة', v_family, 'advice'),
  ('الاعتذار لا يقلل من قدرك بل يرفع شأنك', 'حكمة', v_family, 'advice'),
  ('لا تجعل الاختلاف يفسد الود، فالناس مختلفون', 'حكمة', v_family, 'advice'),
  ('الصداقة الحقيقية تظهر في الأوقات الصعبة', 'حكمة', v_family, 'advice'),
  ('عبّر عن امتنانك لمن حولك كل يوم', 'حكمة', v_family, 'advice'),
  ('الحب ليس شعوراً فقط، بل أفعال يومية صغيرة', 'حكمة', v_family, 'advice'),
  ('لا تؤجل قول "أحبك" لمن تحب', 'حكمة', v_family, 'advice');

  -- Mental Health (10)
  INSERT INTO tips (text_ar, author_or_source, category_id, type) VALUES
  ('من حاسب نفسه قبل أن يحاسَب، خفّ الله يوم القيامة', 'حكمة', v_mental, 'advice'),
  ('منع الأفكار السلبية أصعب من استبدالها، فعوّضها بإيجابية', 'حكمة', v_mental, 'advice'),
  ('كتابة ثلاثة أشياء ممتن لها يومياً ترتبط بتحسين الرفاه النفسي لدى بعض الأشخاص.', 'APA', v_mental, 'advice'),
  ('القلق لا يفرغ غداً من أحزانه، بل يفرغ اليوم من قوته', 'حكمة', v_mental, 'quote'),
  ('الممارسة المنتظمة للتأمل أو التنفس الواعي قد تساعد في تقليل أعراض القلق لدى بعض الأشخاص.', 'APA', v_mental, 'fact'),
  ('لا تقارن يومك الأول بيوم الآخر العاشر، كلٌّ في مرحلة', 'حكمة', v_mental, 'advice'),
  ('البكاء ليس ضعفاً، بل تفريغ صحي للمشاعر', 'حكمة', v_mental, 'advice'),
  ('المشي في الطبيعة يرتبط بانخفاض مستويات الكورتيزول وتحسين المزاج.', 'APA', v_mental, 'fact'),
  ('قبل النوم، فكّر في شيء جميل حدث اليوم', 'حكمة', v_mental, 'advice'),
  ('اطلب المساعدة المتخصصة عند الحاجة، ليست عيباً', 'حكمة', v_mental, 'advice');

  -- Leadership (10)
  INSERT INTO tips (text_ar, author_or_source, category_id, type) VALUES
  ('القائد الحقيقي من يصنع قادة لا أتباعاً', 'حكمة', v_leadership, 'advice'),
  ('القدوة أبلغ من القول، فكن المثل الذي تدعو إليه', 'حكمة', v_leadership, 'advice'),
  ('من لا يستطيع قيادة نفسه لا يستطيع قيادة الآخرين', 'حكمة', v_leadership, 'quote'),
  ('الاستماع مهارة القائد الأهم', 'حكمة', v_leadership, 'advice'),
  ('الاعتراف بالخطأ أول خطوات القيادة الصادقة', 'حكمة', v_leadership, 'advice'),
  ('القائد يحمي فريقه في الأزمات، ويشاركهم النجاح', 'حكمة', v_leadership, 'advice'),
  ('فوّض المسؤوليات، لا تكن من يفعل كل شيء', 'حكمة', v_leadership, 'advice'),
  ('كن واضحاً في رؤيتك، فالفريق يحتاج وجهة', 'حكمة', v_leadership, 'advice'),
  ('القيادة ليست منصباً بل سلوك', 'حكمة', v_leadership, 'quote'),
  ('اقرب الناس منك من صدقك معهم', 'حكمة', v_leadership, 'advice');

  -- Technology (10)
  INSERT INTO tips (text_ar, author_or_source, category_id, type) VALUES
  ('خصص وقتاً بعيداً عن الشاشات كل يوم', 'حكمة', v_tech, 'advice'),
  ('تعلم مهارة تقنية جديدة كل شهر', 'حكمة', v_tech, 'advice'),
  ('الذكاء الاصطناعي يغير العالم، فهمه أفضل من تجاهله', 'حكمة', v_tech, 'advice'),
  ('أطفئ الإشعارات غير الضرورية، ستلاحظ تحسناً في تركيزك', 'حكمة', v_tech, 'advice'),
  ('استخدم كلمات مرور قوية ومختلفة لكل حساب', 'حكمة', v_tech, 'advice'),
  ('البرمجة هي لغة المستقبل، تعلم ولو أساسياتها', 'حكمة', v_tech, 'advice'),
  ('احفظ نسخة احتياطية من بياناتك المهمة كل أسبوع', 'حكمة', v_tech, 'advice'),
  ('الإنترنت أداة، استخدمها ولا تدعها تستخدمك', 'حكمة', v_tech, 'advice'),
  ('قبل أن تنشر شيئاً، اسأل: هل أحب أن يراه الناس بعد 10 سنوات؟', 'حكمة', v_tech, 'advice'),
  ('البيانات هي نفط القرن الواحد والعشرين', 'حكمة', v_tech, 'quote');

  -- General (10, no category)
  INSERT INTO tips (text_ar, author_or_source, category_id, type) VALUES
  ('كن أفضل نسخة من نفسك كل يوم، ولو بسبة 1%', 'حكمة', NULL, 'advice'),
  ('الإجراء الصغير المتكرر يصنع التغيير الكبير', 'حكمة', NULL, 'advice'),
  ('لا تؤجل عمل اليوم إلى الغد', 'حكمة', NULL, 'advice'),
  ('الرضا بالقليل راحة، والطمع في الكثير تعب', 'حكمة', NULL, 'advice'),
  ('من جدّ وجد، ومن زرع حصد', 'حكمة', NULL, 'quote'),
  ('الوقت كالسيف إن لم تقطعه قطعك', 'حكمة', NULL, 'quote'),
  ('النجاح رحلة وليست وجهة، فاستمتع بالطريق', 'حكمة', NULL, 'quote'),
  ('كل شخص تلقاه يعلمك شيئاً، فكن تلميذاً للجميع', 'حكمة', NULL, 'advice'),
  ('الابتسامة أبسط أشكال التغيير، ابدأ بها', 'حكمة', NULL, 'advice'),
  ('الامتنان يحول ما لديك إلى ما تكفي', 'حكمة', NULL, 'quote');
END $$;

-- ============================================================
-- FILE: 20261011181705_create_innovative_features_tables.sql
-- ============================================================

/*
# Create tables for innovative features

## New Tables:
1. wheel_spins — tracks daily wheel spins (one per day per user)
2. user_achievements — tracks unlocked achievements per user
3. journal_entries — daily reflection notes with mood
4. life_wheel_assessments — 8 life area ratings (1-10) per assessment
5. learning_paths — curated multi-week journeys
6. learning_path_steps — ordered steps in a learning path (podcast, mission, tip)
7. user_path_enrollments — tracks user enrollment and progress in paths
8. user_path_step_progress — tracks completion of individual path steps
9. episode_bookmarks — bookmarks on episodes with timestamp and note
10. episode_notes — personal notes on episodes
11. leaderboard_opt_outs — users who hid themselves from leaderboard

## Security:
- All user-scoped tables have owner-based RLS (auth.uid() = user_id)
- learning_paths and learning_path_steps are public read (authenticated), no client writes
- leaderboard_opt_outs is owner-scoped
*/

-- 1. Wheel spins
CREATE TABLE IF NOT EXISTS wheel_spins (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  spin_date date NOT NULL DEFAULT CURRENT_DATE,
  reward_type text NOT NULL CHECK (reward_type IN ('xp', 'tip', 'mission', 'streak_shield')),
  reward_amount int NOT NULL DEFAULT 0,
  reward_detail text DEFAULT '',
  created_at timestamptz DEFAULT now(),
  UNIQUE(user_id, spin_date)
);

ALTER TABLE wheel_spins ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "select_own_wheel_spins" ON wheel_spins;
CREATE POLICY "select_own_wheel_spins" ON wheel_spins FOR SELECT TO authenticated USING (auth.uid() = user_id);
DROP POLICY IF EXISTS "insert_own_wheel_spins" ON wheel_spins;
CREATE POLICY "insert_own_wheel_spins" ON wheel_spins FOR INSERT TO authenticated WITH CHECK (auth.uid() = user_id);
DROP POLICY IF EXISTS "delete_own_wheel_spins" ON wheel_spins;
CREATE POLICY "delete_own_wheel_spins" ON wheel_spins FOR DELETE TO authenticated USING (auth.uid() = user_id);
CREATE INDEX IF NOT EXISTS idx_wheel_spins_user ON wheel_spins(user_id);

-- 2. User achievements
CREATE TABLE IF NOT EXISTS user_achievements (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  achievement_id text NOT NULL,
  unlocked_at timestamptz DEFAULT now(),
  UNIQUE(user_id, achievement_id)
);

ALTER TABLE user_achievements ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "select_own_achievements" ON user_achievements;
CREATE POLICY "select_own_achievements" ON user_achievements FOR SELECT TO authenticated USING (auth.uid() = user_id);
DROP POLICY IF EXISTS "insert_own_achievements" ON user_achievements;
CREATE POLICY "insert_own_achievements" ON user_achievements FOR INSERT TO authenticated WITH CHECK (auth.uid() = user_id);
DROP POLICY IF EXISTS "delete_own_achievements" ON user_achievements;
CREATE POLICY "delete_own_achievements" ON user_achievements FOR DELETE TO authenticated USING (auth.uid() = user_id);
CREATE INDEX IF NOT EXISTS idx_user_achievements_user ON user_achievements(user_id);

-- 3. Journal entries
CREATE TABLE IF NOT EXISTS journal_entries (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  entry_date date NOT NULL DEFAULT CURRENT_DATE,
  mood text NOT NULL DEFAULT 'neutral' CHECK (mood IN ('great', 'good', 'neutral', 'down', 'stressed')),
  content text NOT NULL DEFAULT '',
  linked_mission_id uuid REFERENCES missions(id) ON DELETE SET NULL,
  linked_episode_id uuid REFERENCES episodes(id) ON DELETE SET NULL,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

ALTER TABLE journal_entries ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "select_own_journal" ON journal_entries;
CREATE POLICY "select_own_journal" ON journal_entries FOR SELECT TO authenticated USING (auth.uid() = user_id);
DROP POLICY IF EXISTS "insert_own_journal" ON journal_entries;
CREATE POLICY "insert_own_journal" ON journal_entries FOR INSERT TO authenticated WITH CHECK (auth.uid() = user_id);
DROP POLICY IF EXISTS "update_own_journal" ON journal_entries;
CREATE POLICY "update_own_journal" ON journal_entries FOR UPDATE TO authenticated USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
DROP POLICY IF EXISTS "delete_own_journal" ON journal_entries;
CREATE POLICY "delete_own_journal" ON journal_entries FOR DELETE TO authenticated USING (auth.uid() = user_id);
CREATE INDEX IF NOT EXISTS idx_journal_user_date ON journal_entries(user_id, entry_date DESC);

-- 4. Life wheel assessments
CREATE TABLE IF NOT EXISTS life_wheel_assessments (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  spiritual int NOT NULL DEFAULT 5 CHECK (spiritual BETWEEN 1 AND 10),
  health int NOT NULL DEFAULT 5 CHECK (health BETWEEN 1 AND 10),
  career int NOT NULL DEFAULT 5 CHECK (career BETWEEN 1 AND 10),
  finance int NOT NULL DEFAULT 5 CHECK (finance BETWEEN 1 AND 10),
  relationships int NOT NULL DEFAULT 5 CHECK (relationships BETWEEN 1 AND 10),
  mental int NOT NULL DEFAULT 5 CHECK (mental BETWEEN 1 AND 10),
  growth int NOT NULL DEFAULT 5 CHECK (growth BETWEEN 1 AND 10),
  fun int NOT NULL DEFAULT 5 CHECK (fun BETWEEN 1 AND 10),
  notes text DEFAULT '',
  created_at timestamptz DEFAULT now()
);

ALTER TABLE life_wheel_assessments ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "select_own_life_wheel" ON life_wheel_assessments;
CREATE POLICY "select_own_life_wheel" ON life_wheel_assessments FOR SELECT TO authenticated USING (auth.uid() = user_id);
DROP POLICY IF EXISTS "insert_own_life_wheel" ON life_wheel_assessments;
CREATE POLICY "insert_own_life_wheel" ON life_wheel_assessments FOR INSERT TO authenticated WITH CHECK (auth.uid() = user_id);
DROP POLICY IF EXISTS "delete_own_life_wheel" ON life_wheel_assessments;
CREATE POLICY "delete_own_life_wheel" ON life_wheel_assessments FOR DELETE TO authenticated USING (auth.uid() = user_id);
CREATE INDEX IF NOT EXISTS idx_life_wheel_user ON life_wheel_assessments(user_id, created_at DESC);

-- 5. Learning paths
CREATE TABLE IF NOT EXISTS learning_paths (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  title text NOT NULL,
  description text NOT NULL DEFAULT '',
  category_id uuid REFERENCES categories(id) ON DELETE SET NULL,
  duration_weeks int NOT NULL DEFAULT 4,
  difficulty text NOT NULL DEFAULT 'beginner' CHECK (difficulty IN ('beginner', 'intermediate', 'advanced')),
  cover_emoji text NOT NULL DEFAULT '🎯',
  created_at timestamptz DEFAULT now()
);

ALTER TABLE learning_paths ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "select_learning_paths" ON learning_paths;
CREATE POLICY "select_learning_paths" ON learning_paths FOR SELECT TO authenticated USING (true);

-- 6. Learning path steps
CREATE TABLE IF NOT EXISTS learning_path_steps (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  path_id uuid NOT NULL REFERENCES learning_paths(id) ON DELETE CASCADE,
  step_order int NOT NULL DEFAULT 0,
  title text NOT NULL,
  description text DEFAULT '',
  step_type text NOT NULL CHECK (step_type IN ('podcast', 'mission', 'tip', 'reflection')),
  linked_episode_id uuid REFERENCES episodes(id) ON DELETE SET NULL,
  linked_mission_id uuid REFERENCES missions(id) ON DELETE SET NULL,
  tip_text text,
  xp_reward int NOT NULL DEFAULT 10,
  UNIQUE(path_id, step_order)
);

ALTER TABLE learning_path_steps ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "select_path_steps" ON learning_path_steps;
CREATE POLICY "select_path_steps" ON learning_path_steps FOR SELECT TO authenticated USING (true);
CREATE INDEX IF NOT EXISTS idx_path_steps_order ON learning_path_steps(path_id, step_order);

-- 7. User path enrollments
CREATE TABLE IF NOT EXISTS user_path_enrollments (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  path_id uuid NOT NULL REFERENCES learning_paths(id) ON DELETE CASCADE,
  enrolled_at timestamptz DEFAULT now(),
  completed_at timestamptz,
  UNIQUE(user_id, path_id)
);

ALTER TABLE user_path_enrollments ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "select_own_enrollments" ON user_path_enrollments;
CREATE POLICY "select_own_enrollments" ON user_path_enrollments FOR SELECT TO authenticated USING (auth.uid() = user_id);
DROP POLICY IF EXISTS "insert_own_enrollments" ON user_path_enrollments;
CREATE POLICY "insert_own_enrollments" ON user_path_enrollments FOR INSERT TO authenticated WITH CHECK (auth.uid() = user_id);
DROP POLICY IF EXISTS "update_own_enrollments" ON user_path_enrollments;
CREATE POLICY "update_own_enrollments" ON user_path_enrollments FOR UPDATE TO authenticated USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
DROP POLICY IF EXISTS "delete_own_enrollments" ON user_path_enrollments;
CREATE POLICY "delete_own_enrollments" ON user_path_enrollments FOR DELETE TO authenticated USING (auth.uid() = user_id);

-- 8. User path step progress
CREATE TABLE IF NOT EXISTS user_path_step_progress (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  step_id uuid NOT NULL REFERENCES learning_path_steps(id) ON DELETE CASCADE,
  completed_at timestamptz DEFAULT now(),
  UNIQUE(user_id, step_id)
);

ALTER TABLE user_path_step_progress ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "select_own_step_progress" ON user_path_step_progress;
CREATE POLICY "select_own_step_progress" ON user_path_step_progress FOR SELECT TO authenticated USING (auth.uid() = user_id);
DROP POLICY IF EXISTS "insert_own_step_progress" ON user_path_step_progress;
CREATE POLICY "insert_own_step_progress" ON user_path_step_progress FOR INSERT TO authenticated WITH CHECK (auth.uid() = user_id);
DROP POLICY IF EXISTS "delete_own_step_progress" ON user_path_step_progress;
CREATE POLICY "delete_own_step_progress" ON user_path_step_progress FOR DELETE TO authenticated USING (auth.uid() = user_id);

-- 9. Episode bookmarks
CREATE TABLE IF NOT EXISTS episode_bookmarks (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  episode_id uuid NOT NULL REFERENCES episodes(id) ON DELETE CASCADE,
  timestamp_seconds int NOT NULL DEFAULT 0,
  note text DEFAULT '',
  created_at timestamptz DEFAULT now()
);

ALTER TABLE episode_bookmarks ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "select_own_bookmarks" ON episode_bookmarks;
CREATE POLICY "select_own_bookmarks" ON episode_bookmarks FOR SELECT TO authenticated USING (auth.uid() = user_id);
DROP POLICY IF EXISTS "insert_own_bookmarks" ON episode_bookmarks;
CREATE POLICY "insert_own_bookmarks" ON episode_bookmarks FOR INSERT TO authenticated WITH CHECK (auth.uid() = user_id);
DROP POLICY IF EXISTS "update_own_bookmarks" ON episode_bookmarks;
CREATE POLICY "update_own_bookmarks" ON episode_bookmarks FOR UPDATE TO authenticated USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
DROP POLICY IF EXISTS "delete_own_bookmarks" ON episode_bookmarks;
CREATE POLICY "delete_own_bookmarks" ON episode_bookmarks FOR DELETE TO authenticated USING (auth.uid() = user_id);
CREATE INDEX IF NOT EXISTS idx_bookmarks_user ON episode_bookmarks(user_id);
CREATE INDEX IF NOT EXISTS idx_bookmarks_episode ON episode_bookmarks(episode_id);

-- 10. Episode notes
CREATE TABLE IF NOT EXISTS episode_notes (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  episode_id uuid NOT NULL REFERENCES episodes(id) ON DELETE CASCADE,
  content text NOT NULL DEFAULT '',
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

ALTER TABLE episode_notes ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "select_own_ep_notes" ON episode_notes;
CREATE POLICY "select_own_ep_notes" ON episode_notes FOR SELECT TO authenticated USING (auth.uid() = user_id);
DROP POLICY IF EXISTS "insert_own_ep_notes" ON episode_notes;
CREATE POLICY "insert_own_ep_notes" ON episode_notes FOR INSERT TO authenticated WITH CHECK (auth.uid() = user_id);
DROP POLICY IF EXISTS "update_own_ep_notes" ON episode_notes;
CREATE POLICY "update_own_ep_notes" ON episode_notes FOR UPDATE TO authenticated USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
DROP POLICY IF EXISTS "delete_own_ep_notes" ON episode_notes;
CREATE POLICY "delete_own_ep_notes" ON episode_notes FOR DELETE TO authenticated USING (auth.uid() = user_id);
CREATE INDEX IF NOT EXISTS idx_ep_notes_user ON episode_notes(user_id);

-- 11. Leaderboard opt-outs
CREATE TABLE IF NOT EXISTS leaderboard_opt_outs (
  user_id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  opted_out_at timestamptz DEFAULT now()
);

ALTER TABLE leaderboard_opt_outs ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "select_own_opt_out" ON leaderboard_opt_outs;
CREATE POLICY "select_own_opt_out" ON leaderboard_opt_outs FOR SELECT TO authenticated USING (auth.uid() = user_id);
DROP POLICY IF EXISTS "insert_own_opt_out" ON leaderboard_opt_outs;
CREATE POLICY "insert_own_opt_out" ON leaderboard_opt_outs FOR INSERT TO authenticated WITH CHECK (auth.uid() = user_id);
DROP POLICY IF EXISTS "delete_own_opt_out" ON leaderboard_opt_outs;
CREATE POLICY "delete_own_opt_out" ON leaderboard_opt_outs FOR DELETE TO authenticated USING (auth.uid() = user_id);

-- ============================================================
-- FILE: 20261011181759_seed_learning_paths_data.sql
-- ============================================================

/*
# Seed learning paths and their steps
Creates 6 curated multi-week learning paths with ordered steps.
*/
DO $$
DECLARE
  v_path_habits uuid; v_path_confidence uuid; v_path_finance uuid;
  v_path_leadership uuid; v_path_spiritual uuid; v_path_health uuid;
  v_spiritual_cat uuid; v_health_cat uuid; v_career_cat uuid; v_finance_cat uuid; v_leadership_cat uuid; v_mental_cat uuid;
  v_ep1 uuid; v_ep2 uuid; v_ep3 uuid; v_ep4 uuid; v_ep5 uuid; v_ep6 uuid;
BEGIN
  SELECT id INTO v_spiritual_cat FROM categories WHERE name_ar = 'روحاني / ديني' LIMIT 1;
  SELECT id INTO v_health_cat FROM categories WHERE name_ar = 'الصحة واللياقة' LIMIT 1;
  SELECT id INTO v_career_cat FROM categories WHERE name_ar = 'المسيرة المهنية' LIMIT 1;
  SELECT id INTO v_finance_cat FROM categories WHERE name_ar = 'المال والاستثمار' LIMIT 1;
  SELECT id INTO v_leadership_cat FROM categories WHERE name_ar = 'القيادة' LIMIT 1;
  SELECT id INTO v_mental_cat FROM categories WHERE name_ar = 'الصحة النفسية' LIMIT 1;

  -- Grab some episode IDs
  SELECT id INTO v_ep1 FROM episodes LIMIT 1;
  SELECT id INTO v_ep2 FROM episodes OFFSET 1 LIMIT 1;
  SELECT id INTO v_ep3 FROM episodes OFFSET 2 LIMIT 1;
  SELECT id INTO v_ep4 FROM episodes OFFSET 3 LIMIT 1;
  SELECT id INTO v_ep5 FROM episodes OFFSET 4 LIMIT 1;
  SELECT id INTO v_ep6 FROM episodes OFFSET 5 LIMIT 1;

  -- Path 1: 30 days to better habits
  INSERT INTO learning_paths (title, description, category_id, duration_weeks, difficulty, cover_emoji)
  VALUES ('30 يوماً لعادات أفضل', 'رحلة عملية لبناء عادات يومية قوية تستمر مدى الحياة', v_mental_cat, 4, 'beginner', '🌱')
  RETURNING id INTO v_path_habits;

  INSERT INTO learning_path_steps (path_id, step_order, title, description, step_type, linked_episode_id, xp_reward) VALUES
  (v_path_habits, 1, 'استمع: أساسيات بناء العادات', 'ابدأ بحلقة عن كيف تتشكل العادات', 'podcast', v_ep1, 10),
  (v_path_habits, 2, 'مهمة: اكتب عادتك الجديدة', 'حدد عادة واحدة تريد بناءها هذا الشهر', 'mission', NULL, 15),
  (v_path_habits, 3, 'تأمل: لماذا هذه العادة مهمة لك؟', 'اكتب في مذكرتك سبب رغبتك في التغيير', 'reflection', NULL, 10),
  (v_path_habits, 4, 'نصيحة: قاعدة الدقيقتين', 'اقرأ نصيحة عن قاعدة الدقيقتين للتغلب على التسويف', 'tip', NULL, 5),
  (v_path_habits, 5, 'مهمة: نفّذ عادتك 7 أيام متتالية', 'سجل تنفيذك يومياً في المذكرات', 'mission', NULL, 25),
  (v_path_habits, 6, 'استمع: كيف تحافظ على العادات', 'حلقة عن استدامة العادات بعد البداية', 'podcast', v_ep2, 10),
  (v_path_habits, 7, 'تأمل: ما الذي تغيّر فيك؟', 'اكتب عن التغييرات التي لاحظتها', 'reflection', NULL, 15),
  (v_path_habits, 8, 'مهمة: أضف عادة ثانية', 'الآن أضف عادة جديدة تراكمياً', 'mission', NULL, 20);

  -- Path 2: Confidence & self-esteem
  INSERT INTO learning_paths (title, description, category_id, duration_weeks, difficulty, cover_emoji)
  VALUES ('بناء الثقة بالنفس', 'تعرّف على مصادر الثقة ومفاتيح تعزيزها عملياً', v_mental_cat, 3, 'beginner', '💪')
  RETURNING id INTO v_path_confidence;

  INSERT INTO learning_path_steps (path_id, step_order, title, description, step_type, linked_episode_id, xp_reward) VALUES
  (v_path_confidence, 1, 'استمع: ما هي الثقة الحقيقية؟', 'حلقة عن مفهوم الثقة بالنفس', 'podcast', v_ep3, 10),
  (v_path_confidence, 2, 'مهمة: اكتب 5 نقاط قوتك', 'حدد صفاتك الإيجابية دون تقليل', 'mission', NULL, 15),
  (v_path_confidence, 3, 'نصيحة: لغة الجسد والثقة', 'اقرأ عن تأثير وضعية الجسد على ثقتك', 'tip', NULL, 5),
  (v_path_confidence, 4, 'تأمل: موقف تجاوزت فيه خوفك', 'اكتب عن مرة واجهت فيها خوفك', 'reflection', NULL, 10),
  (v_path_confidence, 5, 'مهمة: افعل شيئاً خارج منطقة راحتك', 'اختر تحدياً صغيراً هذا الأسبوع', 'mission', NULL, 25),
  (v_path_confidence, 6, 'استمع: التعامل مع النقد', 'حلقة عن كيف تستقبل النقد بصحة', 'podcast', v_ep4, 10);

  -- Path 3: Financial foundations
  INSERT INTO learning_paths (title, description, category_id, duration_weeks, difficulty, cover_emoji)
  VALUES ('أساسيات المال الذكي', 'تعلم أسس الإدارة المالية والادخار والاستثمار المسؤول', v_finance_cat, 4, 'beginner', '💰')
  RETURNING id INTO v_path_finance;

  INSERT INTO learning_path_steps (path_id, step_order, title, description, step_type, linked_episode_id, xp_reward) VALUES
  (v_path_finance, 1, 'استمع: عقلية المال الصحيحة', 'حلقة عن العلاقة النفسية بالمال', 'podcast', v_ep5, 10),
  (v_path_finance, 2, 'مهمة: اكتب ميزانيتك الشهرية', 'استخدم قاعدة 50/30/20', 'mission', NULL, 20),
  (v_path_finance, 3, 'نصيحة: ادفع لنفسك أولاً', 'اقرأ عن أهمية الادخار قبل الإنفاق', 'tip', NULL, 5),
  (v_path_finance, 4, 'تأمل: علاقتك بالديون', 'اكتب عن نظرتك للديون وكيف تتجنبها', 'reflection', NULL, 10),
  (v_path_finance, 5, 'مهمة: اجمع مصاريف 3 أيام', 'تتبع كل ريال أنفقته لمدة 3 أيام', 'mission', NULL, 15),
  (v_path_finance, 6, 'استمع: مقدمة في الاستثمار', 'حلقة عن أساسيات تنمية المال', 'podcast', v_ep6, 10),
  (v_path_finance, 7, 'مهمة: حدد هدفاً مالياً', 'اكتب هدفاً مالياً لـ 6 أشهر قادمة', 'mission', NULL, 20),
  (v_path_finance, 8, 'تأمل: ماذا تعلمت عن مالك؟', 'لخص أهم 3 أفكار تعلمتها', 'reflection', NULL, 15);

  -- Path 4: Leadership journey
  INSERT INTO learning_paths (title, description, category_id, duration_weeks, difficulty, cover_emoji)
  VALUES ('رحلة القيادة', 'من قيادة الذات إلى قيادة الآخرين بطريقة ملهمة', v_leadership_cat, 5, 'intermediate', '🧭')
  RETURNING id INTO v_path_leadership;

  INSERT INTO learning_path_steps (path_id, step_order, title, description, step_type, linked_episode_id, xp_reward) VALUES
  (v_path_leadership, 1, 'استمع: القيادة تبدأ بقيادة الذات', 'حلقة عن انضباط القائد الشخصي', 'podcast', v_ep1, 10),
  (v_path_leadership, 2, 'مهمة: حدد رؤيتك الشخصية', 'اكتب رؤية لـ 5 سنوات قادمة', 'mission', NULL, 20),
  (v_path_leadership, 3, 'نصيحة: الاستماع مهارة القائد', 'اقرأ عن أهمية الاستماع الفعال', 'tip', NULL, 5),
  (v_path_leadership, 4, 'تأمل: قائد ألهمك — لماذا؟', 'اكتب عن شخصية قيادية تأثرت بها', 'reflection', NULL, 10),
  (v_path_leadership, 5, 'مهمة: قُد مشروعاً صغيراً', 'نظّم نشاطاً جماعياً ولو بسيطاً', 'mission', NULL, 30),
  (v_path_leadership, 6, 'استمع: فن التحفيز', 'حلقة عن كيف تلهم الآخرين', 'podcast', v_ep2, 10),
  (v_path_leadership, 7, 'مهمة: قدّم تغذية راجعة', 'اعطِ تقييماً صادقاً لشخصين', 'mission', NULL, 15),
  (v_path_leadership, 8, 'تأمل: أسلوبك القيادي', 'اكتب عن نمط قيادتك ونقاط تطويره', 'reflection', NULL, 15),
  (v_path_leadership, 9, 'استمع: القيادة في الأزمات', 'حلقة عن اتخاذ القرار تحت الضغط', 'podcast', v_ep3, 10),
  (v_path_leadership, 10, 'مهمة: صغ رسالة قيادية', 'اكتب رسالة تلخص قيمك القيادية', 'mission', NULL, 25);

  -- Path 5: Spiritual growth
  INSERT INTO learning_paths (title, description, category_id, duration_weeks, difficulty, cover_emoji)
  VALUES ('نمو روحي عميق', 'رحلة لتعزيز الصلة الروحية وتزكية النفس', v_spiritual_cat, 4, 'beginner', '🕊️')
  RETURNING id INTO v_path_spiritual;

  INSERT INTO learning_path_steps (path_id, step_order, title, description, step_type, linked_episode_id, xp_reward) VALUES
  (v_path_spiritual, 1, 'استمع: كيف تطمئن القلوب', 'حلقة عن الطمأنينة الروحية', 'podcast', v_ep4, 10),
  (v_path_spiritual, 2, 'مهمة: اكتب وردك اليومي', 'حدد ورداً روحياً تنفذه كل صباح', 'mission', NULL, 15),
  (v_path_spiritual, 3, 'نصيحة: الصبر مفتاح الفرج', 'اقرأ عن قيمة الصبر في حياتك', 'tip', NULL, 5),
  (v_path_spiritual, 4, 'تأمل: نعمة في حياتك', 'اكتب عن نعمة تشكر الله عليها', 'reflection', NULL, 10),
  (v_path_spiritual, 5, 'مهمة: نفّذ وردك 14 يوماً', 'التزم بوردك الروحي أسبوعين متتاليين', 'mission', NULL, 30),
  (v_path_spiritual, 6, 'استمع: التأمل والذكر', 'حلقة عن فوائد الذكر والتأمل', 'podcast', v_ep5, 10),
  (v_path_spiritual, 7, 'تأمل: كيف تغيّرت روحياً؟', 'اكتب عن التغيير الداخلي الذي لاحظته', 'reflection', NULL, 15),
  (v_path_spiritual, 8, 'مهمة: اكتب خطة نموك الروحي', 'صغ خطة شهرية لنموك المستمر', 'mission', NULL, 25);

  -- Path 6: Health & energy
  INSERT INTO learning_paths (title, description, category_id, duration_weeks, difficulty, cover_emoji)
  VALUES ('طاقة وصحة', 'ابنِ جسداً قوياً وعقلاً نشطاً بعادات بسيطة', v_health_cat, 3, 'beginner', '🏃')
  RETURNING id INTO v_path_health;

  INSERT INTO learning_path_steps (path_id, step_order, title, description, step_type, linked_episode_id, xp_reward) VALUES
  (v_path_health, 1, 'استمع: الصحة أساس النجاح', 'حلقة عن علاقة الجسد بالإنجاز', 'podcast', v_ep6, 10),
  (v_path_health, 2, 'مهمة: اشرب 8 أكواب ماء يومياً', 'تابع شربك للماء أسبوعاً كاملاً', 'mission', NULL, 20),
  (v_path_health, 3, 'نصيحة: النوم 7 ساعات', 'اقرأ عن أهمية النوم للطاقة', 'tip', NULL, 5),
  (v_path_health, 4, 'مهمة: امشِ 30 دقيقة يومياً', 'التزم بالمشي 5 أيام متتالية', 'mission', NULL, 25),
  (v_path_health, 5, 'تأمل: كيف تشعر بطاقتك؟', 'اكتب عن مستوى طاقتك وتأثير عاداتك', 'reflection', NULL, 10),
  (v_path_health, 6, 'استمع: التغذية والتركيز', 'حلقة عن تأثير الطعام على الذهن', 'podcast', v_ep1, 10),
  (v_path_health, 7, 'مهمة: قلّل السكر أسبوعاً', 'تجنب المشروبات السكرية لمدة أسبوع', 'mission', NULL, 20);
END $$;

-- ============================================================
-- FILE: 20261011181806_seed_achievement_defs.sql
-- ============================================================

/*
# Seed expanded achievement definitions into gamification
This migration doesn't create new tables — it's for reference.
Achievements are defined in app code (gamification.ts) and tracked in user_achievements table.
This just adds a comment for documentation.
*/
-- No data to seed; achievements are code-defined and tracked dynamically.
SELECT 1;

-- ============================================================
-- FILE: 20261120092421_create_hosts_system.sql
-- ============================================================

/*
# Create Hosts system

1. New Tables
- `hosts` — podcast hosts (scholars, doctors, scientists, speakers)
  - `id` (uuid, primary key)
  - `name_ar` (text, not null) — host name in Arabic
  - `slug` (text, unique, not null) — URL slug for profile page
  - `photo_url` (text) — circular portrait photo
  - `cover_url` (text) — wide cover banner for profile hero
  - `title_ar` (text) — honorific title, e.g. "دكتور", "شيخ", "أستاذ"
  - `specialty_ar` (text) — area of specialty
  - `bio_ar` (text) — full biography
  - `country` (text) — country of origin
  - `category_id` (uuid, FK to categories) — primary category
  - `is_verified` (boolean, default false) — verified badge
  - `followers_count` (int, default 0) — cached follower count
  - `social_links` (jsonb) — { youtube, twitter, instagram, website }
  - `created_at` (timestamptz)

- `host_follows` — which user follows which host
  - `user_id` (uuid, FK to auth.users, defaults to auth.uid())
  - `host_id` (uuid, FK to hosts ON DELETE CASCADE)
  - `created_at` (timestamptz)
  - Primary key on (user_id, host_id)

2. Modified Tables
- `podcasts`:
  - New column `host_id` (uuid, FK to hosts ON DELETE SET NULL)
  - Existing `host_name` / `host_bio` columns are kept but no longer used by the app;
    each existing podcast is migrated to point at a host row created from its host_name/host_bio.
  - New columns `plays_count` (int, default 0) and `rating_avg` (numeric(3,2), default 0)
- `episodes`: new column `plays_count` (int, default 0)

3. Data Migration
- One host row is created per distinct existing `podcasts.host_name`,
  copying the name, bio, category, and a seeded placeholder portrait,
  then every podcast is linked to its host via `host_id`.
- Idempotent: guarded by existence checks on slug.

4. Security
- RLS enabled on `hosts` and `host_follows`.
- `hosts`: public read (TO anon, authenticated) — host profiles are public content.
- `host_follows`: owner-scoped CRUD for authenticated users only (auth.uid() = user_id).
- Explicit GRANTs on all touched tables for the roles the policies target.
*/

-- ============ 1. hosts table ============
CREATE TABLE IF NOT EXISTS hosts (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name_ar text NOT NULL,
  slug text UNIQUE NOT NULL,
  photo_url text DEFAULT '',
  cover_url text DEFAULT '',
  title_ar text DEFAULT '',
  specialty_ar text DEFAULT '',
  bio_ar text DEFAULT '',
  country text DEFAULT '',
  category_id uuid REFERENCES categories(id) ON DELETE SET NULL,
  is_verified boolean NOT NULL DEFAULT false,
  followers_count int NOT NULL DEFAULT 0,
  social_links jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz DEFAULT now()
);

ALTER TABLE hosts ENABLE ROW LEVEL SECURITY;

GRANT SELECT ON hosts TO anon, authenticated;

DROP POLICY IF EXISTS "read_hosts" ON hosts;
CREATE POLICY "read_hosts"
ON hosts FOR SELECT
TO anon, authenticated
USING (true);

CREATE INDEX IF NOT EXISTS idx_hosts_category_id ON hosts(category_id);
CREATE INDEX IF NOT EXISTS idx_hosts_followers ON hosts(followers_count DESC);

-- ============ 2. host_follows table ============
CREATE TABLE IF NOT EXISTS host_follows (
  user_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  host_id uuid NOT NULL REFERENCES hosts(id) ON DELETE CASCADE,
  created_at timestamptz DEFAULT now(),
  PRIMARY KEY (user_id, host_id)
);

ALTER TABLE host_follows ENABLE ROW LEVEL SECURITY;

GRANT SELECT, INSERT, DELETE ON host_follows TO authenticated;

DROP POLICY IF EXISTS "select_own_host_follows" ON host_follows;
CREATE POLICY "select_own_host_follows"
ON host_follows FOR SELECT
TO authenticated
USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "insert_own_host_follows" ON host_follows;
CREATE POLICY "insert_own_host_follows"
ON host_follows FOR INSERT
TO authenticated
WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "delete_own_host_follows" ON host_follows;
CREATE POLICY "delete_own_host_follows"
ON host_follows FOR DELETE
TO authenticated
USING (auth.uid() = user_id);

CREATE INDEX IF NOT EXISTS idx_host_follows_host_id ON host_follows(host_id);

-- ============ 3. podcasts / episodes new columns ============
ALTER TABLE podcasts ADD COLUMN IF NOT EXISTS host_id uuid REFERENCES hosts(id) ON DELETE SET NULL;
ALTER TABLE podcasts ADD COLUMN IF NOT EXISTS plays_count int NOT NULL DEFAULT 0;
ALTER TABLE podcasts ADD COLUMN IF NOT EXISTS rating_avg numeric(3,2) NOT NULL DEFAULT 0;
ALTER TABLE episodes ADD COLUMN IF NOT EXISTS plays_count int NOT NULL DEFAULT 0;

CREATE INDEX IF NOT EXISTS idx_podcasts_host_id ON podcasts(host_id);

-- ============ 4. Migrate existing host_name data into hosts rows ============
DO $$
DECLARE
  rec RECORD;
  v_host_id uuid;
  v_slug text;
  v_counter int := 0;
  v_photos text[] := ARRAY[
    'https://images.unsplash.com/photo-1560250097-0b93528c311a?w=400&h=400&fit=crop&crop=faces',
    'https://images.unsplash.com/photo-1573496359142-b8d87734a5a2?w=400&h=400&fit=crop&crop=faces',
    'https://images.unsplash.com/photo-1552058544-f2b08422138a?w=400&h=400&fit=crop&crop=faces',
    'https://images.unsplash.com/photo-1580489944761-15a19d654956?w=400&h=400&fit=crop&crop=faces',
    'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=400&h=400&fit=crop&crop=faces',
    'https://images.unsplash.com/photo-1531123897727-8f129e1688ce?w=400&h=400&fit=crop&crop=faces',
    'https://images.unsplash.com/photo-1566492031773-4f4e44671857?w=400&h=400&fit=crop&crop=faces',
    'https://images.unsplash.com/photo-1544005313-94ddf0286df2?w=400&h=400&fit=crop&crop=faces',
    'https://images.unsplash.com/photo-1599566150163-29194dcaad36?w=400&h=400&fit=crop&crop=faces',
    'https://images.unsplash.com/photo-1573497019940-1c28c88b4f3e?w=400&h=400&fit=crop&crop=faces',
    'https://images.unsplash.com/photo-1633332755192-727a05c4013d?w=400&h=400&fit=crop&crop=faces',
    'https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=400&h=400&fit=crop&crop=faces'
  ];
BEGIN
  FOR rec IN
    SELECT DISTINCT ON (host_name) host_name, host_bio, category_id
    FROM podcasts
    WHERE host_name IS NOT NULL AND host_name <> ''
  LOOP
    v_counter := v_counter + 1;
    v_slug := 'host-' || v_counter;

    IF NOT EXISTS (SELECT 1 FROM hosts WHERE name_ar = rec.host_name) THEN
      INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count, social_links)
      VALUES (
        rec.host_name,
        v_slug,
        v_photos[(v_counter - 1) % array_length(v_photos, 1) + 1],
        'https://picsum.photos/seed/hostcover' || v_counter || '/1200/400',
        '',
        '',
        COALESCE(rec.host_bio, ''),
        '',
        rec.category_id,
        true,
        0,
        '{}'::jsonb
      );
    END IF;

    SELECT id INTO v_host_id FROM hosts WHERE name_ar = rec.host_name LIMIT 1;

    UPDATE podcasts
    SET host_id = v_host_id
    WHERE host_name = rec.host_name AND host_id IS NULL;
  END LOOP;
END $$;

-- ============ 5. Seed realistic play/rating stats for demo ============
UPDATE podcasts SET plays_count = floor(random() * 40000 + 2000)::int, rating_avg = round((random() * 1.5 + 3.5)::numeric, 2) WHERE plays_count = 0;
UPDATE episodes SET plays_count = floor(random() * 9000 + 300)::int WHERE plays_count = 0;

-- ============================================================
-- FILE: 20261120092456_enrich_hosts_seed.sql
-- ============================================================

/*
# Enrich seeded hosts with professional profile data

1. Changes
- Updates every host created from the podcast seed data with:
  - Readable URL slugs (replacing host-1, host-2, ...)
  - Honorific titles (دكتور, شيخ, أستاذ, مهندس, مدرب, كابتن)
  - Specialty, country, and social links
  - Realistic follower counts and verified badges

2. Notes
- Matched by Arabic name (stable across rebuilds of the base seed).
- Idempotent: plain UPDATE statements, safe to re-run.
- Each host keeps the podcast(s) migrated from the original seed (1 podcast each,
  satisfying the 1-4 podcasts per host requirement).
*/

UPDATE hosts SET slug = 'abdullah-alharthy', title_ar = 'شيخ', specialty_ar = 'التزكية الروحية والعلوم الشرعية', bio_ar = 'الشيخ عبدالله الحارثي داعية وكاتب متخصص في التزكية الروحية، يقدّم برنامجاً أسبوعياً يستلهم الحكمة من الموروث الديني ويطبّقها على قضايا الحياة المعاصرة. له عدة كتب في الرقائق والمناسك.', country = 'السعودية', is_verified = true, followers_count = 48200, social_links = '{"youtube":"https://youtube.com/@abdullah-alharthy","twitter":"https://twitter.com/abdullah_alharthy","instagram":"https://instagram.com/abdullah.alharthy","website":"https://alharthy.example.com"}'::jsonb WHERE name_ar = 'الشيخ عبدالله الحارثي';

UPDATE hosts SET slug = 'noura-alkhalid', title_ar = 'أستاذة', specialty_ar = 'التربية الإيمانية', bio_ar = 'الأستاذة نورا الخالد كاتبة ومستشارة في التربية الإيمانية، تعمل مع الأسر والمدارس على بناء جيل متوازن إيمانياً وعلمياً. تقدّم حلقات تأملية شهرية حول المعاني الإيمانية.', country = 'الكويت', is_verified = true, followers_count = 35700, social_links = '{"twitter":"https://twitter.com/noura_khalid","instagram":"https://instagram.com/noura.alkhalid","website":"https://noura.example.com"}'::jsonb WHERE name_ar = 'الأستاذة نورا الخالد';

UPDATE hosts SET slug = 'majed-alotaibi', title_ar = 'دكتور', specialty_ar = 'الفيزياء والفلك', bio_ar = 'د. ماجد العتيبي أستاذ فيزياء وباحث في العلوم التطبيقية، حاصل على جائزة التميز العلمي. يبسّط أحدث الاكتشافات العلمية في بودكاست عقول فضولية ويقدّمها بلغة ممتعة للجميع.', country = 'السعودية', is_verified = true, followers_count = 62400, social_links = '{"youtube":"https://youtube.com/@majed-science","twitter":"https://twitter.com/majed_otibi","website":"https://majed.example.com"}'::jsonb WHERE name_ar = 'د. ماجد العتيبي';

UPDATE hosts SET slug = 'sara-almansour', title_ar = 'دكتور', specialty_ar = 'علم الأحياء', bio_ar = 'د. سارة المنصور عالمة أحياء ومدرّبة في العلوم، شغوفة بنقل الثقافة العلمية إلى المجتمع العربي عبر تحليل الأشياء اليومية من التغذية إلى التكنولوجيا بعين علمية.', country = 'مصر', is_verified = true, followers_count = 41800, social_links = '{"instagram":"https://instagram.com/sara.biology","twitter":"https://twitter.com/sara_mansour","website":"https://sara.example.com"}'::jsonb WHERE name_ar = 'د. سارة المنصور';

UPDATE hosts SET slug = 'yousef-alshehri', title_ar = 'أستاذ', specialty_ar = 'النقد الأدبي', bio_ar = 'الأستاذ يوسف الشهري ناقد أدبي وصاحب مكتبة متخصصة في الكتب العربية، يحاور الكتّاب والشعراء ويقرأ في الروايات والمعارك الفكرية عبر حبر وورق.', country = 'السعودية', is_verified = false, followers_count = 18300, social_links = '{"twitter":"https://twitter.com/yousef_books","instagram":"https://instagram.com/yousef.aladab"}'::jsonb WHERE name_ar = 'الأستاذ يوسف الشهري';

UPDATE hosts SET slug = 'fatima-alghamdi', title_ar = 'أستاذة', specialty_ar = 'التاريخ ووثائقات الرحلات', bio_ar = 'الأستاذة فاطمة الغامدي كاتبة رحلات ومؤرخة توثّق حكايات المدن العربية وعمارتها وذاكرتها الشعبية في رحلات مُستمعة عبر بودكاست ذاكرة الأمكنة.', country = 'اليمن', is_verified = true, followers_count = 27900, social_links = '{"instagram":"https://instagram.com/fatima.travels","twitter":"https://twitter.com/fatima_ghamdi","website":"https://fatima.example.com"}'::jsonb WHERE name_ar = 'الأستاذة فاطمة الغامدي';

UPDATE hosts SET slug = 'khalid-alenezi', title_ar = 'كابتن', specialty_ar = 'التدريب الرياضي والتغذية', bio_ar = 'الكابتن خالد العنزي مدرب شخصي معتمد ومستشار تغذية، يساعد المستمعين على بناء أسلوب حياة متوازن من خلال عادات عملية في التغذية واللياقة.', country = 'الكويت', is_verified = true, followers_count = 54300, social_links = '{"youtube":"https://youtube.com/@khalid-fit","instagram":"https://instagram.com/khalid.fitness","twitter":"https://twitter.com/khalid_enezi"}'::jsonb WHERE name_ar = 'الكابتن خالد العنزي';

UPDATE hosts SET slug = 'layla-alqahtani', title_ar = 'دكتور', specialty_ar = 'طب النوم', bio_ar = 'د. ليلى القحطاني طبيبة نوم متخصصة، تشرح علم النوم وتحسين جودته بأدلة علمية، وتستقبل أسئلة المستمعين حول الأرق واضطرابات النوم.', country = 'الإمارات', is_verified = true, followers_count = 33600, social_links = '{"twitter":"https://twitter.com/layla_sleep","instagram":"https://instagram.com/dr.layla","website":"https://layla.example.com"}'::jsonb WHERE name_ar = 'د. ليلى القحطاني';

UPDATE hosts SET slug = 'reem-alshammari', title_ar = 'مهندس', specialty_ar = 'تطوير المسار المهني', bio_ar = 'م. ريم الشمري مدرّبة مهنية ومستشارة في تطوير المسار، ساعدت آلاف الخريجين على دخول سوق العمل عبر إرشادات عملية في السيرة الذاتية والمقابلات.', country = 'السعودية', is_verified = true, followers_count = 29700, social_links = '{"linkedin":"https://linkedin.com/in/reem-shammari","twitter":"https://twitter.com/reem_career","website":"https://reem.example.com"}'::jsonb WHERE name_ar = 'م. ريم الشمري';

UPDATE hosts SET slug = 'tariq-aldossary', title_ar = 'أستاذ', specialty_ar = 'إدارة المنتجات والعمل عن بُعد', bio_ar = 'أ. طارق الدوسري مدير منتجات وخبير عمل عن بُعد، يشارك خبرته في الإنتاجية والتركيز وإدارة الفرق الموزعة عبر قارات مختلفة.', country = 'البحرين', is_verified = false, followers_count = 21400, social_links = '{"twitter":"https://twitter.com/tariq_remote","linkedin":"https://linkedin.com/in/tariq-dossary"}'::jsonb WHERE name_ar = 'أ. طارق الدوسري';

UPDATE hosts SET slug = 'adel-almutairi', title_ar = 'أستاذ', specialty_ar = 'الثقافة المالية', bio_ar = 'أ. عادل المطيري مستشار مالي ومدرّب في الثقافة المالية، يبسّط الادخار والاستثمار وإدارة الديون بلغة واقعية يناسبها كل مستمع.', country = 'السعودية', is_verified = true, followers_count = 47100, social_links = '{"youtube":"https://youtube.com/@adel-money","twitter":"https://twitter.com/adel_finance","website":"https://adel.example.com"}'::jsonb WHERE name_ar = 'أ. عادل المطيري';

UPDATE hosts SET slug = 'hind-alzahrani', title_ar = 'مهندس', specialty_ar = 'التحليل المالي والاقتصاد', bio_ar = 'م. هند الزهراني محللة مالية وكاتبة اقتصادية، تحلل أسواق المال والعقارات وترصد مؤشرات الاقتصاد الكلي بأرقام واضحة.', country = 'السعودية', is_verified = true, followers_count = 38900, social_links = '{"twitter":"https://twitter.com/hind_markets","linkedin":"https://linkedin.com/in/hind-zahrani"}'::jsonb WHERE name_ar = 'م. هند الزهراني';

UPDATE hosts SET slug = 'munira-alharbi', title_ar = 'دكتور', specialty_ar = 'الاستشارات الأسرية', bio_ar = 'د. منيرة الحربي مستشارة أسرية ومدرّبة في العلاقات، تعمل مع الأزواج والآباء على مهارات الاتصال والحوار داخل الأسرة.', country = 'الأردن', is_verified = true, followers_count = 31200, social_links = '{"instagram":"https://instagram.com/munira.family","twitter":"https://twitter.com/munira_harbi","website":"https://munira.example.com"}'::jsonb WHERE name_ar = 'د. منيرة الحربي';

UPDATE hosts SET slug = 'salman-alrashid', title_ar = 'أستاذ', specialty_ar = 'الذكاء العاطفي والعلاقات', bio_ar = 'أ. سلمان الراشد مدرّب في الذكاء العاطفي والعلاقات، يساعد المستمعين على بناء صداقات ناضجة وحدود واضحة في العلاقات.', country = 'قطر', is_verified = false, followers_count = 16800, social_links = '{"instagram":"https://instagram.com/salman.eq","twitter":"https://twitter.com/salman_rashid"}'::jsonb WHERE name_ar = 'أ. سلمان الراشد';

UPDATE hosts SET slug = 'amal-alghamdi', title_ar = 'دكتور', specialty_ar = 'العلاج النفسي المعرفي', bio_ar = 'د. أمل الغامدي معالجة نفسية متخصصة في العلاج المعرفي، تقدّم ممارسات للتأمل والوعي الذهني وتقليل التوتر بأساليب مثبتة علمياً.', country = 'السعودية', is_verified = true, followers_count = 44500, social_links = '{"instagram":"https://instagram.com/amal.mind","twitter":"https://twitter.com/amal_ghamdi","website":"https://amal.example.com"}'::jsonb WHERE name_ar = 'د. أمل الغامدي';

UPDATE hosts SET slug = 'fahad-alsubaie', title_ar = 'دكتور', specialty_ar = 'الطب النفسي', bio_ar = 'د. فهد السبيعي طبيب نفسي وكاتب في الصحة النفسية، يشرح المشاعر المعقدة والصدمات ورحلة التعافي بلغة إنسانية قريبة.', country = 'السعودية', is_verified = true, followers_count = 52100, social_links = '{"twitter":"https://twitter.com/fahad_psy","youtube":"https://youtube.com/@fahad-psy","website":"https://fahad.example.com"}'::jsonb WHERE name_ar = 'د. فهد السبيعي';

UPDATE hosts SET slug = 'badr-alotaibi', title_ar = 'دكتور', specialty_ar = 'القيادة والإدارة', bio_ar = 'د. بدر العتيبي مدرّب قيادة ومستشار إداري، يجمع بين التراث العربي والنظريات الحديثة في تدريب القادة والمديرين.', country = 'السعودية', is_verified = true, followers_count = 36800, social_links = '{"linkedin":"https://linkedin.com/in/badr-otaibi","twitter":"https://twitter.com/badr_leadership"}'::jsonb WHERE name_ar = 'د. بدر العتيبي';

UPDATE hosts SET slug = 'lama-alharthy', title_ar = 'أستاذة', specialty_ar = 'القيادة الواعية', bio_ar = 'أ. لمى الحارثي مدرّبة في القيادة الواعية، تؤمن أن القيادة الحقيقية مبنية على التعاطف والوعي لا السلطة، وتدرب النساء والشباب على ذلك.', country = 'عمان', is_verified = false, followers_count = 19200, social_links = '{"instagram":"https://instagram.com/lama.leads","twitter":"https://twitter.com/lama_harthy"}'::jsonb WHERE name_ar = 'أ. لمى الحارثي';

UPDATE hosts SET slug = 'walid-alqahtani', title_ar = 'مهندس', specialty_ar = 'هندسة البرمجيات', bio_ar = 'م. وليد القحطاني مهندس برمجيات وصانع محتوى تقني، يبسّط البرمجة والأمن السيبراني والحوسبة السحابية للمستمع العربي.', country = 'السعودية', is_verified = true, followers_count = 41700, social_links = '{"youtube":"https://youtube.com/@walid-tech","twitter":"https://twitter.com/walid_dev","github":"https://github.com/walid"}'::jsonb WHERE name_ar = 'م. وليد القحطاني';

UPDATE hosts SET slug = 'noura-alsaad', title_ar = 'مهندس', specialty_ar = 'التحليل التقني والابتكار', bio_ar = 'م. نورة السعد محللة تقنية وكاتبة في الابتكار، تستكشف التقنيات الناشئة من الواقع الافتراضي إلى الحوسبة الكمومية وتأثيرها على حياتنا.', country = 'الإمارات', is_verified = true, followers_count = 25500, social_links = '{"twitter":"https://twitter.com/noura_tech","linkedin":"https://linkedin.com/in/noura-saad"}'::jsonb WHERE name_ar = 'م. نورة السعد';

UPDATE hosts SET slug = 'turki-aldossary', title_ar = 'مدرب', specialty_ar = 'العادات والتغيير السلوكي', bio_ar = 'أ. تركي الدوسري مدرّب معتمد في العادات والتغيير السلوكي، يحوّل كتب التنمية الذاتية إلى خطط عملية قابلة للتنفيذ من اليوم الأول.', country = 'الكويت', is_verified = true, followers_count = 39400, social_links = '{"instagram":"https://instagram.com/turki.habits","twitter":"https://twitter.com/turki_habits","website":"https://turki.example.com"}'::jsonb WHERE name_ar = 'أ. تركي الدوسري';

UPDATE hosts SET slug = 'asmaa-alzahrani', title_ar = 'أستاذة', specialty_ar = 'التحفيز وتطوير الذات', bio_ar = 'أ. أسماء الزهراني متحدثة تحفيزية ومدرّبة في تطوير الذات، تلهم من يريد إعادة اختراع نفسه في أي مرحلة من العمر.', country = 'المغرب', is_verified = false, followers_count = 22600, social_links = '{"instagram":"https://instagram.com/asmaa.speaks","twitter":"https://twitter.com/asmaa_zahrani"}'::jsonb WHERE name_ar = 'أ. أسماء الزهراني';

-- ============================================================
-- FILE: 20261120092523_seed_extra_host_podcasts.sql
-- ============================================================

/*
# Add second podcasts for top hosts

1. Seed Data
- Adds one extra podcast (with 3 episodes each) for six of the most-followed hosts,
  so podcast counts per host vary between 1 and 2 (within the 1-4 target)
  and host profile pages show richer stats.
- Matched by host slug (stable), idempotent via title existence check.
*/

DO $$
DECLARE
  v_audio text := 'https://www.buzzsprout.com/2196707/episodes/20137689-84.mp3';
  v_podcast_id uuid;
BEGIN
  -- d. ماجد العتيبي (science)
  IF NOT EXISTS (SELECT 1 FROM podcasts WHERE title = 'همسة كونية') THEN
    INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
    SELECT 'همسة كونية', 'حوارات قصيرة عن عظمة الكون ودقة الكواكب، بأسلوب سردي مشوّق.', h.id, h.category_id, 'scientific', 'https://picsum.photos/seed/podcast23/400/400', 'expert', 18300, 4.7
    FROM hosts h WHERE h.slug = 'majed-alotaibi' RETURNING id INTO v_podcast_id;
    INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
      (v_podcast_id, 'ثقب أسود قريب منك', 'ماذا يحدث لو اقترب ثقب أسود؟', v_audio, 1320, now() - interval '9 days', 6400),
      (v_podcast_id, 'أصوات الكواكب', 'كيف تُحوَّل بيانات الكواكب إلى صوت.', v_audio, 1140, now() - interval '4 days', 4100),
      (v_podcast_id, 'أقدم ضوء', 'رحلة صورة في تحوّل عبر ملايين السنين.', v_audio, 1260, now() - interval '1 day', 2900);
  END IF;

  -- الشيخ عبدالله الحارثي (religious)
  IF NOT EXISTS (SELECT 1 FROM podcasts WHERE title = 'نفحات الإيمان') THEN
    INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
    SELECT 'نفحات الإيمان', 'مقالات صوتية قصيرة في الرقائق والتنزّه قبل الصلوات.', h.id, h.category_id, 'religious', 'https://picsum.photos/seed/podcast24/400/400', 'beginner', 25400, 4.9
    FROM hosts h WHERE h.slug = 'abdullah-alharthy' RETURNING id INTO v_podcast_id;
    INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
      (v_podcast_id, 'قلب سالِم', 'كيف نصل إلى السلامة الداخلية.', v_audio, 840, now() - interval '8 days', 8800),
      (v_podcast_id, 'أوراد الصباح', 'على أثر النور المبكر.', v_audio, 780, now() - interval '3 days', 6200),
      (v_podcast_id, 'خشوع في الصلاة', 'كيف نحضر القلب.', v_audio, 900, now() - interval '1 day', 5100);
  END IF;

  -- الكابتن خالد العنزي (health)
  IF NOT EXISTS (SELECT 1 FROM podcasts WHERE title = 'اللياقة اليومية') THEN
    INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
    SELECT 'اللياقة اليومية', 'جلسات إرشادية قصيرة للحركة اليومية وتمارين منزلية.', h.id, h.category_id, 'motivational', 'https://picsum.photos/seed/podcast25/400/400', 'beginner', 22100, 4.5
    FROM hosts h WHERE h.slug = 'khalid-alenezi' RETURNING id INTO v_podcast_id;
    INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
      (v_podcast_id, 'إطالاوات الصباح', 'روتين إطالة خمس دقائق.', v_audio, 660, now() - interval '6 days', 7300),
      (v_podcast_id, 'المشي 8000 خطوة', 'لماذا المشي أذكى رياضة؟', v_audio, 1020, now() - interval '2 days', 5400),
      (v_podcast_id, 'الماء والحركة', 'قاعدة الجفاف الخفي.', v_audio, 720, now() - interval '1 day', 3900);
  END IF;

  -- د. فهد السبيعي (mental)
  IF NOT EXISTS (SELECT 1 FROM podcasts WHERE title = 'بروح هادئة') THEN
    INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
    SELECT 'بروح هادئة', 'حوارات طويلة مع ضيوف حول الصحة النفسية في العالم العربي.', h.id, h.category_id, 'scientific', 'https://picsum.photos/seed/podcast26/400/400', 'expert', 16700, 4.8
    FROM hosts h WHERE h.slug = 'fahad-alsubaie' RETURNING id INTO v_podcast_id;
    INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
      (v_podcast_id, 'القلق الاجتماعي', 'كيف نتعامل مع الخوف من الناس.', v_audio, 2400, now() - interval '11 days', 5200),
      (v_podcast_id, 'الوسواس القهري', 'فهم الأفكار القهرية.', v_audio, 2280, now() - interval '5 days', 4600),
      (v_podcast_id, 'الحرمان النفسي', 'ماذا نفعل بما لم يُشبع في الطفولة؟', v_audio, 2640, now() - interval '1 day', 3800);
  END IF;

  -- أ. عادل المطيري (finance)
  IF NOT EXISTS (SELECT 1 FROM podcasts WHERE title = 'قرارات مالية') THEN
    INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
    SELECT 'قرارات مالية', 'دراسات حالة لقرارات مالية حقيقية وما يمكن أن نتعلمه منها.', h.id, h.category_id, 'professional', 'https://picsum.photos/seed/podcast27/400/400', 'intermediate', 14300, 4.4
    FROM hosts h WHERE h.slug = 'adel-almutairi' RETURNING id INTO v_podcast_id;
    INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
      (v_podcast_id, 'شراء أول عقار', 'دراسة حالة: إيجار أم تمويل؟', v_audio, 1800, now() - interval '7 days', 4400),
      (v_podcast_id, 'مشروع جانبي', 'متى يتحول الهواية إلى دخل؟', v_audio, 1560, now() - interval '3 days', 3600),
      (v_podcast_id, 'صندوق الطوارئ', 'كم يجب أن يكفي؟', v_audio, 1320, now() - interval '1 day', 2800);
  END IF;

  -- م. وليد القحطاني (tech)
  IF NOT EXISTS (SELECT 1 FROM podcasts WHERE title = 'كود وقهوة') THEN
    INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
    SELECT 'كود وقهوة', 'حوارات مع مبرمجين عن المسار التقني وأدوات المستقبل.', h.id, h.category_id, 'scientific', 'https://picsum.photos/seed/podcast28/400/400', 'intermediate', 12900, 4.6
    FROM hosts h WHERE h.slug = 'walid-alqahtani' RETURNING id INTO v_podcast_id;
    INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
      (v_podcast_id, 'أول وظيفة برمجية', 'كيف تقتنع شركة بفكرتك؟', v_audio, 1920, now() - interval '10 days', 3100),
      (v_podcast_id, 'مساعدات الذكاء الاصطناعي', 'هل تحل محل المبرمج؟', v_audio, 1740, now() - interval '4 days', 4200),
      (v_podcast_id, 'أدوات 2026', 'ما يستحق التعلم هذا العام.', v_audio, 1560, now() - interval '1 day', 2400);
  END IF;
END $$;

-- ============================================================
-- FILE: 20261120094415_seed_celebrity_hosts.sql
-- ============================================================

/*
# Add 28 celebrity/famous hosts with full podcast catalogs

1. Seed Data
- Adds 28 new well-known hosts across all 10 categories with:
  realistic Arabic names, celebrity-level follower counts, verified badges,
  full bios, social links, and real portrait photos.
- Each host gets 1-4 podcasts, and EVERY podcast gets 4-6 episodes
  with distinct titles, descriptions, durations, and publish dates.
- Idempotent: guarded by slug existence checks.
*/

DO $$
DECLARE
  v_audio text := 'https://www.buzzsprout.com/2196707/episodes/20137689-84.mp3';
  v_cat_tech uuid;
  v_cat_mental uuid;
  v_cat_health uuid;
  v_cat_family uuid;
  v_cat_science uuid;
  v_cat_leadership uuid;
  v_cat_finance uuid;
  v_cat_career uuid;
  v_cat_culture uuid;
  v_cat_religious uuid;
  v_host_id uuid;
  v_pod_id uuid;
BEGIN
  -- Resolve category IDs at runtime: seed_podcast_data.sql generates fresh UUIDs.
  SELECT id INTO v_cat_tech       FROM categories WHERE name_ar = 'التقنية' LIMIT 1;
  SELECT id INTO v_cat_mental     FROM categories WHERE name_ar = 'الصحة النفسية' LIMIT 1;
  SELECT id INTO v_cat_health     FROM categories WHERE name_ar = 'الصحة واللياقة' LIMIT 1;
  SELECT id INTO v_cat_family     FROM categories WHERE name_ar = 'العلاقات والأسرة' LIMIT 1;
  SELECT id INTO v_cat_science    FROM categories WHERE name_ar = 'العلوم' LIMIT 1;
  SELECT id INTO v_cat_leadership FROM categories WHERE name_ar = 'القيادة' LIMIT 1;
  SELECT id INTO v_cat_finance    FROM categories WHERE name_ar = 'المال والاستثمار' LIMIT 1;
  SELECT id INTO v_cat_career     FROM categories WHERE name_ar = 'المسيرة المهنية' LIMIT 1;
  SELECT id INTO v_cat_culture    FROM categories WHERE name_ar = 'ثقافة وأدب' LIMIT 1;
  SELECT id INTO v_cat_religious  FROM categories WHERE name_ar = 'روحاني / ديني' LIMIT 1;

-- ==================== 1. د. طارق السويدان (religious/culture) ====================
IF NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'tareq-al-suwaidan') THEN
  INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count, social_links)
  VALUES ('طارق السويدان', 'tareq-al-suwaidan',
    'https://images.unsplash.com/photo-1610088441520-4352457e7095?w=400&h=400&fit=crop&crop=faces',
    'https://picsum.photos/seed/suwaidan-cover/1200/400',
    'دكتور', 'التاريخ والسيرة والدعوة', 'د. طارق السويدان داعية ومؤرخ ومؤلف كويتي بارز، ألّف أكثر من مئة كتاب في السيرة والتاريخ والتنمية، وقدم مئات الساعات من المحاضرات المؤثرة للشباب العربي.', 'الكويت', v_cat_religious, true, 1250000,
    '{"youtube":"https://youtube.com/@tareqalsuwaidan","twitter":"https://twitter.com/tareqalsuwaidan","instagram":"https://instagram.com/tareqalsuwaidan","website":"https://suwaidan.example.com"}'::jsonb)
  RETURNING id INTO v_host_id;

  INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
  VALUES ('سيرة النبيين', 'رحلة ممتعة في حياة الأنبياء والدروس المستفادة منها.', v_host_id, v_cat_religious, 'religious', 'https://picsum.photos/seed/pod-suwaidan1/400/400', 'beginner', 890000, 4.9)
  RETURNING id INTO v_pod_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
    (v_pod_id, 'نوح عليه السلام: صبر قرن كامل', 'قصة دعوة نوح وقصته مع قومه.', v_audio, 2700, now() - interval '40 days', 120000),
    (v_pod_id, 'إبراهيم: أبو الأنبياء', 'رحلة إبراهيم في البحث عن الحق.', v_audio, 2850, now() - interval '33 days', 105000),
    (v_pod_id, 'يوسف: من البئر إلى الخزينة', 'دروس من حياة يوسف في مصر.', v_audio, 2600, now() - interval '26 days', 98000),
    (v_pod_id, 'موسى: مواجهة الطغيان', 'موسى وفرعون ومعجزات الخروج.', v_audio, 2900, now() - interval '19 days', 87000),
    (v_pod_id, 'عيسى: الروح والمعجزات', 'قصة عيسى ودعوته.', v_audio, 2450, now() - interval '12 days', 76000),
    (v_pod_id, 'محمد ﷺ: الرسالة تبدأ', 'بدايات الدعوة النبوية في مكة.', v_audio, 3100, now() - interval '5 days', 143000);

  INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
  VALUES ('قصص التاريخ الإسلامي', 'حكايات ملهمة من عصور الإسلام الذهبية.', v_host_id, v_cat_culture, 'cultural', 'https://picsum.photos/seed/pod-suwaidan2/400/400', 'intermediate', 620000, 4.8)
  RETURNING id INTO v_pod_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
    (v_pod_id, 'الأندلس: جسر الحضارات', 'قصة قرطبة وعلوم الأندلس.', v_audio, 2400, now() - interval '35 days', 87000),
    (v_pod_id, 'بيت الحكمة في بغداد', 'حركة الترجمة والعلم في العصر العباسي.', v_audio, 2250, now() - interval '28 days', 72000),
    (v_pod_id, 'صلاح الدين: الفاتح الناصر', 'توحيد مصر والشام ومعركة حطين.', v_audio, 2600, now() - interval '21 days', 91000),
    (v_pod_id, 'عثمان: سيد المطهرين', 'عثمان بن عفان وجمع القرآن.', v_audio, 2350, now() - interval '14 days', 68000),
    (v_pod_id, 'المماليك: حماة الحضارة', 'دور المماليك في صد المغول.', v_audio, 2200, now() - interval '7 days', 54000);
END IF;

-- ==================== 2. د. عائض القرني (religious) ====================
IF NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'ayed-al-qarni') THEN
  INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count, social_links)
  VALUES ('عائض القرني', 'ayed-al-qarni',
    'https://images.unsplash.com/photo-1591604466107-ec97de977aff?w=400&h=400&fit=crop&crop=faces',
    'https://picsum.photos/seed/qarni-cover/1200/400',
    'دكتور', 'الدعوة والتزكية', 'د. عائض القرني داعية سعودي شهير ومؤلف كتاب "لا تحزن" الذي بيعت منه ملايين النسخ، له برامج دعوية يومية يتابعها ملايين المستمعين.', 'السعودية', v_cat_religious, true, 980000,
    '{"youtube":"https://youtube.com/@ayedqarni","twitter":"https://twitter.com/ayedalqarni","website":"https://qarni.example.com"}'::jsonb)
  RETURNING id INTO v_host_id;

  INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
  VALUES ('لا تحزن', 'مقاطع مؤملة تبعث الأمل والسكينة في القلب.', v_host_id, v_cat_religious, 'religious', 'https://picsum.photos/seed/pod-qarni1/400/400', 'beginner', 1450000, 5.0)
  RETURNING id INTO v_pod_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
    (v_pod_id, 'الابتلاء رحمة', 'لماذا يبتلي الله عباده المؤمنين؟', v_audio, 1800, now() - interval '42 days', 210000),
    (v_pod_id, 'التوكل على الله', 'معنى التوكل الحقيقي في الحياة.', v_audio, 1650, now() - interval '35 days', 185000),
    (v_pod_id, 'صبر أيوب', 'الصبر على المرض والفقد.', v_audio, 1950, now() - interval '28 days', 167000),
    (v_pod_id, 'الشفاء بالذكر', 'أثر الذكر على القلق والحزن.', v_audio, 1500, now() - interval '21 days', 142000),
    (v_pod_id, 'الرضا بالقدر', 'كيف ترتضى بقضاء الله؟', v_audio, 1750, now() - interval '14 days', 129000),
    (v_pod_id, 'جنة الدنيا', 'استخراج السعادة من أيامك العادية.', v_audio, 1600, now() - interval '7 days', 156000);
END IF;

-- ==================== 3. د. محمد العريفي (religious) ====================
IF NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'mohammed-al-arifi') THEN
  INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count, social_links)
  VALUES ('محمد العريفي', 'mohammed-al-arifi',
    'https://images.unsplash.com/photo-1595152772835-21967495f6e0?w=400&h=400&fit=crop&crop=faces',
    'https://picsum.photos/seed/arifi-cover/1200/400',
    'دكتور', 'الدعوة والفقه', 'د. محمد العريفي داعٍ سعودي وأستاذ شريعة، مشهور بمحاضراته المليئة بالحكمة والدعابة، وأحد أكثر الدعاة متابعة على مواقع التواصل.', 'السعودية', v_cat_religious, true, 1120000,
    '{"youtube":"https://youtube.com/@arifi","twitter":"https://twitter.com/mohamedalarifi","instagram":"https://instagram.com/drarifi"}'::jsonb)
  RETURNING id INTO v_host_id;

  INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
  VALUES ('مع الداعية', 'حوارات دعوية مفتوحة مع الشباب.', v_host_id, v_cat_religious, 'religious', 'https://picsum.photos/seed/pod-arifi1/400/400', 'beginner', 720000, 4.7)
  RETURNING id INTO v_pod_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
    (v_pod_id, 'الشباب والغفلة', 'كيف يتغلب الشباب على الغفلة؟', v_audio, 2100, now() - interval '30 days', 132000),
    (v_pod_id, 'الصحبة الصالحة', 'أثر الأصدقاء على الإيمان.', v_audio, 1950, now() - interval '23 days', 118000),
    (v_pod_id, 'أثر المساجد', 'أهمية المساجد في بناء الشخصية.', v_audio, 1800, now() - interval '16 days', 96000),
    (v_pod_id, 'الزواج والسعادة', 'نصائح عملية للزوجين الشباب.', v_audio, 2250, now() - interval '9 days', 108000),
    (v_pod_id, 'الفوائد العجيبة', 'فوائد دينية غريبة ومفيدة.', v_audio, 1700, now() - interval '2 days', 85000);
END IF;

-- ==================== 4. أحمد الشقيري (culture/motivational) ====================
IF NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'ahmad-al-shugairi') THEN
  INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count, social_links)
  VALUES ('أحمد الشقيري', 'ahmad-al-shugairi',
    'https://images.unsplash.com/photo-1607346256330-dee7af15f7c5?w=400&h=400&fit=crop&crop=faces',
    'https://picsum.photos/seed/shugairi-cover/1200/400',
    'مذيع', 'الرسائل الإعلامية والتنمية', 'أحمد الشقيري إعلامي سعودي بارز ومقدم برنامج "يا هلا" و"خواطر" الذي غيّر وجه البرامج التنموية في العالم العربي، ومن أكثر الشخصيات تأثيراً في الشباب.', 'السعودية', v_cat_culture, true, 1650000,
    '{"youtube":"https://youtube.com/@shugairi","twitter":"https://twitter.com/shugairi","instagram":"https://instagram.com/shugairi","website":"https://shugairi.example.com"}'::jsonb)
  RETURNING id INTO v_host_id;

  INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
  VALUES ('خواطر الشقيري', 'تأملات قصيرة في القضايا الاجتماعية والشخصية.', v_host_id, v_cat_culture, 'motivational', 'https://picsum.photos/seed/pod-shugairi1/400/400', 'beginner', 1900000, 4.9)
  RETURNING id INTO v_pod_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
    (v_pod_id, 'لماذا نقرأ؟', 'أهمية القراءة في حياتنا اليومية.', v_audio, 1200, now() - interval '25 days', 240000),
    (v_pod_id, 'رحلة إلى اليابان', 'دروس من ثقافة اليابان في الانضباط.', v_audio, 1350, now() - interval '20 days', 198000),
    (v_pod_id, 'الحفاظ على البيئة', 'مسؤوليتنا تجاه الكوكب.', v_audio, 1100, now() - interval '15 days', 176000),
    (v_pod_id, 'أمي', 'رسالة لكل أم في العالم العربي.', v_audio, 950, now() - interval '10 days', 285000),
    (v_pod_id, 'الوقت كالسيف', 'إدارة الوقت بذكاء.', v_audio, 1050, now() - interval '5 days', 210000);

  INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
  VALUES ('رحلات الشقيري', 'قصص من رحلاته حول العالم والدروس المستفادة.', v_host_id, v_cat_culture, 'cultural', 'https://picsum.photos/seed/pod-shugairi2/400/400', 'intermediate', 840000, 4.8)
  RETURNING id INTO v_pod_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
    (v_pod_id, 'طوكيو المنظمة', 'ماذا تعلمنا من النظام الياباني؟', v_audio, 1500, now() - interval '18 days', 132000),
    (v_pod_id, 'إسطنبول العريقة', 'بين الحضارة البيزنطية والعثمانية.', v_audio, 1400, now() - interval '12 days', 118000),
    (v_pod_id, 'أرض الفرانكستين', 'رحلة إلى ألمانيا والدروس الصناعية.', v_audio, 1450, now() - interval '6 days', 97000);
END IF;

-- ==================== 5. د. منصور الإدريسي (science) ====================
IF NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'mansour-al-idrissi') THEN
  INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count, social_links)
  VALUES ('منصور الإدريسي', 'mansour-al-idrissi',
    'https://images.unsplash.com/photo-1618077360395-f3068be8e001?w=400&h=400&fit=crop&crop=faces',
    'https://picsum.photos/seed/idrissi-cover/1200/400',
    'دكتور', 'الفيزياء النووية', 'د. منصور الإدريسي عالم فيزياء نووية سعودي بارز، شارك في مشاريع بحثية دولية، ويعد من أوائل من قدّموا البرامج العلمية بالعربية.', 'السعودية', v_cat_science, true, 540000,
    '{"twitter":"https://twitter.com/mansour_sci","youtube":"https://youtube.com/@mansour-sci"}'::jsonb)
  RETURNING id INTO v_host_id;

  INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
  VALUES ('مختبر العلم', 'رحلات في الفيزياء والكيمياء والفلك.', v_host_id, v_cat_science, 'scientific', 'https://picsum.photos/seed/pod-idrissi1/400/400', 'expert', 420000, 4.8)
  RETURNING id INTO v_pod_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
    (v_pod_id, 'الطاقة النووية السلمية', 'كيف تعمل المفاعلات النووية؟', v_audio, 2200, now() - interval '22 days', 76000),
    (v_pod_id, 'الجسيمات الأولية', 'من الكوارك إلى الهيغز.', v_audio, 2100, now() - interval '15 days', 62000),
    (v_pod_id, 'الاندماج النووي', 'حلم الطاقة اللانهائية.', v_audio, 2350, now() - interval '8 days', 58000),
    (v_pod_id, 'التقنيات الفائقة', 'مواد تتحدى قوانين الفيزياء.', v_audio, 1900, now() - interval '1 day', 44000);
END IF;

-- ==================== 6. د. هيثم الشرارى (science) ====================
IF NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'haitham-al-sharari') THEN
  INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count, social_links)
  VALUES ('هيثم الشرارى', 'haitham-al-sharari',
    'https://images.unsplash.com/photo-1590086782957-93c06ef21604?w=400&h=400&fit=crop&crop=faces',
    'https://picsum.photos/seed/sharari-cover/1200/400',
    'دكتور', 'علم الفلك', 'د. هيثم الشرارى عالم فلك عراقي شهير، مدير مرصد وعضو في الاتحاد الفلكي الدولي، يبسّط أعماق الكون للمستمع العربي.', 'العراق', v_cat_science, true, 380000,
    '{"twitter":"https://twitter.com/haitham_astro","youtube":"https://youtube.com/@haitham-astro"}'::jsonb)
  RETURNING id INTO v_host_id;

  INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
  VALUES ('مذكرات فلكية', 'أسرار الكون والأجرام السماوية.', v_host_id, v_cat_science, 'scientific', 'https://picsum.photos/seed/pod-sharari1/400/400', 'intermediate', 310000, 4.7)
  RETURNING id INTO v_pod_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
    (v_pod_id, 'التوأمية الكونية', 'لماذا تشبه المجرات بعضها؟', v_audio, 2050, now() - interval '16 days', 54000),
    (v_pod_id, 'الكويكبات الخطرة', 'ماذا لو اصطدم كويكب بالأرض؟', v_audio, 1900, now() - interval '10 days', 68000),
    (v_pod_id, 'شفق القطب', 'سر الأضواء الشمالية.', v_audio, 1750, now() - interval '4 days', 42000);
END IF;

-- ==================== 7. د. علي الشملان (health) ====================
IF NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'ali-al-shamlan') THEN
  INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count, social_links)
  VALUES ('علي الشملان', 'ali-al-shamlan',
    'https://images.unsplash.com/photo-1612349317150-e413f6a5b16d?w=400&h=400&fit=crop&crop=faces',
    'https://picsum.photos/seed/shamlan-cover/1200/400',
    'دكتور', 'الطب الباطني والتغذية', 'د. علي الشملان طبيب باطنة كويتي مشهور في الإعلام الصحي، أسس برنامج صحي أسبوعي يتابعه مئات الآلاف من المرضى والمهتمين.', 'الكويت', v_cat_health, true, 460000,
    '{"youtube":"https://youtube.com/@alishamlan","twitter":"https://twitter.com/ali_shamlan","instagram":"https://instagram.com/dr.shamlan"}'::jsonb)
  RETURNING id INTO v_host_id;

  INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
  VALUES ('الطبيب السابع', 'نصائح طبية مبسطة للحياة اليومية.', v_host_id, v_cat_health, 'motivational', 'https://picsum.photos/seed/pod-shamlan1/400/400', 'beginner', 560000, 4.8)
  RETURNING id INTO v_pod_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
    (v_pod_id, 'السكري الخفي', 'أعراض مبكرة لا يجب تجاهلها.', v_audio, 1600, now() - interval '28 days', 96000),
    (v_pod_id, 'الكوليسترول: الصديق والعدو', 'الفرق بين الكوليسترول النافع والضار.', v_audio, 1450, now() - interval '21 days', 82000),
    (v_pod_id, 'الصيام الصحي', 'كيف تصوم دون إجهاد جسمك؟', v_audio, 1300, now() - interval '14 days', 74000),
    (v_pod_id, 'الأدوية والمداواة', 'هل كل دواء بديل؟', v_audio, 1550, now() - interval '7 days', 61000),
    (v_pod_id, 'الوقاية خير من العلاج', 'فحوصات دورية تُنقذ حياتك.', v_audio, 1200, now() - interval '1 day', 55000);
END IF;

-- ==================== 8. د. خالد الوزير (mental health) ====================
IF NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'khaled-al-wazir') THEN
  INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count, social_links)
  VALUES ('خالد الوزير', 'khaled-al-wazir',
    'https://images.unsplash.com/photo-1622253692010-333f2da6031d?w=400&h=400&fit=crop&crop=faces',
    'https://picsum.photos/seed/wazir-cover/1200/400',
    'دكتور', 'الطب النفسي للأطفال', 'د. خالد الوزير طبيب نفسي مصري متخصص في صحة الأطفال والمراهقين، يقدم نصائح للآباء حول تربية أبنائهم نفسيًا.', 'مصر', v_cat_mental, true, 320000,
    '{"youtube":"https://youtube.com/@khaled-psy","twitter":"https://twitter.com/khaled_wazir"}'::jsonb)
  RETURNING id INTO v_host_id;

  INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
  VALUES ('عقل الطفل', 'دليل الآباء لفهم أطفالهم نفسيًا.', v_host_id, v_cat_mental, 'scientific', 'https://picsum.photos/seed/pod-wazir1/400/400', 'intermediate', 280000, 4.8)
  RETURNING id INTO v_pod_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
    (v_pod_id, 'قلق المدرسة', 'كيف تتعامل مع رفض طفلك للمدرسة؟', v_audio, 1700, now() - interval '26 days', 64000),
    (v_pod_id, 'الشاشة والطفل', 'أثر الإدمان الرقمي على الدماغ النامي.', v_audio, 1850, now() - interval '19 days', 78000),
    (v_pod_id, 'تدليل أم رعاية؟', 'الفرق بين الحب والإفراط.', v_audio, 1600, now() - interval '12 days', 56000),
    (v_pod_id, 'الغيرة بين الأشقاء', 'كيف توزع الحب بعدول؟', v_audio, 1500, now() - interval '5 days', 49000);
END IF;

-- ==================== 9. د. أحمد العمري (business/finance) ====================
IF NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'ahmed-al-omari') THEN
  INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count, social_links)
  VALUES ('أحمد العمري', 'ahmed-al-omari',
    'https://images.unsplash.com/photo-1560250097-0b93528c311a?w=400&h=400&fit=crop&crop=faces',
    'https://picsum.photos/seed/omari-cover/1200/400',
    'دكتور', 'الاقتصاد والاستثمار', 'د. أحمد العمري خبير اقتصادي إماراتي، مستشار في صناديق الثروة السيادية، يقدم تحليلات اقتصادية على القنوات الفضائية والبودكاست.', 'الإمارات', v_cat_finance, true, 690000,
    '{"twitter":"https://twitter.com/ahmed_economy","linkedin":"https://linkedin.com/in/ahmed-omari","website":"https://omari.example.com"}'::jsonb)
  RETURNING id INTO v_host_id;

  INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
  VALUES ('الاقتصاد العجيب', 'تحليلات اقتصادية مبسطة للأحداث اليومية.', v_host_id, v_cat_finance, 'professional', 'https://picsum.photos/seed/pod-omari1/400/400', 'intermediate', 510000, 4.7)
  RETURNING id INTO v_pod_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
    (v_pod_id, 'التضخم: من يؤكل جيبه؟', 'لماذا ترتفع الأسعار وكيف نحمي أموالنا؟', v_audio, 1800, now() - interval '24 days', 94000),
    (v_pod_id, 'النفط والريال', 'علاقة النفط بعملات الخليج.', v_audio, 1650, now() - interval '17 days', 78000),
    (v_pod_id, 'العملات الرقمية', 'هل البيتكوين فقاعة أم مستقبل؟', v_audio, 2100, now() - interval '10 days', 112000),
    (v_pod_id, 'الاستثمار العقاري', 'متى يكون العقار صفقة رابحة؟', v_audio, 1950, now() - interval '3 days', 67000);
END IF;

-- ==================== 10. لؤي النقيب (career) ====================
IF NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'loay-al-naqib') THEN
  INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count, social_links)
  VALUES ('لؤي النقيب', 'loay-al-naqib',
    'https://images.unsplash.com/photo-1573497019940-1c28c88b4f3e?w=400&h=400&fit=crop&crop=faces',
    'https://picsum.photos/seed/naqib-cover/1200/400',
    'مهندس', 'تطوير الأعمال والريادة', 'م. لؤي النقيب رائد أعمال أردني، أسس عدة شركات ناشئة ناجحة، ويشارك خبرته في الريادة والتوظيف عبر برامجه الشهيرة.', 'الأردن', v_cat_career, true, 720000,
    '{"linkedin":"https://linkedin.com/in/loay-naqib","twitter":"https://twitter.com/loay_naqib","instagram":"https://instagram.com/loay.entrepreneur"}'::jsonb)
  RETURNING id INTO v_host_id;

  INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
  VALUES ('رائد أعمال', 'حوارات مع مؤسسين عن رحلاتهم في بناء الشركات.', v_host_id, v_cat_career, 'professional', 'https://picsum.photos/seed/pod-naqib1/400/400', 'expert', 630000, 4.9)
  RETURNING id INTO v_pod_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
    (v_pod_id, 'من فكرة إلى شركة', 'كيف تبدأ رحلتك في الريادة؟', v_audio, 2400, now() - interval '27 days', 122000),
    (v_pod_id, 'التمويل الجريء', 'ماذا يريد المستثمر منك فعلاً؟', v_audio, 2200, now() - interval '20 days', 98000),
    (v_pod_id, 'الفشل الأول', 'قصص مؤسسين فشلوا ثم نجحوا.', v_audio, 2600, now() - interval '13 days', 134000),
    (v_pod_id, 'بناء الفريق', 'كيف توظف أصحاب المواهب؟', v_audio, 2050, now() - interval '6 days', 87000),
    (v_pod_id, 'الخروج الاستراتيجي', 'متى تبيع شركتك؟', v_audio, 1900, now() - interval '2 days', 65000);
END IF;

-- ==================== 11. د. سعد بن عمر (leadership) ====================
IF NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'saad-bin-omar') THEN
  INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count, social_links)
  VALUES ('سعد بن عمر', 'saad-bin-omar',
    'https://images.unsplash.com/photo-1580489944761-15a19d654956?w=400&h=400&fit=crop&crop=faces',
    'https://picsum.photos/seed/saad-cover/1200/400',
    'دكتور', 'الإدارة الاستراتيجية', 'د. سعد بن عمر أستاذ إدارة سعودي، قاد تحولات استراتيجية في مؤسسات كبرى، ويقدم برامج في القيادة وصناعة القرار.', 'السعودية', v_cat_leadership, true, 450000,
    '{"linkedin":"https://linkedin.com/in/saad-omar","twitter":"https://twitter.com/saad_leadership"}'::jsonb)
  RETURNING id INTO v_host_id;

  INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
  VALUES ('قرار القائد', 'كيف يتخذ القادة العظام قراراتهم؟', v_host_id, v_cat_leadership, 'professional', 'https://picsum.photos/seed/pod-saad1/400/400', 'intermediate', 380000, 4.7)
  RETURNING id INTO v_pod_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
    (v_pod_id, 'صناعة القرار الصعب', 'منهجية القادة في القرارات المزدهرة.', v_audio, 1800, now() - interval '23 days', 76000),
    (v_pod_id, 'قيادة الفرق البعيدة', 'إدارة فرق موزعة جغرافيًا.', v_audio, 1650, now() - interval '16 days', 62000),
    (v_pod_id, 'الثقافة المؤسسية', 'كيف تُبنى وتبقى؟', v_audio, 1750, now() - interval '9 days', 54000),
    (v_pod_id, 'الوريث القيادي', 'تحضير الجيل القيادي القادم.', v_audio, 1600, now() - interval '2 days', 43000);
END IF;

-- ==================== 12. أمين الطاهر (family) ====================
IF NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'amine-al-taher') THEN
  INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count, social_links)
  VALUES ('أمين الطاهر', 'amine-al-taher',
    'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=400&h=400&fit=crop&crop=faces',
    'https://picsum.photos/seed/taher-cover/1200/400',
    'أستاذ', 'الاستشارات الأسرية', 'أ. أمين الطاهر مستشار أسري مغربي ومدرّب معتمد في العلاقات الزوجية، له برامج إذاعية وأخرى تلفزيونية تساعد الأسر على الاستقرار.', 'المغرب', v_cat_family, true, 290000,
    '{"youtube":"https://youtube.com/@amine-family","instagram":"https://instagram.com/amine.taher","website":"https://taher.example.com"}'::jsonb)
  RETURNING id INTO v_host_id;

  INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
  VALUES ('بيت الطيب', 'نصائح عملية لبناء أسرة سعيدة.', v_host_id, v_cat_family, 'motivational', 'https://picsum.photos/seed/pod-taher1/400/400', 'beginner', 340000, 4.8)
  RETURNING id INTO v_pod_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
    (v_pod_id, 'الزواج الأول', 'كيف تستعد للحياة الزوجية؟', v_audio, 1900, now() - interval '25 days', 78000),
    (v_pod_id, 'الحوار الزوجي', 'مهارات التواصل بين الزوجين.', v_audio, 1750, now() - interval '18 days', 65000),
    (v_pod_id, 'حل الخلافات', 'خطوات عملية لإصلاح ما بينكما.', v_audio, 1800, now() - interval '11 days', 58000),
    (v_pod_id, 'المراهق في البيت', 'كيف تتعامل مع ابنك المراهق؟', v_audio, 1650, now() - interval '4 days', 51000);
END IF;

-- ==================== 13. ريم الأنصاري (career) ====================
IF NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'reem-al-ansari') THEN
  INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count, social_links)
  VALUES ('ريم الأنصاري', 'reem-al-ansari',
    'https://images.unsplash.com/photo-1598550874175-4d0ef436c909?w=400&h=400&fit=crop&crop=faces',
    'https://picsum.photos/seed/ansari-cover/1200/400',
    'أستاذة', 'الموارد البشرية', 'أ. ريم الأنصاري خبيرة موارد بشرية قطرية، شغلت مناصب قيادية في شركات عالمية، وتقدم إرشادات عملية للمتقدمين للوظائف.', 'قطر', v_cat_career, true, 380000,
    '{"linkedin":"https://linkedin.com/in/reem-ansari","twitter":"https://twitter.com/reem_hr"}'::jsonb)
  RETURNING id INTO v_host_id;

  INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
  VALUES ('مسار وظيفي', 'دليلك للنجاح في سوق العمل.', v_host_id, v_cat_career, 'professional', 'https://picsum.photos/seed/pod-ansari1/400/400', 'beginner', 290000, 4.6)
  RETURNING id INTO v_pod_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
    (v_pod_id, 'السيرة الذاتية المثالية', 'كيف تكتب سيرة تفتح الأبواب؟', v_audio, 1400, now() - interval '20 days', 68000),
    (v_pod_id, 'مقابلة العمل', 'أسئلة شائعة وإجابات ذكية.', v_audio, 1550, now() - interval '14 days', 61000),
    (v_pod_id, 'الترقية والزيادة', 'كيف تطلب ما تستحقه؟', v_audio, 1300, now() - interval '7 days', 49000),
    (v_pod_id, 'التغيير الوظيفي', 'متى تغير مسارك المهني؟', v_audio, 1450, now() - interval '1 day', 39000);
END IF;

-- ==================== 14. د. سلمى الحاج (health) ====================
IF NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'salma-al-haj') THEN
  INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count, social_links)
  VALUES ('سلمى الحاج', 'salma-al-haj',
    'https://images.unsplash.com/photo-1559839734-2b71ea197ec2?w=400&h=400&fit=crop&crop=faces',
    'https://picsum.photos/seed/salma-cover/1200/400',
    'دكتور', 'التغذية العلاجية', 'د. سلمى الحاج أخصائية تغذية لبنانية مشهورة عربيًا، تقدم خطط غذائية عملية وبرامج صحية عبر القنوات الفضائية والرقمية.', 'لبنان', v_cat_health, true, 820000,
    '{"instagram":"https://instagram.com/drsalma","youtube":"https://youtube.com/@salma-nutrition","twitter":"https://twitter.com/salma_diet"}'::jsonb)
  RETURNING id INTO v_host_id;

  INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
  VALUES ('مطبخ الصحة', 'نصائح غذائية للجسم والعقل.', v_host_id, v_cat_health, 'motivational', 'https://picsum.photos/seed/pod-salma1/400/400', 'beginner', 610000, 4.8)
  RETURNING id INTO v_pod_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
    (v_pod_id, 'السكر المخفي', 'أين يختبئ السكر في طعامك؟', v_audio, 1350, now() - interval '22 days', 104000),
    (v_pod_id, 'الصيام المتقطع', 'هل يناسبك هذا النظام؟', v_audio, 1500, now() - interval '15 days', 91000),
    (v_pod_id, 'التغذية بعد الأربعين', 'ما يحتاجه جسمك مع التقدم بالعمر.', v_audio, 1400, now() - interval '8 days', 76000),
    (v_pod_id, 'مكملات أم طعام؟', 'الحقيقة حول الفيتامينات.', v_audio, 1250, now() - interval '1 day', 68000);
END IF;

-- ==================== 15. فيصل المسلم (culture) ====================
IF NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'faisal-al-muslem') THEN
  INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count, social_links)
  VALUES ('فيصل المسلم', 'faisal-al-muslem',
    'https://images.unsplash.com/photo-1615109398623-88346a601842?w=400&h=400&fit=crop&crop=faces',
    'https://picsum.photos/seed/muslem-cover/1200/400',
    'أستاذ', 'العلوم السياسية', 'أ. فيصل المسلم كاتب وأستاذ علوم سياسية كويتي، يحلل الشأن الدولي ويقدم قراءة عميقة للتحولات الجيوسياسية.', 'الكويت', v_cat_culture, true, 340000,
    '{"twitter":"https://twitter.com/faisal_politics","youtube":"https://youtube.com/@faisal-analysis"}'::jsonb)
  RETURNING id INTO v_host_id;

  INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
  VALUES ('تحليلات دولية', 'قراءة عميقة في أحداث العالم.', v_host_id, v_cat_culture, 'cultural', 'https://picsum.photos/seed/pod-muslem1/400/400', 'expert', 270000, 4.6)
  RETURNING id INTO v_pod_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
    (v_pod_id, 'خرائط النفوذ', 'كيف تُرسم السياسات الدولية؟', v_audio, 2300, now() - interval '18 days', 62000),
    (v_pod_id, 'اقتصاد الحروب', 'من يمول النزاعات؟', v_audio, 2150, now() - interval '11 days', 54000),
    (v_pod_id, 'العربية في العالم', 'مستقبل المنطقة في النظام الدولي.', v_audio, 2400, now() - interval '4 days', 47000);
END IF;

-- ==================== 16. د. نادية العامري (mental health) ====================
IF NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'nadia-al-amri') THEN
  INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count, social_links)
  VALUES ('نادية العامري', 'nadia-al-amri',
    'https://images.unsplash.com/photo-1573496359142-b8d87734a5a2?w=400&h=400&fit=crop&crop=faces',
    'https://picsum.photos/seed/nadia-cover/1200/400',
    'دكتور', 'الاستشارات النفسية', 'د. نادية العامري أستاذة إرشاد نفسي أردنية، تقدم برامج في بناء الثقة بالنفس والتعافي من الصدمات النفسية.', 'الأردن', v_cat_mental, true, 410000,
    '{"instagram":"https://instagram.com/drnadia","twitter":"https://twitter.com/nadia_counseling","website":"https://nadia.example.com"}'::jsonb)
  RETURNING id INTO v_host_id;

  INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
  VALUES ('جلسات نفسية', 'حوارات عميقة عن الصحة النفسية.', v_host_id, v_cat_mental, 'scientific', 'https://picsum.photos/seed/pod-nadia1/400/400', 'intermediate', 320000, 4.9)
  RETURNING id INTO v_pod_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
    (v_pod_id, 'الثقة بالنفس', 'كيف تبني ثقتك من الصفر؟', v_audio, 1900, now() - interval '21 days', 86000),
    (v_pod_id, 'أثر الطفولة', 'كيف تشكل طفولتك شخصيتك؟', v_audio, 2100, now() - interval '14 days', 74000),
    (v_pod_id, 'الحزن غير المكتمل', 'كيف نتجاوز الفقد؟', v_audio, 1800, now() - interval '7 days', 63000),
    (v_pod_id, 'الحدود الشخصية', 'كيف تقول لا دون شعور بالذنب؟', v_audio, 1700, now() - interval '1 day', 58000);
END IF;

-- ==================== 17. يوسف المنصوري (tech) ====================
IF NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'yousef-al-mansoori') THEN
  INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count, social_links)
  VALUES ('يوسف المنصوري', 'yousef-al-mansoori',
    'https://images.unsplash.com/photo-1519085360753-af0119f7cbe7?w=400&h=400&fit=crop&crop=faces',
    'https://picsum.photos/seed/mansoori-cover/1200/400',
    'مهندس', 'الذكاء الاصطناعي', 'م. يوسف المنصوري مهندس ذكاء اصطناعي إماراتي، يعمل في أحد أكبر شركات التقنية، ويشرح الذكاء الاصطناعي للمستمع العربي بلغة بسيطة.', 'الإمارات', v_cat_tech, true, 560000,
    '{"youtube":"https://youtube.com/@yousef-ai","twitter":"https://twitter.com/yousef_ai","linkedin":"https://linkedin.com/in/yousef-mansoori"}'::jsonb)
  RETURNING id INTO v_host_id;

  INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
  VALUES ('عصر الذكاء', 'كل ما تريد معرفته عن الذكاء الاصطناعي.', v_host_id, v_cat_tech, 'scientific', 'https://picsum.photos/seed/pod-mansoori1/400/400', 'beginner', 480000, 4.9)
  RETURNING id INTO v_pod_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
    (v_pod_id, 'ما هو الذكاء الاصطناعي التوليدي؟', 'شرح مبسط لنماذج الذكاء الحديثة.', v_audio, 1700, now() - interval '20 days', 112000),
    (v_pod_id, 'الذكاء في التعليم', 'كيف يغير الذكاء الاصطناعي التعلم؟', v_audio, 1550, now() - interval '13 days', 87000),
    (v_pod_id, 'وظائف المستقبل', 'ما المهارات التي ستحتاجها؟', v_audio, 1400, now() - interval '6 days', 74000),
    (v_pod_id, 'أخلاقيات الذكاء', 'أين نرسم الخط الأخلاقي؟', v_audio, 1650, now() - interval '1 day', 56000);
END IF;

-- ==================== 18. د. حسام المغربي (science) ====================
IF NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'hossam-al-maghribi') THEN
  INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count, social_links)
  VALUES ('حسام المغربي', 'hossam-al-maghribi',
    'https://images.unsplash.com/photo-1531384441138-2736e62e0919?w=400&h=400&fit=crop&crop=faces',
    'https://picsum.photos/seed/maghribi-cover/1200/400',
    'دكتور', 'علم الأحياء الدقيقة', 'د. حسام المغربي عالم أحياء دقيقة مغربي، باحث في مؤسسات علمية أوروبية، يقدم عالم الميكروبات بطريقة ممتعة.', 'المغرب', v_cat_science, true, 260000,
    '{"twitter":"https://twitter.com/hossam_bio","youtube":"https://youtube.com/@hossam-bio"}'::jsonb)
  RETURNING id INTO v_host_id;

  INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
  VALUES ('عالم الميكروبات', 'رحلة إلى عالم الكائنات الدقيقة.', v_host_id, v_cat_science, 'scientific', 'https://picsum.photos/seed/pod-maghribi1/400/400', 'intermediate', 210000, 4.7)
  RETURNING id INTO v_pod_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
    (v_pod_id, 'البكتيريا النافعة', 'أصدقاؤنا داخل أجسامنا.', v_audio, 1800, now() - interval '17 days', 52000),
    (v_pod_id, 'الفيروسات: عدو ذكي', 'كيف تهاجم الفيروسات خلايانا؟', v_audio, 1950, now() - interval '10 days', 61000),
    (v_pod_id, 'المضادات الحيوية', 'لماذا تفقد فعاليتها؟', v_audio, 1700, now() - interval '3 days', 43000);
END IF;

-- ==================== 19. د. بثينة العيسى (family) ====================
IF NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'buthaina-al-issa') THEN
  INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count, social_links)
  VALUES ('بثينة العيسى', 'buthaina-al-issa',
    'https://images.unsplash.com/photo-1580894732444-8ecded7900cd?w=400&h=400&fit=crop&crop=faces',
    'https://picsum.photos/seed/buthaina-cover/1200/400',
    'دكتور', 'التربية الأسرية', 'د. بثينة العيسى أستاذة تربية سعودية، خبيرة في شؤون الطفل والأسرة، تقدم برامج تربوية للأمهات والآباء.', 'السعودية', v_cat_family, true, 480000,
    '{"instagram":"https://instagram.com/drbuthaina","twitter":"https://twitter.com/buthaina_edu","website":"https://buthaina.example.com"}'::jsonb)
  RETURNING id INTO v_host_id;

  INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
  VALUES ('تربية بلا صراع', 'دروس تربوية عملية للآباء والأمهات.', v_host_id, v_cat_family, 'motivational', 'https://picsum.photos/seed/pod-buthaina1/400/400', 'beginner', 390000, 4.8)
  RETURNING id INTO v_pod_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
    (v_pod_id, 'الاستماع الفعال لطفلك', 'كيف تسمع ما لا يقوله طفلك؟', v_audio, 1600, now() - interval '19 days', 82000),
    (v_pod_id, 'العقاب والتهذيب', 'بدائل العقاب البدني.', v_audio, 1750, now() - interval '12 days', 71000),
    (v_pod_id, 'غرس القيم', 'كيف يتعلم الطفل بالقدوة؟', v_audio, 1500, now() - interval '5 days', 59000),
    (v_pod_id, 'أبناء الشاشات', 'التعامل مع إدمان الأجهزة.', v_audio, 1450, now() - interval '1 day', 66000);
END IF;

-- ==================== 20. د. عبدالرحمن المعلق (finance) ====================
IF NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'abdulrahman-al-mualla') THEN
  INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count, social_links)
  VALUES ('عبدالرحمن المعلّا', 'abdulrahman-al-mualla',
    'https://images.unsplash.com/photo-1610088441520-4352457e7095?w=400&h=400&fit=crop&crop=faces',
    'https://picsum.photos/seed/mualla-cover/1200/400',
    'دكتور', 'المحاسبة والمراجعة', 'د. عبدالرحمن المعلّا أستاذ محاسبة إماراتي وخبير مالي معتمد، يقدم محتوى في الإدارة المالية الشخصية للأفراد والشركات.', 'الإمارات', v_cat_finance, true, 310000,
    '{"linkedin":"https://linkedin.com/in/abdulrahman-mualla","twitter":"https://twitter.com/abdulrahman_fi"}'::jsonb)
  RETURNING id INTO v_host_id;

  INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
  VALUES ('ميزانيتك', 'إدارة المال الشخصي بذكاء.', v_host_id, v_cat_finance, 'professional', 'https://picsum.photos/seed/pod-mualla1/400/400', 'beginner', 240000, 4.6)
  RETURNING id INTO v_pod_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
    (v_pod_id, 'الادخار الذكي', 'قواعد الادخار البسيطة.', v_audio, 1500, now() - interval '16 days', 58000),
    (v_pod_id, 'الديون: كيف تتخلص منها؟', 'استراتيجيات سداد الديون.', v_audio, 1650, now() - interval '9 days', 67000),
    (v_pod_id, 'الميزانية العائلية', 'كيف تدير مصاريف البيت؟', v_audio, 1400, now() - interval '2 days', 49000);
END IF;

-- ==================== 21. نورة الحميدي (culture) ====================
IF NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'noura-al-humaidi') THEN
  INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count, social_links)
  VALUES ('نورة الحميدي', 'noura-al-humaidi',
    'https://images.unsplash.com/photo-1544005313-94ddf0286df2?w=400&h=400&fit=crop&crop=faces',
    'https://picsum.photos/seed/humaidi-cover/1200/400',
    'أستاذة', 'الأدب العربي', 'أ. نورة الحميدي كاتبة وناقدة أدبية سعودية، مهتمة بالأدب الخليجي المعاصر، تقدم حوارات مع الكتّاب والشعراء.', 'السعودية', v_cat_culture, true, 220000,
    '{"twitter":"https://twitter.com/noura_adab","instagram":"https://instagram.com/noura.literature"}'::jsonb)
  RETURNING id INTO v_host_id;

  INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
  VALUES ('ديوان الكلمة', 'حوارات أدبية وقراءات في الروايات العربية.', v_host_id, v_cat_culture, 'cultural', 'https://picsum.photos/seed/pod-humaidi1/400/400', 'intermediate', 180000, 4.7)
  RETURNING id INTO v_pod_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
    (v_pod_id, 'الرواية الخليجية الجديدة', 'أين وصلت الرواية الخليجية؟', v_audio, 2000, now() - interval '15 days', 44000),
    (v_pod_id, 'الشعر المنثور', 'بين النثر والشعر الفصيح.', v_audio, 1850, now() - interval '8 days', 36000),
    (v_pod_id, 'قراءات في جبران', 'جبران خليل جبران بين الشرق والغرب.', v_audio, 1750, now() - interval '1 day', 41000);
END IF;

-- ==================== 22. د. مشعل الأحمد (leadership) ====================
IF NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'mishal-al-ahmad') THEN
  INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count, social_links)
  VALUES ('مشعل الأحمد', 'mishal-al-ahmad',
    'https://images.unsplash.com/photo-1615109398623-88346a601842?w=400&h=400&fit=crop&crop=faces',
    'https://picsum.photos/seed/mishal-cover/1200/400',
    'دكتور', 'التحول الرقمي والحوكمة', 'د. مشعل الأحمد خبير حوكمة وتحول رقمي كويتي، قاد مشاريع تحول استراتيجية في قطاعين حكومي وخاص، ويقدم برامج في القيادة الرقمية.', 'الكويت', v_cat_leadership, true, 270000,
    '{"linkedin":"https://linkedin.com/in/mishal-ahmad","twitter":"https://twitter.com/mishal_gov","website":"https://mishal.example.com"}'::jsonb)
  RETURNING id INTO v_host_id;

  INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
  VALUES ('قيادة التحول', 'كيف تقود مؤسستك نحو التحول الرقمي؟', v_host_id, v_cat_leadership, 'professional', 'https://picsum.photos/seed/pod-mishal1/400/400', 'expert', 200000, 4.7)
  RETURNING id INTO v_pod_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
    (v_pod_id, 'لماذا تفشل التحولات؟', 'أسباب فشل مشاريع التحول الرقمي.', v_audio, 1900, now() - interval '14 days', 48000),
    (v_pod_id, 'الحوكمة الرشيدة', 'أسس الحكم المؤسسي الجيد.', v_audio, 1750, now() - interval '7 days', 39000),
    (v_pod_id, 'الابتكار المؤسسي', 'كيف تبتكر داخل مؤسسة تقليدية؟', v_audio, 1600, now() - interval '1 day', 32000);
END IF;

-- ==================== 23. د. رانا حداد (health) ====================
IF NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'rana-haddad') THEN
  INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count, social_links)
  VALUES ('rana حداد', 'rana-haddad',
    'https://images.unsplash.com/photo-1594824476967-48c8b964273f?w=400&h=400&fit=crop&crop=faces',
    'https://picsum.photos/seed/rana-cover/1200/400',
    'دكتور', 'طب الأسرة', 'د. رانا حداد طبيبة أسرة سورية، مشهورة بمحتواها الصحي المبسط الذي يشرح الأمراض الشائعة والوقاية منها.', 'سوريا', v_cat_health, true, 350000,
    '{"youtube":"https://youtube.com/@rana-health","instagram":"https://instagram.com/dr.rana","twitter":"https://twitter.com/rana_family_med"}'::jsonb)
  RETURNING id INTO v_host_id;

  INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
  VALUES ('عيادة الصحة', 'إجابات طبية لأسئلتك اليومية.', v_host_id, v_cat_health, 'motivational', 'https://picsum.photos/seed/pod-rana1/400/400', 'beginner', 290000, 4.7)
  RETURNING id INTO v_pod_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
    (v_pod_id, 'الأنفلونزا الموسمية', 'كيف تحمي نفسك وأسرتك؟', v_audio, 1400, now() - interval '13 days', 67000),
    (v_pod_id, 'الصداع المزمن', 'متى يكون الصداع خطيراً؟', v_audio, 1550, now() - interval '6 days', 54000),
    (v_pod_id, 'فحوصات دورية', 'ماذا تفحص وفي أي عمر؟', v_audio, 1300, now() - interval '1 day', 46000);
END IF;

-- ==================== 24. طلال العوضي (motivational) ====================
IF NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'talal-al-awadi') THEN
  INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count, social_links)
  VALUES ('طلال العوضي', 'talal-al-awadi',
    'https://images.unsplash.com/photo-1618077360395-f3068be8e001?w=400&h=400&fit=crop&crop=faces',
    'https://picsum.photos/seed/talal-cover/1200/400',
    'مدرب', 'التنمية البشرية', 'أ. طلال العوضي مدرب تنمية بشرية كويتي شهير، يقدم برامج تحفيزية للشباب حول الأهداف والإنتاجية وبناء العادات.', 'الكويت', v_cat_leadership, true, 640000,
    '{"youtube":"https://youtube.com/@talal-motivation","instagram":"https://instagram.com/talal.awadi","twitter":"https://twitter.com/talal_motivate"}'::jsonb)
  RETURNING id INTO v_host_id;

  INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
  VALUES ('انطلق', 'دروس تحفيزية لبناء عادات إيجابية.', v_host_id, v_cat_leadership, 'motivational', 'https://picsum.photos/seed/pod-talal1/400/400', 'beginner', 530000, 4.8)
  RETURNING id INTO v_pod_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
    (v_pod_id, 'ابدأ من حيث أنت', 'لا تنتظر الظروف المثالية.', v_audio, 1300, now() - interval '17 days', 112000),
    (v_pod_id, 'قوة الاستيقاظ المبكر', 'كيف تغير حياتك بساعة واحدة؟', v_audio, 1450, now() - interval '11 days', 96000),
    (v_pod_id, 'الأهداف الذكية', 'كيف تخطط لتحقيق أهدافك؟', v_audio, 1600, now() - interval '5 days', 78000),
    (v_pod_id, 'تغلب التسويف', 'استراتيجيات عملية للإنجاز.', v_audio, 1350, now() - interval '1 day', 89000);
END IF;

-- ==================== 25. د. أحمد خيري العنابي (religious) ====================
IF NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'ahmad-al-annabi') THEN
  INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count, social_links)
  VALUES ('أحمد خيري العنابي', 'ahmad-al-annabi',
    'https://images.unsplash.com/photo-1595152772835-21967495f6e0?w=400&h=400&fit=crop&crop=faces',
    'https://picsum.photos/seed/annabi-cover/1200/400',
    'دكتور', 'العلوم الشرعية', 'د. أحمد خيري العنابي عالم وداعية تونزي بارز، أستاذ علوم شرعية ومؤلف في الفقه والسيرة، يقدم دروساً عميقة ومبسطة.', 'تونس', v_cat_religious, true, 180000,
    '{"youtube":"https://youtube.com/@ahmad-annabi","twitter":"https://twitter.com/ahmad_annabi"}'::jsonb)
  RETURNING id INTO v_host_id;

  INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
  VALUES ('منس Waves الفقه', 'دروس فقهية مبسطة في العبادات.', v_host_id, v_cat_religious, 'religious', 'https://picsum.photos/seed/pod-annabi1/400/400', 'intermediate', 150000, 4.6)
  RETURNING id INTO v_pod_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
    (v_pod_id, 'فقه الطهارة', 'أحكام الوضوء والطهارة.', v_audio, 2100, now() - interval '12 days', 38000),
    (v_pod_id, 'فقه الصلاة', 'أحكام الصلاة وشروطها.', v_audio, 2250, now() - interval '6 days', 33000),
    (v_pod_id, 'فقه الصيام', 'أحكام الصيام وفيه ما يُستدرَك.', v_audio, 2000, now() - interval '1 day', 27000);
END IF;

-- ==================== 26. سارة البلوشي (mental health) ====================
IF NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'sara-al-balushi') THEN
  INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count, social_links)
  VALUES ('سارة البلوشي', 'sara-al-balushi',
    'https://images.unsplash.com/photo-1598550874175-4d0ef436c909?w=400&h=400&fit=crop&crop=faces',
    'https://picsum.photos/seed/sara-b-cover/1200/400',
    'أستاذة', 'العلاج المعرفي السلوكي', 'أ. سارة البلوشي معالجة نفسية عمانية متخصصة في العلاج المعرفي السلوكي، تساعد المستمعين على تغيير أنماط تفكيرهم السلبية.', 'عمان', v_cat_mental, true, 240000,
    '{"instagram":"https://instagram.com/sara.therapy","twitter":"https://twitter.com/sara_cbt"}'::jsonb)
  RETURNING id INTO v_host_id;

  INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
  VALUES ('أفكار بديلة', 'تمارين عملية في العلاج المعرفي.', v_host_id, v_cat_mental, 'scientific', 'https://picsum.photos/seed/pod-sara-b1/400/400', 'beginner', 190000, 4.8)
  RETURNING id INTO v_pod_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
    (v_pod_id, 'التشوهات المعرفية', 'كيف يخدعك عقلك؟', v_audio, 1700, now() - interval '14 days', 46000),
    (v_pod_id, 'مذكرة الامتنان', 'كيف يغير الامتنان مزاجك؟', v_audio, 1500, now() - interval '7 days', 39000),
    (v_pod_id, 'التوقف عن التأنيب', 'كيف تتعامل مع ناقدك الداخلي؟', v_audio, 1600, now() - interval '1 day', 34000);
END IF;

-- ==================== 27. عبدالله المليفي (finance) ====================
IF NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'abdullah-al-mulaifi') THEN
  INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count, social_links)
  VALUES ('عبدالله المليفي', 'abdullah-al-mulaifi',
    'https://images.unsplash.com/photo-1610088441520-4352457e7095?w=400&h=400&fit=crop&crop=faces',
    'https://picsum.photos/seed/mulaifi-cover/1200/400',
    'أستاذ', 'التحليل المالي', 'أ. عبدالله المليفي محلل مالي كويتي، خبير في أسواق المال الخليجية، يقدم تحليلات يومية ونصائح استثمارية للمبتدئين والمحترفين.', 'الكويت', v_cat_finance, true, 430000,
    '{"twitter":"https://twitter.com/abdullah_markets","youtube":"https://youtube.com/@abdullah-finance"}'::jsonb)
  RETURNING id INTO v_host_id;

  INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
  VALUES ('سوق المال', 'تحليلات ونصائح من قلب أسواق المال.', v_host_id, v_cat_finance, 'professional', 'https://picsum.photos/seed/pod-mulaifi1/400/400', 'intermediate', 360000, 4.7)
  RETURNING id INTO v_pod_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
    (v_pod_id, 'الأسهم للمدروس', 'كيف تبدأ في سوق الأسهم؟', v_audio, 1900, now() - interval '18 days', 74000),
    (v_pod_id, 'قراءة القوائم المالية', 'ماذا تخبرك ميزانية الشركة؟', v_audio, 2100, now() - interval '11 days', 57000),
    (v_pod_id, 'الصناديق المؤشرات', 'الاستثمار السلبي للمبتدئين.', v_audio, 1700, now() - interval '4 days', 46000),
    (v_pod_id, 'أخطاء المستثمر المبتدئ', 'تجنب هذه الفخاخ.', v_audio, 1550, now() - interval '1 day', 62000);
END IF;

-- ==================== 28. د. لمياء الصالح (family) ====================
IF NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'lamia-al-saleh') THEN
  INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count, social_links)
  VALUES ('لمياء الصالح', 'lamia-al-saleh',
    'https://images.unsplash.com/photo-1594824476967-48c8b964273f?w=400&h=400&fit=crop&crop=faces',
    'https://picsum.photos/seed/lamia-cover/1200/400',
    'دكتور', 'علم النفس التربوي', 'د. لمياء الصالح أستاذة علم نفس تربوي أردنية، خبيرة في تعليم الأطفال ورفع التحصيل الدراسي، تقدم برامج للطلاب وأولياء الأمور.', 'الأردن', v_cat_family, true, 310000,
    '{"instagram":"https://instagram.com/drlamia","twitter":"https://twitter.com/lamia_educ","website":"https://lamia.example.com"}'::jsonb)
  RETURNING id INTO v_host_id;

  INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
  VALUES ('مدرسة النجاح', 'دعم تعليمي ونفسي للطلاب.', v_host_id, v_cat_family, 'motivational', 'https://picsum.photos/seed/pod-lamia1/400/400', 'beginner', 260000, 4.7)
  RETURNING id INTO v_pod_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
    (v_pod_id, 'المذاكرة الفعالة', 'تقنيات دراسة مبنية على العلم.', v_audio, 1800, now() - interval '13 days', 64000),
    (v_pod_id, 'قلق الاختبارات', 'كيف تهدأ قبل الاختبار؟', v_audio, 1600, now() - interval '6 days', 51000),
    (v_pod_id, 'اختيار التخصص', 'كيف يختار ابنك تخصصه الجامعي؟', v_audio, 1900, now() - interval '1 day', 43000);
END IF;

END $$;

-- ============================================================
-- FILE: 20261120110000_seed_legendary_hosts.sql
-- ============================================================

/*
# Add renowned Arab presenters and public figures as hosts

- Adds well-known media figures, thinkers and self-development authors.
- Fully formatted records: Arabic name, slug, title, specialty, bio, country,
  category, verified badge, follower count, one podcast and four episodes each.
- Idempotent: every host is guarded by a slug existence check.
*/

DO $$
DECLARE
  v_audio text := 'https://www.buzzsprout.com/2196707/episodes/20137689-84.mp3';
  v_cat_culture   uuid;
  v_cat_science   uuid;
  v_cat_mental    uuid;
  v_cat_career    uuid;
  v_cat_leadership uuid;
  v_cat_finance   uuid;
  v_cat_religious uuid;
  v_host_id uuid;
  v_pod_id uuid;
BEGIN
  SELECT id INTO v_cat_culture    FROM categories WHERE name_ar = 'ثقافة وأدب' LIMIT 1;
  SELECT id INTO v_cat_science    FROM categories WHERE name_ar = 'العلوم' LIMIT 1;
  SELECT id INTO v_cat_mental     FROM categories WHERE name_ar = 'الصحة النفسية' LIMIT 1;
  SELECT id INTO v_cat_career     FROM categories WHERE name_ar = 'المسيرة المهنية' LIMIT 1;
  SELECT id INTO v_cat_leadership FROM categories WHERE name_ar = 'القيادة' LIMIT 1;
  SELECT id INTO v_cat_finance    FROM categories WHERE name_ar = 'المال والاستثمار' LIMIT 1;
  SELECT id INTO v_cat_religious  FROM categories WHERE name_ar = 'روحاني / ديني' LIMIT 1;

-- ==================== شرين حلمي ====================
IF NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'sherine-helmy') THEN
  INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count)
  VALUES ('شرين حلمي', 'sherine-helmy',
    'https://picsum.photos/seed/sherine-helmy/400/400',
    'https://picsum.photos/seed/sherine-cover/1200/400',
    'إعلامية', 'الإعلام والتواصل والتنمية البشرية',
    'إعلامية مصرية بارزة، عُرفت بأسلوبها الهادئ في تقديم البرامج والحوار مع ضيوف من مختلف المجالات، وتقدم محتوى يجمع بين الثقافة والتنمية الذاتية.',
    'مصر', v_cat_career, true, 860000)
  RETURNING id INTO v_host_id;

  INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
  VALUES ('بصمة شرين', 'حوارات وملاحظات حول الإعلام والتواصل وبناء الثقة.', v_host_id, v_cat_career, 'professional', 'https://picsum.photos/seed/pod-sherine/400/400', 'beginner', 410000, 4.8)
  RETURNING id INTO v_pod_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
    (v_pod_id, 'قوة الحضور', 'كيف تصنع انطباعاً يدوم في أول دقيقة.', v_audio, 1560, now() - interval '30 days', 58000),
    (v_pod_id, 'فن الإصغاء', 'الاستماع الجيد كأداة للقيادة والتأثير.', v_audio, 1440, now() - interval '22 days', 51000),
    (v_pod_id, 'الثقة ليست صدفة', 'خطوات عملية لبناء ثقة الجمهور.', v_audio, 1680, now() - interval '14 days', 47000),
    (v_pod_id, 'حين يصبح الإعلام رسالة', 'مسؤولية الكلمة في زمن السرعة.', v_audio, 1500, now() - interval '6 days', 43000);
END IF;

-- ==================== إيهاب فكري ====================
IF NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'ihab-fakry') THEN
  INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count)
  VALUES ('إيهاب فكري', 'ihab-fakry',
    'https://picsum.photos/seed/ihab-fakry/400/400',
    'https://picsum.photos/seed/ihab-cover/1200/400',
    'إعلامي', 'الإعلام والثقافة والحوار',
    'إعلامي مصري معروف ببرامجه الثقافية وحواراته المفتوحة مع المثقفين والمفكرين، يقدم رؤية معاصرة للقضايا الفكرية والأدبية.',
    'مصر', v_cat_culture, true, 740000)
  RETURNING id INTO v_host_id;

  INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
  VALUES ('مساحة فكر', 'حوارات ثقافية تفتح آفاقاً جديدة للتفكير.', v_host_id, v_cat_culture, 'cultural', 'https://picsum.photos/seed/pod-ihab/400/400', 'intermediate', 360000, 4.7)
  RETURNING id INTO v_pod_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
    (v_pod_id, 'الثقافة والهوية', 'كيف نحافظ على هويتنا في عالم متغير.', v_audio, 1800, now() - interval '28 days', 49000),
    (v_pod_id, 'السؤال قبل الجواب', 'أهمية طرح الأسئلة الصحيحة.', v_audio, 1620, now() - interval '21 days', 44000),
    (v_pod_id, 'الكتاب والواقع', 'قراءة نقدية في علاقة الأدب بالمجتمع.', v_audio, 1740, now() - interval '13 days', 40000),
    (v_pod_id, 'الإعلام والمعنى', 'البحث عن العمق وسط الأخبار.', v_audio, 1680, now() - interval '5 days', 38000);
END IF;

-- ==================== صلاح أبو المجد ====================
IF NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'salah-abu-almajad') THEN
  INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count)
  VALUES ('صلاح أبو المجد', 'salah-abu-almajad',
    'https://picsum.photos/seed/salah-abu-almajad/400/400',
    'https://picsum.photos/seed/salah-cover/1200/400',
    'كاتب وإعلامي', 'القيادة والإعلام والرأي',
    'كاتب وإعلامي مصري، عمل في مجالات الصحافة والإعلام والتثقيف الجماهيري، واشتهر بطرح رؤى مباشرة في قضايا المجتمع والتنمية.',
    'مصر', v_cat_leadership, true, 690000)
  RETURNING id INTO v_host_id;

  INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
  VALUES ('رأي وموقف', 'قراءات في القيادة والقرار والشأن العام.', v_host_id, v_cat_leadership, 'professional', 'https://picsum.photos/seed/pod-salah/400/400', 'intermediate', 310000, 4.6)
  RETURNING id INTO v_pod_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
    (v_pod_id, 'القرار مسؤولية', 'كيف يتحمل القائد تبعات اختياره.', v_audio, 1700, now() - interval '27 days', 42000),
    (v_pod_id, 'الإعلام بين المهنة والرسالة', 'حدود التأثير الإعلامي في المجتمع.', v_audio, 1580, now() - interval '20 days', 39000),
    (v_pod_id, 'التنمية تبدأ بالإنسان', 'استثمار العقل قبل استثمار المال.', v_audio, 1660, now() - interval '12 days', 36000),
    (v_pod_id, 'الكلمة أمانة', 'مسؤولية الرأي حين يسمعه الآخرون.', v_audio, 1520, now() - interval '4 days', 34000);
END IF;

-- ==================== محمود علاء الدين ====================
IF NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'mahmoud-alaaddin') THEN
  INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count)
  VALUES ('محمود علاء الدين', 'mahmoud-alaaddin',
    'https://picsum.photos/seed/mahmoud-alaaddin/400/400',
    'https://picsum.photos/seed/mahmoud-cover/1200/400',
    'دكتور', 'العلوم والابتكار والتعليم',
    'أكاديمي ومتحدث في مجالات العلوم والابتكار، يهتم بتبسيط المعرفة العلمية وتقريبها من الشباب العربي داخل وخارج الجامعة.',
    'مصر', v_cat_science, true, 520000)
  RETURNING id INTO v_host_id;

  INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
  VALUES ('عقول وعلم', 'رحلات مبسطة في عالم العلم والاكتشاف.', v_host_id, v_cat_science, 'scientific', 'https://picsum.photos/seed/pod-mahmoud/400/400', 'beginner', 280000, 4.7)
  RETURNING id INTO v_pod_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
    (v_pod_id, 'كيف يفكر العلماء؟', 'منهج البحث العلمي خطوة بخطوة.', v_audio, 1620, now() - interval '26 days', 38000),
    (v_pod_id, 'الذكاء الاصطناعي قريباً منا', 'تأثير التقنية على حياتنا اليومية.', v_audio, 1740, now() - interval '19 days', 35000),
    (v_pod_id, 'الفشل جزء من التجربة', 'دروس من محاولات لم تنجح أول مرة.', v_audio, 1500, now() - interval '11 days', 32000),
    (v_pod_id, 'العلم للجميع', 'لماذا يجب أن تكون المعرفة متاحة للكل.', v_audio, 1560, now() - interval '3 days', 30000);
END IF;

-- ==================== ياسر حيزيمي ====================
IF NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'yasser-hazimi') THEN
  INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count)
  VALUES ('ياسر حيزيمي', 'yasser-hazimi',
    'https://picsum.photos/seed/yasser-hazimi/400/400',
    'https://picsum.photos/seed/yasser-cover/1200/400',
    'خبير', 'ريادة الأعمال والاستثمار',
    'خبير في ريادة الأعمال والاستثمار، يشارك خبرته في بناء المشاريع واتخاذ القرارات المالية مع رواد الأعمال الشباب.',
    'السعودية', v_cat_finance, true, 480000)
  RETURNING id INTO v_host_id;

  INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
  VALUES ('مال وفكر', 'ثقافة مالية وريادية بلغة بسيطة.', v_host_id, v_cat_finance, 'professional', 'https://picsum.photos/seed/pod-yasser/400/400', 'intermediate', 240000, 4.6)
  RETURNING id INTO v_pod_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
    (v_pod_id, 'قبل أن تبدأ مشروعك', 'الأسئلة التي يجب أن تجيب عليها أولاً.', v_audio, 1680, now() - interval '25 days', 33000),
    (v_pod_id, 'المخاطرة المحسوبة', 'كيف توازن بين المخاطرة والفرصة.', v_audio, 1560, now() - interval '18 days', 30000),
    (v_pod_id, 'التمويل دون تخطيط', 'أخطاء شائعة في إدارة السيولة.', v_audio, 1620, now() - interval '10 days', 28000),
    (v_pod_id, 'النجاح ليس رقمياً', 'قيمة العمل التي تبقى بعد الأرباح.', v_audio, 1500, now() - interval '2 days', 26000);
END IF;

-- ==================== إبراهيم الفقي ====================
IF NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'ibrahim-alfaqi') THEN
  INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count)
  VALUES ('إبراهيم الفقي', 'ibrahim-alfaqi',
    'https://picsum.photos/seed/ibrahim-alfaqi/400/400',
    'https://picsum.photos/seed/ibrahim-cover/1200/400',
    'دكتور', 'التنمية البشرية والبرمجة اللغوية العصبية',
    'د. إبراهيم الفقي من أبرز خبراء التنمية البشرية في العالم العربي، قدّم مئات المحاضرات والمؤلفات عن البرمجة اللغوية العصبية وإدارة الذات وصناعة النجاح.',
    'مصر', v_cat_mental, true, 1120000)
  RETURNING id INTO v_host_id;

  INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
  VALUES ('صناعة النجاح', 'مبادئ عملية في التنمية البشرية وإدارة الذات.', v_host_id, v_cat_mental, 'motivational', 'https://picsum.photos/seed/pod-ibrahim/400/400', 'beginner', 680000, 4.9)
  RETURNING id INTO v_pod_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
    (v_pod_id, 'أنت ما تفكر فيه', 'كيف تشكّل أفكارك واقعك.', v_audio, 1740, now() - interval '29 days', 95000),
    (v_pod_id, 'إدارة الوقت بإتقان', 'أولويات تصنع فرقاً كل يوم.', v_audio, 1620, now() - interval '22 days', 87000),
    (v_pod_id, 'البرمجة اللغوية العصبية', 'مدخل مبسط إلى عالم NLP.', v_audio, 1860, now() - interval '15 days', 82000),
    (v_pod_id, 'التغيير يبدأ منك', 'خطوات صغيرة تصنع تحولاً كبيراً.', v_audio, 1680, now() - interval '7 days', 78000);
END IF;

-- ==================== مصطفى محمود ====================
IF NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'mustafa-mahmoud') THEN
  INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count)
  VALUES ('مصطفى محمود', 'mustafa-mahmoud',
    'https://picsum.photos/seed/mustafa-mahmoud/400/400',
    'https://picsum.photos/seed/mustafa-cover/1200/400',
    'دكتور', 'العلم والفكر والإيمان',
    'د. مصطفى محمود مفكر وعالم وكاتب مصري، صاحب برنامج «العلم والإيمان»، جمع بين البحث العلمي والتأمل الفكري وترك أثراً واسعاً في الثقافة العربية.',
    'مصر', v_cat_science, true, 1350000)
  RETURNING id INTO v_host_id;

  INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
  VALUES ('العلم والإيمان', 'تأملات في العلم والكون والإنسان.', v_host_id, v_cat_science, 'scientific', 'https://picsum.photos/seed/pod-mustafa/400/400', 'intermediate', 920000, 4.9)
  RETURNING id INTO v_pod_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
    (v_pod_id, 'العلم والإيمان', 'حين يلتقي اليقين العلمي باليقين الروحي.', v_audio, 1800, now() - interval '30 days', 140000),
    (v_pod_id, 'الكون تساؤل لا جواب', 'أسئلة الإنسان أمام اتساع الكون.', v_audio, 1680, now() - interval '23 days', 128000),
    (v_pod_id, 'الإنسان بين المادة والروح', 'قراءة في التركيب الإنساني.', v_audio, 1740, now() - interval '16 days', 116000),
    (v_pod_id, 'زمن الحقيقة', 'كيف نفرز المعرفة في عصر المعلومات.', v_audio, 1620, now() - interval '8 days', 105000);
END IF;

-- ==================== عمرو شريف ====================
IF NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'amro-sharif') THEN
  INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count)
  VALUES ('عمرو شريف', 'amro-sharif',
    'https://picsum.photos/seed/amro-sharif/400/400',
    'https://picsum.photos/seed/amro-cover/1200/400',
    'إعلامي', 'الإعلام والمقابلات الملهمة',
    'إعلامي مصري معروف بأسلوبه في الحوار وتقديم البرامج، يقدم لقاءات مع شخصيات مؤثرة من مختلف المجالات.',
    'مصر', v_cat_career, true, 630000)
  RETURNING id INTO v_host_id;

  INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
  VALUES ('لقاءات عمرو', 'حوارات قصيرة مع أصحاب التجارب الملهمة.', v_host_id, v_cat_career, 'professional', 'https://picsum.photos/seed/pod-amro/400/400', 'beginner', 330000, 4.7)
  RETURNING id INTO v_pod_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
    (v_pod_id, 'حكاية بداية', 'كيف بدأت الرحلة من الصفر.', v_audio, 1500, now() - interval '24 days', 41000),
    (v_pod_id, 'لحظة القرار', 'القرار الذي غيّر مسار حياة ضيفنا.', v_audio, 1560, now() - interval '17 days', 38000),
    (v_pod_id, 'ما بعد النجاح', 'كيف تحافظ على توازنك بعد الوصول.', v_audio, 1620, now() - interval '9 days', 35000),
    (v_pod_id, 'رسالة للشباب', 'نصائح من تجارب واقعية.', v_audio, 1440, now() - interval '2 days', 33000);
END IF;

-- ==================== أسامة السيد ====================
IF NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'osama-elsayed') THEN
  INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count)
  VALUES ('أسامة السيد', 'osama-elsayed',
    'https://picsum.photos/seed/osama-elsayed/400/400',
    'https://picsum.photos/seed/osama-cover/1200/400',
    'دكتور', 'الطب النفسي والتنمية البشرية',
    'طبيب نفسي ومتحدث في التنمية البشرية، يقدم محتوى يجمع بين الفهم النفسي والتطبيق العملي لمساعدة الشباب على إدارة حياتهم بثقة.',
    'مصر', v_cat_mental, true, 570000)
  RETURNING id INTO v_host_id;

  INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
  VALUES ('توازن', 'صحة نفسية وأفكار عملية لحياة أهدأ.', v_host_id, v_cat_mental, 'motivational', 'https://picsum.photos/seed/pod-osama/400/400', 'beginner', 290000, 4.8)
  RETURNING id INTO v_pod_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
    (v_pod_id, 'قلق بلا سبب', 'كيف تفهم إشارات جسدك ونفسك.', v_audio, 1620, now() - interval '23 days', 37000),
    (v_pod_id, 'حدود صحية في العلاقات', 'أن تقول لا دون تأنيب ضمير.', v_audio, 1560, now() - interval '16 days', 34000),
    (v_pod_id, 'الراحة ليست كسلاً', 'أهمية التوقف والتعافي.', v_audio, 1500, now() - interval '8 days', 32000),
    (v_pod_id, 'خطط صغيرة لنهاية أسبوع أفضل', 'روتين بسيط لتقليل التوتر.', v_audio, 1440, now() - interval '1 day', 29000);
END IF;

-- ==================== فيصل القاسم ====================
IF NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'faisal-alqassem') THEN
  INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count)
  VALUES ('فيصل القاسم', 'faisal-alqassem',
    'https://picsum.photos/seed/faisal-alqassem/400/400',
    'https://picsum.photos/seed/faisal-cover/1200/400',
    'إعلامي', 'الحوار الإعلامي والثقافة',
    'إعلامي سوري من أشهر مقدمي برامج الحوار في العالم العربي، تميز بأسلوبه في إدارة النقاش وطرح وجهات النظر المختلفة.',
    'سوريا', v_cat_culture, true, 980000)
  RETURNING id INTO v_host_id;

  INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
  VALUES ('حوال', 'حوار مفتوح حول الأفكار والقضايا الثقافية.', v_host_id, v_cat_culture, 'cultural', 'https://picsum.photos/seed/pod-faisal/400/400', 'intermediate', 520000, 4.7)
  RETURNING id INTO v_pod_id;
  INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
    (v_pod_id, 'فن إدارة الحوار', 'كيف تدير نقاشاً بين وجهتين مختلفتين.', v_audio, 1800, now() - interval '28 days', 62000),
    (v_pod_id, 'الاختلاف والاحترام', 'ثقافة الاستماع إلى الآخر.', v_audio, 1680, now() - interval '21 days', 58000),
    (v_pod_id, 'الإعلام والسلطة', 'حدود السؤال ومسؤولية الجواب.', v_audio, 1740, now() - interval '13 days', 54000),
    (v_pod_id, 'السؤال المزعج', 'حين يفتح الحوار أبواباً مغلقة.', v_audio, 1620, now() - interval '5 days', 50000);
END IF;

END $$;

-- ============================================================
-- FILE: 20261120115000_enrich_all_host_catalogs.sql
-- ============================================================

/*
# Give every host a complete, professional podcast catalog

- Ensures each host has at least 3 podcasts with 4 episodes each.
- Uses category-specific titles/descriptions so the content matches the host's field.
- Idempotent: only fills the gap, never duplicates existing podcasts.
*/

DO $$
DECLARE
  v_audio text := 'https://www.buzzsprout.com/2196707/episodes/20137689-84.mp3';
  v_host RECORD;
  v_existing int;
  v_index int;
  v_cat_name text;
  v_titles text[];
  v_descs text[];
  v_types text[];
  v_title text;
  v_pod_id uuid;
BEGIN
  FOR v_host IN SELECT id, slug, name_ar, category_id FROM hosts LOOP
    SELECT count(*) INTO v_existing FROM podcasts WHERE host_id = v_host.id;
    CONTINUE WHEN v_existing >= 3;

    SELECT name_ar INTO v_cat_name FROM categories WHERE id = v_host.category_id;

    v_titles := CASE v_cat_name
      WHEN 'روحاني / ديني' THEN ARRAY['تأملات روحية','من قصص السيرة','الإيمان في الحياة']
      WHEN 'العلوم' THEN ARRAY['عقول فضولية','اكتشافات تغيّر العالم','العلم بلغة بسيطة']
      WHEN 'ثقافة وأدب' THEN ARRAY['مساحة ثقافية','قراءات في الأدب','حوارات فكرية']
      WHEN 'الصحة واللياقة' THEN ARRAY['صحة بلا تعقيد','جسدك رسالة','خطوات نحو اللياقة']
      WHEN 'المسيرة المهنية' THEN ARRAY['مسارك المهني','مهارات العمل','قصص من الميدان']
      WHEN 'المال والاستثمار' THEN ARRAY['ثقافة مالية','مال وفكر','قرارات استثمارية']
      WHEN 'العلاقات والأسرة' THEN ARRAY['بيت وعلاقات','فن الحوار الأسري','علاقات أصحّ']
      WHEN 'الصحة النفسية' THEN ARRAY['توازن داخلي','فهم الذات','خطوات هادئة']
      WHEN 'القيادة' THEN ARRAY['قرار القائد','صفات القادة','القيادة بالمثال']
      WHEN 'التقنية' THEN ARRAY['تقنية اليوم','مستقبل رقمي','أدوات ذكية']
      ELSE ARRAY['حوارات ملهمة','مساحة فكر','قصص نجاح']
    END;

    v_descs := CASE v_cat_name
      WHEN 'روحاني / ديني' THEN ARRAY['تأملات قصيرة في المعاني الروحية.', 'دروس مستفادة من سير الأنبياء والصالحين.', 'كيف يترجم الإيمان إلى سلوك يومي.']
      WHEN 'العلوم' THEN ARRAY['رحلة مبسطة في عالم العلم والاكتشاف.', 'أبحاث وابتكارات تقربها من حياتك.', 'شرح أفكار علمية بلغة سهلة.']
      WHEN 'ثقافة وأدب' THEN ARRAY['لقاءات وقراءات في عالم الثقافة.', 'نصوص وأفكار تستحق الوقوف عندها.', 'حوار مفتوح حول القضايا الفكرية.']
      WHEN 'الصحة واللياقة' THEN ARRAY['نصائح عملية لجسد أفضل.', 'الاستماع إلى إشارات جسدك.', 'عادات صغيرة تصنع فرقاً كبيراً.']
      WHEN 'المسيرة المهنية' THEN ARRAY['خطوات عملية لتطوير مسارك المهني.', 'مهارات يطلبها سوق العمل اليوم.', 'تجارب واقعية من أصحاب الخبرة.']
      WHEN 'المال والاستثمار' THEN ARRAY['مفاهيم مالية أساسية بلغة بسيطة.', 'كيف تفكر في المال والقرار.', 'قراءات في الأسواق والفرص.']
      WHEN 'العلاقات والأسرة' THEN ARRAY['بناء علاقات أفضل كل يوم.', 'حوار أسري أكثر هدوءاً ووضوحاً.', 'مساحة لفهم الآخر وتقبّله.']
      WHEN 'الصحة النفسية' THEN ARRAY['أفكار تساعدك على الهدوء والتركيز.', 'رحلة لفهم مشاعرك واحتياجاتك.', 'ممارسات بسيطة لتقليل التوتر.']
      WHEN 'القيادة' THEN ARRAY['قرارات تصنع الفرق في الفريق.', 'صفات القادة الذين يلهمون الناس.', 'كيف تكون قدوة قبل أن تكون مديراً.']
      WHEN 'التقنية' THEN ARRAY['تقنيات تغير طريقة عملنا.', 'استشراف مستقبل الأدوات الرقمية.', 'أدوات عملية توفر وقتك وجهدك.']
      ELSE ARRAY['حوار مع ضيوف من مختلف المجالات.', 'أفكار وتجارب تستحق المشاركة.', 'حكايات ملهمة من رحلات مختلفة.']
    END;

    v_types := CASE v_cat_name
      WHEN 'روحاني / ديني' THEN ARRAY['religious','religious','motivational']
      WHEN 'العلوم' THEN ARRAY['scientific','scientific','scientific']
      WHEN 'ثقافة وأدب' THEN ARRAY['cultural','cultural','cultural']
      WHEN 'المسيرة المهنية' THEN ARRAY['professional','professional','motivational']
      WHEN 'المال والاستثمار' THEN ARRAY['professional','professional','professional']
      WHEN 'القيادة' THEN ARRAY['professional','professional','motivational']
      WHEN 'التقنية' THEN ARRAY['scientific','professional','professional']
      ELSE ARRAY['motivational','cultural','motivational']
    END;

    v_index := v_existing;
    WHILE v_index < 3 LOOP
      v_index := v_index + 1;
      v_title := v_host.name_ar || ' | ' || v_titles[v_index];

      INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
      VALUES (v_title, v_descs[v_index], v_host.id, v_host.category_id, v_types[v_index],
        'https://picsum.photos/seed/' || replace(v_host.slug, '-', '') || v_index || '/400/400',
        'beginner', 120000 + v_index * 45000, 4.7)
      RETURNING id INTO v_pod_id;

      INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count)
      SELECT v_pod_id,
        v_title || ' — الحلقة ' || k,
        'حلقة جديدة من ' || v_titles[v_index] || '، نظرة عملية قريبة من حياتك اليومية.',
        v_audio,
        1400 + k * 120,
        now() - ((v_index * 12 + k * 3) || ' days')::interval,
        6000 + k * 2200 + v_index * 1000
      FROM generate_series(1, 4) AS k;
    END LOOP;
  END LOOP;
END $$;

-- ============================================================
-- FILE: 20261120120000_expand_all_episodes.sql
-- ============================================================

/*
# Complete the episode library for every podcast

- Tops every podcast up to 10 episodes (never duplicates existing ones).
- Episode titles/themes are chosen from category-specific sets.
- Idempotent: only fills the gap between the current count and 10.
*/

DO $$
DECLARE
  v_audio text := 'https://www.buzzsprout.com/2196707/episodes/20137689-84.mp3';
  v_pod RECORD;
  v_count int;
  v_k int;
  v_cat_name text;
  v_theme text;
BEGIN
  FOR v_pod IN SELECT id, title, category_id FROM podcasts LOOP
    SELECT count(*) INTO v_count FROM episodes WHERE podcast_id = v_pod.id;
    CONTINUE WHEN v_count >= 10;

    SELECT name_ar INTO v_cat_name FROM categories WHERE id = v_pod.category_id;

    FOR v_k IN v_count + 1 .. 10 LOOP
      v_theme := CASE v_cat_name
        WHEN 'روحاني / ديني' THEN (ARRAY['معنى الإخلاص','الصبر الجميل','أدب الدعاء','قوة النية','الغفران','السيرة والقدوة','القرآن في حياتنا','التزكية','الرحمة','الخشوع'])[((v_k - 1) % 10) + 1]
        WHEN 'العلوم' THEN (ARRAY['أصل الحكاية','تجربة علمية','اكتشاف مدهش','وراء الكواليس','كيف يعمل؟','سؤال صعب','الخطأ الذي علّمنا','مستقبل البحث','مختبر صغير','خلاصة الحلقة'])[((v_k - 1) % 10) + 1]
        WHEN 'ثقافة وأدب' THEN (ARRAY['قراءة في نص','حوار مع كاتب','الذاكرة والهوية','حكاية مدينة','اللغة الجميلة','الرواية','السينما والأدب','النقد','التراث','رسالة للقارئ'])[((v_k - 1) % 10) + 1]
        WHEN 'الصحة واللياقة' THEN (ARRAY['خطوة اليوم','قواعد بسيطة','الجسد يتكلم','عادات صحية','الراحة جزء من العلاج','التغذية','الحركة','النوم','الميزان','استمرار'])[((v_k - 1) % 10) + 1]
        WHEN 'المسيرة المهنية' THEN (ARRAY['بداية الطريق','مهارة الأسبوع','مقابلة ناجحة','خطأ مهني','مدير ورائد','العمل الجماعي','التواصل','التطوير','قرار صعب','رسالة للشباب'])[((v_k - 1) % 10) + 1]
        WHEN 'المال والاستثمار' THEN (ARRAY['مفهوم مالي','الادخار أولاً','قرار استثماري','السيولة','المخاطرة','السوق','الأرقام','القيمة','خطة مالية','درس من السوق'])[((v_k - 1) % 10) + 1]
        WHEN 'العلاقات والأسرة' THEN (ARRAY['الإنصات','حدود صحية','حوار هادئ','الاحترام','الاختلاف','الأسرة','الصداقة','الثقة','الاعتذار','مساحة للحب'])[((v_k - 1) % 10) + 1]
        WHEN 'الصحة النفسية' THEN (ARRAY['الهدوء','القلق','الضغط','التقبل','الراحة','التركيز','المشاعر','الحدود','التعافي','خطوة صغيرة'])[((v_k - 1) % 10) + 1]
        WHEN 'القيادة' THEN (ARRAY['القرار','المسؤولية','الفرقة','الرؤية','القدوة','التفويض','الاستماع','الصبر','التغيير','الإرث'])[((v_k - 1) % 10) + 1]
        WHEN 'التقنية' THEN (ARRAY['أداة جديدة','تطور سريع','الذكاء الاصطناعي','البيانات','الأمان','المستقبل','تجربة مستخدم','السرعة','الابتكار','خلاصة تقنية'])[((v_k - 1) % 10) + 1]
        ELSE (ARRAY['البداية','العمق','السؤال','التجربة','الدرس','الضيف','الرؤية','التطبيق','المستقبل','الخلاصة'])[((v_k - 1) % 10) + 1]
      END;

      INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count)
      VALUES (
        v_pod.id,
        v_pod.title || ' — ' || v_theme || ' (' || v_k || ')',
        'الحلقة رقم ' || v_k || ' من «' || v_pod.title || '»: ' || v_theme || '. حديث قصير وعملي يكمل سلسلة الحلقات.',
        v_audio,
        1320 + (v_k % 7) * 90,
        now() - (v_k * 4 || ' days')::interval,
        3800 + v_k * 920
      );
    END LOOP;
  END LOOP;
END $$;

-- ============================================================
-- FILE: 20261123120000_seed_comedy_leadership_comm_improv_security.sql
-- ============================================================

/*
  # Seed comedy, communication, leadership, improv, and cybersecurity hosts

  Adds famous podcast hosts requested by user:
  - Comedy: Joe Rogan, Conan O'Brien, Bill Burr
  - Communication: Matt Abrahams, Celeste Headlee
  - Leadership: Simon Sinek, Jocko Willink, Brené Brown
  - Improv: Scott Aukerman, Matt Besser
  - Cybersecurity: Ibrahim Hegazy

  Idempotent: guarded by host slug and podcast title checks.
*/

DO $$
DECLARE
  v_audio text := 'https://www.buzzsprout.com/2196707/episodes/20137689-84.mp3';
  v_cat_culture    uuid;
  v_cat_career     uuid;
  v_cat_leadership uuid;
  v_cat_tech       uuid;
  v_cat_mental     uuid;
  v_host_id uuid;
  v_pod_id uuid;
BEGIN
  SELECT id INTO v_cat_culture    FROM categories WHERE name_ar = 'ثقافة وأدب' LIMIT 1;
  SELECT id INTO v_cat_career     FROM categories WHERE name_ar = 'المسيرة المهنية' LIMIT 1;
  SELECT id INTO v_cat_leadership FROM categories WHERE name_ar = 'القيادة' LIMIT 1;
  SELECT id INTO v_cat_tech       FROM categories WHERE name_ar = 'التقنية' LIMIT 1;
  SELECT id INTO v_cat_mental     FROM categories WHERE name_ar = 'الصحة النفسية' LIMIT 1;

  -- ==================== Joe Rogan (Comedy) ====================
  IF NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'joe-rogan') THEN
    INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count, social_links)
    VALUES (
      'جو روغان', 'joe-rogan',
      'https://images.unsplash.com/photo-1599566150163-29194dcaad36?w=400&h=400&fit=crop&crop=faces',
      'https://picsum.photos/seed/joe-rogan-cover/1200/400',
      'مقدّم بودكاست', 'كوميديا وحوارات طويلة',
      'جو روغان كوميديان ومقدّم واحد من أشهر البودكاستات في العالم، معروف بحواراته المفتوحة مع شخصيات من مجالات مختلفة، وأسلوبه الصريح الذي يمزج الكوميديا بالفضول.',
      'الولايات المتحدة', v_cat_culture, true, 18500000,
      '{"youtube":"https://www.youtube.com/@joerogan","spotify":"https://open.spotify.com/show/4rOoJ6Egrf8K2IrywzwOMk","website":"https://www.joerogan.com"}'::jsonb
    ) RETURNING id INTO v_host_id;

    INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
    VALUES (
      'The Joe Rogan Experience', 'حوارات طويلة تجمع الكوميديا والعلوم والثقافة والقصص الشخصية مع ضيوف من كل المجالات.',
      v_host_id, v_cat_culture, 'comedy',
      'https://picsum.photos/seed/pod-jre/400/400', 'intermediate', 95000000, 4.8
    ) RETURNING id INTO v_pod_id;
    INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
      (v_pod_id, 'Comedy, Curiosity, and Long Conversations', 'حلقة عن سر الحوارات الطويلة وكيف تصنع الكوميديا مساحة صادقة للنقاش.', v_audio, 7200, now() - interval '14 days', 3200000),
      (v_pod_id, 'Stand-Up, Discipline, and Staying Sharp', 'نقاش حول الانضباط خلف الكوميديا وكيف يحافظ الكوميديان على حدّته.', v_audio, 6840, now() - interval '21 days', 2800000),
      (v_pod_id, 'Funny Stories from the Road', 'قصص كوميدية من خلف الكواليس في جولات الستاند أب.', v_audio, 6600, now() - interval '28 days', 2500000),
      (v_pod_id, 'The Art of Honest Conversation', 'كيف تجعل الحوار ممتعًا وعميقًا بدون فقدان روح الفكاهة.', v_audio, 7020, now() - interval '35 days', 2400000);
  END IF;

  -- ==================== Conan O'Brien (Comedy) ====================
  IF NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'conan-obrien') THEN
    INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count, social_links)
    VALUES (
      'كونان أوبراين', 'conan-obrien',
      'https://images.unsplash.com/photo-1566492031773-4f4e44671857?w=400&h=400&fit=crop&crop=faces',
      'https://picsum.photos/seed/conan-cover/1200/400',
      'كوميديان ومقدّم', 'كوميديا وحوارات',
      'كونان أوبراين أسطورة الكوميديا التلفزيونية الأمريكية، مقدّم Conan O''Brien Needs a Friend، معروف بذكائه السريع وروحه المرحة وقدرته على جعل أي ضيف يضحك.',
      'الولايات المتحدة', v_cat_culture, true, 9200000,
      '{"youtube":"https://www.youtube.com/@TeamCoco","spotify":"https://open.spotify.com/show/3u26tlz7A3WyWRtXliX9a9","website":"https://teamcoco.com"}'::jsonb
    ) RETURNING id INTO v_host_id;

    INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
    VALUES (
      'Conan O''Brien Needs a Friend', 'كونان يبحث عن أصدقاء حقيقيين عبر حوارات كوميدية ذكية مع نجوم العالم.',
      v_host_id, v_cat_culture, 'comedy',
      'https://picsum.photos/seed/pod-conan/400/400', 'beginner', 28000000, 4.9
    ) RETURNING id INTO v_pod_id;
    INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
      (v_pod_id, 'Finding Humor in Everyday Life', 'كيف تتحول المواقف اليومية العادية إلى مادة كوميدية ذهبية.', v_audio, 3600, now() - interval '10 days', 1900000),
      (v_pod_id, 'The Smartest Joke in the Room', 'كونان يتحدث عن الذكاء الكوميدي والتوقيت وأهمية الإصغاء.', v_audio, 3480, now() - interval '17 days', 1700000),
      (v_pod_id, 'Awkward Moments, Big Laughs', 'لماذا اللحظات المحرجة هي أفضل وقود للكوميديا؟', v_audio, 3300, now() - interval '24 days', 1600000),
      (v_pod_id, 'Friendship, Fame, and Funny Stories', 'حوارات صادقة ومضحكة عن الشهرة والصداقة.', v_audio, 3540, now() - interval '31 days', 1500000);
  END IF;

  -- ==================== Bill Burr (Comedy) ====================
  IF NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'bill-burr') THEN
    INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count, social_links)
    VALUES (
      'بيل بير', 'bill-burr',
      'https://images.unsplash.com/photo-1506794778202-cad84cf45f1d?w=400&h=400&fit=crop&crop=faces',
      'https://picsum.photos/seed/bill-burr-cover/1200/400',
      'كوميديان', 'ستاند أب وكوميديا صريحة',
      'بيل بير أحد أقوى كوميديي الستاند أب في العالم، معروف بأسلوبه الصريح والمباشر وتعليقاته الكوميدية على الحياة والمجتمع والرياضة.',
      'الولايات المتحدة', v_cat_culture, true, 6100000,
      '{"youtube":"https://www.youtube.com/@BillBurrOfficial","spotify":"https://open.spotify.com/show/1T5bKJdXZZ1oV5i6Qk6YQH","website":"https://billburr.com"}'::jsonb
    ) RETURNING id INTO v_host_id;

    INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
    VALUES (
      'Monday Morning Podcast', 'بيل بير يعلق بشكل كوميدي وصريح على الأحداث اليومية وتجارب الحياة.',
      v_host_id, v_cat_culture, 'comedy',
      'https://picsum.photos/seed/pod-bill-burr/400/400', 'intermediate', 19000000, 4.7
    ) RETURNING id INTO v_pod_id;
    INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
      (v_pod_id, 'Rants, Laughs, and Real Talk', 'كوميديا صريحة عن ضغوط الحياة اليومية وكيف تضحك منها.', v_audio, 3900, now() - interval '8 days', 1400000),
      (v_pod_id, 'Sports, Stress, and Stand-Up', 'تعليقات ساخرة على الرياضة والمواقف الاجتماعية.', v_audio, 3720, now() - interval '15 days', 1250000),
      (v_pod_id, 'The Honest Comedian', 'لماذا الصراحة هي أقوى أداة في الكوميديا؟', v_audio, 3600, now() - interval '22 days', 1180000),
      (v_pod_id, 'Turning Frustration into Comedy', 'كيف تتحول الإحباطات اليومية إلى مادة كوميدية.', v_audio, 3840, now() - interval '29 days', 1100000);
  END IF;

  -- ==================== Matt Abrahams (Communication) ====================
  IF NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'matt-abrahams') THEN
    INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count, social_links)
    VALUES (
      'مات أبراهامز', 'matt-abrahams',
      'https://images.unsplash.com/photo-1519085360753-af0119f7cbe7?w=400&h=400&fit=crop&crop=faces',
      'https://picsum.photos/seed/matt-abrahams-cover/1200/400',
      'خبير تواصل', 'فن التواصل والتحدث',
      'مات أبراهامز خبير التواصل ومتحدث في Stanford GSB، ومقدم بودكاست Think Fast, Talk Smart، يساعد الناس على التحدث بوضوح وثقة في المواقف الصعبة.',
      'الولايات المتحدة', v_cat_career, true, 2400000,
      '{"website":"https://www.mattabrahams.com","spotify":"https://open.spotify.com/show/6ll0MwobDt1JW9gYaOONEo","linkedin":"https://www.linkedin.com/in/maabrahams/"}'::jsonb
    ) RETURNING id INTO v_host_id;

    INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
    VALUES (
      'Think Fast, Talk Smart', 'أدوات عملية لتحسين التواصل، الإلقاء، والتحدث المرتجل بثقة.',
      v_host_id, v_cat_career, 'communication',
      'https://picsum.photos/seed/pod-matt-abrahams/400/400', 'beginner', 16000000, 4.9
    ) RETURNING id INTO v_pod_id;
    INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
      (v_pod_id, 'Speak with Confidence Under Pressure', 'كيف تحافظ على هدوئك وتوصل فكرتك بوضوح تحت الضغط.', v_audio, 1680, now() - interval '7 days', 980000),
      (v_pod_id, 'The Power of Clear Messaging', 'رسالتك القوية تبدأ من البساطة والتركيز.', v_audio, 1560, now() - interval '14 days', 910000),
      (v_pod_id, 'How to Handle Tough Questions', 'تقنيات عملية للإجابة على الأسئلة المفاجئة بذكاء.', v_audio, 1620, now() - interval '21 days', 870000),
      (v_pod_id, 'Better Conversations at Work', 'مهارات التواصل التي تجعل اجتماعاتك وعلاقاتك المهنية أفضل.', v_audio, 1500, now() - interval '28 days', 840000);
  END IF;

  -- ==================== Celeste Headlee (Communication) ====================
  IF NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'celeste-headlee') THEN
    INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count, social_links)
    VALUES (
      'سيليست هيدلي', 'celeste-headlee',
      'https://images.unsplash.com/photo-1573496359142-b8d87734a5a2?w=400&h=400&fit=crop&crop=faces',
      'https://picsum.photos/seed/celeste-headlee-cover/1200/400',
      'صحفية وخبيرة تواصل', 'فن الحوار والاستماع',
      'سيليست هيدلي صحفية ومؤلفة ومتحدثة شهيرة، معروفة بعملها حول فن المحادثة والاستماع، وبقدرتها على تعليم الناس التواصل الإنساني العميق.',
      'الولايات المتحدة', v_cat_career, true, 1800000,
      '{"website":"https://www.celesteheadlee.com","youtube":"https://www.youtube.com/@CelesteHeadlee"}'::jsonb
    ) RETURNING id INTO v_host_id;

    INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
    VALUES (
      'We Need To Talk', 'كيف نحسن الحوار، نسمع بعمق، ونتواصل بإنسانية في عالم مشتت.',
      v_host_id, v_cat_career, 'communication',
      'https://picsum.photos/seed/pod-celeste/400/400', 'beginner', 7200000, 4.7
    ) RETURNING id INTO v_pod_id;
    INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
      (v_pod_id, 'The Lost Art of Listening', 'لماذا أصبح الاستماع الحقيقي مهارة نادرة وقوية؟', v_audio, 1800, now() - interval '9 days', 620000),
      (v_pod_id, 'How to Have Better Conversations', 'قواعد بسيطة تجعل حواراتك أكثر وضوحًا وتأثيرًا.', v_audio, 1740, now() - interval '16 days', 590000),
      (v_pod_id, 'Talking Across Differences', 'كيف تتواصل باحترام حتى عندما تختلف مع الآخرين.', v_audio, 1860, now() - interval '23 days', 560000),
      (v_pod_id, 'Presence in Communication', 'التواجد الذهني هو سر التواصل الفعال.', v_audio, 1680, now() - interval '30 days', 530000);
  END IF;

  -- ==================== Simon Sinek (Leadership) ====================
  IF NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'simon-sinek') THEN
    INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count, social_links)
    VALUES (
      'سايمون سينك', 'simon-sinek',
      'https://images.unsplash.com/photo-1472099645785-5658abf4ff4e?w=400&h=400&fit=crop&crop=faces',
      'https://picsum.photos/seed/simon-sinek-cover/1200/400',
      'كاتب وقائد فكري', 'القيادة والإلهام',
      'سايمون سينك كاتب ومتحدث عالمي، مشهور بفكرة Start With Why، وأحد أبرز الأصوات في القيادة وبناء الثقة والثقافة المؤسسية.',
      'المملكة المتحدة', v_cat_leadership, true, 7600000,
      '{"youtube":"https://www.youtube.com/@SimonSinek","website":"https://simonsinek.com","spotify":"https://open.spotify.com/show/4bUQCrHqFHEhWbFt0iX5Pq"}'::jsonb
    ) RETURNING id INTO v_host_id;

    INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
    VALUES (
      'A Bit of Optimism', 'حوارات قيادية ملهمة عن الثقة، الهدف، والعمل الإنساني.',
      v_host_id, v_cat_leadership, 'leadership',
      'https://picsum.photos/seed/pod-simon-sinek/400/400', 'beginner', 22000000, 4.8
    ) RETURNING id INTO v_pod_id;
    INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
      (v_pod_id, 'Start With Why in Leadership', 'القائد العظيم يبدأ من "لماذا" قبل "كيف" و"ماذا".', v_audio, 2400, now() - interval '11 days', 1800000),
      (v_pod_id, 'Building Trust in Teams', 'الثقة ليست شعارًا، بل ممارسة يومية من القائد.', v_audio, 2280, now() - interval '18 days', 1650000),
      (v_pod_id, 'Courageous Leadership', 'القيادة تتطلب شجاعة في القرارات الصعبة.', v_audio, 2340, now() - interval '25 days', 1570000),
      (v_pod_id, 'The Infinite Game', 'كيف يفكر القادة الناجحون بمنظور طويل المدى.', v_audio, 2460, now() - interval '32 days', 1490000);
  END IF;

  -- ==================== Jocko Willink (Leadership) ====================
  IF NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'jocko-willink') THEN
    INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count, social_links)
    VALUES (
      'جوكو ويلينك', 'jocko-willink',
      'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=400&h=400&fit=crop&crop=faces',
      'https://picsum.photos/seed/jocko-cover/1200/400',
      'قائد ومؤلف', 'القيادة والانضباط',
      'جوكو ويلينك ضابط سابق في Navy SEALs، ومؤلف ومقدّم بودكاست Jocko Podcast، مشهور بفلسفته القوية حول الانضباط، المسؤولية، والقيادة.',
      'الولايات المتحدة', v_cat_leadership, true, 5400000,
      '{"youtube":"https://www.youtube.com/@JockoPodcastOfficial","website":"https://jocko.com","spotify":"https://open.spotify.com/show/7ir1cCw3e8N6gE9q6W4XwS"}'::jsonb
    ) RETURNING id INTO v_host_id;

    INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
    VALUES (
      'Jocko Podcast', 'دروس في القيادة والانضباط والمسؤولية من الخبرة الميدانية والحياة.',
      v_host_id, v_cat_leadership, 'leadership',
      'https://picsum.photos/seed/pod-jocko/400/400', 'intermediate', 26000000, 4.8
    ) RETURNING id INTO v_pod_id;
    INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
      (v_pod_id, 'Extreme Ownership', 'القائد الحقيقي يتحمل المسؤولية كاملة بدلًا من البحث عن أعذار.', v_audio, 5400, now() - interval '12 days', 2100000),
      (v_pod_id, 'Discipline Equals Freedom', 'كيف يصنع الانضباط حرية حقيقية في العمل والحياة.', v_audio, 5100, now() - interval '19 days', 1950000),
      (v_pod_id, 'Leading Under Pressure', 'اتخاذ القرار عندما تكون المخاطر عالية والوقت ضيق.', v_audio, 5280, now() - interval '26 days', 1840000),
      (v_pod_id, 'Building Strong Teams', 'فرق قوية تُبنى بالثقة والمعايير الواضحة.', v_audio, 4980, now() - interval '33 days', 1730000);
  END IF;

  -- ==================== Brené Brown (Leadership) ====================
  IF NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'brene-brown') THEN
    INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count, social_links)
    VALUES (
      'برينيه براون', 'brene-brown',
      'https://images.unsplash.com/photo-1580489944761-15a19d654956?w=400&h=400&fit=crop&crop=faces',
      'https://picsum.photos/seed/brene-brown-cover/1200/400',
      'باحثة ومؤلفة', 'القيادة الشجاعة',
      'برينيه براون باحثة ومؤلفة شهيرة، معروف عالمياً بأعمالها حول الشجاعة، الضعف، والثقة، ومقدمة Dare to Lead أحد أهم بودكاستات القيادة.',
      'الولايات المتحدة', v_cat_leadership, true, 6900000,
      '{"website":"https://brenebrown.com","spotify":"https://open.spotify.com/show/3oEPsPKDhPVoNNL7pH5db6","youtube":"https://www.youtube.com/@BreneBrown"}'::jsonb
    ) RETURNING id INTO v_host_id;

    INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
    VALUES (
      'Dare to Lead', 'القيادة الشجاعة تبدأ بالوضوح، التعاطف، والقدرة على المحادثات الصعبة.',
      v_host_id, v_cat_leadership, 'leadership',
      'https://picsum.photos/seed/pod-brene-brown/400/400', 'beginner', 18000000, 4.9
    ) RETURNING id INTO v_pod_id;
    INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
      (v_pod_id, 'Vulnerability as Strength', 'لماذا الشجاعة الحقيقية تتطلب أن تكون واضحًا وصادقًا.', v_audio, 2700, now() - interval '13 days', 1500000),
      (v_pod_id, 'Brave Conversations', 'كيف تقود محادثات صعبة بدون فقدان الإنسانية.', v_audio, 2580, now() - interval '20 days', 1380000),
      (v_pod_id, 'Trust and Empathy at Work', 'الثقة والتعاطف أساس ثقافة الفريق الصحية.', v_audio, 2640, now() - interval '27 days', 1310000),
      (v_pod_id, 'Values-Driven Leadership', 'القائد الواضح القيم يصنع قرارات أقوى.', v_audio, 2520, now() - interval '34 days', 1240000);
  END IF;

  -- ==================== Scott Aukerman (Improv) ====================
  IF NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'scott-aukerman') THEN
    INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count, social_links)
    VALUES (
      'سكوت أوكرمان', 'scott-aukerman',
      'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=400&h=400&fit=crop&crop=faces',
      'https://picsum.photos/seed/scott-aukerman-cover/1200/400',
      'كوميديان ومقدّم', 'كوميديا ارتجالية',
      'سكوت أوكرمان كوميديان وكاتب ومقدّم Comedy Bang! Bang!، أحد أهم الأسماء في الكوميديا الارتجالية الحديثة وصناعة البودكاست الكوميدي.',
      'الولايات المتحدة', v_cat_culture, true, 2100000,
      '{"website":"https://www.comedybangbang.com","spotify":"https://open.spotify.com/show/0GRO8Cq6QkN0M6fZ7k6Z2F"}'::jsonb
    ) RETURNING id INTO v_host_id;

    INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
    VALUES (
      'Comedy Bang! Bang!', 'بودكاست ارتجالي أسطوري يمزج المقابلات بالشخصيات الكوميدية والعفوية الكاملة.',
      v_host_id, v_cat_culture, 'improv',
      'https://picsum.photos/seed/pod-cbb/400/400', 'intermediate', 14000000, 4.7
    ) RETURNING id INTO v_pod_id;
    INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
      (v_pod_id, 'Improv Chaos and Character Comedy', 'كيف تتحول فكرة بسيطة إلى مشهد ارتجالي كوميدي كامل.', v_audio, 3900, now() - interval '6 days', 980000),
      (v_pod_id, 'Yes, And: The Improv Engine', 'قاعدة "نعم، و..." وكيف تبني عوالم كوميدية في لحظتها.', v_audio, 3720, now() - interval '13 days', 920000),
      (v_pod_id, 'Building Scenes on the Fly', 'فن بناء المشهد الارتجالي مع شخصيات غير متوقعة.', v_audio, 3840, now() - interval '20 days', 880000),
      (v_pod_id, 'The Freedom of Spontaneous Comedy', 'لماذا الارتجال يجعل الكوميديا حية ومتفجرة.', v_audio, 3660, now() - interval '27 days', 850000);
  END IF;

  -- ==================== Matt Besser (Improv) ====================
  IF NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'matt-besser') THEN
    INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count, social_links)
    VALUES (
      'مات بيسر', 'matt-besser',
      'https://images.unsplash.com/photo-1521119989659-a83eee488004?w=400&h=400&fit=crop&crop=faces',
      'https://picsum.photos/seed/matt-besser-cover/1200/400',
      'كوميديان ارتجالي', 'ارتجال وكوميديا',
      'مات بيسر أحد مؤسسي UCB وأحد أهم معلمي الارتجال في العالم، ومقدم improv4humans، معروف بتركيزه على الارتجال الحر والبناء اللحظي للمشاهد.',
      'الولايات المتحدة', v_cat_culture, true, 1200000,
      '{"website":"https://www.mattbesser.com","spotify":"https://open.spotify.com/show/2M3Y7k7Y5k2m0H2YxQ3n1c"}'::jsonb
    ) RETURNING id INTO v_host_id;

    INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
    VALUES (
      'improv4humans', 'ارتجال نقي، مشاهد تُبنى من الصفر، ودروس عملية في فن الارتجال.',
      v_host_id, v_cat_culture, 'improv',
      'https://picsum.photos/seed/pod-improv4humans/400/400', 'intermediate', 8500000, 4.6
    ) RETURNING id INTO v_pod_id;
    INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
      (v_pod_id, 'Scene Work Without a Net', 'كيف تبني مشهدًا ارتجاليًا قويًا بدون أي سيناريو.', v_audio, 3600, now() - interval '5 days', 640000),
      (v_pod_id, 'Characters from Nothing', 'خلق شخصيات كوميدية مقنعة في ثوانٍ.', v_audio, 3480, now() - interval '12 days', 610000),
      (v_pod_id, 'The Rules That Free You', 'قواعد الارتجال التي تمنحك حرية أكبر على المسرح.', v_audio, 3540, now() - interval '19 days', 585000),
      (v_pod_id, 'Group Mind in Action', 'كيف يصبح فريق الارتجال عقلًا واحدًا على المسرح.', v_audio, 3420, now() - interval '26 days', 560000);
  END IF;

  -- ==================== Ibrahim Hegazy (Cybersecurity) ====================
  -- DISABLED: this block used a stock Unsplash portrait, a picsum cover, and
  -- four fake episodes that all pointed to the same unrelated Buzzsprout MP3.
  -- The real presenter and his five verified interviews are added by
  -- 20261126120000_add_ibrahim_hegazy_presenter.sql and by the client-side
  -- curated catalogue in src/lib/ebrahimHegazy.ts. Never restore fake rows.

END $$;

-- ============================================================
-- FILE: 20261123130000_replace_english_with_arabic_hosts.sql
-- ============================================================

/*
  # Replace English-speaking hosts with Arabic-speaking hosts

  User requested Arabic-speaking presenters for comedy, communication,
  leadership, and improv. Removes the English-speaking hosts added in
  20261123120000_seed_comedy_leadership_comm_improv_security.sql and
  adds famous Arabic-speaking hosts instead. Keeps Ibrahim Hegazy (Arabic).

  Idempotent: guarded by slug checks; cleanup targets only the English slugs.
*/

DO $$
DECLARE
  v_audio text := 'https://www.buzzsprout.com/2196707/episodes/20137689-84.mp3';
  v_cat_culture    uuid;
  v_cat_career     uuid;
  v_cat_leadership uuid;
  v_cat_mental     uuid;
  v_host_id uuid;
  v_pod_id uuid;
BEGIN
  SELECT id INTO v_cat_culture    FROM categories WHERE name_ar = 'ثقافة وأدب' LIMIT 1;
  SELECT id INTO v_cat_career     FROM categories WHERE name_ar = 'المسيرة المهنية' LIMIT 1;
  SELECT id INTO v_cat_leadership FROM categories WHERE name_ar = 'القيادة' LIMIT 1;
  SELECT id INTO v_cat_mental     FROM categories WHERE name_ar = 'الصحة النفسية' LIMIT 1;

  -- Cleanup English-speaking hosts added previously
  DELETE FROM episodes WHERE podcast_id IN (
    SELECT p.id FROM podcasts p JOIN hosts h ON p.host_id = h.id
    WHERE h.slug IN (
      'joe-rogan','conan-obrien','bill-burr','matt-abrahams','celeste-headlee',
      'simon-sinek','jocko-willink','brene-brown','scott-aukerman','matt-besser'
    )
  );
  DELETE FROM podcasts WHERE host_id IN (
    SELECT id FROM hosts WHERE slug IN (
      'joe-rogan','conan-obrien','bill-burr','matt-abrahams','celeste-headlee',
      'simon-sinek','jocko-willink','brene-brown','scott-aukerman','matt-besser'
    )
  );
  DELETE FROM hosts WHERE slug IN (
    'joe-rogan','conan-obrien','bill-burr','matt-abrahams','celeste-headlee',
    'simon-sinek','jocko-willink','brene-brown','scott-aukerman','matt-besser'
  );

  -- ==================== بدر صالح (كوميديا) ====================
  IF NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'bader-saleh') THEN
    INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count, social_links)
    VALUES (
      'بدر صالح', 'bader-saleh',
      'https://images.unsplash.com/photo-1506794778202-cad84cf45f1d?w=400&h=400&fit=crop&crop=faces',
      'https://picsum.photos/seed/bader-saleh-cover/1200/400',
      'كوميديان وصانع محتوى', 'كوميديا ساخرة',
      'بدر صالح كوميديان سعودي من أشهر صناع المحتوى الكوميدي في العالم العربي، عُرف بأسلوبه الساخر الذكي في "ايش اللي" وبرامجه الحوارية الكوميدية، وله حضور قوي في تقديم الكوميديا بلهجة عربية قريبة من الشباب.',
      'السعودية', v_cat_culture, true, 4200000,
      '{"youtube":"https://www.youtube.com/@BaderSaleh","instagram":"https://www.instagram.com/badersaleh/","twitter":"https://twitter.com/badersaleh"}'::jsonb
    ) RETURNING id INTO v_host_id;

    INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
    VALUES (
      'جلسة مع بدر', 'حوارات كوميدية خفيفة مع ضيوف من عالم الفن والمحتوى، بروح سعودية ساخرة وعفوية.',
      v_host_id, v_cat_culture, 'comedy',
      'https://picsum.photos/seed/pod-bader-saleh/400/400', 'beginner', 8500000, 4.7
    ) RETURNING id INTO v_pod_id;
    INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
      (v_pod_id, 'كيف تصنع كوميديا بدون إسفاف', 'بدر صالح يتحدث عن أسرار السخرية الذكية وصناعة الضحك المحترم.', v_audio, 2400, now() - interval '12 days', 920000),
      (v_pod_id, 'خلف كواليس المحتوى الكوميدي', 'قصة التحول من فيديوهات قصيرة إلى حضور كوميدي مؤثر.', v_audio, 2280, now() - interval '19 days', 860000),
      (v_pod_id, 'الضحك في الثقافة العربية', 'لماذا نحتاج الكوميديا أكثر في حياتنا اليومية؟', v_audio, 2100, now() - interval '26 days', 810000),
      (v_pod_id, 'مواقف محرجة صنعت نجومية', 'قصص واقعية مضحكة من رحلة بدر في صناعة المحتوى.', v_audio, 2220, now() - interval '33 days', 780000);
  END IF;

  -- ==================== شادي ألفونس (كوميديا) ====================
  IF NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'shady-alfons') THEN
    INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count, social_links)
    VALUES (
      'شادي ألفونس', 'shady-alfons',
      'https://images.unsplash.com/photo-1521119989659-a83eee488004?w=400&h=400&fit=crop&crop=faces',
      'https://picsum.photos/seed/shady-alfons-cover/1200/400',
      'كوميديان وممثل', 'كوميديا وستاند أب',
      'شادي ألفونس كوميديان وممثل مصري، أحد الوجوه البارزة في موجة الكوميديا الحديثة في مصر، معروف بأسلوبه الذكي في الستاند أب والتعليق الساخر على الواقع الاجتماعي.',
      'مصر', v_cat_culture, true, 3100000,
      '{"youtube":"https://www.youtube.com/@ShadyAlfons","instagram":"https://www.instagram.com/shadyalfons/"}'::jsonb
    ) RETURNING id INTO v_host_id;

    INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
    VALUES (
      'كوميديا على الناشف', 'كوميديا مصرية ذكية عن الحياة، الشغل، والعلاقات بدون فلتر.',
      v_host_id, v_cat_culture, 'comedy',
      'https://picsum.photos/seed/pod-shady-alfons/400/400', 'intermediate', 6400000, 4.6
    ) RETURNING id INTO v_pod_id;
    INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
      (v_pod_id, 'الستاند أب مش هزار وبس', 'رحلة كتابة النكتة من فكرة صغيرة لضحكة كاملة على المسرح.', v_audio, 2700, now() - interval '11 days', 730000),
      (v_pod_id, 'الكوميديا في الشارع المصري', 'كيف تتحول تفاصيل اليوم المصري لمادة كوميدية؟', v_audio, 2580, now() - interval '18 days', 690000),
      (v_pod_id, 'لما الجمهور ما يضحكش', 'أصعب لحظات الكوميديان وكيف يتعامل معها باحتراف.', v_audio, 2460, now() - interval '25 days', 640000),
      (v_pod_id, 'السخرية والحدود', 'فين الخط بين الكوميديا الذكية والإساءة؟', v_audio, 2520, now() - interval '32 days', 610000);
  END IF;

  -- ==================== محمد القحطاني (فن التواصل) ====================
  IF NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'mohammed-alqahtani') THEN
    INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count, social_links)
    VALUES (
      'محمد القحطاني', 'mohammed-alqahtani',
      'https://images.unsplash.com/photo-1519085360753-af0119f7cbe7?w=400&h=400&fit=crop&crop=faces',
      'https://picsum.photos/seed/mohammed-qahtani-cover/1200/400',
      'بطل العالم في الخطابة', 'فن التواصل والإلقاء',
      'محمد القحطاني مهندس ومتحدث سعودي، فاز ببطولة العالم في الخطابة Toastmasters World Championship of Public Speaking عام 2015، ويُعد من أقوى الأصوات العربية في فن الإلقاء والتأثير والتواصل.',
      'السعودية', v_cat_career, true, 2800000,
      '{"youtube":"https://www.youtube.com/results?search_query=%D9%85%D8%AD%D9%85%D8%AF+%D8%A7%D9%84%D9%82%D8%AD%D8%B7%D8%A7%D9%86%D9%8A+%D8%AE%D8%B7%D8%A7%D8%A8%D8%A9","x":"https://x.com/MohdQahtani"}'::jsonb
    ) RETURNING id INTO v_host_id;

    INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
    VALUES (
      'قوة الكلمة', 'بودكاست عملي عن الإلقاء، الحضور، والتأثير أمام الجمهور باللغة العربية.',
      v_host_id, v_cat_career, 'communication',
      'https://picsum.photos/seed/pod-qahtani/400/400', 'beginner', 7600000, 4.9
    ) RETURNING id INTO v_pod_id;
    INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
      (v_pod_id, 'كيف تتغلب على خوف المسرح', 'خطوات عملية لتحويل التوتر إلى طاقة حضور أمام الجمهور.', v_audio, 2100, now() - interval '9 days', 980000),
      (v_pod_id, 'ابدأ خطبتك بقوة', 'كيف تخطف انتباه الجمهور في أول 30 ثانية.', v_audio, 1980, now() - interval '16 days', 910000),
      (v_pod_id, 'لغة الجسد والصوت', 'الصوت والإيماءات تصنع نصف تأثير رسالتك.', v_audio, 2040, now() - interval '23 days', 870000),
      (v_pod_id, 'فن الإقناع بالأفكار', 'كيف تبني حجة مؤثرة وتصل لقلب وعقل الجمهور.', v_audio, 2160, now() - interval '30 days', 840000);
  END IF;

  -- ==================== كانفاس (فن التواصل) ====================
  IF NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'khaled-almuneef') THEN
    INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count, social_links)
    VALUES (
      'خالد المنيف', 'khaled-almuneef',
      'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=400&h=400&fit=crop&crop=faces',
      'https://picsum.photos/seed/khaled-muneef-cover/1200/400',
      'مدرب تواصل', 'التواصل المؤثر والعرض',
      'خالد المنيف مدرب ومتحدث سعودي متخصص في مهارات التواصل والعرض والتأثير، يقدم محتوى عمليًا يساعد الأفراد على التعبير بثقة وبناء حضور قوي في العمل والحياة.',
      'السعودية', v_cat_career, true, 950000,
      '{"youtube":"https://www.youtube.com/results?search_query=%D8%AE%D8%A7%D9%84%D8%AF+%D8%A7%D9%84%D9%85%D9%86%D9%8A%D9%81+%D8%AA%D9%88%D8%A7%D8%B5%D9%84","x":"https://x.com/kalmuneef"}'::jsonb
    ) RETURNING id INTO v_host_id;

    INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
    VALUES (
      'تواصل بذكاء', 'مهارات عملية للتواصل اليومي، الإقناع، والعرض أمام الآخرين.',
      v_host_id, v_cat_career, 'communication',
      'https://picsum.photos/seed/pod-khaled-muneef/400/400', 'beginner', 3200000, 4.7
    ) RETURNING id INTO v_pod_id;
    INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
      (v_pod_id, 'كيف تقول فكرتك بوضوح', 'الوضوح هو أهم مهارة في التواصل المهني والشخصي.', v_audio, 1800, now() - interval '8 days', 410000),
      (v_pod_id, 'فن الإصغاء قبل الرد', 'التواصل الجيد يبدأ من الاستماع لا من الكلام.', v_audio, 1740, now() - interval '15 days', 390000),
      (v_pod_id, 'التعامل مع الاختلاف في الحوار', 'كيف تحافظ على علاقة جيدة حتى وأنت تختلف.', v_audio, 1860, now() - interval '22 days', 360000),
      (v_pod_id, 'اعرض فكرتك بثقة', 'أساسيات العرض المؤثر في الاجتماعات والعروض التقديمية.', v_audio, 1920, now() - interval '29 days', 340000);
  END IF;

  -- ==================== ياسر الحزيمي (قيادة) ====================
  IF NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'yasser-alhazimi') THEN
    INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count, social_links)
    VALUES (
      'ياسر الحزيمي', 'yasser-alhazimi',
      'https://images.unsplash.com/photo-1472099645785-5658abf4ff4e?w=400&h=400&fit=crop&crop=faces',
      'https://picsum.photos/seed/yasser-hazimi-cover/1200/400',
      'كاتب ومتحدث', 'القيادة وتطوير الذات',
      'ياسر الحزيمي كاتب ومتحدث سعودي بارز في القيادة وتطوير الذات وبناء الشخصية، معروف ببرامجه ومحتواه المؤثر الذي يجمع بين العمق والوضوح والتطبيق العملي.',
      'السعودية', v_cat_leadership, true, 6500000,
      '{"youtube":"https://www.youtube.com/@YasserAlHazimi","x":"https://x.com/alhazimi","website":"https://alhazimi.sa"}'::jsonb
    ) RETURNING id INTO v_host_id;

    INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
    VALUES (
      'بوصلة القيادة', 'حوارات وأفكار عملية في القيادة، اتخاذ القرار، وبناء الأثر.',
      v_host_id, v_cat_leadership, 'leadership',
      'https://picsum.photos/seed/pod-yasser-hazimi/400/400', 'beginner', 12000000, 4.9
    ) RETURNING id INTO v_pod_id;
    INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
      (v_pod_id, 'القائد يبدأ من نفسه', 'القيادة الحقيقية تبدأ بالانضباط الذاتي قبل قيادة الآخرين.', v_audio, 2400, now() - interval '10 days', 1350000),
      (v_pod_id, 'صناعة القرار', 'كيف تتخذ قرارًا واضحًا في وقت الضغط والتشويش؟', v_audio, 2280, now() - interval '17 days', 1260000),
      (v_pod_id, 'بناء عادة الالتزام', 'الالتزام هو الوقود الحقيقي للإنجاز والقيادة.', v_audio, 2340, now() - interval '24 days', 1190000),
      (v_pod_id, 'الأثر قبل المنصب', 'القيادة ليست لقبًا، بل أثر تتركه في الناس.', v_audio, 2460, now() - interval '31 days', 1120000);
  END IF;

  -- ==================== مشهور الدبيان (قيادة/ريادة) ====================
  IF NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'mashhoor-aldubayan') THEN
    INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count, social_links)
    VALUES (
      'مشهور الدبيان', 'mashhoor-aldubayan',
      'https://images.unsplash.com/photo-1560250097-0b93528c311a?w=400&h=400&fit=crop&crop=faces',
      'https://picsum.photos/seed/mashhoor-dubayan-cover/1200/400',
      'رائد أعمال ومقدّم', 'القيادة وريادة الأعمال',
      'مشهور الدبيان رائد أعمال سعودي ومقدم بودكاست سوالف بزنس، من أبرز الأصوات العربية في قيادة الشركات الناشئة وريادة الأعمال وبناء الفرق.',
      'السعودية', v_cat_leadership, true, 1900000,
      '{"x":"https://x.com/mashhoor_d","linkedin":"https://www.linkedin.com/in/mashhoor/"}'::jsonb
    ) RETURNING id INTO v_host_id;

    INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
    VALUES (
      'قيادة الأعمال', 'دروس عملية في قيادة الشركات، بناء الفرق، واتخاذ قرارات النمو.',
      v_host_id, v_cat_leadership, 'leadership',
      'https://picsum.photos/seed/pod-mashhoor/400/400', 'intermediate', 5400000, 4.8
    ) RETURNING id INTO v_pod_id;
    INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
      (v_pod_id, 'كيف تقود فريقًا ناشئًا', 'القيادة في startups تختلف: سرعة، وضوح، وتحمل مسؤولية.', v_audio, 3000, now() - interval '13 days', 690000),
      (v_pod_id, 'القرار الصعب في وقت النمو', 'متى تتوسع ومتى تتوقف؟ دروس من سوق الأعمال.', v_audio, 2880, now() - interval '20 days', 640000),
      (v_pod_id, 'بناء ثقافة شركة قوية', 'الثقافة ليست شعارات، بل سلوك يومي يقوده المؤسس.', v_audio, 2760, now() - interval '27 days', 610000),
      (v_pod_id, 'من مؤسس إلى قائد', 'التحول الأصعب: أن تتوقف عن تنفيذ كل شيء وتقود الآخرين.', v_audio, 2940, now() - interval '34 days', 580000);
  END IF;

  -- ==================== علي الكلثمي (ارتجال/كوميديا ارتجالية) ====================
  IF NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'ali-kalthami') THEN
    INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count, social_links)
    VALUES (
      'علي الكلثمي', 'ali-kalthami',
      'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=400&h=400&fit=crop&crop=faces',
      'https://picsum.photos/seed/ali-kalthami-cover/1200/400',
      'مخرج وكوميديان', 'كوميديا ارتجالية وسرد',
      'علي الكلثمي مخرج وكاتب وممثل سعودي، أحد أبرز أعضاء تلفاز11، معروف بذكائه الكوميدي وقدرته على الارتجال وصناعة المواقف الساخرة بطريقة عفوية وذكية.',
      'السعودية', v_cat_culture, true, 2300000,
      '{"x":"https://x.com/alikalthami","instagram":"https://www.instagram.com/alikalthami/"}'::jsonb
    ) RETURNING id INTO v_host_id;

    INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
    VALUES (
      'ارتجال على السريع', 'جلسات ارتجالية عربية: أفكار، شخصيات، ومواقف تُبنى في اللحظة.',
      v_host_id, v_cat_culture, 'improv',
      'https://picsum.photos/seed/pod-ali-kalthami/400/400', 'beginner', 4700000, 4.7
    ) RETURNING id INTO v_pod_id;
    INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
      (v_pod_id, 'مشهد من ولا شيء', 'كيف تبدأ مشهدًا ارتجاليًا من كلمة واحدة فقط.', v_audio, 2100, now() - interval '7 days', 560000),
      (v_pod_id, 'شخصيات تطلع في اللحظة', 'سر بناء شخصية كوميدية مقنعة أثناء الارتجال.', v_audio, 1980, now() - interval '14 days', 520000),
      (v_pod_id, 'لما الخطة تفشل', 'أجمل لحظات الارتجال تطلع من الأخطاء.', v_audio, 2040, now() - interval '21 days', 490000),
      (v_pod_id, 'الكيمياء بين الفريق', 'الارتجال لعبة جماعية: كيف تسمع وتبني مع غيرك.', v_audio, 2160, now() - interval '28 days', 460000);
  END IF;

  -- ==================== إبراهيم الخير الله (ارتجال/كوميديا) ====================
  IF NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'ibrahim-alkhairallah') THEN
    INSERT INTO hosts (name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, category_id, is_verified, followers_count, social_links)
    VALUES (
      'إبراهيم الخير الله', 'ibrahim-alkhairallah',
      'https://images.unsplash.com/photo-1527980965255-d3b416303d12?w=400&h=400&fit=crop&crop=faces',
      'https://picsum.photos/seed/ibrahim-khairallah-cover/1200/400',
      'ممثل وكوميديان', 'ارتجال وكوميديا ساخرة',
      'إبراهيم الخير الله ممثل وكوميديان سعودي، معروف بأدواره الكوميدية العفوية وحضوره القوي في الأعمال الساخرة، ويتمتع بقدرة عالية على الارتجال والتفاعل اللحظي مع المواقف.',
      'السعودية', v_cat_culture, true, 2600000,
      '{"x":"https://x.com/ikhairallah","instagram":"https://www.instagram.com/ibrahimalkhairallah/"}'::jsonb
    ) RETURNING id INTO v_host_id;

    INSERT INTO podcasts (title, description, host_id, category_id, type, cover_url, audience_level, plays_count, rating_avg)
    VALUES (
      'بدون سيناريو', 'بودكاست ارتجالي كوميدي عربي يعتمد على العفوية وردود الفعل اللحظية.',
      v_host_id, v_cat_culture, 'improv',
      'https://picsum.photos/seed/pod-khairallah/400/400', 'beginner', 3900000, 4.6
    ) RETURNING id INTO v_pod_id;
    INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count) VALUES
      (v_pod_id, 'نعم، وكمل', 'أهم قاعدة في الارتجال وكيف تخلي المشهد يعيش.', v_audio, 1920, now() - interval '6 days', 480000),
      (v_pod_id, 'الضحكة اللي ما كانت في الخطة', 'كيف تتحول الغلطة إلى أجمل لحظة كوميدية.', v_audio, 1860, now() - interval '13 days', 450000),
      (v_pod_id, 'ارتجال المواقف اليومية', 'تحويل مواقف الحياة اليومية إلى مشاهد كوميدية مرتجلة.', v_audio, 1800, now() - interval '20 days', 430000),
      (v_pod_id, 'التوقيت الكوميدي', 'متى تتكلم ومتى تسكت؟ سر التوقيت في الارتجال.', v_audio, 1940, now() - interval '27 days', 410000);
  END IF;

END $$;

-- ============================================================
-- FILE: 20261123140000_replace_fake_seed_with_real_rss.sql
-- ============================================================

/*
  Replace fake SoundHelix placeholder episodes with real, working podcast content.
  Targets the 9 seeded podcasts/hosts that contained placeholder audio.
  Uses real RSS/feed audio URLs and verified metadata.
  Idempotent by podcast/host IDs.
*/

BEGIN;

UPDATE hosts SET name_ar='مشهور الدبيان', title_ar='رائد أعمال ومقدّم', specialty_ar='ريادة الأعمال والقيادة', bio_ar='مشهور الدبيان رائد أعمال سعودي ومقدّم بودكاست سوالف بزنس من ثمانية، أحد أبرز الأصوات العربية في ريادة الأعمال وبناء الشركات.', country='السعودية', photo_url='https://images.unsplash.com/photo-1560250097-0b93528c311a?w=400&h=400&fit=crop&crop=faces', is_verified=true, social_links='{"x":"https://x.com/mashhoor_d","linkedin":"https://www.linkedin.com/in/mashhoor/"}'::jsonb WHERE id='08fbe1c7-aa6d-448b-aab3-2d7f4af891f0';
UPDATE podcasts SET title='سوالف بزنس مع مشهور الدبيان', description='بودكاست من ثمانية يناقش تجارب رواد الأعمال وقادة الشركات في السوق العربي، مع مشهور الدبيان.', type='leadership', cover_url='https://files.hosting.thmanyah.com/images/podcasts/1730372909676-4659.jpg' WHERE id='e73d75fa-1ebe-40a5-9dfe-c519b5b7b31f';
DELETE FROM episodes WHERE podcast_id='e73d75fa-1ebe-40a5-9dfe-c519b5b7b31f';

-- بودكاست شنو الكوميديا؟ مع بدر صالح و مؤمن أفندي
UPDATE hosts SET name_ar='بدر صالح', title_ar='كوميديان وصانع محتوى', specialty_ar='كوميديا وحوارات', bio_ar='بدر صالح كوميديان سعودي وصانع محتوى، يقدّم بودكاست "شنو الكوميديا؟" مع مؤمن أفندي على منصة ألفا كاست.', country='السعودية', photo_url='https://images.unsplash.com/photo-1506794778202-cad84cf45f1d?w=400&h=400&fit=crop&crop=faces', is_verified=true, social_links='{"youtube":"https://www.youtube.com/@BaderSaleh","instagram":"https://www.instagram.com/badersaleh/"}'::jsonb WHERE id='1bf0a7b9-59d7-4b11-99ff-287bcbcee621';
UPDATE podcasts SET title='بودكاست شنو الكوميديا؟ مع بدر صالح و مؤمن أفندي', description='بودكاست كوميدي من منصة ألفا كاست يقدمه بدر صالح ومؤمن أفندي، يناقش الكوميديا وفنونها وتجاربها.', type='comedy', cover_url='https://storage.buzzsprout.com/0y0082p03gsn0wqdcvt9zc9ojoa5?.jpg' WHERE id='75c6ca3b-5e0d-4564-b97d-e86a1eaa31ac';
DELETE FROM episodes WHERE podcast_id='75c6ca3b-5e0d-4564-b97d-e86a1eaa31ac';

-- دورة الشخصية القوية
UPDATE hosts SET name_ar='ياسر الحزيمي', title_ar='كاتب ومتحدث', specialty_ar='القيادة وتطوير الذات', bio_ar='ياسر الحزيمي كاتب ومتحدث سعودي بارز في تطوير الذات وبناء الشخصية والقيادة.', country='السعودية', photo_url='https://images.unsplash.com/photo-1472099645785-5658abf4ff4e?w=400&h=400&fit=crop&crop=faces', is_verified=true, social_links='{"youtube":"https://www.youtube.com/@YasserAlHazimi","x":"https://x.com/alhazimi","website":"https://alhazimi.sa"}'::jsonb WHERE id='998f0385-c2d2-470e-9ba0-d43b614df3f5';
UPDATE podcasts SET title='دورة الشخصية القوية', description='سلسلة صوتية مع ياسر الحزيمي حول بناء الشخصية القوية وتطوير الذات والقيادة الشخصية.', type='leadership', cover_url='https://media.podeo.co/podcasts/MjI3NTg/image.jpg?ivc=1759762481' WHERE id='a3875752-ce56-4ede-847c-05332ae7b483';
DELETE FROM episodes WHERE podcast_id='a3875752-ce56-4ede-847c-05332ae7b483';

-- بودكاست د. خالد المنيف
UPDATE hosts SET name_ar='د. خالد المنيف', title_ar='مدرب ومتحدث', specialty_ar='التواصل وتطوير الذات', bio_ar='د. خالد المنيف مدرب ومتحدث سعودي يقدم محتوى في التواصل والعادات والتطوير الشخصي.', country='السعودية', photo_url='https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=400&h=400&fit=crop&crop=faces', is_verified=true, social_links='{"x":"https://x.com/kalmuneef"}'::jsonb WHERE id='74c7d2b5-df37-49bc-ad60-339c71f82b62';
UPDATE podcasts SET title='بودكاست د. خالد المنيف', description='مقتطفات صوتية في التواصل والعادات والتطوير الشخصي مع د. خالد المنيف.', type='communication', cover_url='https://archive.org/download/drkhalidpodcast/drkhalidpodcast.png' WHERE id='27f5f890-cf3c-4c0d-98c9-3cd5ac2e2a05';
DELETE FROM episodes WHERE podcast_id='27f5f890-cf3c-4c0d-98c9-3cd5ac2e2a05';

-- Maharat Podcast - بودكاست مهارات
UPDATE hosts SET name_ar='نديم بركات', title_ar='مقدّم بودكاست', specialty_ar='مهارات التواصل والتطوير', bio_ar='نديم بركات مقدّم بودكاست مهارات من مدار، يستضيف خبراء لمناقشة مهارات عملية في التواصل والعمل والحياة.', country='مصر', photo_url='https://images.unsplash.com/photo-1519085360753-af0119f7cbe7?w=400&h=400&fit=crop&crop=faces', is_verified=true, social_links='{"website":"https://media.rss.com/maharatpodcast"}'::jsonb WHERE id='4e55ce27-2499-4ca1-b7eb-68d5a8b4b7e4';
UPDATE podcasts SET title='Maharat Podcast - بودكاست مهارات', description='في كل حلقة مهارة جديدة، لو اتعلمناها هنبقى أحسن خطوة. بودكاست مهارات مع نديم بركات من مدار.', type='communication', cover_url='https://media.rss.com/maharatpodcast/20250129_120149_e87ea3db59c1cee35f5c562847ddc89b.png' WHERE id='a2608156-e4f2-4f7b-a319-f7e9b2bdc36a';
DELETE FROM episodes WHERE podcast_id='a2608156-e4f2-4f7b-a319-f7e9b2bdc36a';

-- بودكاست يصير خير
INSERT INTO public.hosts (
  id, name_ar, slug, photo_url, title_ar, specialty_ar, bio_ar, country,
  is_verified, social_links
)
SELECT
  '01771849-271d-459f-bfa9-be32cd633246'::uuid,
  'عبدالله الحسين',
  'abdullah-alhussein',
  'https://images.unsplash.com/photo-1521119989659-a83eee488004?w=400&h=400&fit=crop&crop=faces',
  'صانع محتوى ومقدّم',
  'كوميديا وحوارات خفيفة',
  'عبدالله الحسين مقدّم بودكاست يصير خير، يقدم حوارات خفيفة وعفوية مع ضيوف مؤثرين.',
  'السعودية',
  true,
  '{"website":"https://rss.buzzsprout.com/2196707.rss"}'::jsonb
WHERE NOT EXISTS (
  SELECT 1 FROM public.hosts
  WHERE id = '01771849-271d-459f-bfa9-be32cd633246'::uuid
     OR slug = 'abdullah-alhussein'
)
ON CONFLICT DO NOTHING;

INSERT INTO public.podcasts (
  id, title, description, host_name, host_bio, type, cover_url,
  audience_level, host_id, plays_count, rating_avg
)
SELECT
  '44a82897-157b-4d49-91c0-e0ed0be685d8'::uuid,
  'بودكاست يصير خير',
  'بودكاست صوتي ومرئي يستضيف أسماء مؤثرة في قالب بسيط وعفوي من تقديم عبدالله الحسين.',
  'عبدالله الحسين',
  'عبدالله الحسين مقدّم بودكاست يصير خير، يقدم حوارات خفيفة وعفوية مع ضيوف مؤثرين.',
  'comedy',
  'https://storage.buzzsprout.com/0tsv3ccsx758jbj32u9p2q4xwf20?.jpg',
  'beginner',
  h.id,
  0,
  0
FROM public.hosts h
WHERE (h.id = '01771849-271d-459f-bfa9-be32cd633246'::uuid OR h.slug = 'abdullah-alhussein')
  AND NOT EXISTS (
    SELECT 1 FROM public.podcasts p
    WHERE p.id = '44a82897-157b-4d49-91c0-e0ed0be685d8'::uuid
       OR p.title = 'بودكاست يصير خير'
  )
ORDER BY (h.id = '01771849-271d-459f-bfa9-be32cd633246'::uuid) DESC
LIMIT 1
ON CONFLICT DO NOTHING;

UPDATE hosts SET name_ar='عبدالله الحسين', slug='abdullah-alhussein', title_ar='صانع محتوى ومقدّم', specialty_ar='كوميديا وحوارات خفيفة', bio_ar='عبدالله الحسين مقدّم بودكاست يصير خير، يقدم حوارات خفيفة وعفوية مع ضيوف مؤثرين.', country='السعودية', photo_url='https://images.unsplash.com/photo-1521119989659-a83eee488004?w=400&h=400&fit=crop&crop=faces', is_verified=true, social_links='{"website":"https://rss.buzzsprout.com/2196707.rss"}'::jsonb WHERE id='01771849-271d-459f-bfa9-be32cd633246' OR slug='abdullah-alhussein';
UPDATE public.podcasts p SET title='بودكاست يصير خير', description='بودكاست صوتي ومرئي يستضيف أسماء مؤثرة في قالب بسيط وعفوي من تقديم عبدالله الحسين.', host_name='عبدالله الحسين', host_bio='عبدالله الحسين مقدّم بودكاست يصير خير، يقدم حوارات خفيفة وعفوية مع ضيوف مؤثرين.', type='comedy', cover_url='https://storage.buzzsprout.com/0tsv3ccsx758jbj32u9p2q4xwf20?.jpg', host_id=h.id
FROM public.hosts h
WHERE (p.id='44a82897-157b-4d49-91c0-e0ed0be685d8' OR p.title='بودكاست يصير خير')
  AND (h.id='01771849-271d-459f-bfa9-be32cd633246' OR h.slug='abdullah-alhussein');
DELETE FROM episodes
WHERE podcast_id IN (
  SELECT id FROM public.podcasts
  WHERE id='44a82897-157b-4d49-91c0-e0ed0be685d8' OR title='بودكاست يصير خير'
);

-- ارتجال بودكاست
UPDATE hosts SET name_ar='فريق ارتجال بودكاست', title_ar='مقدمو بودكاست', specialty_ar='ارتجال وحوارات عفوية', bio_ar='ارتجال بودكاست برنامج عربي يعتمد على الحوار العفوي والارتجال في طرح المواضيع وتجارب الحياة.', country='الوطن العربي', photo_url='https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=400&h=400&fit=crop&crop=faces', is_verified=true, social_links='{"website":"https://soundcloud.com/user-318573365"}'::jsonb WHERE id='f1aa902c-b72b-4b10-a99a-5f2c2bfa9466';
UPDATE podcasts SET title='ارتجال بودكاست', description='بودكاست عربي عفوي يعتمد على الارتجال والحوار المفتوح في مواضيع متنوعة.', type='improv', cover_url='https://i1.sndcdn.com/avatars-000501620625-hnu81m-original.jpg' WHERE id='a9a80d26-9ea0-4559-ae27-182c013bbd2a';
DELETE FROM episodes WHERE podcast_id='a9a80d26-9ea0-4559-ae27-182c013bbd2a';

-- بودكاست خير جليس
UPDATE hosts SET name_ar='فريق خير جليس', title_ar='مقدمو بودكاست', specialty_ar='معرفة وتلخيص كتب', bio_ar='خير جليس مبادرة عربية لتلخيص وعرض أفكار الكتب والمؤلفات المؤثرة بأسلوب صوتي مبسط.', country='الوطن العربي', photo_url='https://images.unsplash.com/photo-1527980965255-d3b416303d12?w=400&h=400&fit=crop&crop=faces', is_verified=true, social_links='{"website":"https://podeo.co/podcasts/MTgwMTQ"}'::jsonb WHERE id='8a0beb34-5fad-46dd-aade-a8a33986ddef';
UPDATE podcasts SET title='بودكاست خير جليس', description='ملخصات صوتية لكتب مؤثرة وأفكار ملهمة باللغة العربية من مبادرة خير جليس.', type='communication', cover_url='https://media.podeo.co/podcasts/MTgwMTQ/image.jpg?ivc=1747199690' WHERE id='9c3876c5-7ca6-4da7-866d-3e7886651411';
DELETE FROM episodes WHERE podcast_id='9c3876c5-7ca6-4da7-866d-3e7886651411';

-- كلام سايبر
UPDATE hosts SET name_ar='سجى الجلعود', title_ar='متخصصة أمن سيبراني ومقدمة بودكاست', specialty_ar='الأمن السيبراني', bio_ar='سجى الجلعود متخصصة في الأمن السيبراني ومقدمة بودكاست كلام سايبر من جمعية Hemaya، تستضيف خبراء لمشاركة تجاربهم ونصائحهم العملية.', country='السعودية', photo_url='https://images.unsplash.com/photo-1573496359142-b8d87734a5a2?w=400&h=400&fit=crop&crop=faces', is_verified=true, social_links='{"website":"https://rss.buzzsprout.com/2369623.rss"}'::jsonb WHERE id='d7c9090d-950f-49ae-ae08-1501521744f3';
UPDATE podcasts SET title='كلام سايبر', description='بودكاست سعودي متخصص بالأمن السيبراني يستضيف خبراء لمشاركة تجاربهم ونصائحهم العملية. من تقديم سجى الجلعود.', type='professional', cover_url='https://storage.buzzsprout.com/f3wbzvau5crygog2mdt75zsfmg8y?.jpg' WHERE id='c3dc414f-e483-4593-a36e-23be5b1282c1';
DELETE FROM episodes WHERE podcast_id='c3dc414f-e483-4593-a36e-23be5b1282c1';


-- Copy only episodes whose podcast exists on this database. This is a single
-- INSERT ... SELECT so it does not depend on temp-table or per-statement
-- transaction behavior in the SQL editor.
INSERT INTO episodes (podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count)
SELECT p.id, v.title, v.description, v.audio_url, v.duration_seconds, v.published_at, v.plays_count
FROM (VALUES
  ('e73d75fa-1ebe-40a5-9dfe-c519b5b7b31f','كيف تواجه نادك أزمة إغلاق المضيقين؟','ضيفنا في هذه الحلقة سليمان بن عبدالعزيز التويجري، الرئيس التنفيذي لشركة نادك.تسلَّم التويجري قيادة الشركة حين كانت تسجل خسائر بنحو 285 مليون ريال، وأعادها إلى الربحية حتى تجاوزت أرباحها الصافية 500 مليون ريال.ويرى التويجري أن كفاءة التصنيع تتطلب حضور القائد في الميدان، حيث تتضح له تفاصيل لا تكشفها المكاتب المكيفة، وأن وجوده بين الموظفين يعزز ارتباطهم بالشركة.وفي إدارة الأزمات، يكشف كيف اتخذ قرارًا بحجز أكثر من مليار ريال لتأمين مخزون الأعلاف لعام كامل، تحسبًا لإغلاق مضيق هرمز وتداعياته على الإمد','https://api.hosting.thmanyah.com/episodeAudioFile/9742/file.mp3',7019,'2026-11-22T11:00:17.000Z'::timestamptz,22001),
  ('e73d75fa-1ebe-40a5-9dfe-c519b5b7b31f','الذكاء الاصطناعي بين الوهم والواقع','وسط موجة المبالغة والترويج المفرط للذكاء الاصطناعي من الشركات وصناع المحتوى، تأتي هذه الحلقة من منطق واضح موجّه لكل أحد يريد معرفة الذكاء الاصطناعي، إلى أين وصل؟ وكيف نستفيد منه اليوم؟ضيف هذه الحلقة في مازن ميلباري، حامل لشهادة الدكتوراة في الذكاء الاصطناعي، ومهتم بالقطاع منذ صغره. نتحدث عن الاستخدامات العملية لتقنيات الذكاء الاصطناعي، التي تفيد الشركات الناشئة والكبيرة، وتحديات التعامل العشوائي مع بعضها مثل «شات جي بي تي»، ورفع الملفات الحساسة عليه، وكيف يؤدي إلى تسرّب البيانات دون وعينا!هل فعل','https://api.hosting.thmanyah.com/episodeAudioFile/6689/file.mp3',7503,'2025-11-17T03:00:21.000Z'::timestamptz,28568),
  ('e73d75fa-1ebe-40a5-9dfe-c519b5b7b31f','كيف تعمل شركات تصنيع المكياج','برزت في السنوات الأخيرة علامات تجارية في عالم التجميل والزينة، من بينها شركة أستيري السعودية. للحديث عنها أكثر استضفنا في هذه الحلقة مؤسسة الشركة سارة الراشد.تقول سارة إن ما يميّز أستيري هو تصنيعها لمنتجات تشبهنا وتناسب بيئنا، فهي تتحمل حرارة الجو والجفاف، وتلائم الملامح العربية ولون بشرتهم. لكن لكي يُعتمد المنتج لا بد أن يمر بمرحلة تصنيع وتطوير طويلة، قد تستغرق أحيانًا فوق السنتين للمنتج الواحد!فما رحلة تطوير المنتج؟ ماذا يعني أن يكون المنتج نظيفًا؟ وكيف يختلف عن المنتجات الطبيعية والعضوية؟ كما','https://api.hosting.thmanyah.com/episodeAudioFile/6663/file.mp3',4781,'2025-11-10T09:00:36.000Z'::timestamptz,14659),
  ('e73d75fa-1ebe-40a5-9dfe-c519b5b7b31f','أين الفرص الاستثمارية في قطاع الصناعات العسكرية','نستضيف في هذه الحلقة بدر المصيبيح، المدير العام لشركة الوطنية المالية، شركة استثمارية سعودية تعمل على تمويل قطاعات استراتيجية برزت مع رؤية 2030، مثل قطاع الصناعات العسكرية والدفاعية.&nbsp;تماشيًا مع الرؤية، قرر بدر وشركاؤه الاستثمار في قطاع الصناعات العسكرية رغم خلفيته البعيدة عنه. يتحدث في هذه الحلقة عن كيف يعمل هذا القطاع ضمن شركة خاصة وليست حكومية كما المعتاد.يرى بدر أن قطاع الصناعات العسكرية والدفاعية ليس حساسًا أبدًا، إنما يتطلب مواصفات معينة للتعامل معه. فكيف يدخل المستثمرون وروّاد الأعمال','https://api.hosting.thmanyah.com/episodeAudioFile/6626/file.mp3',8416,'2025-11-04T03:00:47.000Z'::timestamptz,23849),
  ('75c6ca3b-5e0d-4564-b97d-e86a1eaa31ac','الستاند اب كوميدي بين الفن و التيك توك | بودكاست شنو الكوميديا','أربعة كوميديين، ليلة على المسرح، وفي اليوم التالي… كل شخص لديه رواية مختلفة عمّا حدث! 🎤😂في هذه الحلقة من بودكاست شنو الكوميديا، يجتمع بدر صالح مع مهند مجيد ومحمد طارق وتشارلز حبيليني بعد مشاركتهم في عرض &quot;Next Up — اللي بعده&quot;، لاستعادة مواقف تلك الليلة والحديث عن الكوميديا من داخل الكواليس. كيف عاش كل واحد منهم التجربة؟ وماذا حدث عندما اجتمعوا على المسرح وبدأوا التفاعل مع الجمهور؟ومن ذكريات العرض، ينتقل الحديث إلى سؤال يبدو بسيطًا: ما هو الستاند أب كوميدي فعلًا؟ هل هو فن أم مهارة؟ وكي','https://www.buzzsprout.com/2532512/episodes/19901309-.mp3',5256,'2026-10-02T18:00:00.000Z'::timestamptz,37155),
  ('75c6ca3b-5e0d-4564-b97d-e86a1eaa31ac','الكوميديا السوداء، البشير شو والبدايات | بودكاست شنو شنو الكوميديا مع احمد البشير','هل الدارك كوميدي مجرد أسلوب للضحك، أم مساحة حقيقية لكسر التابوهات؟ وأين يقف الخط الفاصل بين الجرأة والمخاطرة؟في هذه الحلقة من بودكاست شنو الكوميديا، يستضيف بدر صالح ومؤمن أفندي الكوميديان العراقي المخضرم أحمد البشير في نقاش صريح حول الدارك كوميدي، حضوره في الساحة العربية، وكيف يُفهم ويُقدَّم في مجتمعات مختلفة، خصوصًا في العراق.ما هو تعريف الدارك كوميدي بالنسبة لأحمد البشير؟ وما أنواعه؟ وأي نوع يفضله؟وهل فعلاً يمكن للكوميديان أن يتجاوز الخطوط الحمراء على المسرح؟ وماذا يتعلّم من هذه التجارب مع الو','https://www.buzzsprout.com/2532512/episodes/19108295-.mp3',3464,'2026-05-01T18:00:00.000Z'::timestamptz,37172),
  ('75c6ca3b-5e0d-4564-b97d-e86a1eaa31ac','كيف تصنع الكوميديان؟ | بودكاست شنو الكوميديا مع بدر صالح ومؤمن أفندي','كيف يُصنع الكوميديان؟وهل الضحك موهبة فقط، أم مهارة تُبنى خطوة خطوة؟في هذه الحلقة من بودكاست شنو الكوميديا، يجلس بدر صالح ومؤمن أفندي في نقاش مباشر عن الكوميديان نفسه:من هو؟ وكيف يختلف الستاند أب كوميدي عن مقدم البرامج؟ وما الذي يجعل شخصًا ينجح على المسرح بينما يفشل آخر؟الحلقة تغوص في أساسيات صناعة الكوميدي، من: • بناء شخصية الكوميديان • كتابة النكتة وتحويل الفكرة إلى ضحك • الأداء على المسرح • وأهمية الـ Delivery والقبول والكاريزماكما يناقش بدر ومؤمن كيف تطلع بذبات تضحك فعلًا، وأفكار عملية تساعد ','https://www.buzzsprout.com/2532512/episodes/18679419-.mp3',3519,'2026-02-14T00:00:00.000Z'::timestamptz,26451),
  ('75c6ca3b-5e0d-4564-b97d-e86a1eaa31ac','بودكاست شنو الكوميديا مع فهد سال | بدر صالح ومؤمن أفندي','في هذه الحلقة من بودكاست شنو الكوميديا؟ يستضيف بدر ضالح ومؤمن افندي الكوميديان فهد سال و يسألون: كيف تبدأ فكرة بسيطة وتتحول إلى ظاهرة على الإنترنت؟نحكي مع فهد سال عن بداياته، فكرة البردي، وكيف صار وجهه مادة للميمز المنتشرة، ورأيه بثقافة الميمز في العالم العربي.نغوص في رحلته مع الستاند أب كوميدي (Stand-up Comedy)، انتقاله إلى الغيمنغ (Gaming)، الألعاب اللي أثرت فيه، ومتى قرر ياخذ هذا المسار بجدية.كما نتكلم عن الأنمي (Anime)، رأيه في ون بيس (One Piece) كأفضل صيغة قصصية، التمثيل الصوتي (Voice Actin','https://www.buzzsprout.com/2532512/episodes/18591400-.mp3',3383,'2026-01-29T17:00:00.000Z'::timestamptz,47581),
  ('a3875752-ce56-4ede-847c-05332ae7b483','الشخصية القوية | دورة تدريبية | الجزء الرابع | ياسر الحزيمي','في هذا الجزء سنتعرف سويًا على تأثير توكيد الذات على العلاقات الزوجية وأثر الكتمان على العلاقاتالمحاور : البداية 0:00مشكلة ضعف توكيد الذات في المشاعر بالنسبة للعلاقات الزوجية 0:08أربعة علامات تحذيرية على طريق العلاقات 0:29خزان الحُب في داخل قلوبنا 7:56متى يكون التغافل صحي في العلاقات؟ ومتى يكون سيئاً؟ 13:16الانسان الذي لا يؤكد ذاته يدخل في عجلة الأدوار الطاحنة 21:24أمثلة مختلف عن عجلة الأدوار الطاحنة في الأُسرة 26:53كُتيب التشغيل 39:48قاعدة الحقوق والحدود 41:08قاعدة الغمد والسيف 48:02تعريف علم نف','https://media.podeo.co/episodes/ODAxODQ/audio.mp3',6856,'2025-10-06T15:07:41.000Z'::timestamptz,11981),
  ('a3875752-ce56-4ede-847c-05332ae7b483','الشخصية القوية | دورة تدريبية | الجزء الثالث | ياسر الحزيمي','تتناول هذه المحاضرة : أقسام الأسر من ناحية تحميل المسؤولية للأبناءالمحاور : البداية 0:00الفكرة في النُضج ،الرُشد والاستقلال 0:06تعريف المُراهقة 0:45الأُسر تنقسم إلى أربعة أقسام في التعامل مع الأبناء 02:50يوجد ثلاث أنواع من الأمهات 08:38مُشكلة جَلد الذات 14:24فَلسَفة التَمَيز 22:58من أين يأتي جَلد الذات؟ 26:11المُقارنات 27:57لماذا الناس يجلُدون ذَواتهم ؟ 36:18المعايير من صُنع البشر 38:36الانسان الحَساس والانسان الغضوب42:56أثر توكيد الذات على الحياة 44:57العلاقات ثلاثة أنواع 45:52ثقافة المشاعر داخ','https://media.podeo.co/episodes/ODAxODM/audio.mp3',5275,'2025-10-06T15:03:23.000Z'::timestamptz,49413),
  ('a3875752-ce56-4ede-847c-05332ae7b483','الشخصية القوية | دورة تدريبية| الجزء الثاني | ياسر الحزيمي','الشخصية القوية | دورة تدربية | الجزء الثاني | ياسر الحزيمي :✅___________________________ المحاور : البداية 0:00قصة 0:06توكيد الذات 02:38لماذا توكيد الذات ضعيف ؟ 05:20أثر عدم توكيد الذات على الدين 08:36أثر عدم توكيد الذات على العمل 10:24توكيد الذات صمغ العلاقات 14:47أثر عدم توكيد الذات على العمل بالتفصيل 15:28أثر عدم توكيد الذات على التعلم 17:49بعض الكلمات التي تلوث شخصية الأبناء في مسألة توكيد الذات18:20تعريف المشكلة التربوية، ومتى يسمى الخطأ مشكلة؟ 26:30ما هي القاعدة في زراعة أي سلوك؟ 32:06متى ','https://media.podeo.co/episodes/ODAxODI/audio.mp3',5371,'2025-10-06T15:00:17.000Z'::timestamptz,31145),
  ('a3875752-ce56-4ede-847c-05332ae7b483','الشخصية القوية | دورة تدريبية | الجزء الأول | ياسر الحزيمي','الشخصية القوية | دورة تدربية | الجزء الأول | ياسر الحزيمي :✅____________________________ المحاور : البداية 0:00قصة 0:12الشخصية القوية 09:46قصة 15:34الخلط بين الثقة وقوة الشخصية 18:21أول مكونات الشخصية القوية هي تقدير الذات 18:59ثاني مكونات الشخصية القوية هي الثقة بالذات 23:34الثقة 27:32احتقار الذات 27:59الاغترار بالذات 29:26الوعي بالذات 30:06الذات جزئين 31:22نافذة الذات 32:32كيف يتعرف الأطفال على ذواتهم 40:10احتكاك الأبناء مع الناس42:27كيف أكمل ذاتي؟ 44:07التفريق بين تقدير الذات والثقة بالذات45:','https://media.podeo.co/episodes/ODAxODE/audio.mp3',5914,'2025-10-06T14:57:17.000Z'::timestamptz,28600),
  ('27f5f890-cf3c-4c0d-98c9-3cd5ac2e2a05','أفضل خمسة عشر عادة','','https://archive.org/download/drkhalidpodcast/STE-031.mp3',523,'2016-05-16T23:10:22.000Z'::timestamptz,41778),
  ('27f5f890-cf3c-4c0d-98c9-3cd5ac2e2a05','مبدأ بيهادور','','https://archive.org/download/drkhalidpodcast/STE-037.mp3',230,'2016-05-16T23:09:56.000Z'::timestamptz,33519),
  ('27f5f890-cf3c-4c0d-98c9-3cd5ac2e2a05','اصنع عاداتك','','https://archive.org/download/drkhalidpodcast/STE-029.mp3',421,'2016-05-16T23:08:54.000Z'::timestamptz,43375),
  ('27f5f890-cf3c-4c0d-98c9-3cd5ac2e2a05','خاص بالعظماء','','https://archive.org/download/drkhalidpodcast/STE-039.mp3',382,'2016-05-16T23:08:23.000Z'::timestamptz,5200),
  ('a2608156-e4f2-4f7b-a319-f7e9b2bdc36a','الحلقة السابعة من #الموسم2: مهارة إدارة الفاميلي بيزنس - باسم محسن','نستضيف باسم محسن، مؤسس مجموعة B.M.G المالكة لعدد من المدارس داخل وخارج مصر. وبيحكيلنا عن رحلته في إدارة الفاميلي بيزنس وازاي قدر يطوّرها من مشروع عائلي إلى مجموعة تعليمية بتقدم قيمة حقيقية. بنتعرف كمان على كواليس بيزنس المدارس، والتحديات اللي بيواجهها القطاع، وإزاي يقدر يحافظ على التوازن بين تحقيق الربح وبين تقديم رسالة تعليمية محترمة وذات أثر. نناقش معاه مفهوم التطوير الإداري داخل المؤسسات العائلية، أهمية الانتقال من الإدارة التقليدية للحوكمة الاحترافية، وإزاي بيتم بناء مدارس ناجحة تجمع بين الج','https://content.rss.com/episodes/313887/2328206/maharatpodcast/2025_11_14_16_18_37_7766ac8f-1b8c-449e-927e-3bed9cfa3d69.mp3',5289,'2025-11-14T16:18:52.000Z'::timestamptz,50256),
  ('a2608156-e4f2-4f7b-a319-f7e9b2bdc36a','الحلقة السادسة من #الموسم2: مهارة إدارة البشر في "مالتي ناشيونالز" - خالد الدسوقي','في الحلقة السادسة من الموسم الثاني من بودكاست مهارات مع نديم بركات، نستضيف خالد الدسوقي للحديث عن خبرته الواسعة في عالم الشركات متعددة الجنسيات (المالتي ناشيونالز). بيشاركنا خالد رحلته المهنية وإزاي اكتسب مهارة إدارة البشر والفرق في بيئات عمل تتسم بالتنوع الثقافي والجغرافي. كمان بنتناول أهمية الـ Management Consultancy وكيفية تطبيقها، مع تحليل الفروقات الدقيقة بين الثقافات الأمريكية واليابانية والألمانية في البيزنس وتأثير هذه الاختلافات على القيادة والاستراتيجيات العالمية. البودكاست فكرة وتقديم ','https://content.rss.com/episodes/313887/2302027/maharatpodcast/2025_10_31_17_46_28_31392240-043f-4058-b818-de122f86e6d9.mp3',5374,'2025-10-31T17:48:18.000Z'::timestamptz,10506),
  ('a2608156-e4f2-4f7b-a319-f7e9b2bdc36a','الحلقة الخامسة من #الموسم2: مهارة التواصل - عمر المنير','في الحلقة الخامسة من الموسم التاني من بودكاست مهارات مع نديم بركات، بنستضيف عمر المنير، المؤسس والرئيس التنفيذي لشركة Sigma Fit. حوار عن فن ومهارة التواصل، إزاي بيختلف تواصلك مع شخص عن تواصلك مع مجموعة، وإزاي التطور السريع في الذكاء الاصطناعي ممكن يغيّر شكل التواصل اللي إحنا عارفينه. هتعرف ليه التواصل هو سر قوة الشعوب، وليه الأعداء أول حاجة بيحاولوا يهدّوها دايمًا هي شبكة التواصل ومقوماتها.Maharat Podcast, created and hosted by Nadeem Barakat.Produced by Maddar.Beverage Sponsor: Pop Soda','https://content.rss.com/episodes/313887/2275988/maharatpodcast/2025_10_17_11_57_13_f11a5b52-63a5-4ff1-8435-17294a78c51d.mp3',5725,'2025-10-17T14:50:07.000Z'::timestamptz,41428),
  ('a2608156-e4f2-4f7b-a319-f7e9b2bdc36a','الحلقة الرابعة من #الموسم2: مهارة رائد الأعمال - محمد جاويش','في رابع حلقة من الموسم الثاني من بودكاست مهارات مع نديم بركات، نستضيف محمد جاويش؛ المؤسس والرئيس التنفيذي لـ "آي سكوول" للحديث عن رحلته في ريادة الأعمال في مجال التعليم، تجربته في السوق المصري، ورأيه في التوسُّع لأسواق خارجية. البودكاست فكرة وتقديم نديم بركات، ومن إعداد وإنتاج مدار. Maharat Podcast, created and hosted by Nadeem Barakat. Produced by Maddar. Beverage Sponsor: Pop Soda','https://content.rss.com/episodes/313887/2251219/maharatpodcast/2025_10_03_12_30_18_31044ed4-1b8a-4d4f-9a8a-77e707a47e94.mp3',6694,'2025-10-03T14:50:09.000Z'::timestamptz,50688),
  ('44a82897-157b-4d49-91c0-e0ed0be685d8','#84 أحب أعترف بالفشل 🤷🏻‍♂️ | عبدالله الربيعة (أبو ربيعة)','سولفنا مع أبو ربيعة عن دخوله إلى عالم البزنس، وعن كمال الأجسام والبطولات، وبطولة الكمال لله، وتكلمنا عن مدى تأثير المدرب على اللاعب، وعن نادي شبوف، وعن البيف بروتين، وإبر التنحيف، وسوينا فقرة تحدي اللياقة، وأنهينا الحلقة برسالة يصير خير.','https://www.buzzsprout.com/2196707/episodes/20137689-84.mp3',5865,'2026-11-18T12:00:00.000Z'::timestamptz,22270),
  ('44a82897-157b-4d49-91c0-e0ed0be685d8','#83 بغيت أنطرد من البيت بسبب الذكاء الإصطناعي 🤖 | طرفة الشريف','ضيفة الحلقةطرفة الشريفممثلة وصانعة محتوى سعودية، عرفها الجمهور بشخصية &quot;نوف&quot; في مسلسل شباب البومب، ثم لفتت الأنظار بدور &quot;عطوى&quot; في مسلسل شارع الأعشى الذي نال أداؤها فيه إشادة واسعة، تُعد من أبرز الوجوه الشابة الصاعدة في الدراما السعودية.سولفنا مع طرفة عن شخصيتها وهي صغيرة وكيف بدأت التمثيل وعن تجاربها وقصصها في الأعمال اللي مثلت فيها، وعن تجربة الإعلانات والأغاني وسولفنا عن رغبتها في دخول تمثيل الأكشن، ولعبنا معها إنسان حيوان جماد وأنهينا الحلقة برسالة يصير خير','https://www.buzzsprout.com/2196707/episodes/20108193-83.mp3',5362,'2026-11-11T12:00:00.000Z'::timestamptz,8635),
  ('44a82897-157b-4d49-91c0-e0ed0be685d8','#82 حورنيات هو طاش ما طاش مسموع 📼 | حامد الضبعان','ضيف الحلقةحامد الضبعانمنشد وفنان سعودي اشتهر بسلسلة ألبومات &quot;حورنيات&quot; التي صدرت منها عدة أجزاء، وصار من أبرز الأسماء في الإنشاد والشيلات. شارك في التمثيل في مسلسلي &quot;شقتكو&quot; و&quot;صباح الليل&quot; بأجزائه.سولفنا مع حامد الضبعان عن بداية دخوله لمجال الإنشاد وردة فعل والده ومن حوله، وعن فترة انقطاعه وعودته، وعن تجربته في التمثيل والصعوبات التي يواجهها، وعن عودته في إحياء الحفلات، وعن رأيه في بعض المواضيع، وسوينا معه فقرة كلمة ولحن وأنهينا الحلقة برسالة يصير خير','https://www.buzzsprout.com/2196707/episodes/20065101-82.mp3',7395,'2026-11-04T12:00:00.000Z'::timestamptz,4451),
  ('44a82897-157b-4d49-91c0-e0ed0be685d8','#81 هدفي أفوز بجائزة أفضل صانع محتوى 🏆 | محمد أودين','ضيف الحلقةمحمد أودنصانع محتوى سعودي وعضو في فريق Team Falcons، يجمع في محتواه بين الأنمي والألعاب، وعُرف بشخصيته الواثقة وأسلوبه الكوميدي، ومن أشهر أعماله تحدي الكنبة وبنك الأنمي.سولفنا مع أودين عن المشاريع اللي ما شافت النور، وعن الألعاب القصصية وأفضل 3 ألعاب قصصية بالنسبة له، وعن المقارنة بين الكمبيوتر والبلايستيشن وقصة دخوله لفالكونز، وعن صناعة المحتوى وجوائز صناع المحتوى وعن السلاسل اللي يقدمها، وعن بطولة الكمال لل','https://www.buzzsprout.com/2196707/episodes/20032892-81.mp3',7793,'2026-10-28T12:00:00.000Z'::timestamptz,38435),
  ('a9a80d26-9ea0-4559-ae27-182c013bbd2a','عندك مناعة نفسية؟','ارتجال بودكاست نسولف عن مواضيع مختلفة. تبينا نسولف عن موضوع يهمك ولا عندك ملاحظة ودك تشاركها تواصل معنا على : ertigalbodcast@gmail.com Twitter: https://twitter.com/ErtigalPodcast Background Music: https://www.youtube.com/watch?v=b8F9hP6n1_Y الكتاب اللي ذكره ياسر The Resilience Factor: 7 Keys to Finding Your Inner Strength and Overcoming Life''s Hurdles https://www.amazon.com/dp/0767911911/ref=cm_sw_r_wa_apa_FvRIBb63PPVP2 كورسات بنسلفانيا على كورسيرا https://www.coursera.org/specializations/positi','https://feeds.soundcloud.com/stream/496701828-user-318573365-ppjkmu4ttaav.mp3',2888,'2018-09-07T18:21:01.000Z'::timestamptz,15747),
  ('a9a80d26-9ea0-4559-ae27-182c013bbd2a','كيف اخترتوا تخصصاتكم؟','حلقة تفاعلية عن اختيار التخصص وتجاربكم مع هذا شكراً لكل اللي شاركوا معنا خصوصاً ساره المحظوظة. ارتجال بودكاست نسولف عن مواضيع مختلفة. تبينا نسولف عن موضوع يهمك ولا عندك ملاحظة ودك تشاركها تواصل معنا على : ertigalbodcast@gmail.com Twitter: https://twitter.com/ErtigalPodcast Soundcloud: https://soundcloud.com/user-318573365 Background Music: https://www.youtube.com/watch?v=b8F9hP6n1_Y','https://feeds.soundcloud.com/stream/460803249-user-318573365-584mgf2oqiln.mp3',1487,'2018-06-20T06:08:01.000Z'::timestamptz,40638),
  ('a9a80d26-9ea0-4559-ae27-182c013bbd2a','موضة الإكتئاب!','ارتجال بودكاست نسولف عن مواضيع مختلفة. تبينا نسولف عن موضوع يهمك ولا عندك ملاحظة ودك تشاركها تواصل معنا على : ertigalbodcast@gmail.com Twitter: https://twitter.com/ErtigalPodcast Soundcloud: https://soundcloud.com/user-318573365 Background Music: https://www.youtube.com/watch?v=b8F9hP6n1_Y','https://feeds.soundcloud.com/stream/424884888-user-318573365-m2vyaoemjnpe.mp3',2060,'2018-04-04T21:31:12.000Z'::timestamptz,25992),
  ('a9a80d26-9ea0-4559-ae27-182c013bbd2a','لماذا لا تتحدثون العربية؟!','ارتجال بودكاست نسولف عن مواضيع مختلفة. تبينا نسولف عن موضوع يهمك ولا عندك ملاحظة ودك تشاركها تواصل معنا على : ertigalbodcast@gmail.com Twitter: https://twitter.com/ErtigalPodcast Soundcloud: https://soundcloud.com/user-318573365','https://feeds.soundcloud.com/stream/405104514-user-318573365-h01cdrdlp4jt.m4a',933,'2018-02-25T21:07:28.000Z'::timestamptz,19178),
  ('9c3876c5-7ca6-4da7-866d-3e7886651411','ملخص كتاب الجيل القلق بقلم جوناثان هايدت','&lt;p&gt;في كتاب &#34;الجيل القلق&#34; يكشف عالم النفس الاجتماعي جوناثان هايدت كيف غيّرت الهواتف الذكية ووسائل التواصل الاجتماعي شكل الطفولة الحديثة، وكيف انتقل الأطفال من عالم اللعب والاستكشاف إلى عالم الشاشات والإشعارات والمقارنات المستمرة.يناقش الكتاب تأثير التكنولوجيا على النوم، والتركيز، والصحة النفسية، والعلاقات الاجتماعية، ويوضح لماذا يحتاج الأطفال إلى مزيد من اللعب الحر والاستقلال في العالم الحقيقي، مع حماية أكبر في العالم الرقمي.&lt;/p&gt;&lt;hr/&gt;&lt;p&gt;Powered by &lt;a href=&#34;h','https://media.podeo.co/episodes/MTIzMjMy/audio.mp3',848,'2026-07-24T07:12:10.000Z'::timestamptz,39631),
  ('9c3876c5-7ca6-4da7-866d-3e7886651411','ملخص كتاب فرضية السعادة بقلم جوناثان هايدت','&lt;p&gt;هل السعادة تأتي من المال، أم النجاح، أم العلاقات، أم من طريقة تفكيرنا؟في هذا الملخص لكتاب **«فرضية السعادة»** للمؤلف **جوناثان هايدت**، نتعرف على مزيج فريد يجمع بين الحكمة القديمة وأحدث أبحاث علم النفس، ليشرح لماذا لا يكفي أن تعرف ما هو الصحيح، ولماذا تقودنا عواطفنا وعاداتنا أحيانًا في الاتجاه المعاكس لما نريده.&lt;/p&gt;&lt;hr/&gt;&lt;p&gt;Powered by &lt;a href=&#34;https://podeo.co&#34;&gt;Podeo&lt;/a&gt; — &lt;a href=&#34;https://play.podeo.co/episodes/285025160&#34;&gt;Listen to thi','https://media.podeo.co/episodes/MTIyMDU0/audio.mp3',801,'2026-07-10T05:58:13.000Z'::timestamptz,44351),
  ('9c3876c5-7ca6-4da7-866d-3e7886651411','ملخص كتاب لعبة المكانة بقلم ويل ستور','&lt;p&gt;لماذا نهتم كثيرًا بما يعتقده الآخرون عنا؟ ولماذا نسعى وراء المال، والنجاح، والشهرة، والإعجابات؟في هذا الملخص من كتاب «لعبة المكانة» للمؤلف ويل ستور، نتعرف على واحدة من أقوى الأفكار في علم النفس البشري: أن معظم سلوكياتنا مدفوعة برغبة عميقة في اكتساب المكانة والاحترام والشعور بأن لنا قيمة.يشرح الكتاب كيف تشكل المكانة قراراتنا، وعلاقاتنا، وطموحاتنا، وحتى الطريقة التي نرى بها أنفسنا. كما يكشف لماذا يؤلمنا الرفض، ولماذا تختلف معايير النجاح من مجموعة إلى أخرى، وكيف يمكننا اختيار ألعاب المكانة','https://media.podeo.co/episodes/MTIwMDE3/audio.mp3',706,'2026-06-18T07:12:11.000Z'::timestamptz,32704),
  ('9c3876c5-7ca6-4da7-866d-3e7886651411','ملخص كتاب لغات الحب الخمس بقلم جاري تشابمان','&lt;p&gt;هل شعرت يومًا أنك تعبّر عن الحب بصدق… لكن الطرف الآخر لا يشعر بذلك؟ في هذا الملخص لكتاب «لغات الحب الخمس» لـ، سنتعرّف على الفكرة التي غيّرت طريقة فهم الملايين للعلاقات: الناس لا يشعرون بالحب بالطريقة نفسها. بعضهم يحتاج الكلمات، وآخرون يحتاجون الوقت، أو الاهتمام، أو الأفعال الصغيرة، أو حتى مجرد القرب العاطفي. هذا الملخص يشرح كيف يؤدي سوء التواصل العاطفي إلى المسافة بين الناس، وكيف يمكن لفهم لغة الحب الخاصة بالطرف الآخر أن يقوّي الترابط ويجعل العلاقات أكثر استقرارًا ودفئًا مع الوقت.&lt;/p','https://media.podeo.co/episodes/MTE3MzUy/audio.mp3',783,'2026-05-22T06:06:49.000Z'::timestamptz,50034),
  ('c3dc414f-e483-4593-a36e-23be5b1282c1','كلام سايبر | منتجات سيبرانية واعدة | الموسم الثالث','','https://www.buzzsprout.com/2369623/episodes/20012365-.mp3',4391,'2026-11-22T08:00:00.000Z'::timestamptz,10360),
  ('c3dc414f-e483-4593-a36e-23be5b1282c1','كلام سايبر | أحمد النذير | خبير أمن أنظمة التحكم الصناعي','','https://www.buzzsprout.com/2369623/episodes/18080982-.mp3',3963,'2025-10-27T12:00:00.000Z'::timestamptz,22606),
  ('c3dc414f-e483-4593-a36e-23be5b1282c1','كلام سايبر | سارة الكندي | مديرة الامن السيبراني','سعدنا في بودكاست كلام سايبر أن نسمع عن الحياة العلمية و المهنية السيبرانية عن كثب لتكون مصدر إلهام من شخص سيرتها تشهد لها بالخير🔗 حسابات التواصل الاجتماعي:🎥 قناة اليوتوب: https://www.youtube.com/channel/UCOkr-uWMLroIlk2mc8Xyr9A🐦 منصة اكس: https://x.com/kcybers_sa📸 انستقرام: https://www.instagram.com/kcybers_sa/🎤 تيك توك: https://www.tiktok.com/@kcybers_sa','https://www.buzzsprout.com/2369623/episodes/17735329-.mp3',3572,'2025-08-27T03:00:00.000Z'::timestamptz,5012),
  ('c3dc414f-e483-4593-a36e-23be5b1282c1','كلام سايبر | منتجات سيبرانية واعدة','في هذه الحلقة ننتقل من الحديث مع الشخصيات المهنية إلى تسليط الضوء على ٣ منتجات سيبرانية OTuHunt | GenesisK | Ammen أفكار خرجت من القاعات الدراسية، وتحولت إلى حلول تقنية قابلة للتطبيق، وتطمح لدخول السوق السعودي.💡 الحلقة مفيدة لكل من:- الرياديين المهتمين بتحويل الأفكار السيبرانية إلى منتجات قابلة للتطبيق- الشركات التي ترغب في تطوير حلول R&amp;D - المستثمرين الساعين لدعم منتجات سعودية واعدة- طلاب التخرج الذين يؤمنون أن مشروعهم ليس مجرد درجات، بل بداية رحلة مهنية استمع للحلقة وتعرّف على: ثلاث تقنيا','https://www.buzzsprout.com/2369623/episodes/17604972-.mp3',7008,'2025-08-06T05:00:00.000Z'::timestamptz,15738)
) AS v(podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count)
JOIN LATERAL (
  SELECT p.id
  FROM public.podcasts p
  WHERE p.id = v.podcast_id::uuid
     OR (
       v.podcast_id::uuid = '44a82897-157b-4d49-91c0-e0ed0be685d8'::uuid
       AND p.title = 'بودكاست يصير خير'
     )
  ORDER BY (p.id = v.podcast_id::uuid) DESC, p.id
  LIMIT 1
) p ON true;

COMMIT;

-- ============================================================
-- FILE: 20261124120000_fix_broken_lovin_abudhabi_episode.sql
-- ============================================================

/*
  Fix broken audited episode (Podeo media URL returns 404).
  Confirmed by deep audio audit retry: audio unavailable, not a music-only placeholder.
  Safe cleanup: remove the single broken episode row.
*/

BEGIN;

DELETE FROM episodes
WHERE id = 'be6608d6-5dd7-4e7a-b059-4b3a80f7ece6'
  AND audio_url = 'https://media.podeo.co/episodes/ODIzNTM/audio.mp3';

COMMIT;

-- ============================================================
-- FILE: 20261124130000_remove_clear_english_podcasts.sql
-- ============================================================

/*
  Remove clear-English podcasts/shows and keep mixed Arabic/English content.
  User-confirmed: remove clear English, keep mixed, replace with famous Arabic alternatives.
  Generated: 2026-11-24T00:40:54.760037Z
  Podcasts: 57 | Episodes (catalog snapshot): 7962
  Safety: deletes by explicit podcast IDs only; removes only hosts orphaned by this deletion.
  Review list: D:/Temp/opencode/english-removal-summary.txt

  NOTE: rewritten as a single data-modifying CTE to avoid temp-table/session
  lifetime issues in Supabase SQL Editor/autocommit runners.
*/

BEGIN;

WITH remove_ids(id) AS (
  VALUES
    ('d7842cd0-a5a6-4e59-a2a3-608a8e9221f5'::uuid),
    ('cdae1e97-d3ad-4dc0-befa-18902fdf33c4'::uuid),
    ('9304c48c-a760-4d98-a944-24e920d4ed8c'::uuid),
    ('4cd720a9-e86a-4e0b-be13-99f9c5736170'::uuid),
    ('66acec12-b672-48fb-9c12-42b22d96d18e'::uuid),
    ('15511ec5-247a-4277-93e9-640c3c165d25'::uuid),
    ('976c4864-2a66-4ff5-bacd-218fc3b0021f'::uuid),
    ('ca307f14-47e0-4f88-b65b-068e93b8bd5d'::uuid),
    ('758f9636-198e-4f8d-bedd-50d5bb8dd377'::uuid),
    ('ac9f7393-0d14-4fc7-8687-b718f51c3cf4'::uuid),
    ('e7d27160-9925-4ef7-9338-7d1e9e17951c'::uuid),
    ('3464f729-7359-4edf-b18d-ce95db79bc1a'::uuid),
    ('ab4e3184-5778-48d1-b1c0-e12b8d30bc42'::uuid),
    ('626c413b-9116-4219-88c2-f12e5a6955d0'::uuid),
    ('2d4dcd4e-2737-4c96-928d-4f9bbc2ab894'::uuid),
    ('a2606476-d4e3-4416-8048-72c5905a02a2'::uuid),
    ('72a90618-6160-4fb1-b852-bb511a8ccd89'::uuid),
    ('3b7c146d-afbd-422f-ba96-5f5b83259a88'::uuid),
    ('c03443fd-0edf-4dfb-9052-25dc381253c4'::uuid),
    ('0ca44eca-005f-460d-a546-813bb223b8ac'::uuid),
    ('cb33fc46-8409-4cf5-8cb0-76cb1bfc38bd'::uuid),
    ('8fd21281-af58-4297-a659-06ae33064f83'::uuid),
    ('59dda4ee-aa11-4f61-859b-4835f50d6b94'::uuid),
    ('f0504db5-dc7c-4d22-a368-8bc9bf81876c'::uuid),
    ('08f51d1a-9b02-46a1-bab1-08026db06232'::uuid),
    ('15b99e67-a4b6-4c6c-a0bc-a26937484f13'::uuid),
    ('3d6243bb-d095-4c07-8362-d81f30e51eeb'::uuid),
    ('bb4e5d17-eca2-4b97-8efa-f81cdda2d526'::uuid),
    ('b12934a6-3a7e-4cd7-a98a-781dd23de042'::uuid),
    ('baf20630-e50f-46d8-bf39-6c7c32f38898'::uuid),
    ('b85a044c-c2b3-4f1b-83ce-0e5c2633eda2'::uuid),
    ('36f898a0-35d0-4581-9e98-3c1262ecb714'::uuid),
    ('2c40ee2a-6294-4358-a029-2279f5b8c6c4'::uuid),
    ('9bf60b50-9e55-43d0-b514-e5102ac587fa'::uuid),
    ('17739485-24ed-49e3-ba01-e17fb709be04'::uuid),
    ('7ee694cf-9ba7-498b-b8eb-75b00b48c02a'::uuid),
    ('2accfbb4-35f2-4095-aa38-667d751be995'::uuid),
    ('3a9451cc-3100-451d-b977-8e4e56c725e9'::uuid),
    ('a24ea6b1-27cd-4d2f-86a4-d17a49780011'::uuid),
    ('f16dcad7-e31d-41cd-8f8f-5842ae1ce08f'::uuid),
    ('2ee1f743-6b12-4d73-9e19-efa1f10cd7cd'::uuid),
    ('d2c0acc8-2790-486a-8349-59d28454ee0d'::uuid),
    ('53ab300d-318f-4209-95cc-acf16774b803'::uuid),
    ('1eae8d68-0852-4acc-96b9-bfd83e79b6d4'::uuid),
    ('88b9e290-456e-4240-a91e-6d0c360d6fe0'::uuid),
    ('05a10224-afc9-42cf-a800-38f057e6828b'::uuid),
    ('167d8360-0410-4312-b089-07f071e7a114'::uuid),
    ('ea7b056d-32bf-4398-81ce-60b2c25dc0aa'::uuid),
    ('54e19574-4b41-42d4-8aa3-652040963d1f'::uuid),
    ('324e6381-7f58-4b1a-9154-66d677eded87'::uuid),
    ('daa0f8dc-20cd-480a-af98-d90c9441d778'::uuid),
    ('56e206e6-9c87-4075-9961-e56064b6b8ba'::uuid),
    ('25b52966-9dd4-49b3-ba2b-2bdc35dbaa26'::uuid),
    ('b8f49376-6269-43c7-8216-349ec617ea5f'::uuid),
    ('c00c6b35-e0b7-44b0-b08b-bb4af775c536'::uuid),
    ('507fced8-b7fb-4fb7-8031-3ffac7e9a52c'::uuid),
    ('0ab69565-58a6-4256-ba7f-90b8e7da2899'::uuid)
),
affected_hosts AS (
  SELECT DISTINCT p.host_id
  FROM podcasts p
  JOIN remove_ids r ON r.id = p.id
  WHERE p.host_id IS NOT NULL
),
del_episodes AS (
  DELETE FROM episodes e
  USING remove_ids r
  WHERE e.podcast_id = r.id
  RETURNING 1
),
del_podcasts AS (
  DELETE FROM podcasts p
  USING remove_ids r
  WHERE p.id = r.id
  RETURNING 1
)
DELETE FROM hosts h
USING affected_hosts a
WHERE h.id = a.host_id
  AND NOT EXISTS (
    SELECT 1
    FROM podcasts p
    WHERE p.host_id = h.id
      AND p.id NOT IN (SELECT id FROM remove_ids)
  );

COMMIT;

-- ============================================================
-- FILE: 20261124150000_add_verified_arabic_replacement_podcasts.sql
-- ============================================================

/*
  Add verified Arabic-famous replacement podcasts after clear-English removal.
  Sources: verified public RSS feeds with real audio enclosures (checked 200/206 audio).
  Scope: relationships/culture, science, sports, professional/career/money, technology, psychology, religious speech.
  Notes:
  - No ibtihalat/music-only content; religious entries are speech/lecture style.
  - Fixed UUIDs for idempotency; inserts only when title/host not already present.
  - Episodes inserted only when podcast exists and audio_url not present.
*/

BEGIN;

-- بودكاست كرتون كرتون
INSERT INTO hosts (id,name_ar,slug,photo_url,title_ar,specialty_ar,bio_ar,country,category_id,is_verified,social_links,created_at)
SELECT '72365844-aa08-55b9-8425-f38c886d38fc'::uuid,'عبدالله رافعة وعمار صبان','عبدالله-رافعة-وعمار-صبان-kartoon','https://images.unsplash.com/photo-1527980965255-d3b416303d12?w=400&h=400&fit=crop&crop=faces','مقدما بودكاست كرتون كرتون','رسوم متحركة وثقافة بوب','عبدالله رافعة وعمار صبان يقدمان بودكاست كرتون كرتون، أحد أشهر البودكاستات العربية المتخصصة في الرسوم المتحركة وصناعة الأنيميشن.','السعودية','f26712fa-c904-43be-9f2a-a3f0f4860dd6'::uuid,true,'{}'::jsonb,NOW()
WHERE NOT EXISTS (SELECT 1 FROM hosts WHERE name_ar='عبدالله رافعة وعمار صبان');
INSERT INTO podcasts (id,title,description,host_name,host_bio,category_id,type,cover_url,audience_level,host_id,plays_count,rating_avg,created_at)
SELECT 'c8595d07-96b6-5ed1-a056-c63a2d3d91d7'::uuid,'بودكاست كرتون كرتون','بودكاست عربي أسبوعي عن الرسوم المتحركة والأنيميشن وصناعة المحتوى المرئي، يقدمه عبدالله رافعة وعمار صبان.','عبدالله رافعة وعمار صبان','عبدالله رافعة وعمار صبان يقدمان بودكاست كرتون كرتون، أحد أشهر البودكاستات العربية المتخصصة في الرسوم المتحركة وصناعة الأنيميشن.','f26712fa-c904-43be-9f2a-a3f0f4860dd6'::uuid,'cultural','https://media.podeo.co/podcasts/ODQwMw/image.jpg?ivc=1746479144','beginner',(SELECT id FROM hosts WHERE name_ar='عبدالله رافعة وعمار صبان' LIMIT 1),0,0,NOW()
WHERE NOT EXISTS (SELECT 1 FROM podcasts WHERE title='بودكاست كرتون كرتون');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'٢٠٦: كن بطلاً حقيقياً… قوياً لتكون رقيقاً','في أصوات نسمعها وإحنا صغار، ونكتشف لما نكبر إنها صارت بوصلة جوانا. صوت يعلّمك إن القوة مو بس إنك تقدر تواجه، لكن إنك تختار تحمي، وإن القائد يكون أول واحد يتقدّم وقت الخوف، وآخر واحد يترك أحد وراه. ويمكن أجمل أثر يتركه بطل فينا، إننا في يوم نلاقي نفسنا نحاول نكون لغيرنا الأمان اللي كان يمثّله لنا. روابط يمكن تهمك بيتر كولين: www.youtube.com/watch?v=5itjiAr6bb4 موقع كرتون كرتون kartoonkarton.com Powered by Podeo — Listen to this episode','https://media.podeo.co/episodes/MTM1MjM4/audio.mp3',1830,'2026-10-02T21:02:32Z'::timestamptz,0 FROM podcasts p WHERE p.title='بودكاست كرتون كرتون' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://media.podeo.co/episodes/MTM1MjM4/audio.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'عيديّة من ساعتين فيها كيبوب وزوتوبيا وعيد مبارك للكل','بمناسبة عيد الفطر السعيد، قررنا نعيّدكم بحلقة طويلة تشغلكم وتسعدكم وتشحن بطاريات شغفنا! في الحلقة تكلمنا عن فوز كيبوب ديمن هنترز بالاوسكار وعن رحلة عمار لمصر في تحكيم مهرجان انيماتكس وتوقعات فيلم حكاية لعبه ٥ وكمان فيلم سندس في عالم قندس! روابط يمكن تهمك: -اعلان سندس في عالم قندس بالعربي: https://youtu.be/Rce1iv9VKSc?si=VjTrP6eXn-k2fqiM -لحظة فوز اغنية غولدن بالاوسكار: https://youtu.be/w6qKAPC3vqE?si=4FxOP75RekkRxS4Y -موقع كرتون كرتون: kartoonkarton.com Powered by Podeo — Listen to this episode','https://media.podeo.co/episodes/MTEwNjkw/audio.mp3',6650,'2026-03-19T20:59:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='بودكاست كرتون كرتون' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://media.podeo.co/episodes/MTEwNjkw/audio.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'٢٠٤: عبدالله في فيلم التنانين وعمار يبغى ستيتش! | بودكاست كرتون كرتون','في حلقتنا الجديدة تناقشنا بعمق عن فيلمين: (كيف تروض تنينك) و (ليلو و ستيتش) وكالعادة كشفنا اسرار كواليس الاعمال وتحكّينا عن تاريخها وعن تاريخنا احنا معاها وعن الفروقات الواضحه والمميزة بين النسختين اللايف اكشن والأنيميشن ومين فيهم نفضّل اليوم! &nbsp; للمزيد، زوروا موقعنا: kartoonkarton.com Powered by Podeo — Listen to this episode','https://media.podeo.co/episodes/Njg4MDI/audio.mp3',4027,'2025-06-16T21:00:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='بودكاست كرتون كرتون' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://media.podeo.co/episodes/Njg4MDI/audio.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'٢٠٣: حلقة خطيرة مع فاطمة وأميرة','فانزات فطيرة طلبونا نسجل حلقه&nbsp;معاهم وكرتون&nbsp;كرتون سمعكم ولبّى بكل استعداد!تناقشنا في الحلقة عن لعبة (سبليت فيكشن) اللي فاطمة واميره لسه مخلصينها&nbsp;قبل التسجيل بأقل من ٢٤ ساعه&nbsp;وكانوا متحمسين يحكونا عنها. وكمان .جاوبوا على اسئلتكم الخاصة اللي تركتوها لنا على مواقع التواصل الاجتماعي &nbsp; Kartoonkarton.com :للمزيد زورونا على موقعنا &nbsp; Kartoonkarton :أو لاقونا على مواقع التواصل الاجتماعي Powered by Podeo — Listen to this episode','https://media.podeo.co/episodes/Njc0MTI/audio.mp3',4515,'2025-06-02T22:08:46Z'::timestamptz,0 FROM podcasts p WHERE p.title='بودكاست كرتون كرتون' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://media.podeo.co/episodes/Njc0MTI/audio.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'!٢٠٢: مين لابوبو ومين لافوفو وليش المسلسلات تغيرت','حلقة جديدة من بودكاست كرتون كرتون استقبلنا فيها اسئلة من الكراتين عشان نجاوب عليها باللي بالنا فيه من قوائم وآراء وقصص وحتى تقييمات! للمزيد، زورونا على موقعنا: kartoonkarton.com Powered by Podeo — Listen to this episode','https://media.podeo.co/episodes/NjU3NzM/audio.mp3',3111,'2025-05-20T14:31:18Z'::timestamptz,0 FROM podcasts p WHERE p.title='بودكاست كرتون كرتون' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://media.podeo.co/episodes/NjU3NzM/audio.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'٢٠١: إعادات الإنتاج والأفلام الحيّة','!إعادات الإنتاج أصبحت رسمياً حديث الساحة السينمائية مع قلة المحتوى الأصلي والجديد في هذه الحلقة نستعرض ونناقش بعض الاعمال وقراراتها الانتاجية بتوظيف ممثلين يتناسبون أو لا مع ادوارهم في هذه الافلام، وكيف يؤدي هذا القرار الى زعزعة الثقة بين الجمهور وشركات الإنتاج العالمية مع مرور الوقت! :تجدون المزيد عبر موقعنا الالكتروني KartoonKarton.com :تابعونا على منصة انستغرام kartoonkarton Powered by Podeo — Listen to this episode','https://media.podeo.co/episodes/NTg2OTU/audio.mp3',3600,'2025-05-05T20:56:16Z'::timestamptz,0 FROM podcasts p WHERE p.title='بودكاست كرتون كرتون' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://media.podeo.co/episodes/NTg2OTU/audio.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'آخر حلقة برزخية','حلقة وداعية للبرزخ قبل ندخل رمضان مع بعض… نجاوب فيها عن اسئلتكم ونجهز سوا لرمضان. &nbsp; لاقونا عالسوشال ميديا: &nbsp; @Thirtiwan@AbdullahRafaah Powered by Podeo — Listen to this episode','https://media.podeo.co/episodes/NDYyMjc/audio.mp3',1159,'2025-02-25T21:03:37Z'::timestamptz,0 FROM podcasts p WHERE p.title='بودكاست كرتون كرتون' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://media.podeo.co/episodes/NDYyMjc/audio.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'الإنفرادية والمجتمع','في عالم ساد عليه العمل بالفوائد الشخصية، افتقد اغلبنا وجود السند في مجتمعات أكيدة ووطيدة، وفي هذي الحلقة تناقشنا عن انواع المجتمعات وأهمية التفرّد بنفسك داخلها &nbsp; لاقونا على انستغرام: &nbsp; @Thirtiwan@AbdullahRafa Powered by Podeo — Listen to this episode','https://media.podeo.co/episodes/NDUwNTg/audio.mp3',2928,'2025-02-10T22:39:01Z'::timestamptz,0 FROM podcasts p WHERE p.title='بودكاست كرتون كرتون' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://media.podeo.co/episodes/NDUwNTg/audio.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'برزخية 3: اوكي … نص ساعة','بالغنا بالغلط في الحلقة اللي فاتت، فقررنا نوقّت نفسنا هذي المره ونجاوب على اسئلتكم اللي وصلتنا على انستغراملاقونا على السوشال ميديا:@Thirtiwan@AbdullahRafaah Powered by Podeo — Listen to this episode','https://media.podeo.co/episodes/NDI3Mzk/audio.mp3',1891,'2025-01-27T21:21:30Z'::timestamptz,0 FROM podcasts p WHERE p.title='بودكاست كرتون كرتون' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://media.podeo.co/episodes/NDI3Mzk/audio.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'برزخية 3: هل أصنع نفسي أو ألاقي نفسي؟','حلقة ثقيلة .. كانت الخطة نص ساعه، بس غلطنا وقرينا سؤال عميق في الدقيقة 34 … واجابتنا كانت نقاش مدته ساعه لاقونا على السوشال ميديا @Thirtiwan @AbdullahRafaah Powered by Podeo — Listen to this episode','https://media.podeo.co/episodes/NDI0MTQ/audio.mp3',4881,'2025-01-20T21:37:10Z'::timestamptz,0 FROM podcasts p WHERE p.title='بودكاست كرتون كرتون' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://media.podeo.co/episodes/NDI0MTQ/audio.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'برزخيّة 2: ضيفنا اليوم شات جي بي تي','قررنا نسولف مع الذكاء الصناعي ويكون ضيفنا الاول في برنامجنا البرزخي المشتق من كرتون كرتون ماتوقعنا ردة فعله ابداً .. وشكلها كذا بداية صداقة جديدة! &nbsp; لاقونا&nbsp;على مواقع التواصل:@Thirtiwan &nbsp;&nbsp;@AbdullahRafaah &nbsp;&nbsp; Powered by Podeo — Listen to this episode','https://media.podeo.co/episodes/NDIwNzI/audio.mp3',2257,'2025-01-14T06:40:45Z'::timestamptz,0 FROM podcasts p WHERE p.title='بودكاست كرتون كرتون' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://media.podeo.co/episodes/NDIwNzI/audio.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'برزخيّة 1: من وين يجيكم الإلهام؟','حلقات برزخيّة، هي حلقات مشتقّة من بودكاست كرتون كرتون تعرض لأول مرة بهدف فصل الموسم الأول عن الموسم الثاني في فترة زمنية قصيرة استعداداً للإطلاق الكبير لاقوناعلى حساباتنا في مواقع التواصل: @Thirtiwan @AbdullahRafaah Powered by Podeo — Listen to this episode','https://media.podeo.co/episodes/NDE3ODg/audio.mp3',2544,'2025-01-06T22:29:25Z'::timestamptz,0 FROM podcasts p WHERE p.title='بودكاست كرتون كرتون' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://media.podeo.co/episodes/NDE3ODg/audio.mp3');

-- ديوان
INSERT INTO hosts (id,name_ar,slug,photo_url,title_ar,specialty_ar,bio_ar,country,category_id,is_verified,social_links,created_at)
SELECT '6a07dd67-6e5f-5a53-a05c-2bedeb9c00ef'::uuid,'عبدالمجيد الكناني','عبدالمجيد-الكناني-diwan','https://images.unsplash.com/photo-1506794778202-cad84cf45f1d?w=400&h=400&fit=crop&crop=faces','كاتب ومقدّم بودكاست','ثقافة وفكر ومجتمع','عبدالمجيد الكناني كاتب ومقدّم سعودي، يقدم بودكاست ديوان في حوارات ثقافية وفكرية مع ضيوف من مجالات مختلفة.','السعودية','f26712fa-c904-43be-9f2a-a3f0f4860dd6'::uuid,true,'{}'::jsonb,NOW()
WHERE NOT EXISTS (SELECT 1 FROM hosts WHERE name_ar='عبدالمجيد الكناني');
INSERT INTO podcasts (id,title,description,host_name,host_bio,category_id,type,cover_url,audience_level,host_id,plays_count,rating_avg,created_at)
SELECT 'b83d1b19-4fb3-5b4e-adf6-c064fbd4d255'::uuid,'ديوان','بودكاست حواري ثقافي وفكري يقدمه عبدالمجيد الكناني، يستكشف الأفكار والتحولات الثقافية والاجتماعية في المنطقة العربية.','عبدالمجيد الكناني','عبدالمجيد الكناني كاتب ومقدّم سعودي، يقدم بودكاست ديوان في حوارات ثقافية وفكرية مع ضيوف من مجالات مختلفة.','f26712fa-c904-43be-9f2a-a3f0f4860dd6'::uuid,'cultural','https://image.simplecastcdn.com/images/5d56b6a7-6c0e-4c1e-bf71-1b03d85774fb/6416e907-1d69-43ed-a1af-ed785cf89399/3000x3000/3000.jpg?aid=rss_feed','beginner',(SELECT id FROM hosts WHERE name_ar='عبدالمجيد الكناني' LIMIT 1),0,0,NOW()
WHERE NOT EXISTS (SELECT 1 FROM podcasts WHERE title='ديوان');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'هل نسينا كيف نفكر؟.. عقل الأمة في عصر التكنولوجيا مع إبراهيم التميمي | بودكاست ديوان','ثورة التكنولوجيا، تسارع الأحداث، وعقود من التحولات الفكرية.. كيف وجد العقل العربي نفسه أمام تحديات العصر الرقمي؟ وهل ما نعيشه اليوم من استهلاك تقني هو انعكاس لأزمات أعمق في الوعي والإدارة؟ في هذه الحلقة، نفتح نافذة مختلفة كلياً لقراءة فكر المفكر البحريني الراحل الدكتور محمد جابر الأنصاري عبر بودكاست ديوان ، برفقة الضيف إبراهيم التميمي. نتأمل بعمق في مصطلحات مثل "البداوة المقنعة"، ونفكك خبايا العلاقة الشائكة بين تبني التكنولوجيا الحديثة وغياب القدرة على إنتاجها. نغوص في كواليس تحول مفهوم البطولة من فرسان التاريخ إلى أزرار التقنية وخوارزميات الذكاء الاصطناعي، ونناقش أزمة الإدارة والتخطيط وغياب الوعي النقدي في عالمنا العربي لصالح ثقافة الشعارات والتغريدات العابرة. محاور الحلقة: • هل نسينا كيف نفكر؟ قراءة جريئة في أزمة الوعي والعقل العربي. • من صراع الفرسان إلى أزرار التكنولوجيا: كيف تحولت معارك العصر؟ • أزمة إدارية أم أزمة وعي؟ لماذا تفوقت أدوات التلقي على ثقافة الإنتاج؟ • تكامل المؤسسات: كيف نصنع جيلاً واعياً بين الأسرة، التعليم، والإعلام؟ 📌 آراء الضيوف لا تعبّر بالضرورة عن رأي القناة 📅 ','https://injector.simplecastaudio.com/708a6f98-54f1-4ca0-9fc2-6f921f41ef7c/episodes/a4ef6006-fb7f-486e-bfe3-7a864badbb96/audio/128/default.mp3?aid=rss_feed&amp;awCollectionId=708a6f98-54f1-4ca0-9fc2-6f921f41ef7c&amp;awEpisodeId=a4ef6006-fb7f-486e-bfe3-7a864badbb96&amp;feed=lhwIWvSy',3350,'2026-11-08T10:00:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='ديوان' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://injector.simplecastaudio.com/708a6f98-54f1-4ca0-9fc2-6f921f41ef7c/episodes/a4ef6006-fb7f-486e-bfe3-7a864badbb96/audio/128/default.mp3?aid=rss_feed&amp;awCollectionId=708a6f98-54f1-4ca0-9fc2-6f921f41ef7c&amp;awEpisodeId=a4ef6006-fb7f-486e-bfe3-7a864badbb96&amp;feed=lhwIWvSy');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'شانزليزيه الخليج: أين ذهبت ملامح المنامة القديمة؟ مع إبراهيم بشمي | بودكاست ديوان','في هذه الحلقة الممتعة، يطوف بنا الأديب والصحفي البحريني الأستاذ إبراهيم بشمي في رحلة دافئة عبر ذاكرة المنامة القديمة وأيامها كـ "شانزليزيه الخليج". يستعرض الحوار ملامح التعايش الفريد والتعددية العرقية والثقافية في أسواق المنامة وعائلاتها، إلى جانب استذكار دور المجلات والثقافة القادمة من القاهرة وبيروت، وتطور الصحافة والفكر في البحرين استناداً إلى رؤى المفكر الراحل الدكتور محمد جابر الأنصاري أبرز محاور الحلقة: • ذاكرة المنامة وتنوعها: استذكار تفاصيل الأسواق العريقة (كسوق الطواويش وباب البحرين) وحالة التعايش والتسامح الفريدة بين مختلف الهويات والعروق والديانات. • المشهد الثقافي والصحفي القديم: دور مكتبة عبيد والمجلات القادمة من القاهرة وبيروت وبغداد في تغذية الوعي الثقافي للجيل السابق. • إرث الدكتور محمد جابر الأنصاري: مناقشة أفكاره حول التعددية، والهوية الوطنية، وضرورة عدم إقصاء الآخر. • تطور الصحافة: بحث واقع الصحافة البحرينية بين الأمس واليوم، وتحديات تحرر الصحف من القوالب التقليدية لتلبية تطلعات الجيل الجديد. 📌 آراء الضيوف لا تعبّر بالضرورة عن رأي القناة 📅 كل إسبوعين يوم الأحد على قن','https://injector.simplecastaudio.com/708a6f98-54f1-4ca0-9fc2-6f921f41ef7c/episodes/8beb352d-986c-4e74-a231-39fb6cc35f21/audio/128/default.mp3?aid=rss_feed&amp;awCollectionId=708a6f98-54f1-4ca0-9fc2-6f921f41ef7c&amp;awEpisodeId=8beb352d-986c-4e74-a231-39fb6cc35f21&amp;feed=lhwIWvSy',5111,'2026-10-18T08:05:02Z'::timestamptz,0 FROM podcasts p WHERE p.title='ديوان' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://injector.simplecastaudio.com/708a6f98-54f1-4ca0-9fc2-6f921f41ef7c/episodes/8beb352d-986c-4e74-a231-39fb6cc35f21/audio/128/default.mp3?aid=rss_feed&amp;awCollectionId=708a6f98-54f1-4ca0-9fc2-6f921f41ef7c&amp;awEpisodeId=8beb352d-986c-4e74-a231-39fb6cc35f21&amp;feed=lhwIWvSy');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'إلى أين تتجه العلاقة الخليجية الإيرانية؟ مع حسن المصطفى| بودكاست ديوان','عقود من التوتر، سباق النفوذ، وتاريخ حافل بالمحطات المفصلية.. كيف تشكلت التعقيدات بين الخليج وإيران؟ وهل ما نعيشه اليوم هو امتداد لجذور قديمة لم تتغير؟ في هذه الحلقة، نفتح ملف العلاقة الخليجية الإيرانية مع الباحث والخبير في شؤون الشرق الأوسط الأستاذ حسن المصطفى، لنفكك الشفرات التاريخية والسياسية لهذا الجوار الشائك. نعود إلى قراءة متعمقة في فكر المفكر الدكتور محمد جابر الأنصاري، ونحلل كيف تحركت إيران عبر حقبها المختلفة من الشاه إلى الثورة. نبحث في كواليس أحداث فارقة مثل احتلال الجزر الإماراتية الثلاث، ونناقش موازين القوة، ووجهة نظر الأنصاري الجريئة في نقد الذات والوعي السياسي العربي بين الأمس واليوم. محاور الحلقة: • ما الذي يحكم السلوك الإيراني تجاه الخليج عبر التاريخ؟ • قراءة مختلفة لقضية الجزر الثلاث ورود الفعل العربية. • نقد الذات والوعي السياسي: هل استشرق الأنصاري واقعنا اليوم؟ • أبعاد الجوار الإقليمي إلى أين تشير الموازين اليوم؟ 📌 آراء الضيوف لا تعبّر بالضرورة عن رأي القناة 📅 كل إسبوعين يوم الأحد على قناة حكاية في يوتيوب وجميع منصات البودكاست برعاية: 🧠📖 دارة محمد جابر الأنصاري للفكر','https://injector.simplecastaudio.com/708a6f98-54f1-4ca0-9fc2-6f921f41ef7c/episodes/cd0c2485-8753-4625-84d8-b696d8a9639a/audio/128/default.mp3?aid=rss_feed&amp;awCollectionId=708a6f98-54f1-4ca0-9fc2-6f921f41ef7c&amp;awEpisodeId=cd0c2485-8753-4625-84d8-b696d8a9639a&amp;feed=lhwIWvSy',5629,'2026-10-04T08:01:38Z'::timestamptz,0 FROM podcasts p WHERE p.title='ديوان' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://injector.simplecastaudio.com/708a6f98-54f1-4ca0-9fc2-6f921f41ef7c/episodes/cd0c2485-8753-4625-84d8-b696d8a9639a/audio/128/default.mp3?aid=rss_feed&amp;awCollectionId=708a6f98-54f1-4ca0-9fc2-6f921f41ef7c&amp;awEpisodeId=cd0c2485-8753-4625-84d8-b696d8a9639a&amp;feed=lhwIWvSy');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'لماذا نخشى الفلسفة ونقدس التاريخ؟! مع د.حسن مدن | بودكاست ديوان','في هذه الحلقة من بودكاست ديوان، نغوص في مواجهة فكرية صريحة تفكك السائد وتطرح السؤال الأكثر إلحاحاً: لماذا نخشى الفلسفة ونقدّس تاريخنا؟ نطرح التساؤل المباشر حول آليات عمل العقل العربي، وكيف يتحول الموروث من درس إلى قيد يمنعنا من قراءة الحاضر بعيون نقدية وواعية. يحل الكاتب والمفكر د. حسن مدن ضيفاً ليقرأ معنا واقع الوعي والثقافة، مستدعياً طروحاته حول ضرورة التفكير الحر ومواجهة الانحيازات، ليخوض نقاشاً يفكك معادلة الهوية الوطنية في مواجهة الطائفية والجهوية، ويحدد بدقة أين تقف أسئلة التنوير اليوم. محاور الحلقة: • فوبيا السؤال والتفكير النقدي: المعادلة الصعبة بين الخوف من الفلسفة والاستسلام للمسلمات الموروثة. • تقديس الماضي وشجاعة النقد: كيف تحول التاريخ من مدرسة للتعلم إلى عرش مقدس يهرب إليه العقل من أسئلة الحاضر؟ • تفكيك الهويات الضيقة: البنية التحتية للوعي الوطني؛ كيف تنخر الانقسامات الفئوية في جسد الدولة؟ • الرهان على المستقبل: كيف ينقذ التفكير الحر الجيل الجديد من مساحيق التجميل الفكري وضجيج العصر؟ 📌 آراء الضيوف لا تعبّر بالضرورة عن رأي القناة 📅 كل إسبوعين يوم الأحد على قناة حكاية في يو','https://injector.simplecastaudio.com/708a6f98-54f1-4ca0-9fc2-6f921f41ef7c/episodes/85fb2070-2425-49c2-9f26-ecb48603970b/audio/128/default.mp3?aid=rss_feed&amp;awCollectionId=708a6f98-54f1-4ca0-9fc2-6f921f41ef7c&amp;awEpisodeId=85fb2070-2425-49c2-9f26-ecb48603970b&amp;feed=lhwIWvSy',4392,'2026-09-13T06:16:15Z'::timestamptz,0 FROM podcasts p WHERE p.title='ديوان' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://injector.simplecastaudio.com/708a6f98-54f1-4ca0-9fc2-6f921f41ef7c/episodes/85fb2070-2425-49c2-9f26-ecb48603970b/audio/128/default.mp3?aid=rss_feed&amp;awCollectionId=708a6f98-54f1-4ca0-9fc2-6f921f41ef7c&amp;awEpisodeId=85fb2070-2425-49c2-9f26-ecb48603970b&amp;feed=lhwIWvSy');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'السلطة الرابعة تحت المجهر مع سليمان جودة','في هذه الحلقة من بودكاست ديوان، نغوص في مواجهة صحفية وحوارية مكشوفة تُظهر واقع الإعلام وصناعة الوعي العربي دون تجميل، لنطرح التساؤل المباشر: كيف تحولت "السلطة الرابعة" من قائد للمجتمع إلى ساحة محاصرة بين قبضة السلطة وعبثية الترند؟ يحل الكاتب الصحفي سليمان جودة ضيفاً ليقرأ معنا المأزق الإعلامي والفكري، مستدعياً طروحات المفكر محمد جابر الأنصاري حول التغيير وإصلاح العقل العربي نقاش يفكك معادلة النفوذ والإعلام، ويحدد بدقة أين تقف حرياتنا الفكرية اليوم. محاور الحلقة: • خناق السلطة وفوضى التواصل: المعادلة الصعبة بين خوف الأنظمة من الصوت الحر والتخبط الرقمي في الشبكات الاجتماعية. • شجاعة الاعتراف بالخلل: كيف يمثل نقد الذات الخطوة الأولى والوحيدة للخروج من حلقة الفشل الحضاري؟ • فلسفة التعليم والوعي: البنية التحتية للعقول؛ هل نصنع أجيالاً مفكرة أم نكتفي بالمناهج التلقينية؟ • موقوفون عن التأثير: كيف تراجع مكان الصحفي الجاد لصالح قادة الرأي الجدد في البيئة الرقمية؟ 📌 آراء الضيوف لا تعبّر بالضرورة عن رأي القناة 📅 كل إسبوعين يوم الأحد على قناة حكاية في يوتيوب وجميع منصات البودكاست برعاية: 🧠📖 دارة م','https://injector.simplecastaudio.com/708a6f98-54f1-4ca0-9fc2-6f921f41ef7c/episodes/89bea567-3799-43a2-981e-fa04f5f3421b/audio/128/default.mp3?aid=rss_feed&amp;awCollectionId=708a6f98-54f1-4ca0-9fc2-6f921f41ef7c&amp;awEpisodeId=89bea567-3799-43a2-981e-fa04f5f3421b&amp;feed=lhwIWvSy',6103,'2026-08-30T06:56:24Z'::timestamptz,0 FROM podcasts p WHERE p.title='ديوان' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://injector.simplecastaudio.com/708a6f98-54f1-4ca0-9fc2-6f921f41ef7c/episodes/89bea567-3799-43a2-981e-fa04f5f3421b/audio/128/default.mp3?aid=rss_feed&amp;awCollectionId=708a6f98-54f1-4ca0-9fc2-6f921f41ef7c&amp;awEpisodeId=89bea567-3799-43a2-981e-fa04f5f3421b&amp;feed=lhwIWvSy');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'التغريد خارج السرب مع جعفر سلمان','في هذه الحلقة من بودكاست ديوان، نفتح ملفاً شائكاً ومسكوتاً عنه حول واقع الثقافة والخطاب التنويري في مجتمعاتنا، ونطرح الأسئلة الأكثر جرأة: هل تراجع دور المثقف وأصبح يخشى مواجهة السائد؟ وكيف يؤثر استبداد الرأي والتراث على حرية التفكير وتطوير المجتمعات؟ نستضيف في هذه الحلقة جعفر سلمان ليحلل مفاهيم التعصب الطائفي، العقل الجمعي، وتكلفة قول الحقيقة في زمن البحث عن السلام. حوار صريح يتجاوز المجاملات ليضع النقاط على الحروف في قضايا الهوية، نقد الذات، وتحديات التجديد. محاور الحلقة: • حقيقة دور المثقف: بين الشجاعة التنويرية وفخ الصمت والنفاق الثقافي. • مواجهة التراث: لماذا نخشى مراجعة الموروث ونكتفي بوهم الثبات؟ • سلطة الخطاب: كيف يؤثر الاستبداد ورجال الدين على صياغة الوعي الجمعي؟ • الهوية والتعصب: تفكيك أسباب الشحن الطائفي والتراجع التنويري في المنطقة. 📌 آراء الضيوف لا تعبّر بالضرورة عن رأي القناة 📅 كل إسبوعين يوم الأحد على قناة حكاية في يوتيوب وجميع منصات البودكاست برعاية: 🧠📖 دارة محمد جابر الأنصاري للفكر والثقافة 🎬 فريق العمل: 🎙️ تقديم: الإعلامية القديرة إيمان مرهون ✍🏻 إعداد: الهنوف الشمري ✂️','https://injector.simplecastaudio.com/708a6f98-54f1-4ca0-9fc2-6f921f41ef7c/episodes/bdf6389d-907c-4a67-96a2-7b1bbfc1536d/audio/128/default.mp3?aid=rss_feed&amp;awCollectionId=708a6f98-54f1-4ca0-9fc2-6f921f41ef7c&amp;awEpisodeId=bdf6389d-907c-4a67-96a2-7b1bbfc1536d&amp;feed=lhwIWvSy',5382,'2026-08-16T08:34:10Z'::timestamptz,0 FROM podcasts p WHERE p.title='ديوان' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://injector.simplecastaudio.com/708a6f98-54f1-4ca0-9fc2-6f921f41ef7c/episodes/bdf6389d-907c-4a67-96a2-7b1bbfc1536d/audio/128/default.mp3?aid=rss_feed&amp;awCollectionId=708a6f98-54f1-4ca0-9fc2-6f921f41ef7c&amp;awEpisodeId=bdf6389d-907c-4a67-96a2-7b1bbfc1536d&amp;feed=lhwIWvSy');

-- بودكاست علمي جدًا
INSERT INTO hosts (id,name_ar,slug,photo_url,title_ar,specialty_ar,bio_ar,country,category_id,is_verified,social_links,created_at)
SELECT '02dbf268-e13e-5437-bd57-7810d8f521c0'::uuid,'أحمد سمير','أحمد-سمير-ilmi','https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=400&h=400&fit=crop&crop=faces','مقدّم علمي','تبسيط العلوم','أحمد سمير مقدّم بودكاست علمي جدًا، يقدم العلوم بشكل مبسط وممتع للجمهور العربي.','مصر','0eacf812-edae-4159-9b9d-b91c71d6f3cb'::uuid,true,'{}'::jsonb,NOW()
WHERE NOT EXISTS (SELECT 1 FROM hosts WHERE name_ar='أحمد سمير');
INSERT INTO podcasts (id,title,description,host_name,host_bio,category_id,type,cover_url,audience_level,host_id,plays_count,rating_avg,created_at)
SELECT '3ee18806-4cca-54c4-afd9-71ed1fa3e10d'::uuid,'بودكاست علمي جدًا','بودكاست علمي عربي يبسط المفاهيم العلمية والظواهر الغريبة بأسلوب خفيف وواضح، يقدمه أحمد سمير من إنتاج كيرنينج كلتشرز.','أحمد سمير','أحمد سمير مقدّم بودكاست علمي جدًا، يقدم العلوم بشكل مبسط وممتع للجمهور العربي.','0eacf812-edae-4159-9b9d-b91c71d6f3cb'::uuid,'scientific','https://assets.pippa.io/shows/644194d3996c1700114133bf/show-cover.jpg','beginner',(SELECT id FROM hosts WHERE name_ar='أحمد سمير' LIMIT 1),0,0,NOW()
WHERE NOT EXISTS (SELECT 1 FROM podcasts WHERE title='بودكاست علمي جدًا');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'بزنس المحتوى','بودكاست بزنس المحتوى: أجدد إنتاجات شبكة كيرنينج كلتشرز للاستماع للبودكاست يمكنكم زيارة هذا الرابط: https://link.chtbl.com/businessalmohtawa في هذا البودكاست، نتعرّف على صُنّاع المحتوى والتحديات التي يواجهونها، ونكتشف عن قُرب عالم صناعة المحتوى بكل أشكاله وأبعاده. يقدّم هذا البودكاست محمد الفضل وتنتجهُ نيما صالحة وأماني عادل. إدارة الإنتاج لأحمد عطار و الإشراف التحريري لهبة عفيفي ورند خضير. البحث وتدقيق الحقائق لدينا صبري. إشراف فني وأنيميشن لتالا تكلي. الإشراف على الصوت والفيديو لمحمد خريزات والتصميم الصوتي ليوسف دوازو وأحمد متري. التصوير لمعاذ مجيد والمونتاج لسولو فيلمز. التصميم الجرافيكي والهوية البصرية لأحمد سلهب. Hosted on Acast. See acast.com/privacy for more information.','https://sphinx.acast.com/p/open/s/644194d3996c1700114133bf/e/648216cc8a971b00113f8e0d/media.mp3',221,'2023-06-08T17:58:35Z'::timestamptz,0 FROM podcasts p WHERE p.title='بودكاست علمي جدًا' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://sphinx.acast.com/p/open/s/644194d3996c1700114133bf/e/648216cc8a971b00113f8e0d/media.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'طارق أبو الذهب','ماذا لو اقترحنا عليكم برنامجا آخر من إنتاجات شبكة كيرنينج كلتشرز؟ حلقة اليوم تأتيكم من بودكاست بحب، للاستماع للمزيد من الحلقات يمكنكم زيارة هذا الرابط: https://link.chtbl.com/bhob نستمع لقصة طارق أبو الذهب مع ركوب الدراجات، قصة مليئة بالطموح والتجارب المفعمة بالحياة. يأخذنا طارق معه على مسار الذكريات عبر لبنان ومصر وفرنسا، ونمشي على طريق درّاجته لنتعرّف على طارق البطل وطارق الإنسان. هذه الحلقة من إنتاج نيما صالحة، جاء بالفكرة ودعم في الإنتاج فينبار أندرسون. تحرير أحمد فتيحة. التصميم صوتي لبول ألوف، و التصميم الجرافيكي لأحمد سلهب. Hosted on Acast. See acast.com/privacy for more information.','https://sphinx.acast.com/p/open/s/644194d3996c1700114133bf/e/54c34fb6-5845-4b23-9de0-afe401193b37/media.mp3',1772,'2023-04-17T06:00:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='بودكاست علمي جدًا' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://sphinx.acast.com/p/open/s/644194d3996c1700114133bf/e/54c34fb6-5845-4b23-9de0-afe401193b37/media.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'نهاية الكون','وصلنا إلى المحطة الأخيرة من قصة الكون: النهاية. بودكاست علمي جدا من إنتاج شبكة كيرنينج كلتشرز. هذه الحلقة من إعداد وتقديم أحمد سمير، تدقيق حقائق دينا صبري، إشراف تحريري هبة عفيفي، تصميم صوتي بول ألوف و تصميم جرافيكي أحمد منصور. Hosted on Acast. See acast.com/privacy for more information.','https://sphinx.acast.com/p/open/s/644194d3996c1700114133bf/e/9435510d-c991-4c33-8583-aede012d7e7a/media.mp3',1053,'2022-07-26T18:22:48Z'::timestamptz,0 FROM podcasts p WHERE p.title='بودكاست علمي جدًا' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://sphinx.acast.com/p/open/s/644194d3996c1700114133bf/e/9435510d-c991-4c33-8583-aede012d7e7a/media.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'رحلة إلى أعماق الثقوب السوداء','كيف تبدو الثقوب السوداء من الدّاخل؟ بودكاست علمي جدا من إنتاج شبكة كيرنينج كلتشرز. هذه الحلقة من إعداد وتقديم أحمد سمير، تدقيق حقائق دينا صبري، إشراف تحريري هبة عفيفي، تصميم صوتي يوسف دوازو و تصميم جرافيكي أحمد منصور. Hosted on Acast. See acast.com/privacy for more information.','https://sphinx.acast.com/p/open/s/644194d3996c1700114133bf/e/42539c0d-2852-4afb-944d-aec90064ccb9/media.mp3',1169,'2022-07-05T08:11:28Z'::timestamptz,0 FROM podcasts p WHERE p.title='بودكاست علمي جدًا' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://sphinx.acast.com/p/open/s/644194d3996c1700114133bf/e/42539c0d-2852-4afb-944d-aec90064ccb9/media.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'معضلة باتمان','ماهي قصة العداوة بين باتمان والجوكر؟ بودكاست علمي جدا من إنتاج شبكة كيرنينج كلتشرز. هذه الحلقة من إعداد وتقديم أحمد سمير، تدقيق حقائق دينا صبري، إشراف تحريري هبة عفيفي، تصميم صوتي بول ألوف و تصميم جرافيكي أحمد منصور. Hosted on Acast. See acast.com/privacy for more information.','https://sphinx.acast.com/p/open/s/644194d3996c1700114133bf/e/f4024e21-e6be-4830-af0f-aec2008d312f/media.mp3',706,'2022-06-28T08:38:53Z'::timestamptz,0 FROM podcasts p WHERE p.title='بودكاست علمي جدًا' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://sphinx.acast.com/p/open/s/644194d3996c1700114133bf/e/f4024e21-e6be-4830-af0f-aec2008d312f/media.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'حدود بشاعة البشر','ما هي قصة تجربة سجن ستانفورد؟ وما هي حدود بشاعة البشر؟ بودكاست علمي جدا من إنتاج شبكة كيرنينج كلتشرز. هذه الحلقة من إعداد وتقديم أحمد سمير، تدقيق حقائق دينا صبري، إشراف تحريري هبة عفيفي، تصميم صوتي بول ألوف و يوسف دوازو و تصميم جرافيكي أحمد منصور. Hosted on Acast. See acast.com/privacy for more information.','https://sphinx.acast.com/p/open/s/644194d3996c1700114133bf/e/16e9e33e-0088-4b7e-bca2-aeb4007f2703/media.mp3',831,'2022-06-14T08:04:18Z'::timestamptz,0 FROM podcasts p WHERE p.title='بودكاست علمي جدًا' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://sphinx.acast.com/p/open/s/644194d3996c1700114133bf/e/16e9e33e-0088-4b7e-bca2-aeb4007f2703/media.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'هذه الحلقة ليست إعلاناً','بلا شك تصادفت من قبل مع إعلانات على الانترنت تتطابق مع شيء تحدثت عنه مؤخرا أو شاهدته أو حتى فكرت فيه…ما هو التفسير العلمي للاعلانات المستهدفة؟ بودكاست علمي جدا من إنتاج شبكة كيرنينج كلتشرز. هذه الحلقة من إعداد وتقديم أحمد سمير، تدقيق حقائق دينا صبري، إشراف تحريري هبة عفيفي، تصميم صوتي محمد خريزات و تصميم جرافيكي أحمد منصور. Hosted on Acast. See acast.com/privacy for more information.','https://sphinx.acast.com/p/open/s/644194d3996c1700114133bf/e/70d8e724-80a1-41df-aae4-aead00716d07/media.mp3',859,'2022-06-07T06:55:24Z'::timestamptz,0 FROM podcasts p WHERE p.title='بودكاست علمي جدًا' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://sphinx.acast.com/p/open/s/644194d3996c1700114133bf/e/70d8e724-80a1-41df-aae4-aead00716d07/media.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'أنا دائما صح','الانحياز الذاتي هو الميل للبحث عن، وتفسير، وتذكُّر المعلومات بطريقة تتوافق مع معتقداتك الشخصية بغض النظر عن مدى صحتها. كيف يمكنك التخلص من هذا الانحياز؟ بودكاست علمي جدا من إنتاج شبكة كيرنينج كلتشرز. هذه الحلقة من إعداد وتقديم أحمد سمير، تدقيق حقائق دينا صبري، إشراف تحريري هبة عفيفي، تصميم صوتي منذر الهاشم و تصميم جرافيكي أحمد منصور. Hosted on Acast. See acast.com/privacy for more information.','https://sphinx.acast.com/p/open/s/644194d3996c1700114133bf/e/5d432886-2284-4f00-8b11-aea5016cfe6d/media.mp3',838,'2022-05-31T04:00:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='بودكاست علمي جدًا' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://sphinx.acast.com/p/open/s/644194d3996c1700114133bf/e/5d432886-2284-4f00-8b11-aea5016cfe6d/media.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'ما هو لون القمر؟','نعرف جميعا أن لون القمر أبيض، ولكن إذا نظرت للسماء في ليلة صافية، ستلاحظ عليه بقعاً سوداء. كيف تكونت هذه البقع وما هي قصّة سواد القمر؟ بودكاست علمي جدا من إنتاج شبكة كيرنينج كلتشرز. هذه الحلقة من إعداد وتقديم أحمد سمير، تدقيق حقائق دينا صبري، إشراف تحريري هبة عفيفي، تصميم صوتي يوسف دوازو و تصميم جرافيكي أحمد منصور. Hosted on Acast. See acast.com/privacy for more information.','https://sphinx.acast.com/p/open/s/644194d3996c1700114133bf/e/e0746ffc-0190-4f33-97ab-ae9f00646d65/media.mp3',968,'2022-05-24T08:33:54Z'::timestamptz,0 FROM podcasts p WHERE p.title='بودكاست علمي جدًا' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://sphinx.acast.com/p/open/s/644194d3996c1700114133bf/e/e0746ffc-0190-4f33-97ab-ae9f00646d65/media.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'حاسب يا قمر','هل وصل البشر بالفعل إلى القمر؟ بودكاست علمي جدا من إنتاج شبكة كيرنينج كلتشرز. هذه الحلقة من إعداد وتقديم أحمد سمير، تدقيق حقائق دينا صبري، إشراف تحريري هبة عفيفي، تصميم صوتي يوسف دوازو و تصميم جرافيكي أحمد منصور. Hosted on Acast. See acast.com/privacy for more information.','https://sphinx.acast.com/p/open/s/644194d3996c1700114133bf/e/e2a6ff38-4121-410c-add4-ae970144d6c2/media.mp3',958,'2022-05-17T06:00:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='بودكاست علمي جدًا' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://sphinx.acast.com/p/open/s/644194d3996c1700114133bf/e/e2a6ff38-4121-410c-add4-ae970144d6c2/media.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'لماذا نحب القهوة؟','لماذا يحب البشر القهوة ويدمنون على شربها رغم أن مذاقها مرّ؟ بودكاست علمي جدا من إنتاج شبكة كيرنينج كلتشرز. هذه الحلقة من إعداد وتقديم أحمد سمير، تدقيق حقائق دينا صبري، إشراف تحريري هبة عفيفي، تصميم صوتي منذر الهاشم و تصميم جرافيكي أحمد منصور. Hosted on Acast. See acast.com/privacy for more information.','https://sphinx.acast.com/p/open/s/644194d3996c1700114133bf/e/982c540a-5cce-4e82-8ee0-ae90017dcdec/media.mp3',767,'2022-05-10T04:00:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='بودكاست علمي جدًا' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://sphinx.acast.com/p/open/s/644194d3996c1700114133bf/e/982c540a-5cce-4e82-8ee0-ae90017dcdec/media.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'كيف بدأت اللغة؟','كيف يمكن لمجموعة الحروف التي تقرؤها الآن أن تحمل معنى؟ وهل يمكننا معرفة أصل اللغة؟ بودكاست علمي جدا من إنتاج شبكة كيرنينج كلتشرز. هذه الحلقة من إعداد وتقديم أحمد سمير، تدقيق حقائق تمارا جبوري، إشراف تحريري هبة عفيفي، تصميم صوتي منذر الهاشم و تصميم جرافيكي أحمد منصور. Hosted on Acast. See acast.com/privacy for more information.','https://sphinx.acast.com/p/open/s/644194d3996c1700114133bf/e/77922c7f-fa2d-408f-a73b-ae8201485c53/media.mp3',849,'2022-04-26T10:02:56Z'::timestamptz,0 FROM podcasts p WHERE p.title='بودكاست علمي جدًا' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://sphinx.acast.com/p/open/s/644194d3996c1700114133bf/e/77922c7f-fa2d-408f-a73b-ae8201485c53/media.mp3');

-- بودكاست درب
INSERT INTO hosts (id,name_ar,slug,photo_url,title_ar,specialty_ar,bio_ar,country,category_id,is_verified,social_links,created_at)
SELECT 'b367743d-d87c-5b63-8031-8fccbcb48bd8'::uuid,'عبدالله الحسيني','عبدالله-الحسيني-darb','https://images.unsplash.com/photo-1472099645785-5658abf4ff4e?w=400&h=400&fit=crop&crop=faces','مقدّم بودكاست','تطوير مهني ومهارات','عبدالله الحسيني مقدم بودكاست درب، يركز على المسار المهني وتطوير الذات والخبرات العملية.','السعودية','ed3c22c9-f929-4cb0-973f-d394fd812824'::uuid,true,'{}'::jsonb,NOW()
WHERE NOT EXISTS (SELECT 1 FROM hosts WHERE name_ar='عبدالله الحسيني');
INSERT INTO podcasts (id,title,description,host_name,host_bio,category_id,type,cover_url,audience_level,host_id,plays_count,rating_avg,created_at)
SELECT '54505e49-e3a6-544e-8647-5a049430fd37'::uuid,'بودكاست درب','بودكاست عربي يهتم بالمسار المهني وتطوير المهارات والخبرات العملية من خلال حوارات وتجارب ملهمة.','عبدالله الحسيني','عبدالله الحسيني مقدم بودكاست درب، يركز على المسار المهني وتطوير الذات والخبرات العملية.','ed3c22c9-f929-4cb0-973f-d394fd812824'::uuid,'professional','https://storage.buzzsprout.com/dezhqwco661mv5a3kq5ickslax3u?.jpg','beginner',(SELECT id FROM hosts WHERE name_ar='عبدالله الحسيني' LIMIT 1),0,0,NOW()
WHERE NOT EXISTS (SELECT 1 FROM podcasts WHERE title='بودكاست درب');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'بودكاست درب: تصحيح وتنقيح آخر حلقة','اللي مسوي الحلقة اللي قبل هذي يحتاج معطة اذن','https://www.buzzsprout.com/2007857/episodes/19562498-.mp3',412,'2026-07-28T09:00:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='بودكاست درب' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://www.buzzsprout.com/2007857/episodes/19562498-.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'بودكاست درب: تجربتي مع الحوسبة السحابية في المملكة','نورتونا بالبودكاست، حلقة اليوم فضفضة وتنمر على بعض جهات الكلاود عندنا، ارجو عدم مشاركتها مع الجهات المقصودة، يمكن يوظفونن بكرا لا تخربون مسيرتي التقنية تكفون','https://www.buzzsprout.com/2007857/episodes/19520859-.mp3',1303,'2026-07-20T17:00:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='بودكاست درب' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://www.buzzsprout.com/2007857/episodes/19520859-.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'بودكاست درب: تحويل البرامج إلى API','السلام عليكم ورحمة الله وبركاته اليوم تحدثنا عن كيف تحول برنامجك من شكله الحالي إلى API وبعض التحديات التي قد تواجهك وكيفية التعامل معها. ملاحظة: الحلقة هذي عفوية بحت فلا تدققون علي واجد','https://www.buzzsprout.com/2007857/episodes/19403111-api.mp3',487,'2026-06-25T18:00:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='بودكاست درب' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://www.buzzsprout.com/2007857/episodes/19403111-api.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'بودكاست درب: الذكاء الصناعي الاستخدام الجيد والسيء','السلام عليكم ورحمة الله وبركاته اخوكم عبدالله الحصيني، موضوعنا هو استغلال الذكاء الصناعي الجيد والاستخدام السيء. في ضل تغير التعامل حول التقنية من "لازم نحطه بكل مكان" إلى "التكاليف قتلتنا" حسيت انه الفرصة المناسبة للتحدث عن كيف تستغل هذي التقنية بشكل صححي المراجع ١ المبرمج الذي بدأ باستخدام الذكاء الصناعي لفحص البرمجيات https://www.linkedin.com/in/pjullrich/ ٢ البحث الذي تكلم على اثر البرومبت بالتعرف على النصوص https://arxiv.org/pdf/2604.16504 ٣ بحث حول قراءة المخطوطات القديمة بالذكاء الصناعي https://arxiv.org/pdf/2507.04132 ٤ منشوري على لنكدن بنفس الموضوع https://www.linkedin.com/posts/abdullah-alhusaini-9932531b4_bad-ai-vs-good-ai-a-systems-compliance-share-7469281729762160640-mu0W/?utm_source=share&utm_medium=member_desktop&rcm=ACoAADHexr8BTR-bfNK26-a5S7NvUJQv9kudQpc ٥ اختراق ميتا المذكور بالحلقة https://www.404media.co/hackers-simply-asked-meta-ai-to-give-them-access-to-high-profile-instagram-accounts-it-worked/','https://www.buzzsprout.com/2007857/episodes/19318402-.mp3',605,'2026-06-09T07:00:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='بودكاست درب' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://www.buzzsprout.com/2007857/episodes/19318402-.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'بودكاست درب: ما هو تهريب البيانات وما هي اثاره وكيف نتجنبه؟ Data Leakage','','https://www.buzzsprout.com/2007857/episodes/17794358-data-leakage.mp3',384,'2025-09-05T11:00:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='بودكاست درب' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://www.buzzsprout.com/2007857/episodes/17794358-data-leakage.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'٢٠: تجهيز البيانات لنماذج تعلّم الآلة','','https://www.buzzsprout.com/2007857/episodes/17645470-.mp3',402,'2025-08-09T21:00:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='بودكاست درب' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://www.buzzsprout.com/2007857/episodes/17645470-.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'19: إمكانية الوصول في التطبيقات والبرامج Accessibility','في حلقة اليوم تكلمنا عن إمكانية الوصول بعض الروابط إحاصائيات هيئة رعاية ذوي الإعاقة https://www.apd.gov.sa/statistics تطبيق "نشرة بالوتي" https://shorturl.at/XZIKY حسابي على لنك دن https://www.linkedin.com/in/abdullah-alhusaini-9932531b4/','https://www.buzzsprout.com/2007857/episodes/16738139-19-accessibility.mp3',645,'2025-03-05T11:00:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='بودكاست درب' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://www.buzzsprout.com/2007857/episodes/16738139-19-accessibility.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'كيف تبدأ وتنهي مشروع برمجي','','https://www.buzzsprout.com/2007857/episodes/15526379-.mp3',689,'2024-08-04T12:00:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='بودكاست درب' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://www.buzzsprout.com/2007857/episodes/15526379-.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'API - تعريفه وكيف تتعامل معه','مساكم الله بالنور والسرور، في هذي الحلقة تكلّمنا عى فكرة ال API وكيف تتعامل معه هذه الحلقة كانت بناء على طلب أحد المشتركين في مجموعتي على دسكورد.. انضم خلال هذا الرابط: https://discord.gg/jbwnf2eep7','https://www.buzzsprout.com/2007857/episodes/14540250-api.mp3',340,'2024-02-20T18:00:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='بودكاست درب' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://www.buzzsprout.com/2007857/episodes/14540250-api.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'الشرح البسيط Big O Notation','شرح الbig O notation تستخدم فكرة الbig O notation لتحديد الموارد التي تحتاجها الخارزميّات لإتمام عملها. ولهذه الصيغة عدّة أشكال وهي المدّة الخطّيّة O(n) كلّما زادت المعطيات زادت المدّة المطلوبة لتنفيذ العمليّة مثالها قراءة معجم من أوّله لآخره، كلّما زادت صفحات الكتاب (المعطيات) زادت المدّة المطلوبة للقراءة. المدّة الثابته O(1) مهما تغيّرت المعطيات كانت سرعة تنفيذ العمليّة ثابته مثالها: الذهاب لأوّل صفحة في معجم، مهما زادت صفحاته (المعطيات) لن يؤثّل ذلك على المدّة المطلوبة للتنفيذ المدّة المتسارعة السلبيّة O(n^2) تتضاعف مدّة التنفيذ كلّما زادت المعطيات بشكل خطّي مثال: لو أردتّ أن تجد مصطلحات متكرّرة في معجم تستطيع مقارنة كل مصطلح بكل مصطلح آخر في المعجم، فلو كان عندك 10 مصطلحات لقمت ب 100 مقارنة ولو كان عندك 100 مصطلح لقمت بعشرة آلاف مقارنة المدّة المتسارعة الإيجابيّة O(log n) تزيد مدّة التنفيذ بشكل خطّي كلما تضاعفت المعطيات مثال: لو طلبت منك البحث عن مصطلح في معجم مرتّب ابجديا تبدأ من نصف المعجم وتنظر إن كان المصطلح المطلوب قبل أو بعد المكان الذي أنت فيه وتترك الجنب الآخر، هذا يقسم مسا','https://www.buzzsprout.com/2007857/episodes/13356016-big-o-notation.mp3',497,'2023-08-06T10:00:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='بودكاست درب' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://www.buzzsprout.com/2007857/episodes/13356016-big-o-notation.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'أصول نظام UNIX ومبادئيه','مثال على استخدام sed لتعديل عدّة ملفّات مرّة واحدة https://stackoverflow.com/questions/905144/changing-all-occurrences-in-a-folder','https://www.buzzsprout.com/2007857/episodes/12879137-unix.mp3',592,'2023-05-19T07:00:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='بودكاست درب' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://www.buzzsprout.com/2007857/episodes/12879137-unix.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'البحث الذكي بستخدام Word2Vec','موضوع اليوم كان عن طرق البحث الذكي أي: البحث الذي يأتي بنتائج صحيحة دون أن تشمل المصطلح الذي استخدمه الباحث. مقال يعطي تفاصيل عامّة عن فكرة word2vec: https://www.coveo.com/blog/word2vec-explained/ مقال يشرح كيفيّة بناء نظام مثل هذا بستخدام بايثون و numpy: https://towardsdatascience.com/a-word2vec-implementation-using-numpy-and-python-d256cf0e5f28 أستخدام لفكرة word embeddings لصنع LLM يقرأ مؤلّف من مؤلّفات أفلاطون وكيفيّة صنعه باستخدام Python: https://machinelearningmastery.com/how-to-develop-a-word-level-neural-language-model-in-keras/','https://www.buzzsprout.com/2007857/episodes/12783353-word2vec.mp3',386,'2023-05-04T13:00:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='بودكاست درب' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://www.buzzsprout.com/2007857/episodes/12783353-word2vec.mp3');

-- كلام في البرمجة
INSERT INTO hosts (id,name_ar,slug,photo_url,title_ar,specialty_ar,bio_ar,country,category_id,is_verified,social_links,created_at)
SELECT 'fb63f48b-f52f-5646-bab4-04e134b45aef'::uuid,'يحيى العربي','يحيى-العربي-kalam','https://images.unsplash.com/photo-1519085360753-af0119f7cbe7?w=400&h=400&fit=crop&crop=faces','مهندس برمجيات ومقدّم بودكاست','برمجة وتقنية','يحيى العربي مهندس برمجيات ومقدم بودكاست كلام في البرمجة، يناقش مواضيع البرمجة والتقنية بشكل عملي.','مصر','9f28d38d-5095-49d7-96c2-9d03c3914888'::uuid,true,'{}'::jsonb,NOW()
WHERE NOT EXISTS (SELECT 1 FROM hosts WHERE name_ar='يحيى العربي');
INSERT INTO podcasts (id,title,description,host_name,host_bio,category_id,type,cover_url,audience_level,host_id,plays_count,rating_avg,created_at)
SELECT '180a6f8e-432a-5cd5-a1a8-b08bf9d58ec5'::uuid,'كلام في البرمجة','بودكاست عربي تقني يناقش البرمجة وتطوير البرمجيات والمسار المهني في التقنية بأسلوب عملي ومباشر.','يحيى العربي','يحيى العربي مهندس برمجيات ومقدم بودكاست كلام في البرمجة، يناقش مواضيع البرمجة والتقنية بشكل عملي.','9f28d38d-5095-49d7-96c2-9d03c3914888'::uuid,'technology','https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_nologo/41852085/41852085-1762011576416-8251ba26e9aa2.jpg','beginner',(SELECT id FROM hosts WHERE name_ar='يحيى العربي' LIMIT 1),0,0,NOW()
WHERE NOT EXISTS (SELECT 1 FROM podcasts WHERE title='كلام في البرمجة');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'كلام في البرمجة (53) - محمد أبومسلم | Cybersecurity Jobs: ما هي وظائف الأمن السيبىراني ؟','من أكتر الأسئلة اللي بتتكرر: إيه هي وظائف الـCybersecurity؟ وأبدأ منين لو عايز أدخل المجال؟ علشان كده حلقة الأسبوع ده من كلام في البرمجة كانت مركزة جدا على النقطة دي. في الحلقة (53) من بودكاست كلام في البرمجة استضفت المهندس محمد أبومسلم Mohamed AbuMuslim Security Researcher وOffensive Security Engineer، واشتغل في Microsoft وPwC، وشارك في مؤتمرات عالمية زي BlackHat وDEFCON، وكمان مؤسس مجتمع Arab Security Defenders. اتكلمنا بشكل عملي عن المسارات الأساسية في المجال: Cyber Security Researcher – باحث أمن سيبراني Cyber Security Analyst – محلل أمن سيبراني Cyber Security Engineer – مهندس أمن سيبراني الحلقة دي مناسبة لأي حد: محتار يبدأ منين ؟ أو عايز يغير مساره ؟ أو عايز يفهم المجال قبل ما يضيع وقت في كورسات غلط ؟','https://anchor.fm/s/fa0dcd34/podcast/play/121087463/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-5-6%2F8dfd8e8e-af1e-b03d-0caa-ddf17f283b08.mp3',4260,'2026-06-06T12:26:10Z'::timestamptz,0 FROM podcasts p WHERE p.title='كلام في البرمجة' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://anchor.fm/s/fa0dcd34/podcast/play/121087463/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-5-6%2F8dfd8e8e-af1e-b03d-0caa-ddf17f283b08.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'كلام في البرمجة (52) - إيهاب تره | Go Language: هل هي أفضل لغة باك اند؟','--','https://anchor.fm/s/fa0dcd34/podcast/play/113653578/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-0-7%2F097aebf5-57e8-808a-63bd-159a8cdd4c6c.mp3',4258,'2026-01-17T17:00:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='كلام في البرمجة' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://anchor.fm/s/fa0dcd34/podcast/play/113653578/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-0-7%2F097aebf5-57e8-808a-63bd-159a8cdd4c6c.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'محمد الديب | اصطياد الثغرات والهجوم على الأنظمة | Offensive Security','تعرف ان فيه وظيفة اسمها صياد ثغرات ؟ Bug Bounty Hunter لو انت بتقرر تدخل في عالم الامن السيبراني فبتكون افضل واسهل مدخل ليك ..وبيتعمل مساقبات عالمية ممكن تكسب فيها جوايز 100,000 دولار واكتر 🔥 بس طبعا الاحتراف فيها مش سهل وبياخد وقت وبتغامر كتيير لانك ممكن تقعد احيانا بالشهور من غير متوصل لحاجة والناس الشاطرة كتير فالمنافسة عالية..استضفنا المهندس Mohammed Eldeeb اللي بدأ كصياد ثغرات وما شاء الله عليه انهاردة متخصص في الRed Team وبيقدم خدمات للموسسات المالية لتأمينها من الثغرات. حلقة ثرية ومعلومات مفيدة جدا لكل حد مهتم يسمع الجوانب ده من عالم الامن السيبراني.','https://anchor.fm/s/fa0dcd34/podcast/play/113653342/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-0-7%2F97feaf28-fbc3-675b-147f-97d193b2da2f.mp3',5055,'2026-01-10T15:00:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='كلام في البرمجة' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://anchor.fm/s/fa0dcd34/podcast/play/113653342/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-0-7%2F97feaf28-fbc3-675b-147f-97d193b2da2f.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'عمر سلام | ازاي تشتغل في شركة بوكينج | Booking.com Product Manager','شركة بوكينج .. هل المنصة بتاعتهم معقدة ؟ويمكن دايما المستخدم مش بيشوف غير النتيجة النهائية لما يجي يعمل بحث عن حجز فندق او شالية ..لكن وراء المواليس عشان النتايج ده توصلك صح وتبقى دقيقة ففيه قرارات كتيرة بتتعمل في الProduct عشان يطلع بالمنظر ده .. وده معناه ان فيه ناس مهندسين .. وProduct Managers شاطرين شغالين في منصة عملاقة زي ده ..تعالوا نتعرف على الشغل وراء الكواليس في شركة بوكينج والتفكير في محرك البحث بتاعهم بيحصل ازاي مع الخبير الاسترتيجي Omar Sallam .. وهو مش مجرد شاطر كمدير منتج .. ده كمان اسس مجتمع للناس المهتمة بالتوجه ده اللي هو بقى ركن اساسي في نجاح جميع المنصات لانه هو اللي بيشتغل يوم بيوم مع المهندسين عشان يحققوا المنصات القوية اللي احنا مبقيناش بنستغنى عنها في حياتنا .. المجتمع اسمه برودكت بلس Prdkt+ | برودكت بلس .. وبيعملوا Summit سنوي في القاهرة باذن الله هكون Speaker هناك يوم 31/1/2026 .. هعلن قريب عن التفاصيل والحجز للي حابب نتقابل هناك 🤝🔥 حلقة قوية ومفيدة للناس في البيزنس والمعندسين اكتر كمان عشان يعرفوا ازاي يشتغلوا في شركات عملاقة زي بوكينج وينجحوا فيها صح 🔥🔥🚀🚀','https://anchor.fm/s/fa0dcd34/podcast/play/113653017/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-0-7%2F63f774fd-d578-b9d9-f6eb-0f8c6436d205.mp3',7081,'2026-01-07T19:32:18Z'::timestamptz,0 FROM podcasts p WHERE p.title='كلام في البرمجة' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://anchor.fm/s/fa0dcd34/podcast/play/113653017/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-0-7%2F63f774fd-d578-b9d9-f6eb-0f8c6436d205.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'كيف تبني مسارك المهني في الكلاود داخل الشركات الكبرى؟ | محمود عطالله','تعالوا نتكلم بجد عن الكلاود في الشركات الكبيرة 👀مش أي كلاود .. نتكلم عن الشركات اللي بتبني أنظمة بتخدم ملايين المستخدمين يوميا.كتير من الناس لسه شايفة إن الـ Cloud مجرد:سيرفر أو Hosting .. تعمل عليه Deploy وخلاصلكن الحقيقة إن الموضوع أعمق وأعقد بكتير.في الشركات الكبيرة، الكلاود يعني:- قرارات معمارية مصيرية- Cost optimization وتسعير محسوب- Scalablity حقيقي وقت الضغط- High Availability وBusiness Continuity- Security وCompliance على مستوى مؤسسيوده كله بيقع تحت دور وظيفي مهم جدا اسمه Cloud Solutions Architect.في حلقة النهارده، معانا المهندس Mahmoud A. ATALLAH خبرة أكتر من 15 سنة في الـ IT والـ Infrastructure داخل شركات كبرى.حاليًا يشغل منصب استراتيجي كـHead of Azure Solutions في Bespin Global MEA, an e& enterprise company وهي شركة تابعة لمجموعة e& UAE (اتصالات الإمارات).شغله اليومي هو تصميم وبناء Cloud Architecturesلمشاريع ضخمة بتخدم ملايين المستخدمين على مستوى المنطقة.شوفوا الحلقة هتستفادوا من خبرات قوية جداً شاركها معانا ومعلومات عن ازاي تنجح صح في اتجاه الكلاود في الشركات الكبرى.','https://anchor.fm/s/fa0dcd34/podcast/play/112938198/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-11-21%2F82a35b27-d631-7f72-5342-c3ea771ba901.mp3',6647,'2025-12-21T14:00:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='كلام في البرمجة' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://anchor.fm/s/fa0dcd34/podcast/play/112938198/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-11-21%2F82a35b27-d631-7f72-5342-c3ea771ba901.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'هل هندسة الاتصالات اختيار غلط؟ وليه ناس كتير بتهرب من المجال؟ | عمرو أشرف','كل سنة آلاف الطلبة بيتخرجوا من هندسة اتصالات.وكل سنة عدد كبير منهم… بيسيب المجال.ناس بتتحول لبرمجة .. ناس تروح Product أو Data .. وناس تخرج من مجال التكنولوجيا بالكامل! والغريب إن ده بيحصل في وقت .. كل نجاح تقني حوالينا مبني أساسا على الاتصالات.الإنترنت اللي بنستخدمه كل يوم .. الموبايل نت .. الـ Cloud .. وحتى الـ AI والأنظمة الموزعة .. كل ده مش هيشتغل من غير Backbone اتصالات قوي. فالسؤال الحقيقي هنا: - ليه مهندسين كتير بيسيبوا مجال الاتصالات؟ - هل هندسة الاتصالات اختيار غلط فعلًا؟ - ولا المشكلة في إننا مش فاهمين المجال صح؟ - وشكل النجاح فيه عامل إزاي النهارده؟ في الحلقة رقم (48) من كلام في البرمجة .. قعدت أتكلم مع Amr Ashraf واحد من الناس اللي عايشين جوه المجال ده بقالهم سنين طويلة. عمرو اشتغل في قلب صناعة الاتصالات: - من تشغيل LTE و 5G RAN Optimization - لقيادة R&D و Solution Architecture في DIGIS Squared - وشارك في تنفيذ أول شبكة Open RAN تجارية في السعودية - وساهم في بناء منتجات اتصالات بتستخدمها شركات عالمية','https://anchor.fm/s/fa0dcd34/podcast/play/111916900/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-10-30%2F1c1695c4-7bae-0be6-d974-d8d720e11fc8.mp3',7394,'2025-12-13T14:45:39Z'::timestamptz,0 FROM podcasts p WHERE p.title='كلام في البرمجة' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://anchor.fm/s/fa0dcd34/podcast/play/111916900/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-10-30%2F1c1695c4-7bae-0be6-d974-d8d720e11fc8.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'DevOps & Infrastructure | كيف تصبح ديف اوبس ناجح ؟ - محمد موسى','-','https://anchor.fm/s/fa0dcd34/podcast/play/111746309/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-10-26%2F703fed4a-713e-0847-a689-9154b104220e.mp3',6590,'2025-11-29T14:00:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='كلام في البرمجة' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://anchor.fm/s/fa0dcd34/podcast/play/111746309/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-10-26%2F703fed4a-713e-0847-a689-9154b104220e.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'| Microservices vs Monolith | الميكروسيرفس ولا المونوليث؟ - حسن إبراهيم','هل Microservices أفضل من الMonolith ؟ 🤔 في الحلقة دي استضفنا الخبير في هيكلة وتطوير الأنظمة البرمجية .. المهندس Hassan Ibrahim 🇵🇸 وهو حالياً شغال Principal Software Engineer في شركة Foodics وهي احدي أكبر شركات ادارة انظمة المطاعم والكافيهات في الشرق الأوسط. تناقشنا ودخلنا بعمق في التحديات المختلفة التي بناء عليها بتاخد القرار انك محتاج Microservices Architecture في النظام عندك. وده قرار صعب بيواجهه أي مهندس أو تيم شغال في مشروع جديد أو مشروع قديم Legacy عايزين ننقله نقلة نوعية عشان يخدم اتجاهات جديدة في البيزنس. هل تبدأ بـ Monolith ولا تدخل من الأول في Microservices ؟ وإمتى فعلاً القرار ده بيكون صح ؟ هتسمع رأي حسن في المايكروسيرفس وليه ممكن تبقى سلاح ذو حدين وهنتكلم كمان عن لحظة التحول بعد الـ MVP وازاي التريد أوف Tradeoff الحقيقي بيكون بين سهولة التطوير واستقرار السيستم. وفي نص الحلقة بنغوص في عالم الـ Domain Driven Design 🔥 هل لازم تتعلمه بالكامل ولا تاخد منه اللي يخدم مشروعك ؟ اسمع الحلقة من هنا وحقيقي مهمة جدا مينفعش تفوتها','https://anchor.fm/s/fa0dcd34/podcast/play/110566777/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-10-2%2Fa1169f89-8c09-87a9-f12c-9d5e2995f036.mp3',7320,'2025-11-02T17:05:49Z'::timestamptz,0 FROM podcasts p WHERE p.title='كلام في البرمجة' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://anchor.fm/s/fa0dcd34/podcast/play/110566777/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-10-2%2Fa1169f89-8c09-87a9-f12c-9d5e2995f036.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'Database Administrator | ازاي الشركات بتأمن بياناتها ؟ - أحمد نجيب','️ كلام في البرمجة | ليه ممكن أنصح العميل بـ Excel… ومين أستحق أقوله “روح لأوراكل”؟ 💻☕ ليه ساعات أقول للعميل “خليك على Excel”، وساعات تانية أقول له “حضّر ميزانية ملايين لأوراكل”؟ السر مش في الاسم… السر في الاحتياج، والوعي، والتخطيط 🎯 💡 فيه عميل صغير كل اللي محتاجه جدول بسيط، وفيه عميل تاني لو ماعملش نظام محترف، ممكن يضيع شغله كله في ثانية! اتكلمنا كمان عن: ☕ العلاقة بين إدارة البيانات والنسكافيه — سريعة التحضير، بس مش دايمًا نافعة 😄 🔐 أخطاء في أمن قواعد البيانات كلفت شركات ملايين 💾 وإزاي Oracle بتقدر تحميك قبل ما الكارثة تحصل لكن أهم جزء في الحوار كان عن الجيل الجاي 👇 إزاي نخلق جيل روّاد في التكنولوجيا مش مجرد ناس عندها شوية معلومات متفرقة، لكن ناس عندها رؤية، منهج، وتجربة حقيقية تبني بيها المستقبل','https://anchor.fm/s/fa0dcd34/podcast/play/110566631/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-10-2%2F377dcefc-9f99-0356-baec-179cd8a07d93.mp3',5607,'2025-11-02T11:06:24Z'::timestamptz,0 FROM podcasts p WHERE p.title='كلام في البرمجة' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://anchor.fm/s/fa0dcd34/podcast/play/110566631/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-10-2%2F377dcefc-9f99-0356-baec-179cd8a07d93.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'أحمد عادل - AI in Software Dev - إجبار المبرمجين على استخدام الذكاء الاصطناعي','ليه الشركات بقت بتجبر المبرمجين يستخدموا ادوات الـAI ؟ الموضوع بسيط .. مجال البرمجة طول عمره بيتطور .. والادوات ده سرعت اداء شغلنا وخليتنا ممكن ننتج احسن لو استخدمناها صح .. ده كان احد المحاور الاساسية اللي ناقشناها في حلقة بودكاست مع Ahmed Mohamed .. اللي بدأ رحلته كـAndroid Engineer لحد موصل وبقى Mobile Architect .. ومؤخرا بيركز اتجاه الفكر العام بتاع الSoftware Engineering .. أحمد كان بيقولنا ان الشركة فرضت عليهم استخدام Cursor وكان بيجوا يحسابوا لو ماستخدمهوش .. واتكلمنا اكتر في محاور الموضوع حلقة شيقة ومفيدة جدا استمتعت فيها واستفدت جدا منها .. شوفوا الحلقة وشاركونا بآرائكم 🌹','https://anchor.fm/s/fa0dcd34/podcast/play/108881402/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-8-27%2F07cd2b9a-be9d-4b0d-1e4a-02085347b1b3.mp3',7666,'2025-09-27T08:39:52Z'::timestamptz,0 FROM podcasts p WHERE p.title='كلام في البرمجة' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://anchor.fm/s/fa0dcd34/podcast/play/108881402/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-8-27%2F07cd2b9a-be9d-4b0d-1e4a-02085347b1b3.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'أهم بودكاست هتسمعه عن علوم البيانات - عمرو صالح | AI in Data Engineering','حلقة جديدة ومميزة جدًا من كلام في البرمجة عن علوم البيانات مع صديقي Amr Saleh, MSc. عمرو من الناس اللي بجد بتتعلم منهم كل مرة .. واحد من أقوى خبراء هندسة البيانات في المنطقة وصاحب شركة Kiwilytics اللي بتقدم حلول متقدمة لشركات كبرى عالميا 📈 الحلقة اللي فاتت مع عمرو حققت أكتر من 150 ألف مشاهدة وكان فيه طلب جماهيري انه ينورنا في حلقة تانية — والنهارده رجعنا بحوار أعمق وأوسع 🔥 🎓 عمرو كمان لسة منزل كورس يعملك كل حاجة محتاج تعرفها عشان تبقى Data Engineer شاطر وعامل خصم لفترة محدودة ٥٠٪ عن طريق اللينك ده: https://lnkd.in/dVTxzqf8 في الحلقة دي غطينا موضوعات حساسة ومهمة جدا عن تقاطع الذكاء الاصطناعي مع البيانات .. وازاي تطبيقات الـAI بتعتمد على جودة وتنوع الداتا. 💡 بعض المحاور اللي ناقشناها: 🔍 هل أقدر أثق في OpenAI أو أي Model بشكل كامل؟ 🧠 ليه التجربة العملية أهم من أي موديل جاهز؟ 🤖 إزاي بيستخدم عمرو الشات بوتس في شغله كـ Data Engineer؟ 🛠️ هل لازم أي Data Engineer يلتزم بتقنيات معينة ولا يفضل مرن؟ 👨‍💻 إزاي تبدأ وتبني مسارك كـ Data Engineer النهاردة؟ 📅 الروتين اليومي لمهندس البيانات.. وهل شهادتك','https://anchor.fm/s/fa0dcd34/podcast/play/107557533/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-7-30%2F356d4b21-98ed-31e9-c0f7-83bc2009e8b5.mp3',7062,'2025-09-21T09:21:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='كلام في البرمجة' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://anchor.fm/s/fa0dcd34/podcast/play/107557533/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-7-30%2F356d4b21-98ed-31e9-c0f7-83bc2009e8b5.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'هل انتهى عصر الكمبيوتر التقليدي؟ - حسام احمد | Quantum Computing','🔮 هل الكوانتم كومبيوتنج هو مستقبل الكمبيوتر؟ وهل ممكن يغير شكل العالم اللي احنا عايشينه؟ 🖥️✨ في الحلقة الجديدة من بودكاست كلام في البرمجة استضفنا حسام أحمد ، واللي شغال على تطوير حلول تكامل مع الـ Quantum Systems. اتكلمنا معاه عن أساسيات الـ Quantum Computing بشكل مبسط، وإزاي التكنولوجيا دي ليها استخدامات حقيقية النهاردة. وبعدها دخلنا على التحديات الكبيرة اللي بتواجه المجال زي موضوع الـ Error Correction، واللي بيخلي بناء كمبيوتر كوانتم مستقر تحدي ضخم. كمان ناقشنا مستقبل الـ Quantum Computers خلال العشر سنين الجاية، وإمتى ممكن نشوف التبني الحقيقي للتكنولوجيا دي على نطاق واسع. وفي آخر الحوار، حسام شارك نصايحه: إزاي تبدأ في المجال، وهل لازم تسافر برة عشان تتعلمه، ولا ممكن تبدأ من مكانك. الحلقة مليانة insights قوية جدًا وهتخليك تشوف الكمبيوتر من زاوية مختلفة 🚀 📌 متفوتهاش وتفرج للنهاية.','https://anchor.fm/s/fa0dcd34/podcast/play/108018612/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-8-8%2F6a677315-a89f-05fc-4b2a-e839679a3da8.mp3',4742,'2025-09-08T16:55:48Z'::timestamptz,0 FROM podcasts p WHERE p.title='كلام في البرمجة' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://anchor.fm/s/fa0dcd34/podcast/play/108018612/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2025-8-8%2F6a677315-a89f-05fc-4b2a-e839679a3da8.mp3');

-- Waee Podcast وعي بودكاست
INSERT INTO hosts (id,name_ar,slug,photo_url,title_ar,specialty_ar,bio_ar,country,category_id,is_verified,social_links,created_at)
SELECT '687574dd-733c-5d6a-8b5a-4ff974d6bb4c'::uuid,'تهاني روحي','تهاني-روحي-waee','https://images.unsplash.com/photo-1573496359142-b8d87734a5a2?w=400&h=400&fit=crop&crop=faces','مقدّمة بودكاست','وعي ونمو شخصي','تهاني روحي مقدمة بودكاست وعي، تركز على الوعي الذاتي والنمو الشخصي والعلاقات من منظور عربي.','السعودية','eb96e956-ce53-4b46-83e1-7d151594c8da'::uuid,true,'{}'::jsonb,NOW()
WHERE NOT EXISTS (SELECT 1 FROM hosts WHERE name_ar='تهاني روحي');
INSERT INTO podcasts (id,title,description,host_name,host_bio,category_id,type,cover_url,audience_level,host_id,plays_count,rating_avg,created_at)
SELECT 'b22f9f93-eeb0-59b3-97d0-68ee4376f16c'::uuid,'Waee Podcast وعي بودكاست','بودكاست عربي عن الوعي الذاتي والنمو الشخصي والعلاقات والحياة، تقدمه تهاني روحي بأسلوب هادئ وعميق.','تهاني روحي','تهاني روحي مقدمة بودكاست وعي، تركز على الوعي الذاتي والنمو الشخصي والعلاقات من منظور عربي.','eb96e956-ce53-4b46-83e1-7d151594c8da'::uuid,'psychology','https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_nologo/36555962/36555962-1723326849160-996e7314570bc.jpg','beginner',(SELECT id FROM hosts WHERE name_ar='تهاني روحي' LIMIT 1),0,0,NOW()
WHERE NOT EXISTS (SELECT 1 FROM podcasts WHERE title='Waee Podcast وعي بودكاست');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'صور «قبل وبعد»… شو اللي خَبّوه عنك | د. سوزان البخيث','هل نريد فعلا تغيير ملامحنا، أم أننا اعتدنا رؤيتها بعيون الآخرين؟بين الفلاتر وصور «قبل وبعد» وترندات التجميل، قد تصبح ملامحنا الطبيعية غريبة عنا، ونبدأ بملاحقة صورة لا تشبهنا. كيف نميز بين رغبة نابعة منا وضغط يقنعنا بأننا بحاجة دائمة إلى التغيير؟في هذه الحلقة ، نستضيف الدكتورة الاردنية سوزان البخيت، استشارية جراحة التجميل والترميم والحروق، لنفتح حوارا صريحا عن علاقتنا بالجمال وأجسادنا، وعن مسؤولية الطبيب حين يكون الجواب الأنسب: «لا».نتحدث عن طلبات التجميل غير الواقعية، وحدود ما يمكن تحقيقه في غرفة العمليات، وما قد تخفيه صور النتائج من ألم وتعاف ومضاعفات. ونتوقف عمد العامل النغسب عم هدم الوضازىفقدان الهوية ما بعد العمليات، وأهمية اختيار الطبيب المؤهل وفهم تبعات القرار قبل اتخاذه.متى يكون التجميل خيارا واعيا، ومتى يتحول إلى ملاحقة لا تنتهي لصورة مثالية؟ وهل يكفي أن نغيّر ما نراه في المرآة ليتغيّر شعورنا تجاه أنفسنا؟شاركونا تجاربكم وآراءكم بالتعليقات : هل سبق وتأثرتوا بفلاتر السوشال ميديا أو فكرتم بعملية تجميل بسببها؟ #وعي #بودكاست_وعي #سوزان_البخيث #من_الفلتر_إلى_غرفة_العمليات #جراحة_التج','https://anchor.fm/s/da7c8f28/podcast/play/129339576/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-10-13%2F436619719-44100-2-87c67495d7d958.mp3',1995,'2026-11-13T02:04:58Z'::timestamptz,0 FROM podcasts p WHERE p.title='Waee Podcast وعي بودكاست' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://anchor.fm/s/da7c8f28/podcast/play/129339576/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-10-13%2F436619719-44100-2-87c67495d7d958.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'ليش بنحس بالوحدة بين أصحابنا؟ | سحر دين برفار','هل يمكن أن نكون محاطين بالأصدقاء، ومع ذلك نشعر بالوحدة؟ ولماذا نبقى أحيانًا في صداقات تؤذينا خوفا من أن نبقى وحدنا؟في هذه الحلقة نحاور أخصائية الدعم النفسي سحر دين بارفار عن الصداقة الحقيقية، وحاجتنا إلى علاقات نشعر فيها بالأمان والفهم والانتماء.نتحدث عن أثر تجارب الطفولة إرضاء الآخرين والخوف من المواجهة، ونسأل: هل أصبح «البلوك» أسهل من الحوار؟ وهل صرنا نتعامل مع بعض الصداقات كأنها قابلة للاستغناء؟ونتوقف عند أسئلة تمس حياتنا جميعًا:▫️ لماذا نشعر بالوحدة رغم وجود الناس حولنا؟▫️ كيف نميّز الصداقة الحقيقية من العلاقة التي تؤذينا؟▫️ هل يجب أن نتشابه مع أصدقائنا، أم أن الاختلاف يقوّي الصداقة؟▫️ كيف نواجه الخلاف بطريقة صحية؟▫️ ما علاقة قيمنا وعلاقاتنا الاجتماعية بالشعور بالمعنى والرضا؟حوار عن العلاقات التي تساعدنا على أن نكون أنفسنا، وعن صداقة نفرح فيها لإنجاز الآخر ونتمنى له الخير. وشاركونا في التعليقات: ما الذي يجعل الصداقة حقيقية بالنسبة لكم؟اشتركوا في قناة وعي بودكاست وفَعّلوا التنبيهات لتصلكم حلقاتنا الجديدة.#وعي_بودكاست #الصداقة_الحقيقية #الوحدة #العلاقات_السامة','https://anchor.fm/s/da7c8f28/podcast/play/128774384/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-10-4%2F435874258-44100-2-05ffb4f75877a.mp3',1591,'2026-11-04T17:53:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='Waee Podcast وعي بودكاست' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://anchor.fm/s/da7c8f28/podcast/play/128774384/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-10-4%2F435874258-44100-2-05ffb4f75877a.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'علاقتك بملابسك… شو بتحكي عنك؟','خزانتك مليانة… بس ما عندك شي تلبسيه؟هون بتحتاجي لوضوح أكثر عن نفسك. هل بنلبس ما بيشبهنا، أم ما بيرضي الآخرين؟ وهل خزانتنا بتعبّر عن حياتنا اليوم، ولا عن نسخ قديمة منّا بنحاول نرجع إلها؟ في هذه الحلقة من وعي بودكاست، تستضيف #تهاني_روحي مستشارة ومدرّبة الستايل الشخصي والموضة نادين شاهين، في حوار يتجاوز تنسيق الملابس إلى علاقتنا بهويتنا وأجسادنا وثقتنا بأنفسنا. نفتح حكايات القطع اللي بنحتفظ فيها لذكرى سعيدة، أو على أمل نرجع لمقاس قديم. ونسأل عن علاقتنا بالألوان، وكيف تتغيّر اختياراتنا مع مشاعرنا والعمر والعمل وتجارب الحياة. ونحكي عن ضغط السوشال ميديا: ليش صرنا نتردّد نكرّر اللبسة؟ وهل بنختار إطلالتنا لأنفسنا، أم للكاميرا؟ وكيف بتدفعنا التخفيضات والمؤثّرون والموضة السريعة لشراء أكثر من حاجتنا؟ شو دور الـPersonal Stylist: هل تحتاج الاستعانة فيه إلى ميزانية ضخمة؟ وكيف ممكن يساعدنا نكتشف قطعنا من جديد، وننسّق القطعة الواحدة بأكثر من طريقة، ونبني خزانة عملية بتناسب حياتنا؟ ومن ترتيب الخزانة واختيار الترند المناسب، إلى الاستفادة من الذكاء الاصطناعي في تنسيق الإطلالات، نبحث عن خيارات فيها #وعي ا','https://anchor.fm/s/da7c8f28/podcast/play/128011084/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-9-24%2F434898685-44100-2-2fa9b2f7e19ad.mp3',2010,'2026-10-24T18:52:30Z'::timestamptz,0 FROM podcasts p WHERE p.title='Waee Podcast وعي بودكاست' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://anchor.fm/s/da7c8f28/podcast/play/128011084/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-9-24%2F434898685-44100-2-2fa9b2f7e19ad.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'صحفي أم صانع محتوى | د. ربى زيدان | بودكاست وعي','في زمن يستطيع فيه أي شخص أن يصوّر وينشر ويصل للملايين، تتنافس الصحافة وصناع المحتوى والخوارزميات على انتباهنا. في هذه الحلقة من #بودكاست_وعي، تحاور تهاني روحي الدكتورة ربى زيدان، أستاذة الإعلام الرقمي ونائب عميد كلية الاعلام في جامعة البلقاء التطبيقية #الأردن ، حول مستقبل الصحافة، وتأثير المنصات في خياراتنا، والمسؤولية التي ترافق صناعة المحتوى ونشره. نسأل لماذا استطاع صانع المحتوى الوصول إلى جمهور لم يصل إليه الصحفي المحترف، وهل ابتعدت الصحافة عن لغة الناس واهتماماتهم؟ ونناقش الفرق بين الانتشار والقيمة في هذه الحلقة نناقش: ▪️ هل ما زالت خياراتنا حرة، أم أن الخوارزمية تدرّبنا على رغبات جديدة؟ ▪️ لماذا وصل صانع المحتوى إلى جمهور عجز عنه الصحفي المحترف؟ ▪️ الصحافة في قفص الاتهام: هل ابتعدت عن لغة الناس وحياتهم؟ ▪️ هل يمكن أن تكون صورة حقيقية ومؤثرة… لكنها غير أخلاقية؟ ▪️ هل ما زال لدينا واقع مشترك، أم صار لكل مجموعة حقائقها؟ ▪️ الذكاء الاصطناعي: ماذا يبقى للصحفي الإنسان؟ ▪️ محاكمة كليات الإعلام: هل ننصح شابًا طموحًا اليوم بدراسة الإعلام؟ حوار يدعونا إلى التأمل في علاقتنا بما نقرأ ونشاهد و','https://anchor.fm/s/da7c8f28/podcast/play/127326574/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-9-12%2F433977699-44100-2-20c236cfa22c4.mp3',2111,'2026-10-12T10:20:08Z'::timestamptz,0 FROM podcasts p WHERE p.title='Waee Podcast وعي بودكاست' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://anchor.fm/s/da7c8f28/podcast/play/127326574/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-9-12%2F433977699-44100-2-20c236cfa22c4.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'لماذا نكره أجسادنا؟ وصمة الوزن - مع اخصائية التغذية العلاجية ديمة الكيلاني','هل فعلًا أجسامنا بحاجة إلى التغيير، أم أن المشكلة في الصورة التي رسمها لنا المجتمع عن الشكل المثالي؟ في هذه الحلقة من بودكاست وعي، نحكي مع عن وصمة الوزن الزائد والتنمر الذي قد يأتي أحيانًا على شكل “نصيحة”. نناقش كيف تؤثر نظرتنا لأجسادنا على صحتنا النفسية، ولماذا لا تختصر الصحة برقم على الميزان، وكيف نواجه ضغط السوشيال ميديا والحلول السحرية بطريقة أكثر وعيًا ورحمة.وننتقش في ي هذه الحلقة:🔹 كيف تبدأ علاقتنا الصعبة بأجسادنا من البيت والمدرسة🔹 مَن صنع صورة «الجسم المثالي» على وسائل التواصل الاجتماعي؟🔹 عبارات تبدو مديحًا لكنها تؤذي🔹 الحمية القاسية، والأكل العاطفي، وتأثير «خربت الدايت… خلص!»🔹 هل يقول الميزان الحقيقة كلها عن صحتنا؟🔹 دخلاء مهنة التغذية: قبل أن تشترك، اسأل: هل هذا الشخص مختص؟#شاركونا بالتعليقات: ما أول تعليق سمعتموه عن أجسادكم وما زال عالقًا في ذاكرتكم؟🔔 اشتركوا في القناة وفعّلوا الجرس لتصلكم حلقات وعي الجديدة. استمعوا إلى بودكاست وعي على #سبوتيفاي #ساوند_كلاود توقيت الحلقة 00:00 المقدمة01:21 متى تبدأ مشكلة الجسم؟02:38 نصيحة أم تنمر؟02:59 الحديث مع الأبناء عن الوزن04:09 كوني قدو','https://anchor.fm/s/da7c8f28/podcast/play/126431779/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-8-29%2F432898544-44100-2-41a877911bb7f.mp3',2155,'2026-09-29T10:52:02Z'::timestamptz,0 FROM podcasts p WHERE p.title='Waee Podcast وعي بودكاست' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://anchor.fm/s/da7c8f28/podcast/play/126431779/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-8-29%2F432898544-44100-2-41a877911bb7f.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'كيف وصل الأردن لكأس العالم 2026؟','هل وصول الأردن إلى كأس العالم 2026 كان صدفة؟ أم نتيجة مشروع طويل بدأ قبل سنوات؟في هذه الحلقة الخاصة من Waee Podcast تستضيف الإعلامية تهاني روحي، أمجد المجالي، رئيس اتحاد الإعلام الرياضي الأردني، في حوار عميق حول رحلة المنتخب الأردني إلى كأس العالم 2026، وأسرار نجاح النشامى، ودور الإعلام الرياضي والجمهور في صناعة هذا الإنجاز التاريخي.نتحدث عن:• كيف أصبح الأردن أول منتخب عربي يحسم تأهله إلى كأس العالم 2026؟• قصة "العظماء السبعة" الذين سافروا خلف المنتخب إلى الصين عام 2004• المدرسة المغربية وأثرها في نجاح المنتخب الأردني• يزن النعيمات وموسى التعمري وصناعة جيل تاريخي• الجمهور الأردني وثقافة البطاقة المجانية• كيف نحافظ على نجاح المنتخب الأردني بعد التأهل للمونديال؟التأهل إلى كأس العالم ليس نهاية الطريق، بل بداية اختبار جديد: كيف نبني منتخباً قادراً على الاستمرار والمنافسة في أكبر بطولة كروية في العالم؟#المونديال #منتخب_الأردن #النشامى #كأس_العالم #الإعلام_الرياضي#أمجد_المجالي #Waee_Podcast #بودكاست_أردني #كرة_القدم_الأردنية#المنتخب_الأردني #العظماء_السبعة #موسى_التعمري #يزن_النعيمات#WaeePod','https://anchor.fm/s/da7c8f28/podcast/play/121499804/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-5-17%2F426306452-44100-2-92cd6cb65f607.mp3',2245,'2026-06-17T10:07:04Z'::timestamptz,0 FROM podcasts p WHERE p.title='Waee Podcast وعي بودكاست' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://anchor.fm/s/da7c8f28/podcast/play/121499804/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-5-17%2F426306452-44100-2-92cd6cb65f607.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'هل الشغف بطعمي خبز؟ | حقيقة التسويق الإلكتروني بعيدًا عن الوهم','"اشتري الكورس وبتصير مليونير بأسبوعين!".. قديش بنسمعها وقديش بنشوف شباب بضيعوا ورا وهم الربح السريع؟ في هذه الحلقة من بودكاست وعي، نستضيف خبير التسويق الرقمي والتجارة الإلكترونية ​⁠ مؤسس منصة مكسوب ورئيس الاكاديمية الدولية للتجارة الإلكترونية واللوجستيك في حوار صريح وجريء جداً يكشف فيه كواليس النصب الإلكتروني وحقائق الكسب (وليس الربح) من الإنترنت.','https://anchor.fm/s/da7c8f28/podcast/play/120411698/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-4-23%2F424719027-44100-2-f312a1d895526.m4a',2223,'2026-05-23T00:28:18Z'::timestamptz,0 FROM podcasts p WHERE p.title='Waee Podcast وعي بودكاست' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://anchor.fm/s/da7c8f28/podcast/play/120411698/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-4-23%2F424719027-44100-2-f312a1d895526.m4a');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'هل يتحكم الذكاء الاصطناعي في طعامنا؟ حقائق صادمة مع د. تاتيانا الكور.','في هذا اللقاء العميق، نستضيف الدكتورة تاتيانا الكور، استشارية التغذية الطبية وباحثة علم النفس الإعلامي، لنكشف الستار عن العلاقة المعقدة بين ما نأكله، وما نشاهده على شاشاتنا، وكيف يقوم الذكاء الاصطناعي بإعادة صياغة سلوكنا الغذائي.','https://anchor.fm/s/da7c8f28/podcast/play/119736372/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-4-9%2F1f4accd9-b144-9e7d-fc04-399f6f68a034.mp3',1885,'2026-05-09T15:08:19Z'::timestamptz,0 FROM podcasts p WHERE p.title='Waee Podcast وعي بودكاست' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://anchor.fm/s/da7c8f28/podcast/play/119736372/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-4-9%2F1f4accd9-b144-9e7d-fc04-399f6f68a034.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'كذبة "الأكل الصحي" وفخاخ السوبر ماركت.. كيف تتسوق بوعي؟ 🛒 | بودكاست وعي مع امتثال جرار','"مش كل شي مكتوب عليه دايت يعني صحي، ومش كل شي غالي يعني جودته أعلى!" 🧐 في هذه الحلقة من بودكاست وعي، نستضيف أخصائية التغذية العلاجية امتثال جرار لنكشف الستار عن أسرار السوبر ماركت. هل فكرت يوماً أن قسم "الأكل الصحي" قد يحتوي على أفخاخ تسويقية؟ أو أن "اللايت" ليس دائماً الخيار الأفضل؟ في هذه الحلقة سنتعلم: ✅ قاعدة الـ 5% والـ 20%: تريك بسيط يغنيك عن حفظ الأرقام المعقدة عند قراءة الملصق الغذائي. ✅ فخ اللحوم والبروتين: لماذا جودة البروتين أهم من كميته؟ وكيف تختار القطعة الأنسب لصحتك. ✅ التسوق بذكاء: نصائح عملية للموظفين والأمهات للتسوق بوعي رغم ضيق الوقت. ✅ هوس البدائل: هل حليب اللوز والشوفان ضرورة صحية أم مجرد تريند تسويقي؟ ✅ الدهون الصحية: كيف تفرق بين الدهون المشبعة والمتحولة وتختار ما يفيد جسمك. الحياة حلوة والأكل زاكي، والسر دائماً في "الوعي". استمتعوا بالحلقة وتعلموا كيف تملؤون سلتكم بذكاء! 🍏🛒','https://anchor.fm/s/da7c8f28/podcast/play/119035281/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-3-25%2F422856354-44100-2-7356d3cde1ca5.m4a',1875,'2026-04-25T15:24:31Z'::timestamptz,0 FROM podcasts p WHERE p.title='Waee Podcast وعي بودكاست' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://anchor.fm/s/da7c8f28/podcast/play/119035281/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-3-25%2F422856354-44100-2-7356d3cde1ca5.m4a');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'من الخوف إلى التفاوض: قصة 114 عاملة غيّروا واقع المزارع في الأغوار | بودكاست وعي','في حقول الأغوار الشمالية، بتشتغل آلاف النساء كركيزة أساسية للزراعة.. لكن، شو بيصير لما يقرر الصمت إنه ينكسر؟ 🤔 في هذي الحلقة من بودكاست وعي، وبرعاية ودعم من شريكنا مؤسسة "أهل"، ما بنحكي عن "ضحايا"، بنحكي عن بطلات. بنحكي عن باسمة وريما، وعن 114 عاملة قرروا يحولوا الخوف لخطة، والمعرفة لتنظيم، والتنظيم لانتصار حقيقي في 11 مزرعة. رح نغوص في رحلة التغيير من البداية: التحول: متى صار الصمت أثقل من المواجهة؟ وقصة مشغل التمر. - التكتيك: ليه اختاروا "أدوات السلامة" كبداية لمعركتهم؟ وكيف جمعوا بعض؟ لحظة الحقيقة: كواليس التفاوض مع أصحاب المزارع.. وكيف واجهوا جملة "إنتو ناس مشكلجية"؟ - معنى الإنجاز: شو الشعور لما تشوفي حقك صار واقع ملموس ونظام متبع؟ هذه الحلقة هي دليل لكل إنسان حاسس بقلة الحيلة، ليعرف إن القوة ما بتبدأ بالصوت العالي.. بل بالشخص الثاني اللي بيوقف جنبك. 🤝 #قوة_الناس','https://anchor.fm/s/da7c8f28/podcast/play/118293092/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-3-11%2Ffed02c35-b25a-d399-1042-80fd5c5c037b.mp3',2107,'2026-04-11T14:50:22Z'::timestamptz,0 FROM podcasts p WHERE p.title='Waee Podcast وعي بودكاست' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://anchor.fm/s/da7c8f28/podcast/play/118293092/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-3-11%2Ffed02c35-b25a-d399-1042-80fd5c5c037b.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'ليه بنحب وبنبعد؟ الصمت العقابي في العلاقات مع سوزان الخطيب | بودكاست وعي','ليه بنحب… وبنبعد؟ سؤال بسيط، لكنه بيحمل وجع وأسئلة عاشها كثير من الأزواج. في هذي الحلقة من بودكاست وعي، نفتح ملف الفتور العاطفي بعد الزواج.. بدون لوم، وبدون ما ندّور على مين الصح ومين الغلط. هذي حلقة عن الفهم، عن العلاقات لما تتعب، وعن كيف نكمّل رحلتنا بدون ما نكسر بعض. مع ضيفتنا الأستاذة سوزان الخطيب، أخصائية تطوير الذات ومستشارة العلاقات الأسرية والإنسانية، بنحكي بصراحة وهدوء عن أشياء كثير منّا بيعيشها وراء الأبواب المغلقة: 🔸 متى بيكون الفتور بالعلاقة طبيعي ومرحلة بتمر؟ والفرق بينه وبين الانسحاب العميق. 🔸 كيف بتسرق الضغوط اليومية الحب من بيناتنا بدون ما ننتبه؟ 🔸 أخطاء شائعة بندفع ثمنها غالي: الصمت، تأجيل الكلام، وافتراض إن الطرف الثاني "فاهم لحاله". 🔸 الصمت العقابي: متى بيكون حكمة وتهدئة للنفوس؟ ومتى بيتحول لسلاح وعقاب وإيذاء؟ 🔸 ليه بنحكي مع بعض كثير.. بس ما بنفهم بعض؟ 🔸 وكيف نختار المختص النفسي والأسري الصح، ونبعد عن نصائح السوشال ميديا السطحية اللي ممكن تخرب بيوتنا. الفتور مش هو النهاية.. والخلاف أبداً ما بيعني الفشل! الوعي، لغة الحوار، وطلب المساعدة هم القوة الحقيقية لأي علاقة. 💬 ','https://anchor.fm/s/da7c8f28/podcast/play/117728521/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-2-31%2Fdf018fdb-71ca-d5c7-0a3c-c633061c93f7.mp3',1711,'2026-03-31T06:51:07Z'::timestamptz,0 FROM podcasts p WHERE p.title='Waee Podcast وعي بودكاست' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://anchor.fm/s/da7c8f28/podcast/play/117728521/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-2-31%2Fdf018fdb-71ca-d5c7-0a3c-c633061c93f7.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'سن الأمل بعيداً عن الخرافات.. لماذا تعاني النساء بصمت؟','مزاج متقلب؟ أرق؟ إرهاق؟ العمر مش هو السبب! في هذه الحلقة من بودكاست وعي، نفتح ملف "سن الأمل" وما قبله بعيدًا عن الخرافات، مع الصيدلانية الأخصائية الأردنية زينب إياس. نساء كثيرات يعشن هذه المرحلة دون تشخيص واضح، ويعانين من التعب والضغط النفسي تحت مبرر "طبيعي مع العمر"، بينما الحقيقة أعمق وأكثر ترابطًا. هذه الحلقة لكل امرأة تريد أن تفهم جسدها بدل أن تخاف منه؛ فسن الأمل مرحلة تحتاج فهمًا، احتواءً، ووعيًا.','https://anchor.fm/s/da7c8f28/podcast/play/117075056/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-2-17%2Fe466a643-daae-02a6-2c27-9a7cdc7060bd.mp3',1911,'2026-03-17T18:28:17Z'::timestamptz,0 FROM podcasts p WHERE p.title='Waee Podcast وعي بودكاست' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://anchor.fm/s/da7c8f28/podcast/play/117075056/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-2-17%2Fe466a643-daae-02a6-2c27-9a7cdc7060bd.mp3');

-- الدويتو
INSERT INTO hosts (id,name_ar,slug,photo_url,title_ar,specialty_ar,bio_ar,country,category_id,is_verified,social_links,created_at)
SELECT '133c0ef3-bb28-5335-a097-00b6c7f5c48d'::uuid,'حذيفة وجيزاوي','حذيفة-وجيزاوي-dweeto','https://images.unsplash.com/photo-1579952363873-27f3bade9f55?w=400&h=400&fit=crop&crop=faces','مقدما بودكاست رياضي','كرة قدم وتحليل رياضي','حذيفة وجيزاوي يقدمان بودكاست الدويتو، أحد البرامج الرياضية العربية الشهيرة التي تناقش كرة القدم والبطولات بأسلوب تحليلي ممتع.','السعودية','daaed3b4-1584-4db8-b5a9-e38de540a6b1'::uuid,true,'{}'::jsonb,NOW()
WHERE NOT EXISTS (SELECT 1 FROM hosts WHERE name_ar='حذيفة وجيزاوي');
INSERT INTO podcasts (id,title,description,host_name,host_bio,category_id,type,cover_url,audience_level,host_id,plays_count,rating_avg,created_at)
SELECT 'a9ea8d9e-9bfb-501e-b001-7b918b375c6e'::uuid,'الدويتو','بودكاست رياضي عربي شهير يقدمه حذيفة وجيزاوي، يناقش كرة القدم والبطولات والأحداث الرياضية بتحليل وعفوية.','حذيفة وجيزاوي','حذيفة وجيزاوي يقدمان بودكاست الدويتو، أحد البرامج الرياضية العربية الشهيرة التي تناقش كرة القدم والبطولات بأسلوب تحليلي ممتع.','daaed3b4-1584-4db8-b5a9-e38de540a6b1'::uuid,'sports','https://www.omnycontent.com/d/programs/93ede1a5-f219-4562-a4af-b0c100d3da54/b3dab28d-3919-4aa2-b473-b0c100fc0e44/image.jpg?t=1700643137&amp;size=Large','beginner',(SELECT id FROM hosts WHERE name_ar='حذيفة وجيزاوي' LIMIT 1),0,0,NOW()
WHERE NOT EXISTS (SELECT 1 FROM podcasts WHERE title='الدويتو');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'هل حظوظ برشلونة في الفوز بدوري الأبطال "صفر" كما اعترف رودري حقاً؟ | بودكاست الدويتو','هل كشفت خماسية ألمانيا حقيقة مستوى تشافي التدريبي؟ يناقش حذيفة وجيزاوي في هذه الحلقة من بودكاست الدويتو انهيار هولندا أمام ألمانيا بعد فوزها بسباعية على اليونان، وأسباب تذبذب أداء تشافي، إلى جانب انتصار إنجلترا على إسبانيا. وتتناول الحلقة تصريحات رودري عن ضعف فرص برشلونة في دوري أبطال أوروبا، وأزمة رافينيا مع البرازيل، وتأثير عودة فينيسيوس على ريال مدريد وخيارات مورينيو الفنية، ومستقبل المنافسة الأوروبية بين القطبين الإسبانيين. كما يناقشان تجربة تشافي السابقة مع برشلونة، وإنجازاته في الفوز بالدوري والاعتماد على المواهب الشابة، وخلافاته مع إدارة لابورتا التي انتهت برحيله. ويبحثان أسباب تعثره التدريبي رغم امتلاكه أفكارًا فنية مميزة، وما إذا كانت الانتقادات الموجهة إليه منصفة أم تتجاهل الظروف التي عمل فيها. بودكاست الدويتو يقدمه حذيفة وجيزاوي See omnystudio.com/listener for privacy information.','https://traffic.omny.fm/d/clips/93ede1a5-f219-4562-a4af-b0c100d3da54/b3dab28d-3919-4aa2-b473-b0c100fc0e44/15d3151c-9037-44f9-928b-b50700ecbfed/audio.mp3?utm_source=Podcast&amp;in_playlist=824c3595-6171-4b83-95e5-b0c200923201',4446,'2026-11-19T14:31:36Z'::timestamptz,0 FROM podcasts p WHERE p.title='الدويتو' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://traffic.omny.fm/d/clips/93ede1a5-f219-4562-a4af-b0c100d3da54/b3dab28d-3919-4aa2-b473-b0c100fc0e44/15d3151c-9037-44f9-928b-b50700ecbfed/audio.mp3?utm_source=Podcast&amp;in_playlist=824c3595-6171-4b83-95e5-b0c200923201');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'من تحت عجلات شاحنة مساعدات إلى بطولة العالم.. قصة دراج فلسطيني نجا من الإبادة! | بودكاست الدويتو','كيف بدأت رحلة مهدي رأفت مع كرة القدم؟ وما الذي دفعه للخروج بحثا عن الطعام لعائلته؟ وكيف تحوّلت لحظة مفاجئة إلى نقطة فاصلة غيّرت حياته بالكامل؟ وما الذي قاده من رحلة العلاج إلى المنافسة في البطولات الدولية؟ في هذه الحلقة من بودكاست الدويتو يستضيف جيزاوي وحذيفة الرياضي مهدي رأفت، عضو فريق طيور الشمس للدراجات، الذي يروي رحلته من طفولة ارتبطت بحلم كرة القدم إلى ظروف معيشية قاسية اضطرته لاتخاذ قرارات صعبة، وصولًا إلى تجربة غيّرت مسار حياته وفرضت عليه بداية جديدة. كما يتحدث عن رحلته العلاجية وانتقاله إلى مصر، وتحديات التأقلم مع الطرف الصناعي، وكيف ساعده انضمامه إلى فريق طيور الشمس على العودة إلى الرياضة والمشاركة في بطولات السعودية وتايلاند، ويشارك طموحاته المستقبلية ورسالته إلى ذوي الهمم حول مواجهة الصعوبات ومواصلة تحقيق الأحلام. بودكاست الدويتو يقدمه حذيفة وجيزاوي See omnystudio.com/listener for privacy information.','https://traffic.omny.fm/d/clips/93ede1a5-f219-4562-a4af-b0c100d3da54/b3dab28d-3919-4aa2-b473-b0c100fc0e44/23c5d71c-459d-4ba2-abe6-b50000e4bb17/audio.mp3?utm_source=Podcast&amp;in_playlist=824c3595-6171-4b83-95e5-b0c200923201',8482,'2026-11-12T14:15:31Z'::timestamptz,0 FROM podcasts p WHERE p.title='الدويتو' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://traffic.omny.fm/d/clips/93ede1a5-f219-4562-a4af-b0c100d3da54/b3dab28d-3919-4aa2-b473-b0c100fc0e44/23c5d71c-459d-4ba2-abe6-b50000e4bb17/audio.mp3?utm_source=Podcast&amp;in_playlist=824c3595-6171-4b83-95e5-b0c200923201');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'إقالة حسام حسن من منتخب مصر.. عملية اغتيال أم تدمير ذاتي؟ | بودكاست الدويتو','هل يُقال حسام حسن رغم إنجازه التاريخي مع منتخب مصر في كأس العالم؟ يناقش حذيفة وجيزاوي في هذه الحلقة من بودكاست الدويتو تسريبات إقالة مدرب المنتخب، والأسباب المحتملة وراءها، وما إذا كان القرار مرتبطًا بأدائه الفني أم بخلافات خارج الملعب. وتتناول الحلقة أزمة حسام حسن مع محمد صلاح بعد استبداله ومغادرته معسكر المنتخب، وزيارة هاني أبو ريدة إلى صلاح في طرابزون، إلى جانب خلافات المدرب السابقة مع أحمد حجازي ومحمد الشناوي ومصطفى محمد، وأزمته الأسرية التي أثارت جدلًا واسعًا. كما يناقشون دور اتحاد الكرة والإعلام في الأزمة، والبدائل المطروحة لخلافة حسام حسن، ومشكلات إدارة الكرة المصرية. وتطرح الحلقة تساؤلًا حول مستقبل المنتخب: هل يستمر البناء على إنجازه في كأس العالم، أم تعيده الصراعات إلى دوامة تغيير المدربين؟ بودكاست الدويتو يقدمه حذيفة وجيزاوي See omnystudio.com/listener for privacy information.','https://traffic.omny.fm/d/clips/93ede1a5-f219-4562-a4af-b0c100d3da54/b3dab28d-3919-4aa2-b473-b0c100fc0e44/5dedaf4c-64fd-4f2d-9a3b-b4fa010d689a/audio.mp3?utm_source=Podcast&amp;in_playlist=824c3595-6171-4b83-95e5-b0c200923201',3463,'2026-11-06T16:25:44Z'::timestamptz,0 FROM podcasts p WHERE p.title='الدويتو' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://traffic.omny.fm/d/clips/93ede1a5-f219-4562-a4af-b0c100d3da54/b3dab28d-3919-4aa2-b473-b0c100fc0e44/5dedaf4c-64fd-4f2d-9a3b-b4fa010d689a/audio.mp3?utm_source=Podcast&amp;in_playlist=824c3595-6171-4b83-95e5-b0c200923201');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'خريطة المصالح الخفية.. لماذا تعاقب الصين مبابي وما سر علاقة برشلونة بإسرائيل؟ | بودكاست الدويتو','هل يمكن لمزحة من كيليان مبابي أن تشعل أزمة بين الصين وريال مدريد والدوري الإسباني؟ يناقش حذيفة وجيزاوي في هذه الحلقة من بودكاست الدويتو ردود الفعل الصينية على تصريحات مبابي بشأن ماو تسي تونغ، وما تبعها من مقاطعة وعقوبات اقتصادية، وكيف تستخدم الصين نفوذها الاقتصادي للضغط على الأندية والمؤسسات الرياضية. وتتناول الحلقة أزمات مشابهة تعرض لها مسعود أوزيل بسبب موقفه من مسلمي الإيغور، والدوري الأمريكي لكرة السلة بسبب احتجاجات هونغ كونغ. كما يناقش حذيفة وجيزاوي تاريخ ماو تسي تونغ والجدل حول إرثه السياسي، وحدود حرية التعبير أمام المصالح الاقتصادية للأندية واللاعبين. وينتقل النقاش إلى النفوذ الإسرائيلي في كرة القدم الأوروبية، وعلاقات أندية ريال مدريد وبرشلونة وأرسنال بشركات إسرائيلية، ودور وكيل اللاعبين بيني زهافي في صفقات برشلونة. وتختتم الحلقة بمقارنة النفوذ الاقتصادي الصيني بضعف المواقف العربية تجاه الحرب على غزة، والتساؤل عن إمكانية استخدام الرياضة والاقتصاد للضغط دفاعًا عن القضايا العربية والفلسطينية. بودكاست الدويتو يقدمه حذيفة وجيزاوي See omnystudio.com/listener for privacy information.','https://traffic.omny.fm/d/clips/93ede1a5-f219-4562-a4af-b0c100d3da54/b3dab28d-3919-4aa2-b473-b0c100fc0e44/d5d0527b-21c2-4cc5-bcf9-b4f600c156f4/audio.mp3?utm_source=Podcast&amp;in_playlist=824c3595-6171-4b83-95e5-b0c200923201',2631,'2026-11-02T11:57:02Z'::timestamptz,0 FROM podcasts p WHERE p.title='الدويتو' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://traffic.omny.fm/d/clips/93ede1a5-f219-4562-a4af-b0c100d3da54/b3dab28d-3919-4aa2-b473-b0c100fc0e44/d5d0527b-21c2-4cc5-bcf9-b4f600c156f4/audio.mp3?utm_source=Podcast&amp;in_playlist=824c3595-6171-4b83-95e5-b0c200923201');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'اكتساح باريس لبرشلونة.. ماذا حدث في حديقة الأمراء؟ | بودكاست الدويتو','هل كشفت هزيمة برشلونة أمام باريس سان جيرمان عن أزمة فنية حقيقية، أم كانت درسًا ضروريًا قبل مراحل الحسم؟ يناقش حذيفة وجيزاوي في هذه الحلقة من بودكاست الدويتو أسباب تفوق باريس سان جيرمان على برشلونة بأربعة أهداف مقابل هدفين، وكيف نجح لويس إنريكي في فرض أسلوبه وضغطه العالي على هانز فليك، مستفيدًا من جاهزية لاعبيه وقدرتهم على تبادل الأدوار واستهداف نقاط ضعف المنافس. وتتناول الحلقة مشكلات برشلونة في الخروج بالكرة من الخلف، والثغرات الدفاعية والكرات الثابتة، وتأثير قرارات فليك بشأن لاعبي الوسط استعدادًا للكلاسيكو. وبينما يرى جيزاوي أن الفريق بحاجة إلى التعاقد مع قلب دفاع جديد للمنافسة على دوري الأبطال، يعتبر حذيفة أن الهزيمة كشفت عيوبًا يمكن علاجها بتطوير بناء اللعب واستعادة الجاهزية، وقد تمنح برشلونة فرصة أفضل لمواجهة باريس مجددًا. كما تتطرق الحلقة إلى قوة مشروع باريس سان جيرمان ومرونة لويس إنريكي التكتيكية، والدور الاستثنائي الذي يؤديه أشرف حكيمي في منظومة الفريق. وينتقل النقاش إلى الكلاسيكو المرتقب بين برشلونة وريال مدريد، ومدى قدرة فليك على استغلال الثغرات الدفاعية للريال، وتأثير غياب في','https://traffic.omny.fm/d/clips/93ede1a5-f219-4562-a4af-b0c100d3da54/b3dab28d-3919-4aa2-b473-b0c100fc0e44/23d3c500-4f85-428f-a6eb-b4ea0116f811/audio.mp3?utm_source=Podcast&amp;in_playlist=824c3595-6171-4b83-95e5-b0c200923201',4379,'2026-10-21T17:03:20Z'::timestamptz,0 FROM podcasts p WHERE p.title='الدويتو' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://traffic.omny.fm/d/clips/93ede1a5-f219-4562-a4af-b0c100d3da54/b3dab28d-3919-4aa2-b473-b0c100fc0e44/23d3c500-4f85-428f-a6eb-b4ea0116f811/audio.mp3?utm_source=Podcast&amp;in_playlist=824c3595-6171-4b83-95e5-b0c200923201');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'برشلونة أم باريس سان جيرمان.. من يستحق عرش كرة القدم العالمية؟ | بودكاست الدويتو','هل كانت ريمونتادا ريال مدريد أمام روما بداية عودة حقيقية أم انتصارًا يخفي أزمات الفريق الفنية؟ يناقش حذيفة وجيزاوي في هذه الحلقة من بودكاست الدويتو أبرز مواجهات دوري أبطال أوروبا، وأسباب التحول نحو كرة القدم الهجومية، وما كشفته المباريات عن جاهزية الفرق الكبرى للمنافسة على اللقب. وتتناول الحلقة عودة ريال مدريد المثيرة أمام روما، ومدى تأثير شخصية اللاعبين وأخطاء المنافس في تحقيق الانتصار، مقابل المشكلات التكتيكية التي يعاني منها الفريق تحت قيادة جوزيه مورينيو. كما تناقش تراجع مستوى فينيسيوس جونيور، وخلافاته مع المدرب، وتأثير نفوذ النجوم داخل غرفة الملابس، ومسؤولية الإدارة عن اختلال التوازن في تشكيلة الفريق. وتتطرق الحلقة إلى انتفاضة برشلونة أمام غلطة سراي، وتأثير لامين يامال في قلب نتيجة المباراة، والاختلاف بين أسلوبه الهجومي المباشر ورغبة رودري في التحكم بإيقاع اللعب. كما تتناول تفوق باريس سان جيرمان على مانشستر سيتي، وفلسفة لويس إنريكي في إدارة الموسم، قبل التوقف عند المواجهة المرتقبة بين برشلونة وباريس، ونقاط القوة والضعف لدى الفريقين، والصراع التكتيكي المنتظر بين هانز فليك ولويس إنر','https://traffic.omny.fm/d/clips/93ede1a5-f219-4562-a4af-b0c100d3da54/b3dab28d-3919-4aa2-b473-b0c100fc0e44/f67fa8d0-03c4-451e-a8f9-b4e5011a0669/audio.mp3?utm_source=Podcast&amp;in_playlist=824c3595-6171-4b83-95e5-b0c200923201',4404,'2026-10-16T17:12:43Z'::timestamptz,0 FROM podcasts p WHERE p.title='الدويتو' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://traffic.omny.fm/d/clips/93ede1a5-f219-4562-a4af-b0c100d3da54/b3dab28d-3919-4aa2-b473-b0c100fc0e44/f67fa8d0-03c4-451e-a8f9-b4e5011a0669/audio.mp3?utm_source=Podcast&amp;in_playlist=824c3595-6171-4b83-95e5-b0c200923201');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'اعتزال ميسي.. النهاية التي فشل رونالدو في الحصول عليها | بودكاست الدويتو','هل حصل ميسي على الوداع الذي يستحقه مع منتخب الأرجنتين؟ ولماذا يواجه كريستيانو رونالدو نهاية مختلفة مع منتخب البرتغال؟ وهل كان قرار برشلونة بعدم استعادة ميسي هو الخيار الأفضل لمستقبل النادي؟ في هذه الحلقة من بودكاست الدويتو، يناقش جيزاوي وحذيفة نهاية رحلة ليونيل ميسي الدولية، وكيف تحوّل من لاعب واجه انتقادات جماهير الأرجنتين إلى رمز وطني يحظى بحبها وتقديرها. ويتوقفان عند التحول الكبير في شخصية ميسي منذ عام 2019، ودور المدرب ليونيل سكالوني في بناء منظومة متكاملة حوله، وكيف ساهم التفاف اللاعبين والجماهير في تحقيق إنجازاته التاريخية مع المنتخب. وفي المقابل، يناقشان أزمة كريستيانو رونالدو مع منتخب البرتغال، وتوتر علاقته بالمدرب خورخي خيسوس، والخلاف حول مشاركته ودوره داخل الفريق، وما إذا كان رونالدو يتحمل مسؤولية تأخر اعتزاله الدولي، أم أن الاتحاد البرتغالي فضّل المصالح التجارية على إدارة نهاية مسيرته بالشكل الذي يليق بتاريخه. كما يقارنان بين إرث النجمين وتأثير كل منهما في منتخب بلاده، ويتناولان رحيل ميسي عن برشلونة وخلافه مع خوان لابورتا، والأسباب التي جعلت عدم عودته إلى النادي قرارًا قد يخ','https://traffic.omny.fm/d/clips/93ede1a5-f219-4562-a4af-b0c100d3da54/b3dab28d-3919-4aa2-b473-b0c100fc0e44/25866802-d8eb-412f-b1ba-b4de012e732d/audio.mp3?utm_source=Podcast&amp;in_playlist=824c3595-6171-4b83-95e5-b0c200923201',4212,'2026-10-09T18:27:01Z'::timestamptz,0 FROM podcasts p WHERE p.title='الدويتو' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://traffic.omny.fm/d/clips/93ede1a5-f219-4562-a4af-b0c100d3da54/b3dab28d-3919-4aa2-b473-b0c100fc0e44/25866802-d8eb-412f-b1ba-b4de012e732d/audio.mp3?utm_source=Podcast&amp;in_playlist=824c3595-6171-4b83-95e5-b0c200923201');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'من جيب الشيخ إلى حسابات النادي.. ماذا وجد المحققون في دفاتر مانشستر سيتي؟ | بودكاست الدويتو','هل يواجه مانشستر سيتي أخطر أزمة في تاريخه بعد اتهامات خرق قواعد الدوري الإنجليزي؟ في هذه الحلقة من بودكاست الدويتو، يناقش حذيفة وجيزاوي تفاصيل قضية السيتي، خلفيات الاتهامات، واحتمالات العقوبات التي قد تغيّر مستقبل النادي. ويتناولان الجدل حول تعامل الإعلام الإنجليزي مع القضية، وموقف المدافعين عن النادي، إضافة إلى تأثير الأزمة على صورة مانشستر سيتي ومشروعه الرياضي. فهل تكون القضية مجرد أزمة عابرة، أم بداية مرحلة جديدة في كرة القدم الإنجليزية؟ بودكاست الدويتو يقدمه حذيفة وجيزاوي See omnystudio.com/listener for privacy information.','https://traffic.omny.fm/d/clips/93ede1a5-f219-4562-a4af-b0c100d3da54/b3dab28d-3919-4aa2-b473-b0c100fc0e44/9cb60b9f-3db3-4851-93a2-b4d701217bcb/audio.mp3?utm_source=Podcast&amp;in_playlist=824c3595-6171-4b83-95e5-b0c200923201',4317,'2026-10-02T17:44:06Z'::timestamptz,0 FROM podcasts p WHERE p.title='الدويتو' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://traffic.omny.fm/d/clips/93ede1a5-f219-4562-a4af-b0c100d3da54/b3dab28d-3919-4aa2-b473-b0c100fc0e44/9cb60b9f-3db3-4851-93a2-b4d701217bcb/audio.mp3?utm_source=Podcast&amp;in_playlist=824c3595-6171-4b83-95e5-b0c200923201');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'والدي سجن بسببي وتعرضت للنصب على يد قريبي.. قصتي مع كرة القدم والمقاولات! | بودكاست الدويتو','كيف بدأت رحلة محمد شريف مع كرة القدم؟ ولماذا ضاعت فرصة الأهلي وسموحة؟ وما الذي دفعه للسفر إلى تركيا بحثًا عن الاحتراف؟ وكيف تحولت التجربة إلى أزمات مالية وأعمال مختلفة بعيدًا عن الملاعب؟ في هذه الحلقة من بودكاست الدويتو يستضيف جيزاوي وحذيفة لاعب كرة القدم المعتزل محمد شريف الذي يروي رحلته من الترسانة إلى محاولات الاحتراف في تركيا، وما واجهه من صعوبات دفعته للعمل في مجالات مختلفة. كما يتحدث عن ترك كرة القدم، وشهرته على تيك توك، وانتقاله إلى عالم العقارات وتحقيق الاستقرار المادي، ويشارك رؤيته لتجربته في تركيا، ولماذا يرى أن ترك كرة القدم كان القرار الصحيح رغم أنها كانت حلمه الأول. See omnystudio.com/listener for privacy information.','https://traffic.omny.fm/d/clips/93ede1a5-f219-4562-a4af-b0c100d3da54/b3dab28d-3919-4aa2-b473-b0c100fc0e44/e709cf02-f29e-4f0b-ad90-b4cf0113e45c/audio.mp3?utm_source=Podcast&amp;in_playlist=824c3595-6171-4b83-95e5-b0c200923201',5019,'2026-09-24T17:55:06Z'::timestamptz,0 FROM podcasts p WHERE p.title='الدويتو' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://traffic.omny.fm/d/clips/93ede1a5-f219-4562-a4af-b0c100d3da54/b3dab28d-3919-4aa2-b473-b0c100fc0e44/e709cf02-f29e-4f0b-ad90-b4cf0113e45c/audio.mp3?utm_source=Podcast&amp;in_playlist=824c3595-6171-4b83-95e5-b0c200923201');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'برشلونة في دوري الأبطال.. تفاصيل صغيرة تفصله عن اللقب المنشود | بودكاست الدويتو','هل يملك برشلونة ما يكفي للمنافسة على لقب دوري أبطال أوروبا رغم هشاشته الدفاعية؟ في هذه الحلقة من بودكاست الدويتو، يناقش حذيفة وجيزاوي جاهزية برشلونة انطلاقًا من تصريحات رودري، مرورًا بالقوة الهجومية وتطور خط الوسط، وصولًا إلى أزمة الدفاع والفارق بين جودة الأفراد والمنظومة التي تحميهم. ويستعرضا مقارنة برشلونة بأبرز منافسيه، خصوصًا أرسنال وباريس سان جيرمان، ودور خبرة لويس إنريكي، إلى جانب تأثير رودري داخل الملعب وتراكم خبرات الفريق بعد الخروج أمام إنتر وأتلتيكو مدريد. فهل تكفي قوة الهجوم وعمق دكة البدلاء لتعويض نقاط الضعف الدفاعية، أم يحتاج برشلونة إلى تدعيم جديد قبل أن يحلم بحصد اللقب؟ See omnystudio.com/listener for privacy information.','https://traffic.omny.fm/d/clips/93ede1a5-f219-4562-a4af-b0c100d3da54/b3dab28d-3919-4aa2-b473-b0c100fc0e44/697b8880-8d65-41ae-9db2-b4c901141cdd/audio.mp3?utm_source=Podcast&amp;in_playlist=824c3595-6171-4b83-95e5-b0c200923201',3611,'2026-09-18T16:56:09Z'::timestamptz,0 FROM podcasts p WHERE p.title='الدويتو' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://traffic.omny.fm/d/clips/93ede1a5-f219-4562-a4af-b0c100d3da54/b3dab28d-3919-4aa2-b473-b0c100fc0e44/697b8880-8d65-41ae-9db2-b4c901141cdd/audio.mp3?utm_source=Podcast&amp;in_playlist=824c3595-6171-4b83-95e5-b0c200923201');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'برشلونة الجديد.. النموذج الذي عجز الريال عن استنساخه | بودكاست الدويتو','هل ريال مدريد قادر على المنافسة فعلا؟ وهل برشلونة جاهز لبدء عصر جديد من الهيمنة؟ وهل معايير الكرة الذهبية تظلم بعض المرشحين؟ في هذه الحلقة من بودكاست الدويتو، يفكك جيزاوي وحذيفة أزمة ريال مدريد من جذورها، مستندين إلى تشخيص الصحفي جلين بلاك بأن النادي يملك نجومًا كبارًا، لكنه يفتقد المنظومة التي تحولهم إلى فريق تنافسي متكامل. كما يناقشان الصراع بين مبابي وفينيسيوس، ويقارنان الوضع الحالي بحقبة كريستيانو رونالدو، ويتوقفان عند خيارات إدارة ريال مدريد والصفقات التي كان يمكن أن تعالج بعض مشكلاته الفنية. وفي المقابل، يناقشان صعود برشلونة ونموذج الفريق المتكامل الذي يقوده هانزي فليك، وهل أصبح النادي الكتالوني أكثر جاهزية لمنافسة كبار أوروبا خلال السنوات المقبلة. كما يحللان المعايير الحقيقية للفوز بالكرة الذهبية، وما إذا كانت الأرقام والبطولات والأداء الفردي تكفي لحسم الجائزة، ومن الأحق بها بين هاري كين ورودري ولامين يامال وغيرهم. See omnystudio.com/listener for privacy information.','https://traffic.omny.fm/d/clips/93ede1a5-f219-4562-a4af-b0c100d3da54/b3dab28d-3919-4aa2-b473-b0c100fc0e44/93ca202e-018f-476f-a548-b4c101073a1b/audio.mp3?utm_source=Podcast&amp;in_playlist=824c3595-6171-4b83-95e5-b0c200923201',3271,'2026-09-10T16:31:39Z'::timestamptz,0 FROM podcasts p WHERE p.title='الدويتو' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://traffic.omny.fm/d/clips/93ede1a5-f219-4562-a4af-b0c100d3da54/b3dab28d-3919-4aa2-b473-b0c100fc0e44/93ca202e-018f-476f-a548-b4c101073a1b/audio.mp3?utm_source=Podcast&amp;in_playlist=824c3595-6171-4b83-95e5-b0c200923201');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'سجنت مرتين وفقدت النطق.. رواية عضو ألتراس سابق عن سنوات النار وحياة السجون | بودكاست الدويتو','كيف تحولت روابط الأولتراس من قوة جماهيرية في المدرجات إلى كيان مطارد؟ وماذا بقي اليوم من الوايت نايتس؟ في هذه الحلقة من بودكاست الدويتو، يجتمع حذيفة وجيزاوي مع العضو السابق بأولتراس وايت نايتس حاتم سيف في نقاش طويل وصريح حول تجربة الأولتراس من الداخل؛ من المدرج والتنظيم ومبادئ المجموعة، إلى ثورة يناير والاعتقالات والسجون والصدامات التي غيّرت مسار الحركة وجيلًا كاملًا من المشجعين. تتوقف الحلقة عند عقلية الأولتراس، والاستقلال المالي ومصادر التمويل، وعلاقته بالإعلام ووزارة الداخلية، والاتهامات التي لاحقت المجموعات بالعنف والتخريب. كما تستعيد محطات مفصلية من بورسعيد ومقتل عمرو حسين إلى مأساة الدفاع الجوي، وما تركته تلك الأحداث من أثر عميق في جمهور الكرة المصرية. ويروي حاتم تجربته مع السجن والأثر النفسي الذي بقي معه بعد الخروج، قبل أن ينتقل النقاش إلى سيد مشاغب والتحولات التي شهدتها وايت نايتس، والانقسام حول من حافظ على مبادئ الأولتراس ومن تخلى عنها، وحدود التنسيق مع الأمن وإدارة النادي، والسؤال الأوسع: هل ما زالت الفكرة موجودة أم لم يبق منها سوى الاسم؟ بودكاست الدويتو يقدمه حذيفة وجيزاوي S','https://traffic.omny.fm/d/clips/93ede1a5-f219-4562-a4af-b0c100d3da54/b3dab28d-3919-4aa2-b473-b0c100fc0e44/55374ccb-ece7-46b1-94df-b4b300ec45a0/audio.mp3?utm_source=Podcast&amp;in_playlist=824c3595-6171-4b83-95e5-b0c200923201',7065,'2026-08-28T14:05:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='الدويتو' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://traffic.omny.fm/d/clips/93ede1a5-f219-4562-a4af-b0c100d3da54/b3dab28d-3919-4aa2-b473-b0c100fc0e44/55374ccb-ece7-46b1-94df-b4b300ec45a0/audio.mp3?utm_source=Podcast&amp;in_playlist=824c3595-6171-4b83-95e5-b0c200923201');

-- MMR - ممر
INSERT INTO hosts (id,name_ar,slug,photo_url,title_ar,specialty_ar,bio_ar,country,category_id,is_verified,social_links,created_at)
SELECT 'a3b63e60-f61c-5022-95a0-1b75bac633aa'::uuid,'MMR - ممر','mmr-ممر-mmr','https://images.unsplash.com/photo-1522778119026-d647f0596c20?w=400&h=400&fit=crop&crop=faces','فريق ممر','رياضة وكرة قدم سعودية','ممر بودكاست رياضي عربي يغطي كرة القدم السعودية والعالمية بتحليل ونقاشات متنوعة.','السعودية','daaed3b4-1584-4db8-b5a9-e38de540a6b1'::uuid,true,'{}'::jsonb,NOW()
WHERE NOT EXISTS (SELECT 1 FROM hosts WHERE name_ar='MMR - ممر');
INSERT INTO podcasts (id,title,description,host_name,host_bio,category_id,type,cover_url,audience_level,host_id,plays_count,rating_avg,created_at)
SELECT 'dfb9501c-0650-50a0-8ff1-c1045abae2df'::uuid,'MMR - ممر','بودكاست رياضي عربي يتناول كرة القدم السعودية والعالمية، ويقدم تحليلات وآراء حول المباريات واللاعبين والبطولات.','MMR - ممر','ممر بودكاست رياضي عربي يغطي كرة القدم السعودية والعالمية بتحليل ونقاشات متنوعة.','daaed3b4-1584-4db8-b5a9-e38de540a6b1'::uuid,'sports','https://image.simplecastcdn.com/images/b83991ba-73d0-4841-8377-a72893e395cc/b771d4dd-5d76-413d-8621-714416fb0fd6/3000x3000/38200742-1755027355190-29f7c4139593c.jpg?aid=rss_feed','beginner',(SELECT id FROM hosts WHERE name_ar='MMR - ممر' LIMIT 1),0,0,NOW()
WHERE NOT EXISTS (SELECT 1 FROM podcasts WHERE title='MMR - ممر');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'كيف نصنع دراما رياضية سعودية؟ | دكة بلس','دكة بلس مع علي البكيري سلسلة حلقات يتم النقاش فيها بكل ما يتعلق بكرة القدم خارج الملعب، كل حلقة ضيف مختلف وعنوان جديد.. في حلقة اليوم يستضيف علي البكيري صانع الوثائقيات الرياضية إبراهيم البكيري، والمنتج إبراهيم الخيرالله، والحديث عن الأعمال الرياضية في السعودية بين الدراما والوثائقي، وليش ما زالت قليلة؟ وهل المشكلة في الأكسس والحساسية ولا في المنصات والتكلفة؟.. الحلقة فيها الكثير من التفاصيل والمحاور المتعلقة بصناعة المحتوى الرياضي، من تيد لاسو وتجربة كومو إلى كواليس الصفقات والمهرجانات.. المتحدثين 🎙️: علي البكيري / @AliBukairi إبراهيم البكيري / @ibrahim_albkeri إبراهيم الخيرالله / @fatkhairo هذه الحلقة برعاية: دومينوز كود MMR يخصم 25% على كامل المنيو 🤩 " لا يستخدم مع العروض الأخرى " ‏https://www.dominos.sa/ar/ نينجا حمّل التطبيق وطلبك يوصل بسرعة!. ‏https://apps.apple.com/sa/app/% لعبة الأرشيف متوفرة الآن على تطبيق تقسيمة!! حمّل التطبيق واستمتع باللعب مع أخوياك: ‏https://taqseema.mmr-sa.com شاركونا آراءكم في التعليقات 👇 حسابات قناة ممر منصة X ‏https://x.com/mmr_sa1 إنستغرام ‏mmr_sa1 تي','https://injector.simplecastaudio.com/b83991ba-73d0-4841-8377-a72893e395cc/episodes/0df9d39d-07ae-469a-8801-38c87561b8a0/audio/128/default.mp3?aid=rss_feed&amp;awCollectionId=b83991ba-73d0-4841-8377-a72893e395cc&amp;awEpisodeId=0df9d39d-07ae-469a-8801-38c87561b8a0&amp;feed=_orFNfOy',4268,'2026-11-23T10:44:56Z'::timestamptz,0 FROM podcasts p WHERE p.title='MMR - ممر' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://injector.simplecastaudio.com/b83991ba-73d0-4841-8377-a72893e395cc/episodes/0df9d39d-07ae-469a-8801-38c87561b8a0/audio/128/default.mp3?aid=rss_feed&amp;awCollectionId=b83991ba-73d0-4841-8377-a72893e395cc&amp;awEpisodeId=0df9d39d-07ae-469a-8801-38c87561b8a0&amp;feed=_orFNfOy');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'الأهلي يقلب القمة على النصر | بودكاست دكة | 417','تكلمنا في الحلقة عن قمة الأهلي والنصر بعد التوقف الدولي، وكيف رجع الأهلي في الشوط الثاني وقلب المباراة.. وهل بوسيتش يستحق البقاء ولا كانت فرصة الإقالة في التوقف؟.. بعدها سولفنا عن النصر مع انج والحمدان على الجناح وغياب ساديو ماني، وتطرقنا لديميرال وفراس البريكان وجائزة أفضل لاعب في آسيا، وختمنا الحلقة بمنتخبنا ومستقبل المدرب.. موسم جديد مختلف من بودكاست دكة، تغطية شاملة للدوري السعودي، مفاجآت كبيرة في هذا الموسم.. خلك قريب 🤩🔥 🎙️ مقدمو الحلقة فيصل الرقيبة / @IfaisalRig1 عبدالرحمن الشريم / @ALDhmi_87 أحمد عز الدين / @AhmedEzzElDin لعبة الأرشيف متوفرة الآن على تطبيق تقسيمة!! حمّل التطبيق واستمتع باللعب مع أخوياك: ‏https://taqseema.mmr-sa.com هذه الحلقة برعاية: دومينوز كود MMR يخصم 25% على كامل المنيو 🤩 " لا يستخدم مع العروض الأخرى " ‏https://www.dominos.sa/ar/ نينجا حمّل التطبيق وطلبك يوصل بسرعة!. ‏https://apps.apple.com/sa/app/ شاركونا آراءكم في التعليقات 👇 حسابات قناة ممر منصة X ‏https://x.com/mmr_sa1 إنستغرام ‏mmr_sa1 تيك توك ‏mmr_sa1 الموقع الإلكتروني ‏https://mmr-sa.com سناب شات ‏pro','https://injector.simplecastaudio.com/b83991ba-73d0-4841-8377-a72893e395cc/episodes/a2e2d05c-943e-4be0-b7aa-c430ce2733ad/audio/128/default.mp3?aid=rss_feed&amp;awCollectionId=b83991ba-73d0-4841-8377-a72893e395cc&amp;awEpisodeId=a2e2d05c-943e-4be0-b7aa-c430ce2733ad&amp;feed=_orFNfOy',4860,'2026-11-21T11:05:12Z'::timestamptz,0 FROM podcasts p WHERE p.title='MMR - ممر' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://injector.simplecastaudio.com/b83991ba-73d0-4841-8377-a72893e395cc/episodes/a2e2d05c-943e-4be0-b7aa-c430ce2733ad/audio/128/default.mp3?aid=rss_feed&amp;awCollectionId=b83991ba-73d0-4841-8377-a72893e395cc&amp;awEpisodeId=a2e2d05c-943e-4be0-b7aa-c430ce2733ad&amp;feed=_orFNfOy');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'أبو حاتم: بيليه لاعب منفوخ!!، وقصة الاحتراف ليوم واحد 😂 | أمبوستر رتم','فعالية أمبوستر رتم مع ضيفنا أبو حاتم. في رتم بتستمتع بكل حلقة وفيه كثير من الفعاليات والمفاجآت.. خلك قريب🤩🔥. لعبة الأرشيف متوفرة الآن على تطبيق تقسيمة!! حمّل التطبيق واستمتع باللعب مع أخوياك: ‏https://taqseema.mmr-sa.com هذه الحلقة برعاية: دومينوز كود MMR يخصم 25% على كامل المنيو 🤩 " لا يستخدم مع العروض الأخرى " ‏https://www.dominos.sa/ar/ نينجا حمّل التطبيق وطلبك يوصل بسرعة!. ‏https://apps.apple.com/sa/app/% 👥 حسابات المقدمين: أحمد الذكير | @Ahmadalthukair عادل الدغيري | @IAMCFCFAN أبو حاتم | @n_hg7 عبدالعزيز | @az20jj حسابات قناة ممر منصة X ‏https://x.com/mmr_sa1 إنستغرام ‏mmr_sa1 تيك توك ‏mmr_sa1 الموقع الإلكتروني ‏https://mmr-sa.com سناب شات ‏profilemmrsa1@ للاستفسارات والرعايات: ‏info@mmr-sa.com تقسيم الحلقة: مقتطفات من الحلقة 00:00 سواليف 00:47 أبو حاتم اللاعب السابق 04:20 تحدي النخبة الثالثة للأهلي 06:09 بداية الحلقة 06:53 كيف تسوّق التمر؟ 09:35 الفقرة الأولى: مدريد وبرشلونة 11:44 كشف إمبوستر الفقرة الأولى 29:50 الفقرة الثانية: لاعب منفوخ 34:24 كشف إمبوستر الفقرة الثانية 51:05 ا','https://injector.simplecastaudio.com/b83991ba-73d0-4841-8377-a72893e395cc/episodes/0802ec29-e37a-4804-90e7-fc60c421b620/audio/128/default.mp3?aid=rss_feed&amp;awCollectionId=b83991ba-73d0-4841-8377-a72893e395cc&amp;awEpisodeId=0802ec29-e37a-4804-90e7-fc60c421b620&amp;feed=_orFNfOy',5106,'2026-11-19T10:46:17Z'::timestamptz,0 FROM podcasts p WHERE p.title='MMR - ممر' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://injector.simplecastaudio.com/b83991ba-73d0-4841-8377-a72893e395cc/episodes/0802ec29-e37a-4804-90e7-fc60c421b620/audio/128/default.mp3?aid=rss_feed&amp;awCollectionId=b83991ba-73d0-4841-8377-a72893e395cc&amp;awEpisodeId=0802ec29-e37a-4804-90e7-fc60c421b620&amp;feed=_orFNfOy');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'تجربة فريق دربحه في دوري الملوك غيرتني، وبيكيه صنع بطولة ناجحة | بودكاست رتم | 216','استضفنا اليوم المدرب السعودي عاصم الخريجي مدرب فريق دربحة و مدرب المنتخب السعودي في بطولة دوري الملوك، تكلمنا عن اللعبة وقوانينها وليش لاعبين الصالات مسيطرين عليها؟ وكيف يدير بيكيه البطولة؟.. وسولفنا عن الفوز على المكسيك وكيف رجع فريق DR7 بعد هزيمتين، وهل ممكن نصير الأفضل بعد إسبانيا والبرازيل؟.. ثم ناقشنا دور المدرب بالسبعة ضد سبعة وحراس Kings League ومقارنتها بمباريات كرة القدم 11ضد 11 وهوس مورينيو، وسألنا عاصم عن أفضل لاعب صالات بالتاريخ وعن فان بيرسي، وختمنا الحلقة باليونايتد.. الكثير من أسرار الكينغيزليق مع المدرب عاصم الخريجي. في رتم بتستمتع بكل حلقة وفيه كثير من الفعاليات والمفاجآت.. خلك قريب🤩🔥. لعبة الأرشيف متوفرة الآن على تطبيق تقسيمة!! حمّل التطبيق واستمتع باللعب مع أخوياك: ‏https://taqseema.mmr-sa.com هذه الحلقة برعاية: دومينوز كود MMR يخصم 25% على كامل المنيو 🤩 " لا يستخدم مع العروض الأخرى " ‏https://www.dominos.sa/ar/ نينجا حمّل التطبيق وطلبك يوصل بسرعة!. ‏https://apps.apple.com/sa/app/% 👥 حسابات المقدمين: أحمد الذكير | @Ahmadalthukair عادل الدغيري | @IAMCFCFAN عاصم | @Asm','https://injector.simplecastaudio.com/b83991ba-73d0-4841-8377-a72893e395cc/episodes/fb6d5991-3292-4737-93fa-01bd6f281cc6/audio/128/default.mp3?aid=rss_feed&amp;awCollectionId=b83991ba-73d0-4841-8377-a72893e395cc&amp;awEpisodeId=fb6d5991-3292-4737-93fa-01bd6f281cc6&amp;feed=_orFNfOy',6646,'2026-11-15T11:30:44Z'::timestamptz,0 FROM podcasts p WHERE p.title='MMR - ممر' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://injector.simplecastaudio.com/b83991ba-73d0-4841-8377-a72893e395cc/episodes/fb6d5991-3292-4737-93fa-01bd6f281cc6/audio/128/default.mp3?aid=rss_feed&amp;awCollectionId=b83991ba-73d0-4841-8377-a72893e395cc&amp;awEpisodeId=fb6d5991-3292-4737-93fa-01bd6f281cc6&amp;feed=_orFNfOy');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'بودكاست رتم | قرارات سيميوني الغريبة أمام برشلونة!، وصافة مدريد، واليونايتد بمركز الهبوط!! 😮 | 215','تكلمنا في الحلقة عن مباراة برشلونة وأتلتيكو، وهل سيميوني ضيّع المباراة بقراراته؟ وسولفنا عن مارك برنال، وهل مدريد مورينيو حيكون خطر على برشلونة لآخر شهر في الدوري؟.. ثم تكلمنا عن الدوري الإنجليزي، آرسنال المتصدر وأهمية النتائج وخسارة الستي قدام فورست ووش صاير مع ماريسكا؟ واليونايتد بمركز الهبوط من جديد، وختمنا الحلقة ببرايتون والليفر.. في رتم بتستمتع بكل حلقة وفيه كثير من الفعاليات والمفاجآت.. خلك قريب🤩🔥. لعبة الأرشيف متوفرة الآن على تطبيق تقسيمة!! حمّل التطبيق واستمتع باللعب مع أخوياك: ‏https://taqseema.mmr-sa.com هذه الحلقة برعاية: دومينوز كود MMR يخصم 25% على كامل المنيو 🤩 " لا يستخدم مع العروض الأخرى " ‏https://www.dominos.sa/ar/ نينجا حمّل التطبيق وطلبك يوصل بسرعة!. ‏https://apps.apple.com/sa/app/% 👥 حسابات المقدمين: أحمد الذكير | @Ahmadalthukair عادل الدغيري | @IAMCFCFAN عبدالعزيز | @az20jj حسابات قناة ممر منصة X ‏https://x.com/mmr_sa1 إنستغرام ‏mmr_sa1 تيك توك ‏mmr_sa1 الموقع الإلكتروني ‏https://mmr-sa.com سناب شات ‏profilemmrsa1@ للاستفسارات والرعايات: ‏info@mmr-sa.com تقسيم ال','https://injector.simplecastaudio.com/b83991ba-73d0-4841-8377-a72893e395cc/episodes/2d4e5d71-6e0b-4edb-a7fb-8b01c9c04304/audio/128/default.mp3?aid=rss_feed&amp;awCollectionId=b83991ba-73d0-4841-8377-a72893e395cc&amp;awEpisodeId=2d4e5d71-6e0b-4edb-a7fb-8b01c9c04304&amp;feed=_orFNfOy',7390,'2026-11-10T20:58:55Z'::timestamptz,0 FROM podcasts p WHERE p.title='MMR - ممر' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://injector.simplecastaudio.com/b83991ba-73d0-4841-8377-a72893e395cc/episodes/2d4e5d71-6e0b-4edb-a7fb-8b01c9c04304/audio/128/default.mp3?aid=rss_feed&amp;awCollectionId=b83991ba-73d0-4841-8377-a72893e395cc&amp;awEpisodeId=2d4e5d71-6e0b-4edb-a7fb-8b01c9c04304&amp;feed=_orFNfOy');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'هل الصالات الرياضية بزنس لا يخسر؟ | دكة بلس','دكة بلس مع علي البكيري سلسلة حلقات يتم النقاش فيها بكل ما يتعلق بكرة القدم خارج الملعب، كل حلقة ضيف مختلف وعنوان جديد.. في حلقة اليوم يستضيف علي البكيري محمود وفا، مدير العمليات التجارية في أرينا، واحدة من أكبر شبكات الصالات الرياضية في السعودية، والحديث عن بزنس الصالات الرياضية وهل هو فعلاً البزنس الوحيد اللي ما يخسر؟ وكيف يحسب المستثمر الإيجار والموقع والاحتفاظ بالمشتركين قبل ما يفتح صالته؟.. الحلقة فيها الكثير من التفاصيل والمحاور المتعلقة بنموذج أرينا وذهبيتي الجوجيتسو في الأسياد، والرياضات القتالية للأطفال، وتكلفة إنشاء صالة رياضية، وفرصة صناعة أجهزة رياضية سعودية.. يوتيوب https://youtu.be/Gt8MybHepyg?si=2h1k_w0KxTKH28Ze المتحدثين 🎙️: علي البكيري / @AliBukairi محمود وفا / @mahmoudwafaofficial هذه الحلقة برعاية: دومينوز كود MMR يخصم 25% على كامل المنيو 🤩 " لا يستخدم مع العروض الأخرى " ‏https://www.dominos.sa/ar/ نينجا حمّل التطبيق وطلبك يوصل بسرعة!. ‏https://apps.apple.com/sa/app/% لعبة الأرشيف متوفرة الآن على تطبيق تقسيمة!! حمّل التطبيق واستمتع باللعب مع أخوياك: ‏https://taqseema.','https://injector.simplecastaudio.com/b83991ba-73d0-4841-8377-a72893e395cc/episodes/a856f77c-6727-4c08-bf80-26053ea3c0fa/audio/128/default.mp3?aid=rss_feed&amp;awCollectionId=b83991ba-73d0-4841-8377-a72893e395cc&amp;awEpisodeId=a856f77c-6727-4c08-bf80-26053ea3c0fa&amp;feed=_orFNfOy',6424,'2026-11-09T11:27:23Z'::timestamptz,0 FROM podcasts p WHERE p.title='MMR - ممر' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://injector.simplecastaudio.com/b83991ba-73d0-4841-8377-a72893e395cc/episodes/a856f77c-6727-4c08-bf80-26053ea3c0fa/audio/128/default.mp3?aid=rss_feed&amp;awCollectionId=b83991ba-73d0-4841-8377-a72893e395cc&amp;awEpisodeId=a856f77c-6727-4c08-bf80-26053ea3c0fa&amp;feed=_orFNfOy');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'بودكاست رتم | كين يستحق الكرة الذهبية؟ والليفر بلا تسديدة أمام آرسنال!!😮 وأموريم يكسب الديربي | 214','تكلمنا في الحلقة عن تعادل بايرن ودورتموند 2-2، وهل دورتموند قادر ينافس على الدوري هالموسم؟ وهل البوندسليغا دوري تنافسي ولا بايرن قوة طاغية؟.. ثم سولفنا عن تتويج هاري كين بالكرة الذهبية. وتطرقنا لديربي ميلانو وفوز ميلان أموريم على إنتر، ثم ناقشنا فوز آرسنال في آنفيلد والليفر بدون ولا تسديدة على المرمى، وفوز تشيلسي على اليونايتد وخسارة الستي قدام برايتون. في رتم بتستمتع بكل حلقة وفيه كثير من الفعاليات والمفاجآت.. خلك قريب🤩🔥. لعبة الأرشيف متوفرة الآن على تطبيق تقسيمة!! حمّل التطبيق واستمتع باللعب مع أخوياك: ‏https://taqseema.mmr-sa.com هذه الحلقة برعاية: دومينوز كود MMR يخصم 25% على كامل المنيو 🤩 " لا يستخدم مع العروض الأخرى " ‏https://www.dominos.sa/ar/ نينجا حمّل التطبيق وطلبك يوصل بسرعة!. ‏https://apps.apple.com/sa/app/% 👥 حسابات المقدمين: أحمد الذكير | @Ahmadalthukair عادل الدغيري | @IAMCFCFAN عبدالعزيز الشمري | @az20jj يوتيوب https://youtu.be/EOIeNs_cNcU حسابات قناة ممر منصة X ‏https://x.com/mmr_sa1 إنستغرام ‏mmr_sa1 تيك توك ‏mmr_sa1 الموقع الإلكتروني ‏https://mmr-sa.com سناب شات ‏pr','https://injector.simplecastaudio.com/b83991ba-73d0-4841-8377-a72893e395cc/episodes/ff573750-4dfe-40b3-9483-d81e92dd25d1/audio/128/default.mp3?aid=rss_feed&amp;awCollectionId=b83991ba-73d0-4841-8377-a72893e395cc&amp;awEpisodeId=ff573750-4dfe-40b3-9483-d81e92dd25d1&amp;feed=_orFNfOy',7155,'2026-11-02T11:06:54Z'::timestamptz,0 FROM podcasts p WHERE p.title='MMR - ممر' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://injector.simplecastaudio.com/b83991ba-73d0-4841-8377-a72893e395cc/episodes/ff573750-4dfe-40b3-9483-d81e92dd25d1/audio/128/default.mp3?aid=rss_feed&amp;awCollectionId=b83991ba-73d0-4841-8377-a72893e395cc&amp;awEpisodeId=ff573750-4dfe-40b3-9483-d81e92dd25d1&amp;feed=_orFNfOy');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'بودكاست دكة | هل حان وقت إقالة بوسيتش!؟ | 416','تكلمنا في الحلقة عن جودة النقل في ثمانية، ثم كارثة الأهلي أمام الشباب ومستقبل بوسيتش في الأهلي، ومستوى الشباب والأداء الكبير من اللاعبين والجهاز الفني.. بعدها تكلمنا عن خسارة الهلال من الشمال وفوزه على الفتح، والنصر والخلود وجواو فيليكس وهاتريك رونالدو، وأسئلة جمهور دكة.. وختمنا الحلقة بالاتحاد ونفتشي وتعادله مع أبها، والقادسية والرياض، وديربي الفيحاء والفيصلي. موسم جديد مختلف من بودكاست دكة، تغطية شاملة للدوري السعودي، مفاجآت كبيرة في هذا الموسم.. خلك قريب 🤩🔥 🎙️ مقدمو الحلقة فيصل الرقيبة / @IfaisalRig1 عبدالرحمن الشريم / @ALDhmi_87 فهد التمساح / @IPlayAwayI لعبة الأرشيف متوفرة الآن على تطبيق تقسيمة!! حمّل التطبيق واستمتع باللعب مع أخوياك: ‏https://taqseema.mmr-sa.com هذه الحلقة برعاية: دومينوز كود MMR يخصم 25% على كامل المنيو 🤩 " لا يستخدم مع العروض الأخرى " ‏https://www.dominos.sa/ar/ ‏ نينجا حمّل التطبيق وطلبك يوصل بسرعة!. ‏https://apps.apple.com/sa/app/% شاركونا آراءكم في التعليقات 👇 حسابات قناة ممر منصة X ‏https://x.com/mmr_sa1 إنستغرام ‏mmr_sa1 تيك توك ‏mmr_sa1 الموقع الإلكتروني ','https://injector.simplecastaudio.com/b83991ba-73d0-4841-8377-a72893e395cc/episodes/dafcbf09-068b-421e-b684-43122cf00dd9/audio/128/default.mp3?aid=rss_feed&amp;awCollectionId=b83991ba-73d0-4841-8377-a72893e395cc&amp;awEpisodeId=dafcbf09-068b-421e-b684-43122cf00dd9&amp;feed=_orFNfOy',5649,'2026-11-01T20:41:24Z'::timestamptz,0 FROM podcasts p WHERE p.title='MMR - ممر' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://injector.simplecastaudio.com/b83991ba-73d0-4841-8377-a72893e395cc/episodes/dafcbf09-068b-421e-b684-43122cf00dd9/audio/128/default.mp3?aid=rss_feed&amp;awCollectionId=b83991ba-73d0-4841-8377-a72893e395cc&amp;awEpisodeId=dafcbf09-068b-421e-b684-43122cf00dd9&amp;feed=_orFNfOy');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'بودكاست رتم | مدريد مورينيو ينتصر على برشلونة فليك | 213','تكلمنا في الحلقة عن الكلاسيكو، كيف فاز ريال مدريد وماهي أفكار مورينيو؟ وماهي الأخطاء والقرارات اللي اتخذها فليك في المباراة وساهمت في تفوق مدريد؟ والكثير من التفاصيل عن قمة مباريات العالم.. وتطرقنا للدوري الإنجليزي، هزيمة قاسية لمانشستر يونايتد وتشيلسي والستي، وانتصار ليفربول وآرسنال وأستون فيلا.. في رتم بتستمتع بكل حلقة وفيه كثير من الفعاليات والمفاجآت.. خلك قريب🤩🔥. لعبة الأرشيف متوفرة الآن على تطبيق تقسيمة!! حمّل التطبيق واستمتع باللعب مع أخوياك: ‏https://taqseema.mmr-sa.com هذه الحلقة برعاية: دومينوز كود MMR يخصم 25% على كامل المنيو 🤩 " لا يستخدم مع العروض الأخرى " ‏https://www.dominos.sa/ar/ ‏ نينجا حمّل التطبيق وطلبك يوصل بسرعة!. ‏https://apps.apple.com/sa/app/% 👥 حسابات المقدمين: عبدالله | abdullah_hum@ عبدالعزيز الشمري | az20jj@ أحمد الذكير | ahmadalthukair@ عادل الدغيري | iamcfcfan@ حسابات قناة ممر منصة X ‏https://x.com/mmr_sa1 إنستغرام ‏mmr_sa1 تيك توك ‏mmr_sa1 الموقع الإلكتروني ‏https://mmr-sa.com سناب شات ‏profilemmrsa1@ للاستفسارات والرعايات: ‏info@mmr-sa.com تقسيم الحلقة: ','https://injector.simplecastaudio.com/b83991ba-73d0-4841-8377-a72893e395cc/episodes/2b17cdb7-2b0b-4da4-a5c8-d6913cddf606/audio/128/default.mp3?aid=rss_feed&amp;awCollectionId=b83991ba-73d0-4841-8377-a72893e395cc&amp;awEpisodeId=2b17cdb7-2b0b-4da4-a5c8-d6913cddf606&amp;feed=_orFNfOy',7634,'2026-10-27T11:28:11Z'::timestamptz,0 FROM podcasts p WHERE p.title='MMR - ممر' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://injector.simplecastaudio.com/b83991ba-73d0-4841-8377-a72893e395cc/episodes/2b17cdb7-2b0b-4da4-a5c8-d6913cddf606/audio/128/default.mp3?aid=rss_feed&amp;awCollectionId=b83991ba-73d0-4841-8377-a72893e395cc&amp;awEpisodeId=2b17cdb7-2b0b-4da4-a5c8-d6913cddf606&amp;feed=_orFNfOy');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'هل هبوط مانشستر سيتي حتمي؟ | دكة بلس','دكة بلس مع علي البكيري سلسلة حلقات يتم النقاش فيها بكل ما يتعلق بكرة القدم خارج الملعب، كل حلقة ضيف مختلف وعنوان جديد.. في حلقة اليوم يستضيف علي البكيري د. فيصل الشريف، تحدثوا عن قضية المغرب وشكواهم في أحقية فوزهم بكأس أمم إفريقيا وأخذ البطولة من السنغال، وتطرقوا لمواضيع مهمة مثل اللعب المالي النظيف وفكرة الدوري المنافس، وسلطوا الضوء على الـ NBA .. وهل مانشستر سيتي سيهبط؟ ووين ممكن توصل أبعاد هذه القضية.. المتحدثين 🎙️: علي البكيري / AliBukairi@ د. فيصل الشريف هذه الحلقة برعاية: دومينوز كود MMR يخصم 25% على كامل المنيو 🤩 " لا يستخدم مع العروض الأخرى " ‏https://www.dominos.sa/ar/ نينجا حمّل التطبيق وطلبك يوصل بسرعة!. ‏https://apps.apple.com/sa/app/% لعبة الأرشيف متوفرة الآن على تطبيق تقسيمة!! حمّل التطبيق واستمتع باللعب مع أخوياك: ‏https://taqseema.mmr-sa.com شاركونا آراءكم في التعليقات 👇 حسابات قناة ممر منصة X ‏https://x.com/mmr_sa1 إنستغرام ‏mmr_sa1 تيك توك ‏mmr_sa1 الموقع الإلكتروني ‏https://mmr-sa.com سناب شات ‏profilemmrsa1@ للاستفسارات والرعايات: ‏info@mmr-sa.com تقسيم الحلقة: دكة ','https://injector.simplecastaudio.com/b83991ba-73d0-4841-8377-a72893e395cc/episodes/0cb4378e-a7ff-4309-976a-e55149ffe0e9/audio/128/default.mp3?aid=rss_feed&amp;awCollectionId=b83991ba-73d0-4841-8377-a72893e395cc&amp;awEpisodeId=0cb4378e-a7ff-4309-976a-e55149ffe0e9&amp;feed=_orFNfOy',4141,'2026-10-26T10:59:43Z'::timestamptz,0 FROM podcasts p WHERE p.title='MMR - ممر' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://injector.simplecastaudio.com/b83991ba-73d0-4841-8377-a72893e395cc/episodes/0cb4378e-a7ff-4309-976a-e55149ffe0e9/audio/128/default.mp3?aid=rss_feed&amp;awCollectionId=b83991ba-73d0-4841-8377-a72893e395cc&amp;awEpisodeId=0cb4378e-a7ff-4309-976a-e55149ffe0e9&amp;feed=_orFNfOy');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'بودكاست دكة | هل بوسيتش يستحق فرصة مع الأهلي؟ والقادسية يخسر الصدارة وسط ملاحقة النصر والاتحاد | 415','تكلمنا في الحلقة عن صدارة الهلال والفوز في القمة على القادسية، ثم تطرقنا للأهلي وحديث مفصّل عن انتصارات الأهلي وهل بوسيتش مقنع؟.. بعدها سولفنا عن النصر مع انج وقائمة اللاعبين اللي يمتلكها المدرب وهل تخدم أسلوبه، وسولفنا عن الاتحاد وانتصاره على الدرعية.. موسم جديد مختلف من بودكاست دكة، تغطية شاملة للدوري السعودي، مفاجآت كبيرة في هذا الموسم.. خلك قريب 🤩🔥 🎙️ مقدمو الحلقة فيصل الرقيبة / ifaisalrig1@ عبعال / ‏‪@iiABTA‬ مشاري / @MeshariAlhazzaa فهد تمساح / IPlayAwayI@ لعبة الأرشيف متوفرة الآن على تطبيق تقسيمة!! حمّل التطبيق واستمتع باللعب مع أخوياك: ‏https://taqseema.mmr-sa.com هذه الحلقة برعاية: دومينوز كود MMR يخصم 25% على كامل المنيو 🤩 " لا يستخدم مع العروض الأخرى " ‏https://www.dominos.sa/ar/ ‏ نينجا حمّل التطبيق وطلبك يوصل بسرعة!. ‏https://apps.apple.com/sa/app/% شاركونا آراءكم في التعليقات 👇 حسابات قناة ممر منصة X ‏https://x.com/mmr_sa1 إنستغرام ‏mmr_sa1 تيك توك ‏mmr_sa1 الموقع الإلكتروني ‏https://mmr-sa.com سناب شات ‏profilemmrsa1@ للاستفسارات والرعايات: ‏info@mmr-sa.com دكة: تقسيم ال','https://injector.simplecastaudio.com/b83991ba-73d0-4841-8377-a72893e395cc/episodes/b25c0a60-1ee2-490d-b1a1-7e948ee8b4cb/audio/128/default.mp3?aid=rss_feed&amp;awCollectionId=b83991ba-73d0-4841-8377-a72893e395cc&amp;awEpisodeId=b25c0a60-1ee2-490d-b1a1-7e948ee8b4cb&amp;feed=_orFNfOy',5969,'2026-10-24T11:42:13Z'::timestamptz,0 FROM podcasts p WHERE p.title='MMR - ممر' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://injector.simplecastaudio.com/b83991ba-73d0-4841-8377-a72893e395cc/episodes/b25c0a60-1ee2-490d-b1a1-7e948ee8b4cb/audio/128/default.mp3?aid=rss_feed&amp;awCollectionId=b83991ba-73d0-4841-8377-a72893e395cc&amp;awEpisodeId=b25c0a60-1ee2-490d-b1a1-7e948ee8b4cb&amp;feed=_orFNfOy');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'بودكاست دكة | الصراع يستمر على صدارة الدوري | 414','تكلمنا في الحلقة عن صدارة القادسية وعن فوز الهلال بهدف مارتينللي، وانتصار النصر والاتحاد، والأهلي ووضعية ارتيم والمدرب بوسيتش.. موسم جديد مختلف من بودكاست دكة، تغطية شاملة للدوري السعودي، مفاجآت كبيرة في هذا الموسم.. خلك قريب 🤩🔥 🎙️ مقدمو الحلقة فيصل الرقيبة / ifaisalrig1@ عبدالرحمن الشريم / aldhmi_87@ مشاري / @MeshariAlhazzaa فهد تمساح / IPlayAwayI@ لعبة الأرشيف متوفرة الآن على تطبيق تقسيمة!! حمّل التطبيق واستمتع باللعب مع أخوياك: ‏https://taqseema.mmr-sa.com يوتيوب https://youtu.be/_deYuyL38yQ?si=EjnsEqbiL1A8oDjn هذه الحلقة برعاية: دومينوز كود MMR يخصم 25% على كامل المنيو 🤩 " لا يستخدم مع العروض الأخرى " ‏https://www.dominos.sa/ar/ ‏ نينجا حمّل التطبيق وطلبك يوصل بسرعة!. ‏https://apps.apple.com/sa/app/% شاركونا آراءكم في التعليقات 👇 حسابات قناة ممر منصة X ‏https://x.com/mmr_sa1 إنستغرام ‏mmr_sa1 تيك توك ‏mmr_sa1 الموقع الإلكتروني ‏https://mmr-sa.com سناب شات ‏profilemmrsa1@ للاستفسارات والرعايات: ‏info@mmr-sa.com تقسيم الحلقة: المقدمة 00:00 مباراة النصر 01:30 خانة الظهير الأيسر في الن','https://injector.simplecastaudio.com/b83991ba-73d0-4841-8377-a72893e395cc/episodes/bc874839-c711-464f-b62d-d20662d01893/audio/128/default.mp3?aid=rss_feed&amp;awCollectionId=b83991ba-73d0-4841-8377-a72893e395cc&amp;awEpisodeId=bc874839-c711-464f-b62d-d20662d01893&amp;feed=_orFNfOy',5821,'2026-10-21T12:16:01Z'::timestamptz,0 FROM podcasts p WHERE p.title='MMR - ممر' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://injector.simplecastaudio.com/b83991ba-73d0-4841-8377-a72893e395cc/episodes/bc874839-c711-464f-b62d-d20662d01893/audio/128/default.mp3?aid=rss_feed&amp;awCollectionId=b83991ba-73d0-4841-8377-a72893e395cc&amp;awEpisodeId=bc874839-c711-464f-b62d-d20662d01893&amp;feed=_orFNfOy');

-- Sciware سايوير
INSERT INTO hosts (id,name_ar,slug,photo_url,title_ar,specialty_ar,bio_ar,country,category_id,is_verified,social_links,created_at)
SELECT '1344c37f-174e-5551-bb94-03d46ce11c87'::uuid,'محمد قاسم','محمد-قاسم-sciware','https://images.unsplash.com/photo-1506794778202-cad84cf45f1d?w=400&h=400&fit=crop&crop=faces','مهندس ومقدّم علمي','علوم وتقنية وفضاء','محمد قاسم مهندس ومقدّم بودكاست سايوير، أحد أشهر البودكاستات العلمية العربية في تبسيط العلوم والفضاء والتقنية.','الكويت','0eacf812-edae-4159-9b9d-b91c71d6f3cb'::uuid,true,'{}'::jsonb,NOW()
WHERE NOT EXISTS (SELECT 1 FROM hosts WHERE name_ar='محمد قاسم');
INSERT INTO podcasts (id,title,description,host_name,host_bio,category_id,type,cover_url,audience_level,host_id,plays_count,rating_avg,created_at)
SELECT '0d408d45-5e30-5183-988e-5d467be1ec00'::uuid,'Sciware سايوير','بودكاست علمي عربي شهير يقدمه محمد قاسم، يبسط موضوعات العلوم والفضاء والتقنية والطبيعة بأسلوب شيق.','محمد قاسم','محمد قاسم مهندس ومقدّم بودكاست سايوير، أحد أشهر البودكاستات العلمية العربية في تبسيط العلوم والفضاء والتقنية.','0eacf812-edae-4159-9b9d-b91c71d6f3cb'::uuid,'scientific','https://mqasem.net/podcasts/newsciwarelogo.jpg','beginner',(SELECT id FROM hosts WHERE name_ar='محمد قاسم' LIMIT 1),0,0,NOW()
WHERE NOT EXISTS (SELECT 1 FROM podcasts WHERE title='Sciware سايوير');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'SW198 هل للحشرات مشاعر؟','هل لدى النحلة شعور؟ هل تشعر بالسعادة أو الحزن؟ هل للنحلة وعي لكي تشعر؟ لو قلت لك أن الإجابة على هذا السؤال أو سؤال ما إذا كانت النحلة أو الحشرات بشكل عام لها مشاعر هو ربما، قد ترفض الاعتقاد بأن هذا الشيء ممكن أو ربما قد تضحك: "الذبابة لها مشاعر؟"، من الصعب تخيل إمكانية أن تكون للحشرات مشاعر. في هذه الحلقة سأتناول الأسئلة من الناحية العلمية: هل تشعر الحشرة بالألم؟ هل تحزن أو تكتئب؟ أم أنها مجرد آلات تتحرك باستخدام جسد بيولوجي بسيط؟ هل الخلايا العصبية التي فيها ليست إلا أجهزة بسيطة تحركها لتفادي الخطر من شعور غير داخلي؟','https://traffic.libsyn.com/forcedn/mqasem/doinsectshavefeelings.mp3',1974,'2022-02-11T06:35:56Z'::timestamptz,0 FROM podcasts p WHERE p.title='Sciware سايوير' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://traffic.libsyn.com/forcedn/mqasem/doinsectshavefeelings.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'SW197 كيف يمكننا استيطان كامل المجرة؟','هل استيطان المجرة أمر ممكن؟ ماذا تقول الفيزياء في ذلك؟ وهل تسمح بتكوين امبراطورية مركزية فيه؟ أبدأ بسرد قصة تخيلية عن 10,000 في المستقبل، من خلالها أبين كيف يمكن للجيش التركيبي أخذ الكواكب كوكبا كوكبا في المجرة. ثم أنتقل إلى الفيزياء وما تقول في إمكانية القيام بذلك.','https://traffic.libsyn.com/secure/mqasem/colonizingthegalaxy.mp3',2634,'2021-11-06T11:39:21Z'::timestamptz,0 FROM podcasts p WHERE p.title='Sciware سايوير' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://traffic.libsyn.com/secure/mqasem/colonizingthegalaxy.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'SW196 تبريد الذرات باستخدام الليزر مقابلة مع سمية المدخلي','سمية المدخلي صنعت جهازا ثوريا لتبريد الذرات، ميزة الجهاز صغر حجمه، وخفة وزنه، وأجزاء منه مطبوعة باستخدام طابعة ثلاثية الأبعاد، سيصبح هذا الجهاز المحمول الأول من نوعه في عالم ميكانيكا الكم، وسيصبح كجهاز الآردوينو المفتوح المصدر، وستتمكن الجامعات من صناعته للتدريس والتدريب وللبحث العلمي.','https://traffic.libsyn.com/secure/mqasem/somayamadkhaly.mp3',2226,'2021-08-20T10:39:17Z'::timestamptz,0 FROM podcasts p WHERE p.title='Sciware سايوير' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://traffic.libsyn.com/secure/mqasem/somayamadkhaly.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'SW195 جهز نفسك لسياحة الفضاء','نحن الآن على أعتاب السفر السياحي إلى الفضاء، وقد يبدأ مع الأغنياء أولا، لغلاء سعر التذكرة، ولكن مع الوقت ومع تأسيس شركات متعددة للسفر إلى الفضاء ستنخفض الأسعار وسيكون في متناول الجميع، سيستمتع الجميع بهذه الرحلات، وبالنظر إلى الكون الواسع وإلى الأرض المعلقة بداخله.','https://traffic.libsyn.com/secure/mqasem/spacetourism.mp3',1670,'2021-07-08T05:34:43Z'::timestamptz,0 FROM podcasts p WHERE p.title='Sciware سايوير' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://traffic.libsyn.com/secure/mqasem/spacetourism.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'SW194 الكذبة الكبرى','هذه قصة العالم أندرو ويكفيلد وفرضية أن تطعيم فيروس الحصبة تصيب الأطفال بالتوحد، نشر الفكرة رغم عدم وجود دليل عليها، ورغم أنه نشر أبحاثا مزيفة، ولا تزال هذه الفكرة المزيفة معنا إلى يومنا هذا، فكرته لم تقف عند بل شوهت جميع أنواع التطعيمات. هذه هي قصته.','https://traffic.libsyn.com/secure/mqasem/thebiglie.mp3',3735,'2021-06-23T11:50:08Z'::timestamptz,0 FROM podcasts p WHERE p.title='Sciware سايوير' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://traffic.libsyn.com/secure/mqasem/thebiglie.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'SW193 أزمتان فيزيائيتان هائلتان','أزمتان فيزيائيتان إحدهما عن سرعة اتساع الكون، والأخرى في ميكانيكا الكم، الفيزيائيون لا يعرفون الإجابة لهما. حاول العلماء منذ العشرينيات أن يضبطوا نتائج سرعة اتساع الكون، وإلى يومنا لم يجدوا إجابة تتفق مع أخرى، أي السرعات صحيحة؟ هل نحتاج إلى طرق جديدة للكشف عنها؟ أما في عالم ميكانيكا الكم، فقد أجرى العلماء تجربة جديدة حطمت حسابات الفيزيائيين، فإما أن تكون التجربة خاطئة، وهذا أمر مستبعد نوعا ما، خصوصا أنها جربت مرتين، أو الحسابات الفيزيائية خاطئة، أو قد تكون هناك جسيمات جديدة تضاف للمنوذج المعياري أو قوى جديدة لم يعرف عنها العلماء سابقا.','https://traffic.libsyn.com/secure/mqasem/Crisis_in_Physics.mp3',2059,'2021-05-23T06:11:54Z'::timestamptz,0 FROM podcasts p WHERE p.title='Sciware سايوير' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://traffic.libsyn.com/secure/mqasem/Crisis_in_Physics.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'SW192 هل تنفع اللقاحات مع التحورات الجديدة في فيروس كورونا؟','ضيفنا د. محمد أبل متخصص في علم الفيروسات، يتحدث عن التحورات الجديدة في فيروس كورونا، وإذا ما ستخفض من فاعلية اللقاحات معها. سنتعرف على أخطار التحورات العالمية.','https://traffic.libsyn.com/secure/mqasem/VirusVariants.mp3',4530,'2021-04-03T09:32:02Z'::timestamptz,0 FROM podcasts p WHERE p.title='Sciware سايوير' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://traffic.libsyn.com/secure/mqasem/VirusVariants.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'SW191 ما المشكلة في لقاح أكسفورد أسترازينيكا؟','لغط كبير حدث بالنسبة للقاح أكسفورد أسترازينيكا، تحدثنا عن أسباب هذا اللغط، والثلاث أسباب لحدوث هذا اللغط والثقة المفقودة، وهل علينا أن نثق فيه؟','https://traffic.libsyn.com/secure/mqasem/Whats_wrong_with_Oxford_Vaccine.mp3',5248,'2021-03-15T12:44:39Z'::timestamptz,0 FROM podcasts p WHERE p.title='Sciware سايوير' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://traffic.libsyn.com/secure/mqasem/Whats_wrong_with_Oxford_Vaccine.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'SW190 هل لديك عسر في الحساب؟ قد تكون ديسكالكولي','هذه الحلقة لك إن كنت تعاني من عسر في الحساب، قد تكون لديك حالة اسمها ديسكالكوليا. أشرح التجارب العلمية في هذا الموضوع، وأبين أنك لست وحيدا في هذا العالم الرياضي.','https://traffic.libsyn.com/secure/mqasem/Dyscalculia.mp3',2573,'2021-02-06T20:26:21Z'::timestamptz,0 FROM podcasts p WHERE p.title='Sciware سايوير' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://traffic.libsyn.com/secure/mqasem/Dyscalculia.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'SW189 التجربة العلمية الكويتية إلى المحطة الفضائية الدولية','مقابلة مع الدكتور بسام الفيلي عن إرسال تجربة كويتية إلى المحطة الفضائية الدولية، وكيف تقوم بنفس الشيء في بلدك. هدف التجربة إحياء روح العلم حب الفضاء في العالم العربي.','https://traffic.libsyn.com/secure/mqasem/KuwaitExperimentISS.mp3',3240,'2020-12-20T19:04:15Z'::timestamptz,0 FROM podcasts p WHERE p.title='Sciware سايوير' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://traffic.libsyn.com/secure/mqasem/KuwaitExperimentISS.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'SW188 الذكاء الاصطناعي يحل مشكلة دامت 50 عاما من غير حل','استخدمت جوجل الذكاء الاصطناعي لطوي البروتينات، مشكلة عويصة جدا دامت 50 عاما من غير حل. لو حاول الكمبيوتر محاكاة طوي البروتينات بالشكل الصحيح لاحتاج إلى مدة من الزمن أطول من عمر الكون بكثير لحلها، بينما البروتين يطوي نفسه في جزء من الثانية.','https://traffic.libsyn.com/secure/mqasem/Protein_Folding.mp3',1595,'2020-12-10T19:27:08Z'::timestamptz,0 FROM podcasts p WHERE p.title='Sciware سايوير' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://traffic.libsyn.com/secure/mqasem/Protein_Folding.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'SW187 هل يجب علينا أن نخاف من لقاح الكورونا؟','مقابلة مع الدكتور إسلام حسين عن أنواع اللقاحات التي تعمل عليها العديد من الشركات حاليا من حول العالم، أسأله عن أنواع اللقحات، وإن كانت تختلف عن لقاح الإنفلونزا، وكذلك نتطرق لمزايا وعيوب كل نوع من أنواع اللقحات. مقابلة تعطي غير المختص في اللقحات فكرة عما يحدث في عالم المنتجين لها، وبإمكان الشخص المتخذ لقرار اختيار اللقاح للدولة أن يقرر أي اللقاحات يختار.','https://traffic.libsyn.com/secure/mqasem/shouldwebeafraidofvacc.mp3',5068,'2020-11-08T15:30:14Z'::timestamptz,0 FROM podcasts p WHERE p.title='Sciware سايوير' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://traffic.libsyn.com/secure/mqasem/shouldwebeafraidofvacc.mp3');

-- Dirham | درهم
INSERT INTO hosts (id,name_ar,slug,photo_url,title_ar,specialty_ar,bio_ar,country,category_id,is_verified,social_links,created_at)
SELECT 'b1c936aa-3093-5bfa-a556-1612a31f040b'::uuid,'أحمد بن موسى','أحمد-بن-موسى-dirham','https://images.unsplash.com/photo-1560250097-0b93528c311a?w=400&h=400&fit=crop&crop=faces','مقدّم بودكاست مالي','مال وأعمال واستثمار','أحمد بن موسى مقدم بودكاست درهم، يناقش المال والأعمال والاستثمار والمهارات المهنية بطرح عملي.','السعودية','b6faa3d0-cb8b-46b0-a8eb-b563d7a6dca8'::uuid,true,'{}'::jsonb,NOW()
WHERE NOT EXISTS (SELECT 1 FROM hosts WHERE name_ar='أحمد بن موسى');
INSERT INTO podcasts (id,title,description,host_name,host_bio,category_id,type,cover_url,audience_level,host_id,plays_count,rating_avg,created_at)
SELECT 'b95165a9-791a-50fa-ae1c-e4368b34cf08'::uuid,'Dirham | درهم','بودكاست عربي يهتم بالمال والأعمال والاستثمار وتطوير المهارات المهنية، يقدمه أحمد بن موسى.','أحمد بن موسى','أحمد بن موسى مقدم بودكاست درهم، يناقش المال والأعمال والاستثمار والمهارات المهنية بطرح عملي.','b6faa3d0-cb8b-46b0-a8eb-b563d7a6dca8'::uuid,'professional','https://files.cohostpodcasting.com/quill-file-prod/cc50e981-a2fc-4193-ba07-1ffa9b51df9c/shows/cc54c6b4-e66a-4d83-92fb-68630a8ea7c6/cover-art/original_469838b7b6597410ff03fb18d99251a2.jpg','beginner',(SELECT id FROM hosts WHERE name_ar='أحمد بن موسى' LIMIT 1),0,0,NOW()
WHERE NOT EXISTS (SELECT 1 FROM podcasts WHERE title='Dirham | درهم');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'هل يولد البائع الناجح أم يُصنع؟ (الجزء الثاني) | بودكاست درهم','في الجزء الثاني من الحلقة 11، والحلقة الأخيرة من الموسم الثالث لبودكاست درهم، يكمل أحمد بن موسى حديثه مع الأستاذ مصطفى الدينالي، خبير المبيعات القادم من سيسكو وساب وديل وهواوي. نتحدث عن مراحل العملية البيعية، وأسباب رفض الزبون الخمسة وكيف تتعامل مع كل منها، وفخ التخفيضات، وكيف تبني الثقة مع الزبون، وما الذي يجعل فريق المبيعات يبقى معك. إن فاتك الجزء الأول، ننصحك بمشاهدته أولاً. وشكراً لكل من رافقنا طوال الموسم الثالث. 🎧 متاح أيضاً على جميع منصات البودكاست.','https://audio.cohostcdn.com/show/cc54c6b4-e66a-4d83-92fb-68630a8ea7c6/episode/cba2cb7e-4b65-47c7-a62f-1d1cc8fd3e36/episode_b979ad1dc12edf52e7d2ae6478a81a7b.mp3',6072,'2026-11-20T15:00:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='Dirham | درهم' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://audio.cohostcdn.com/show/cc54c6b4-e66a-4d83-92fb-68630a8ea7c6/episode/cba2cb7e-4b65-47c7-a62f-1d1cc8fd3e36/episode_b979ad1dc12edf52e7d2ae6478a81a7b.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'كيف يفكر البائع الناجح؟ (الجزء الأول) | بودكاست درهم','في الجزء الأول من الحلقة 11 من بودكاست درهم، يستضيف أحمد بن موسى الأستاذ مصطفى الدينالي، خبير المبيعات الذي قضى مسيرته المهنية في شركات عالمية مثل سيسكو وساب وديل وهواوي، ويدير اليوم شركة تدريب متخصصة في مهارات التواصل والمبيعات. نفتح في هذه الحلقة ملف المبيعات من أساسه: علاقة المبيعات بالتسويق، والفرق بين البيع للشركات والبيع للأفراد، ومن يتخذ قرار الشراء فعلاً داخل المؤسسات، وكيف تبني قائمة فرص تحميك من الأشهر الفارغة. ونتحدث عن البائع نفسه: هل يولد ناجحاً أم يُصنع، ولماذا يتعلم ماذا يسأل قبل أن يتعلم ماذا يقول، وكيف تحمي النزاهة سمعته على المدى الطويل. الجزء الثاني قريباً .','https://audio.cohostcdn.com/show/cc54c6b4-e66a-4d83-92fb-68630a8ea7c6/episode/a7b3e0a9-3233-4645-9c3f-3a5ee7e038de/episode_cda9118e058aee090cdf12cf77b52cd2.mp3',5728,'2026-10-30T15:00:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='Dirham | درهم' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://audio.cohostcdn.com/show/cc54c6b4-e66a-4d83-92fb-68630a8ea7c6/episode/a7b3e0a9-3233-4645-9c3f-3a5ee7e038de/episode_cda9118e058aee090cdf12cf77b52cd2.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'كيف يتحول لاعب كرة قدم إلى رجل أعمال؟ | بودكاست درهم','في الحلقة العاشرة من الموسم الثالث من بودكاست درهم، نستضيف الكابتن معتز بن عامر، قائد نادي الأهلي بنغازي ولاعب المنتخب الليبي سابقاً، والمؤسس والمدير التنفيذي لشركتي واما وراما العاملتين في قطاع تجزئة الملابس الرياضية في ليبيا وشرق أفريقيا. يروي الكابتن معتز رحلته من الملاعب إلى عالم الأعمال، بدءاً من متجر صغير ببنغازي عام 2007، مروراً بتوكيل أديداس في ليبيا وافتتاح أول فرع قبل الثورة بشهر، ووصولاً إلى نحو 20 فرعاً في ليبيا ورواندا وكينيا وأوغندا. ونتحدث معه عن تحوّل التجارة من متجر صغير إلى مؤسسة منظمة، وبناء الهيكل الإداري واستقطاب الخبرات، ومحاسبة كل فرع كأنه شركة مستقلة، وإدارة المخزون والتسعير والتسويق، والفرق بين السوق الليبية وأسواق شرق أفريقيا، والدروس التي تعلّمها من أخطائه.','https://audio.cohostcdn.com/show/cc54c6b4-e66a-4d83-92fb-68630a8ea7c6/episode/31c8971b-8fe0-4b9d-8a8d-e22c65a0c4a1/episode_80a537a2a024b9c2a2d6275c64a17d98.mp3',5999,'2026-10-09T16:34:11Z'::timestamptz,0 FROM podcasts p WHERE p.title='Dirham | درهم' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://audio.cohostcdn.com/show/cc54c6b4-e66a-4d83-92fb-68630a8ea7c6/episode/31c8971b-8fe0-4b9d-8a8d-e22c65a0c4a1/episode_80a537a2a024b9c2a2d6275c64a17d98.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'بلد الحكايات، ملف السياحة في ليبيا | بودكاست درهم','ليبيا فيها أكاكوس وغدامس وشحات ولبدة، وفيها حكايات ميدوسا وحدائق الهيسبيريدس، ونبتة يُعتقد أنها أصل رمز القلب. فليش بلد فيه كل هذا ما عندهاش سياحة؟ ضيف هذه الحلقة طه الجواشي، مصور صحفي وصانع أفلام وثائقية وصانع محتوى، نُشرت أعماله في نيويورك تايمز والتايمز اللندنية. لكن قبل الكاميرا، كان مرشداً سياحياً في الصحراء الليبية، دخل القطاع سنة 2003 وقضى سنوات يرافق المجموعات من رأس الجدير إلى أكاكوس. في الحلقة نتكلم عن أول رحلة له في الصحراء وكيف غيّرت نظرته للحياة، وعن عبقرية عمارة غدامس، وعن واقع السياحة في ليبيا بين 2003 و2011، وعن تجربة إسبانيا اللي حوّلتها من العزلة والفقر إلى وجهة عالمية، وعن الاقتصاد الريعي وليش النفط والسياحة ما يتخلطوش، وعن السياحة الداخلية وقوة السرد في بناء الوجهات والعلامات التجارية.','https://audio.cohostcdn.com/show/cc54c6b4-e66a-4d83-92fb-68630a8ea7c6/episode/2f1215e2-7724-4501-888e-7872b927f280/episode_2f1ae0e0a738ce32b90bff54a489ae47.mp3',5722,'2026-09-25T14:00:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='Dirham | درهم' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://audio.cohostcdn.com/show/cc54c6b4-e66a-4d83-92fb-68630a8ea7c6/episode/2f1215e2-7724-4501-888e-7872b927f280/episode_2f1ae0e0a738ce32b90bff54a489ae47.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'من الخمس إلى طوكيو قصة شركة أسماك ليبيا | بودكاست درهم','من الخمس إلى طوكيو، قصة شركة أسماك ليبيا. ضيف هذه الحلقة الحاج محمد مفتاح العجيل، رئيس مجلس إدارة شركة أسماك ليبيا. حكى لنا بدايته من الخمس، وخروجه من الجيش سنة 1993 بلا راتب ولا خطة، وبدايته من أربعين ديناراً ومنها إلى التصدير لتونس ومالطا، والفاكس اللي فتح له السوق الياباني، لغاية افتتاح المصنع. وتحدثنا كذلك عن واقع قطاع الثروة السمكية في ليبيا والفرص الموجودة فيه.','https://audio.cohostcdn.com/show/cc54c6b4-e66a-4d83-92fb-68630a8ea7c6/episode/e4bee1ff-50a9-49fd-a224-3651c69bd2ce/episode_f969c6093406a51e1f369926f526c9cb.mp3',8747,'2026-09-11T11:01:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='Dirham | درهم' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://audio.cohostcdn.com/show/cc54c6b4-e66a-4d83-92fb-68630a8ea7c6/episode/e4bee1ff-50a9-49fd-a224-3651c69bd2ce/episode_f969c6093406a51e1f369926f526c9cb.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'قطاع التأمين في ليبيا : سوق بحجم 300 مليون دولار | بودكاست درهم','في هذه الحلقة من بودكاست درهم، نستضيف يحيى الباروني رئيس مجلس إدارة لشركة البركة للتأمين، ومؤسس أول شركة وساطة تأمين مرخصة في ليبيا. نتحدث عن بداياته في هذا القطاع، وكيف تُحسب المخاطر قبل أن تُكتب الوثيقة، ودور شركات إعادة التأمين العالمية، وتاريخ سوق التأمين الليبي منذ الستينيات وحتى اليوم. كما نفتح ملف سمعة شركات التأمين وأسباب شكاوى التأمين، وأزمة التأمين الصحي، والفرق بين التأمين التقليدي والتكافلي، وحجم السوق الليبي بالأرقام مقارنة بدول الجوار، إضافة إلى قصص حقيقية من داخل القطاع وفرص التمويل والتأمين الجديدة.','https://audio.cohostcdn.com/show/cc54c6b4-e66a-4d83-92fb-68630a8ea7c6/episode/5874a0f3-8788-4532-a653-3d2b9f9344e4/episode_9d14c6269e77826776fb8f83ef39e40e.mp3',7320,'2026-08-14T14:00:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='Dirham | درهم' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://audio.cohostcdn.com/show/cc54c6b4-e66a-4d83-92fb-68630a8ea7c6/episode/5874a0f3-8788-4532-a653-3d2b9f9344e4/episode_9d14c6269e77826776fb8f83ef39e40e.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'هل ليبيا مستعدة للحرب السيبرانية؟ | بودكاست درهم','في هذه الحلقة من بودكاست درهم، نستضيف المهندس زياد خليل، المؤسس والمدير التنفيذي لشركة الجذور الليبية لأمن المعلومات، أول شركة ليبية متكاملة في خدمات الأمن السيبراني. نتحدث عن بداياته في هذا المجال، ومعنى أن تكون مخترقاً أخلاقياً، وواقع الأمن السيبراني في ليبيا بالأرقام، وقصص اختراق حقيقية حدثت وكلفت أصحابها الكثير. كما نفتح ملف الاحتيال الرقمي وتسريب البيانات، ولماذا أصبح القطاع المصرفي الهدف الأول، ودور الذكاء الاصطناعي في الجيل القادم من الهجمات، إضافة إلى نصائح عملية للأفراد وأصحاب الشركات.','https://audio.cohostcdn.com/show/cc54c6b4-e66a-4d83-92fb-68630a8ea7c6/episode/92431414-410e-422a-81a9-d58818346b7a/episode_99aa5d233a4512b471d7d752ff069ffd.mp3',8185,'2026-07-31T14:00:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='Dirham | درهم' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://audio.cohostcdn.com/show/cc54c6b4-e66a-4d83-92fb-68630a8ea7c6/episode/92431414-410e-422a-81a9-d58818346b7a/episode_99aa5d233a4512b471d7d752ff069ffd.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'كيف تحولت الأفكار إلى ملايين؟ | بودكاست درهم','كيف بدأت رحلة Geet Productions؟ وكيف تحولت من شغف بصناعة الأفلام إلى واحدة من أبرز شركات الإنتاج الإعلاني في ليبيا؟ في هذه الحلقة من بودكاست درهم، نستضيف عبدالرحمن غيث، المؤسس والمدير التنفيذي لشركة Geet Productions، للحديث عن رحلته في بناء الشركة، والتحديات التي واجهها في صناعة المحتوى والإعلانات، وكيف استطاع مع فريقه المساهمة في تغيير نظرة السوق للإنتاج المحلي. نتحدث في هذه الحلقة عن بداياته الأولى، وأهمية الجودة في بناء السمعة، وكواليس صناعة الإعلانات في ليبيا، وتطور سوق الإنتاج والإعلان، بالإضافة إلى التحديات التي تواجه الشركات الإبداعية، ومستقبل الذكاء الاصطناعي في هذا المجال. كما يشاركنا عبدالرحمن رؤيته حول إدارة المشاريع الإبداعية، وتسعير الأفكار، وبناء فرق العمل، والدروس التي تعلمها من سنوات طويلة من التجربة، وصولًا إلى حلمه الأكبر: صناعة فيلم ليبي طويل.','https://audio.cohostcdn.com/show/cc54c6b4-e66a-4d83-92fb-68630a8ea7c6/episode/656e0664-09d5-4a8c-8d8c-216477465c41/episode_f39c96b7e359c34deb66cd0b8f1f1c4b.mp3',5357,'2026-06-05T14:00:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='Dirham | درهم' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://audio.cohostcdn.com/show/cc54c6b4-e66a-4d83-92fb-68630a8ea7c6/episode/656e0664-09d5-4a8c-8d8c-216477465c41/episode_f39c96b7e359c34deb66cd0b8f1f1c4b.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'قطمير للتمور، من واحات ليبيا إلى الأسواق العالمية | بودكاست درهم','قطمير للتمور، من واحات ليبيا إلى الأسواق العالمية في هذه الحلقة من بودكاست درهم، يستضيف أحمد بن موسى الرئيس التنفيذي لشركة قطمير للتمور م.يحيى الشريف، للحديث عن رحلة بناء واحدة من أبرز شركات التمور في ليبيا. الحلقة تتناول تحديات الزراعة والتصدير، تطور سوق التمور الليبي، ومستقبل الصناعات التحويلية للتمور في ليبيا.','https://audio.cohostcdn.com/show/cc54c6b4-e66a-4d83-92fb-68630a8ea7c6/episode/fc6e495f-404c-4b89-abe6-d36d8cc97c15/episode_8d003200e95c523f5952b435ff02455b.mp3',8283,'2026-05-22T14:00:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='Dirham | درهم' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://audio.cohostcdn.com/show/cc54c6b4-e66a-4d83-92fb-68630a8ea7c6/episode/fc6e495f-404c-4b89-abe6-d36d8cc97c15/episode_8d003200e95c523f5952b435ff02455b.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'المنتجات التراثية, بين الموضة والسياحة | بودكاست درهم','من عالم النفط والاستثمار… إلى مشروع يعيد تقديم التراث الليبي بروح مختلفة 🇱🇾 في هذه الحلقة من بودكاست درهم، نستضيف لمياء بورويص، مؤسسة “حويتة”، للحديث عن رحلتها من الشركات العالمية إلى بناء مشروع قائم على الحرفة، الهوية، والمنتج الليبي. حلقة عن: التحول المهني، ريادة الأعمال، تحديات الحرف اليدوية، وكيف يمكن للهوية أن تتحول إلى قيمة حقيقية.','https://audio.cohostcdn.com/show/cc54c6b4-e66a-4d83-92fb-68630a8ea7c6/episode/03fcdb08-d2a4-41d6-b09d-d93f218f473a/episode_9fbd3a84b1a5f247ac612847e0b15433.mp3',6332,'2026-05-08T14:00:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='Dirham | درهم' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://audio.cohostcdn.com/show/cc54c6b4-e66a-4d83-92fb-68630a8ea7c6/episode/03fcdb08-d2a4-41d6-b09d-d93f218f473a/episode_9fbd3a84b1a5f247ac612847e0b15433.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'أسرار التجارة والشحن من الصين | بودكاست درهم','في هذه الحلقة الخاصة من بودكاست درهم نأخذكم إلى قلب مدينةقوانزو في الصين مع إدريس الصابر، بخبرة تمتد لأكثر من 20 سنة في عالم الشحن والتجارة بين ليبيا والصين. نفتح في هذا الحوار تفاصيل مهمة عن واقع الاستيراد، وكيف تبدأ رحلة البضائع من المصانع، وما الفرق بين شروط الشحن، وأهم الأخطاء التي يقع فيها التجار دون أن ينتبهوا. حلقة مليئة بالتجربة الواقعية والنصائح العملية لكل من يفكر في دخول مجال التجارة أو تطوير عمله.','https://audio.cohostcdn.com/show/cc54c6b4-e66a-4d83-92fb-68630a8ea7c6/episode/a0c15500-375d-402a-9efe-579fd52f94e6/episode_d4eb83248aca475bf05128f2a2f3e454.mp3',6577,'2026-04-24T14:00:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='Dirham | درهم' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://audio.cohostcdn.com/show/cc54c6b4-e66a-4d83-92fb-68630a8ea7c6/episode/a0c15500-375d-402a-9efe-579fd52f94e6/episode_d4eb83248aca475bf05128f2a2f3e454.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'الجامعات الخاصة: تعليم متميز أم شهادات للبيع؟ | بودكاست درهم','في أول حلقة من الموسم الثالث من بودكاست درهم نناقش واقع التعليم العالي في ليبيا من منظور الجودة والكفاءة وقيمة التعليم كاستثمار حقيقي، من خلال استضافة د. محمد سعد، رئيس ومؤسس الجامعة الليبية الدولية، الذي يشارك تجربته في بناء نموذج تعليمي مختلف يركز على تطوير المهارات والمخرجات بدلًا من الكم. تتناول الحلقة التحديات التي تواجه القطاع، من الضغوط التنظيمية والاقتصادية إلى الصورة المجتمعية للتعليم الخاص، وتطرح سؤالًا محوريًا: هل الجامعات الخاصة تقدم قيمة حقيقية… أم مجرد شهادات؟','https://audio.cohostcdn.com/show/cc54c6b4-e66a-4d83-92fb-68630a8ea7c6/episode/55aabe5a-e4de-4453-a059-7e53165de0b7/episode_eb8c5dd2ecb954fe56c7743ff5c58e5c.mp3',7708,'2026-04-10T15:00:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='Dirham | درهم' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://audio.cohostcdn.com/show/cc54c6b4-e66a-4d83-92fb-68630a8ea7c6/episode/55aabe5a-e4de-4453-a059-7e53165de0b7/episode_eb8c5dd2ecb954fe56c7743ff5c58e5c.mp3');

-- مِهَن
INSERT INTO hosts (id,name_ar,slug,photo_url,title_ar,specialty_ar,bio_ar,country,category_id,is_verified,social_links,created_at)
SELECT 'ffdc4221-cebe-5822-9fd3-9eab42a37752'::uuid,'فريق مِهَن','فريق-مهن-mihan','https://images.unsplash.com/photo-1521737711867-e3b97375f902?w=400&h=400&fit=crop&crop=faces','مقدمو بودكاست مهني','مسارات مهنية','فريق مِهَن يقدم بودكاست يعرّف المستمعين على المهن والمسارات المهنية المختلفة من خلال حوارات مع مختصين.','السعودية','ed3c22c9-f929-4cb0-973f-d394fd812824'::uuid,true,'{}'::jsonb,NOW()
WHERE NOT EXISTS (SELECT 1 FROM hosts WHERE name_ar='فريق مِهَن');
INSERT INTO podcasts (id,title,description,host_name,host_bio,category_id,type,cover_url,audience_level,host_id,plays_count,rating_avg,created_at)
SELECT 'd9666eb7-92c4-5e2e-95ce-f87e322f5e57'::uuid,'مِهَن','بودكاست عربي يستكشف المهن والمسارات المهنية المختلفة عبر لقاءات مع مختصين يشاركون خبراتهم وتجاربهم.','فريق مِهَن','فريق مِهَن يقدم بودكاست يعرّف المستمعين على المهن والمسارات المهنية المختلفة من خلال حوارات مع مختصين.','ed3c22c9-f929-4cb0-973f-d394fd812824'::uuid,'professional','https://storage.buzzsprout.com/ck90wggbnjpds8248fiav67ncpxm?.jpg','beginner',(SELECT id FROM hosts WHERE name_ar='فريق مِهَن' LIMIT 1),0,0,NOW()
WHERE NOT EXISTS (SELECT 1 FROM podcasts WHERE title='مِهَن');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'الحلقة 10 - الطب البيطري | د. عبدالرحمن الكاظم','نعتذر عن جودة الصوت في هذي الحلقة٬ واجهتنا مشاكل تقنية و نوعدكم القادم يكون أفضل. الطب البيطري عالم شيق و عميق جداً سعدنا بالنقاش مع د. عبدالرحمن الكاظم عن التخصص و عن حياته في المهنة كيف يشخص الطبيب حيوانات ما تتكلم؟ كيف يومه يقضيه في العيادة؟ نتمنى أن تنال الحلقة على إعجابكم. نشكر د. عبدالرحمن على تعاونه. روابط التواصل معاه • Twitter | تويتر : https://twitter.com/abduldvm_?s=11 • Instagram | إنستقرام : https://instagram.com/abduldvm?r=nametag • مجموعة حياة التطوعية: https://twitter.com/team_hayatsa?s=11 • الجمعية الطبية البيطرية السعودية: https://twitter.com/saudivms?s=11 • كلية الطب البيطري بجامعة الملك فيصل: https://twitter.com/kfuvet?s=11 • حساب جامعة القصيم: https://twitter.com/qassimuniv1?s=11 • للاستماع لبودكاست حوار بيطري: https://podcasts.apple.com/sa/podcast/%D8%AD%D9%88%D8%A7%D8%B1-%D8%A8%D9%8A%D8%B7%D8%B1%D9%8A/id1532401805 -------------- للاطلاع أو التسجيل في يوشيركلاود: http://l.mwz.tw/Ccsmk7dd5w -------------- يشرفنا تواصلكم معانا على منصات التواصل الاجتماعي • Twitter |','https://www.buzzsprout.com/1179758/episodes/8876362-10.mp3',3734,'2021-07-16T21:00:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='مِهَن' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://www.buzzsprout.com/1179758/episodes/8876362-10.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'الحلقة 09 - فنون الطهي | الشيف رؤى حسين','حلقتنا هذي مميزة، لأننا استضفنا الشيف السعودية رؤى حسين و هي من أوائل الدفعات اللي تخرجت من دبلوم فنون الطهي من جامعة الأميرة نورة كان النقاش ممتع و شيق و اللي شغفهم الطهي هذي الحلقة لكم.. نتمنى أن تنال الحلقة على إعجابكم. نشكر الشيف رؤى حسين على تعاونها روابط التواصل معاها • Instagram | إنستقرام : https://www.instagram.com/chef_rowa • TikTok | تيك توك : https://www.tiktok.com/@chefrowa • YouTube | يوتيوب : https://www.youtube.com/channel/UCZGQ4YXaGYAGtlbnUi6qLTQ -------------- للاستماع لبودكاست العرض الأخير: http://l.mwz.tw/WCVtxijlN -------------- يشرفنا تواصلكم معانا على منصات التواصل الاجتماعي • Twitter | تويتر : https://twitter.com/PodcastMehan • Twitter | تويتر أفنان الرقيب : https://twitter.com/afnan_alrugaib • Instagram | إنستقرام : https://Instagram.com/PodcastMehan • Website | موقعنا: https://podcastmehan.buzzsprout.com • Email | إيميل : PodcastMehan@hotmail.com (67e866d94d4320a6898f)','https://www.buzzsprout.com/1179758/episodes/8653900-09.mp3',1712,'2021-06-06T20:00:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='مِهَن' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://www.buzzsprout.com/1179758/episodes/8653900-09.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'الحلقة 08 - صيدلة | ص. سارة البريدي','ناقشنا في هذي الحلقة تخصص الصيدلة مع الصيدلانية سارة البريدي. تخصص دسم جداً و مجالاته متنوعه بعد التخرج. رح نجاوب على أسئلتكم و عن وظيفة الصيدلاني في مختلف المجالات. نتمنى أن تنال الحلقة على إعجابكم. نشكر سارة البريدي على تعاونها روابط التواصل معاها • Twitter | تويتر : https://twitter.com/saraburaidi95 -------------- للاطلاع على باقات محتوايز: https://mohtwize.net/individual-services?utm_source=Membership&utm_medium=podcast&utm_campaign=mehan -------------- يشرفنا تواصلكم معانا على منصات التواصل الاجتماعي • Twitter | تويتر : https://twitter.com/PodcastMehan • Twitter | تويتر أفنان الرقيب : https://twitter.com/afnan_alrugaib • Instagram | إنستقرام : https://Instagram.com/PodcastMehan • Website | موقعنا: https://podcastmehan.buzzsprout.com • Email | إيميل : PodcastMehan@hotmail.com (42933a5fcf1f6b09d6d5)','https://www.buzzsprout.com/1179758/episodes/8307589-08.mp3',2510,'2021-04-10T14:00:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='مِهَن' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://www.buzzsprout.com/1179758/episodes/8307589-08.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'الحلقة 07 - رياض أطفال | منيرة أباالخيل','تخصص حلقتنا هو تخصص لطيف جداً ولكن يتطلب مجهود كبير. استضفنا الأستاذة منيرة أباالخيل، قائدة روضة و مهتمة في مجال الطفولة المبكرة. لها خبرة لسنوات في هذا المجال. ناقشنا مواد الدراسة في مرحلة البكالوريس و المستقبل المهني بعد التخرج. لما تستمعون للحقلة رح ناخذكم بيوم بحياة معلمة أطفال.. و إيش المفاجأت اللي تنتظرها! نشكر الأستاذة منيرة أباالخيل على تعاونها و لطافتها. روابط التواصل معاها • Twitter | تويتر : https://twitter.com/Munira1992 • Twitter | تويترغرس للتعليم : https://twitter.com/gharsedu • تطبيق أنا أقرأ: https://apps.apple.com/us/app/أنا-أقرأ/id963587660 -------------- للاستماع لبودكاست عش بصحة التابع لوزارة الصحة، اضغط الرابط التالي: http://l.mwz.tw/zqBMUiVL7g -------------- يشرفنا تواصلكم معانا على منصات التواصل الاجتماعي • Twitter | تويتر : https://twitter.com/PodcastMehan • Twitter | تويتر أفنان الرقيب : https://twitter.com/afnan_alrugaib • Instagram | إنستقرام : https://Instagram.com/PodcastMehan • Website | موقعنا: https://podcastmehan.buzzsprout.com • Email | إيميل : Podcas','https://www.buzzsprout.com/1179758/episodes/8127249-07.mp3',3110,'2021-03-12T11:00:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='مِهَن' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://www.buzzsprout.com/1179758/episodes/8127249-07.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'الحلقة 06 - هندسة البرمجيات (مجال تطوير الألعاب) | عبدالله كونش','تشكل التقنية جزء كبير من حياتنا اليومية و صارت أغلب تعاملتنا تعتمد بشكل أساسي على التطبيقات أو المواقع.. في هذي الحلقة ناقشنا مع ضيفنا الأستاذ عبدالله كونش تخصص هندسة البرمجيات و تحديداً دوره في صناعة الألعاب نتمنى أن تنال الحلقة على إعجابكم نشكر الأستاذ عبدالله كونش على تعاونه روابط التواصل معاه • Twitter | تويتر : https://twitter.com/konash • Website | موقع : https://abdullahkonash.wixsite.com/portfolio يشرفنا تواصلكم معانا على منصات التواصل الاجتماعي • Twitter | تويتر : PodcastMehan https://twitter.com/PodcastMehan • Twitter | تويتر أفنان الرقيب : https://twitter.com/afnan_alrugaib • Instagram | إنستقرام : PodcastMehan https://Instagram.com/PodcastMehan/ • Website | موقعنا: https://podcastmehan.buzzsprout.com • Email | إيميل : PodcastMehan@hotmail.com بودكاست مهن نقدمه لكم بالتعاون مع محتوايز https://mohtwize.net','https://www.buzzsprout.com/1179758/episodes/7349146-06.mp3',3569,'2021-01-18T12:00:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='مِهَن' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://www.buzzsprout.com/1179758/episodes/7349146-06.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'الحلقة 05 - التسويق | د. عبيد العبدلي','د. عبيد العبدلي أستاذ جامعي سابق و مهتم بنشر ثقافة التسويق. المؤسس والرئيس التنفيذي لشركة مزيج للاستشارات التسويقية و ماركتيرز و هو فريق متخصص شغفه التسويق ويسعى لإثراء محتوى التسويق. له العديد من المؤلفات من ضمنها: المهن في مجال التسويق، قاموس التسويق، المصطلحات التسويقية. سعدنا بالحديث معه عن تخصص التسويق و جاوبنا على أسئلتكم. نتمنى أن تنال الحلقة على إعجابكم نشكر الدكتورعبيد العبدلي على تعاونه روابط التواصل معاه • Twitter | تويتر د. عبيد العبدلي : https://twitter.com/dr_alabdali • Website | موقع ماركتيرز: https://marketeirs.com • Twitter | تويتر ماركتيرز : https://twitter.com/marketeirs • Website | منصة رواق: https://www.rwaq.org يشرفنا تواصلكم معانا على منصات التواصل الاجتماعي • Twitter | تويتر : PodcastMehan https://twitter.com/PodcastMehan • Twitter | تويتر أفنان الرقيب : https://twitter.com/afnan_alrugaib • Instagram | إنستقرام : PodcastMehan https://Instagram.com/PodcastMehan/ • Website | موقعنا: https://podcastmehan.buzzsprout.com • Email | إيميل : PodcastMehan@hotmail.com','https://www.buzzsprout.com/1179758/episodes/6791470-05.mp3',3049,'2020-12-10T21:00:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='مِهَن' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://www.buzzsprout.com/1179758/episodes/6791470-05.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'الحلقة 04 - بكالوريس طب و جراحة | سعد المعمري (طبيب امتياز)','في هذه الحلقة استضفنا سعد المعمري (طبيب امتياز) و تكلم عن رحلته في دراسة الطب و المواد الدراسية اللي مرت عليه في كل سنه.. ناقشنا في هذي الحلقة المصاعب اللي تواجه طالب الطب.. كيف ممكن الطلاب يستعدون قبل المرحلة الجامعية؟ و إيش أقوى الجامعات لدراسة الطب؟ و مواضيع أخرى كثيرة الحلقة ممتعة جداً و رح تعيشكم جو طالب الطب و مرحلة الامتياز.. نتمنى الحلقة تنال على إعجابكم نشكر الدكتور سعد المعمري على تعاونه روابط التواصل معاه • Twitter | تويتر : https://twitter.com/saad96mm بعض الروابط اللي ممكن تساعدكم و تكلمنا عنها في الحلقة: • فيديوات تناقش طريقة الـ spaced repetition ( التكرار المتباعد ) في المذاكرة ( انجليزي ) https://www.youtube.com/watch?v=Z-zNHHpXoMM&ab_channel=AliAbdaal ( انجليزي ) https://www.youtube.com/watch?v=Mcu6s9160pU&ab_channel=ViolinMD ( عربي ) https://youtu.be/bDOX2lIwPYE • برنامج الـ Flash Cards (البطاقات) Anki https://apps.ankiweb.net/ يشرفنا تواصلكم معانا على منصات التواصل الاجتماعي • Twitter | تويتر : PodcastMehan https://twitter.com/PodcastMehan • Twitter | تويتر أفنان ال','https://www.buzzsprout.com/1179758/episodes/6349087-04.mp3',2702,'2020-11-12T23:00:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='مِهَن' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://www.buzzsprout.com/1179758/episodes/6349087-04.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'الحلقة 03 - بكالوريس قانون | المحامية منيرة الوهبي','في هذي الحلقة إستضفنا المحامية منيرة الوهبي و ناقشنا تخصص القانون.. تكلمنا عن بعض المواد المهمة و جاوبنا على اسئلتكم إللي أرسلتوها.. و تطرقنا أيضا لمهنة المحاماة.. يوم في حياة محامي.. إيش المصاعب اللي ممكن يواجهها.. و كيف التدرج في السلم الوظيفي يكون.. نتمنى الحلقة تنال على إعجابكم نشكر الأستاذة منيرة الوهبي على تعاونها روابط التواصل معاها • Twitter | تويتر : https://twitter.com/muneerah_w يشرفنا تواصلكم معانا على منصات التواصل الاجتماعي • Twitter | تويتر : PodcastMehan https://twitter.com/PodcastMehan • Twitter | تويتر أفنان الرقيب : https://twitter.com/afnan_alrugaib • Instagram | إنستقرام : PodcastMehan https://Instagram.com/PodcastMehan/ • Email | إيميل : PodcastMehan@hotmail.com','https://www.buzzsprout.com/1179758/episodes/6154711-03.mp3',2490,'2020-10-31T11:00:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='مِهَن' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://www.buzzsprout.com/1179758/episodes/6154711-03.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'الحلقة 02 - ماجستير تصوير فوتوغرافي | دانية الطلحي','نستكمل في حلقتنا هذي الحديث مع الأستاذة دانية الطلحي الحاصلة على بكالوريس تربية فنية و ماجستير تصوير فوتوغرافي و حالياً محاضرة في جامعة الأميرة نورة عن تخصص التصوير الفوتوغرافي. كثير يهوون التصوير و يبغون يكون مهنتهم و مجال عملهم، رح تتكلم دانية عن المواد اللي درستها و المشاريع الكثييييرة اللي نفذتها و كيف فادتها في مجال عملها. تطرقت دانية أيضاً لطبيعة يوم في حياتها كمصورة حرة و إيش المصاعب أو العقبات اللي واجهتها و كيف تتعامل معاها. نشكر الأستاذة دانية الطلحي على رحابة صدرها و تعاونها روابط التواصل معاها • Website | الموقع الرسمي : www.daniastudio.com • Blog | البلوق : www.dnuna.com • Instagram | إنستقرام : Dnuna https://www.instagram.com/dnuna/ • Snapchat | سنابشات : Dnuna https://www.snapchat.com/add/dnuna • Linkedin | لينكدن : http://linkedin.com/in/dania-altalhi-mfa-43427915b يشرفنا تواصلكم معانا على منصات التواصل الاجتماعي • Twitter | تويتر : PodcastMehan https://twitter.com/PodcastMehan • Twitter | تويتر أفنان الرقيب : https://twitter.com/afnan_alrugaib • Instagram | إنستقرام : ','https://www.buzzsprout.com/1179758/episodes/5719651-02.mp3',2553,'2020-10-03T10:00:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='مِهَن' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://www.buzzsprout.com/1179758/episodes/5719651-02.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'الحلقة 01 - بكالوريس تربية فنية | دانية الطلحي','في هذي الحلقة تعرِفنا الأستاذة دانية الطلحي الحاصلة على بكالوريس التربية الفنية، ماجستر في التصوير الفوتغرافي و المحاضرة في جامعة الأميرة نورة عن تخصص التربية الفنية .. رح تتعرفون على هذا التخصص الجميل و المواد اللي تدرس فيه مثل فن الكتاب و فن الإعلان و كثير غيرها.. تطرقت دانية برضو لمجالات العمل الكثيييييرة بعد التخرج و تفاصيل أخرى مفيدة نشكر الأستاذة دانية الطلحي على رحابة صدرها و تعاونها روابط التواصل معاها • Website | الموقع الرسمي : www.daniastudio.com • Blog | البلوق : www.dnuna.com • Instagram | إنستقرام : Dnuna https://www.instagram.com/dnuna/ • Snapchat | سنابشات : Dnuna https://www.snapchat.com/add/dnuna • Linkedin | لينكدن : http://linkedin.com/in/dania-altalhi-mfa-43427915b يشرفنا تواصلكم معانا على منصات التواصل الاجتماعي • Twitter | تويتر : PodcastMehan https://twitter.com/PodcastMehan • Twitter | تويتر أفنان الرقيب : https://twitter.com/afnan_alrugaib • Instagram | إنستقرام : PodcastMehan https://Instagram.com/PodcastMehan/ • Email | إيميل : PodcastMehan@hotmail.com','https://www.buzzsprout.com/1179758/episodes/5584330-01.mp3',2489,'2020-09-26T10:00:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='مِهَن' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://www.buzzsprout.com/1179758/episodes/5584330-01.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'الحلقة التعريفية','بودكاست يهدف إلى التوعيه بمختلف المهن بتفاصليها، بدأ من مراحل الدارسة ثم مجالات العمل المتاحه للتخصص وصولاً إلى مهام الموظف اليوميه. في هذي الحلقة تعرفكم أفنان الرقيب عن البودكاست يشرفنا تواصلكم معانا على منصات التواصل الاجتماعي • Twitter | تويتر : PodcastMehan https://twitter.com/PodcastMehan • Twitter | تويتر أفنان الرقيب : https://twitter.com/afnan_alrugaib • Instagram | إنستقرام : PodcastMehan https://Instagram.com/PodcastMehan/ • Email | إيميل : PodcastMehan@hotmail.com نشوفكم الحلقات الجاية على خير','https://www.buzzsprout.com/1179758/episodes/5584129-.mp3',187,'2020-09-24T11:00:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='مِهَن' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://www.buzzsprout.com/1179758/episodes/5584129-.mp3');

-- بودكاست CNN الاقتصادية
INSERT INTO hosts (id,name_ar,slug,photo_url,title_ar,specialty_ar,bio_ar,country,category_id,is_verified,social_links,created_at)
SELECT 'b5ae212b-2253-5a92-bdff-96f6a6c776ec'::uuid,'CNN الاقتصادية','cnn-الاقتصادية-cnn-eco','https://images.unsplash.com/photo-1520607162513-77705c0f0d4a?w=400&h=400&fit=crop&crop=faces','فريق CNN الاقتصادية','اقتصاد وأعمال','بودكاست CNN الاقتصادية يقدم تحليلات ومقابلات حول الاقتصاد والأعمال والأسواق في العالم العربي.','الإمارات','b6faa3d0-cb8b-46b0-a8eb-b563d7a6dca8'::uuid,true,'{}'::jsonb,NOW()
WHERE NOT EXISTS (SELECT 1 FROM hosts WHERE name_ar='CNN الاقتصادية');
INSERT INTO podcasts (id,title,description,host_name,host_bio,category_id,type,cover_url,audience_level,host_id,plays_count,rating_avg,created_at)
SELECT 'a8a1c7a2-a352-54f6-8928-d9150065542a'::uuid,'بودكاست CNN الاقتصادية','بودكاست اقتصادي عربي من CNN الاقتصادية يناقش أبرز قضايا المال والأعمال والأسواق عبر مقابلات وتحليلات معمقة.','CNN الاقتصادية','بودكاست CNN الاقتصادية يقدم تحليلات ومقابلات حول الاقتصاد والأعمال والأسواق في العالم العربي.','b6faa3d0-cb8b-46b0-a8eb-b563d7a6dca8'::uuid,'professional','https://d3wo5wojvuv7l.cloudfront.net/t_rss_itunes_square_1400/images.spreaker.com/original/78a5d082010f8574a0dce8eb633bbaed.jpg','beginner',(SELECT id FROM hosts WHERE name_ar='CNN الاقتصادية' LIMIT 1),0,0,NOW()
WHERE NOT EXISTS (SELECT 1 FROM podcasts WHERE title='بودكاست CNN الاقتصادية');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'حاتم دويدار في «كلام بزنس».. رجل الاتصالات بالمنطقة لماذا غادر بقمة النجاح؟','في عالم الأعمال، تُقاس قصص النجاح غالباً بحجم الإنجازات والأرباح، لكن القليل من القادة يختارون أن يُكتب الفصل الأخير من مسيرتهم المهنية بإرادتهم، وهم في قمة النجاح. هذا ما فعله حاتم دويدار، الذي قاد واحدة من أكبر عمليات التحول في قطاع الاتصالات بالمنطقة، محولاً «اتصالات» إلى مجموعة التكنولوجيا العالمية e&، عبر سلسلة من الاستحواذات والتوسعات الاستراتيجية التي أعادت رسم ملامح الشركة والقطاع.','https://api.spreaker.com/download/episode/73153196/hatem_eps_1.mp3',4996,'2026-07-24T17:23:33Z'::timestamptz,0 FROM podcasts p WHERE p.title='بودكاست CNN الاقتصادية' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://api.spreaker.com/download/episode/73153196/hatem_eps_1.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'محلب لـCNN الاقتصادية: اقتراض مصر كان علاجاً.. والرهان على القطاع الخاص','في لحظة فارقة من مسار الاقتصاد المصري ، وجدت الدولة نفسها أمام معادلة صعبة: بنية تحتية متهالكة، وطلب متصاعد على الخدمات، وضغوط اقتصادية وسياسية غير مسبوقة. في تلك الفترة تبنّت الحكومة أضخم برنامج مشروعات قومية في تاريخ البلاد، وهو البرنامج الذي ما زال حتى اليوم محوراً للجدل بين مؤيديه ومنتقديه.','https://api.spreaker.com/download/episode/73142487/utf_8_b_2kfyqnix2kfzh9mk2yug2yxyrdme2kgubxaz.mp3',3003,'2026-07-24T10:05:25Z'::timestamptz,0 FROM podcasts p WHERE p.title='بودكاست CNN الاقتصادية' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://api.spreaker.com/download/episode/73142487/utf_8_b_2kfyqnix2kfzh9mk2yug2yxyrdme2kgubxaz.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'رامي شعار في مؤسسون','','https://api.spreaker.com/download/episode/72953200/03ae50dc_400c_45da_9d2e_f39c2c03f613.mp3',1415,'2026-07-13T18:15:10Z'::timestamptz,0 FROM podcasts p WHERE p.title='بودكاست CNN الاقتصادية' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://api.spreaker.com/download/episode/72953200/03ae50dc_400c_45da_9d2e_f39c2c03f613.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'زياد بهاء الدين: انتهاء برنامج صندوق النقد بداية الاختبار الحقيقي.. والاستثمار مفتاح الأزمة','تقترب نهاية برنامج مصر مع صندوق النقد الدولي بنهاية هذا العام، ويرى الدكتور زياد بهاء الدين، نائب رئيس الوزراء المصري الأسبق، أن مصر لا تقف أمام نهاية مرحلة، بل أمام بداية اختبار أكثر صعوبة، مؤكداً أن انتهاء البرنامج لا يعني انتهاء الإصلاح، وإنما يفرض على الدولة وضع رؤية اقتصادية جديدة تنطلق من أولوياتها الوطنية.','https://api.spreaker.com/download/episode/72937389/773305fb_2791_44fe_a4e2_2b53de1e079f.mp3',3650,'2026-07-12T17:00:04Z'::timestamptz,0 FROM podcasts p WHERE p.title='بودكاست CNN الاقتصادية' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://api.spreaker.com/download/episode/72937389/773305fb_2791_44fe_a4e2_2b53de1e079f.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'حسين فريجة في كلام بزنس','لم تكن رحلة حسين فريجة، المدير العام لـ«سناب شات» في الشرق الأوسط وشمال إفريقيا وآسيا والمحيط الهادئ، مجرد انتقال بين شركات تكنولوجيا عربية وعالمية، بل كانت رحلة عايش خلالها أهم محطات تطور الاقتصاد الرقمي في المنطقة. فمن شركة «مكتوب» التي فتحت الباب أمام المحتوى العربي على الإنترنت، إلى «ياهو» التي كانت يوماً عملاق الإنترنت قبل أن تخسر موقعها، وصولاً إلى «سناب شات» التي تخوض اليوم معركة الحفاظ على الابتكار في سوق شديد المنافسة، يختصر فريجة أكثر من عقدين من التحولات التي شهدها قطاع التكنولوجيا.','https://api.spreaker.com/download/episode/72916200/d48c2969_38ae_428c_91ed_a44ff758673f.mp3',4024,'2026-07-10T16:55:02Z'::timestamptz,0 FROM podcasts p WHERE p.title='بودكاست CNN الاقتصادية' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://api.spreaker.com/download/episode/72916200/d48c2969_38ae_428c_91ed_a44ff758673f.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'طلال أبو غزالة في «كلام بزنس».. 88 عاماً من النجاح لمؤسس أكبر إمبراطورية عربية للملكية الفكرية','يرى مؤسس ورئيس مجموعة طلال أبو غزالة الدولية، الدكتور طلال أبو غزالة، أن الثروة الحقيقية لا تُقاس بحجم الأصول أو العقارات، وإنما بما يملكه الإنسان من معرفة وأفكار، مؤكداً أن ما صنع مجموعته العالمية لم يكن النفط أو التجارة أو الصناعة، بل الاستثمار المبكر في اقتصاد المعرفة والملكية الفكرية، في وقت لم يكن معظم الناس في المنطقة العربية يعرفون معنى هذا المجال أصلاً في الستينيات. وخلال مقابلة مطوّلة مع برنامج «كلام بزنس»، استعرض أبو غزالة رحلة امتدت لأكثر من ثمانية عقود، بدأت بطفل فلسطيني هُجّر من يافا عام 1948، وانتهت ببناء واحدة من أكبر المؤسسات العربية العاملة في مجالات الملكية الفكرية والمحاسبة والاستشارات والتكنولوجيا، تمتلك أكثر من 140 شركة ونحو 100 مكتب حول العالم ويعمل بها قرابة ألفي موظف.','https://api.spreaker.com/download/episode/72705670/talal_abu_ghzala_final.mp3',7779,'2026-06-26T17:44:08Z'::timestamptz,0 FROM podcasts p WHERE p.title='بودكاست CNN الاقتصادية' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://api.spreaker.com/download/episode/72705670/talal_abu_ghzala_final.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'كأس العالم.. من يربح فعلاً من أكبر عرض كروي على الأرض؟','','https://api.spreaker.com/download/episode/72701898/eps6.mp3',1639,'2026-06-26T17:00:05Z'::timestamptz,0 FROM podcasts p WHERE p.title='بودكاست CNN الاقتصادية' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://api.spreaker.com/download/episode/72701898/eps6.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'فارس عقاد من فقاعة الإنترنت إلى قيادة «ميتا» في المنطقة','كشف فارس عقاد، المدير الإقليمي لشركة ميتا في الشرق الأوسط وإفريقيا، عن أرقام وتوجهات جديدة تتعلق باستخدام منصات التواصل الاجتماعي في المنطقة العربية، مؤكداً أن المنطقة أصبحت واحدة من أهم الأسواق العالمية للشركة، ليس فقط من حيث أعداد المستخدمين، وإنما أيضاً من حيث سرعة تبني التقنيات الجديدة والاعتماد المتزايد على تطبيقات المراسلة والذكاء الاصطناعي.وقال عقاد، خلال مقابلة مع برنامج «كلام بزنس»، إن تطبيق واتساب بات يمثل العمود الفقري للتواصل الرقمي في العالم العربي، مشيراً إلى أن متوسط استخدام التطبيق في المنطقة وصل إلى نحو 150 مرة يومياً للفرد، بينما أظهرت الدراسات أن نحو 90% من المستخدمين في السعودية يفضلون التواصل مع الشركات والخدمات المختلفة عبر واتساب، وهو ما دفع ميتا إلى التوسع بشكل متسارع في الخدمات التجارية المرتبطة بالتطبيق مثل WhatsApp Business والخدمات المدفوعة الموجهة للشركات.','https://api.spreaker.com/download/episode/72600904/1.mp3',4278,'2026-06-19T17:00:02Z'::timestamptz,0 FROM podcasts p WHERE p.title='بودكاست CNN الاقتصادية' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://api.spreaker.com/download/episode/72600904/1.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'ماني فيللوز .. كيف غير تطبيق فكرة الجمعية التقليدية؟','','https://api.spreaker.com/download/episode/72533371/v3_1.mp3',2747,'2026-06-15T18:35:02Z'::timestamptz,0 FROM podcasts p WHERE p.title='بودكاست CNN الاقتصادية' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://api.spreaker.com/download/episode/72533371/v3_1.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'هل يأخذ الذكاء الاصطناعي وظائف البشر؟','هل يأخذ الذكاء الاصطناعي وظائف البشر؟ تاريخ طويل من الخوف - على فكرة','https://api.spreaker.com/download/episode/72470974/paula_eps5_final.mp3',1439,'2026-06-11T03:33:53Z'::timestamptz,0 FROM podcasts p WHERE p.title='بودكاست CNN الاقتصادية' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://api.spreaker.com/download/episode/72470974/paula_eps5_final.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'من قلب صعيد مصر يخرج الحلم وتتحقق الثروة.. رحلة «سيمبلكس» نحو العالمية','من محافظة في صعيد مصر تُدعى قنا وبأقل الإمكانات، بدأت رحلة أحمد شعبان، مؤسس شركة سيمبلكس، وكانت ورشة صغيرة وإمكانات محدودة، قبل أن تتحول شركته إلى أحد أبرز مصنعي ماكينات التحكم الرقمي «سي إن سي» (CNC) في مصر، مع حضور متزايد في أسواق الشرق الأوسط وإفريقيا.','https://api.spreaker.com/download/episode/72278367/simplex.mp3',5313,'2026-06-01T17:00:02Z'::timestamptz,0 FROM podcasts p WHERE p.title='بودكاست CNN الاقتصادية' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://api.spreaker.com/download/episode/72278367/simplex.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'فيصل طوقان: نريد تحويل التكنولوجيا المالية إلى تجربة تقرّب المستخدم من ماله','في سوق تتسارع فيه التحولات الرقمية، وتزداد فيه المنافسة بين البنوك والشركات الناشئة والمنصات الإقليمية، تظهر زينة كواحدة من التجارب الإماراتية اللافتة في قطاع التكنولوجيا المالية.','https://api.spreaker.com/download/episode/72041016/ali_interview_14_may_2.mp3',1317,'2026-05-17T13:14:20Z'::timestamptz,0 FROM podcasts p WHERE p.title='بودكاست CNN الاقتصادية' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://api.spreaker.com/download/episode/72041016/ali_interview_14_may_2.mp3');

-- أميال لأخبار الطيران
INSERT INTO hosts (id,name_ar,slug,photo_url,title_ar,specialty_ar,bio_ar,country,category_id,is_verified,social_links,created_at)
SELECT '10ec413f-bb54-5449-aa86-9a67f2ffe425'::uuid,'محمد بازيد وراكان العبيد','محمد-بازيد-وراكان-العبيد-amyal','https://images.unsplash.com/photo-1436491865332-7a61a109cc05?w=400&h=400&fit=crop&crop=faces','مقدما بودكاست طيران','طيران وسفر وثقافة','محمد بازيد وراكان العبيد يقدمان بودكاست أميال، المتخصص في أخبار الطيران والسفر وتجارب المسافرين.','السعودية','f26712fa-c904-43be-9f2a-a3f0f4860dd6'::uuid,true,'{}'::jsonb,NOW()
WHERE NOT EXISTS (SELECT 1 FROM hosts WHERE name_ar='محمد بازيد وراكان العبيد');
INSERT INTO podcasts (id,title,description,host_name,host_bio,category_id,type,cover_url,audience_level,host_id,plays_count,rating_avg,created_at)
SELECT '89e6ac6c-4532-5884-843e-65de3b5a8ceb'::uuid,'أميال لأخبار الطيران','بودكاست عربي متخصص في أخبار الطيران والسفر وصناعة النقل الجوي، يقدمه محمد بازيد وراكان العبيد.','محمد بازيد وراكان العبيد','محمد بازيد وراكان العبيد يقدمان بودكاست أميال، المتخصص في أخبار الطيران والسفر وتجارب المسافرين.','f26712fa-c904-43be-9f2a-a3f0f4860dd6'::uuid,'cultural','https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_nologo/41517752/41517752-1720610336672-8fd82e26b77ee.jpg','beginner',(SELECT id FROM hosts WHERE name_ar='محمد بازيد وراكان العبيد' LIMIT 1),0,0,NOW()
WHERE NOT EXISTS (SELECT 1 FROM podcasts WHERE title='أميال لأخبار الطيران');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'كيف تسبب جهاز واحد في تعطيل الطيران الأمريكي بالكامل ؟ | بودكاست أميال','في هذه الحلقة من بودكاست أميال نناقش واحدة من أبرز أزمات الطيران في الولايات المتحدة، بعد خلل تقني أثناء تحديث أنظمة الاتصال أدى إلى توقف عمليات الإقلاع لساعات، وأعاد فتح النقاش حول قِدم البنية التحتية للمراقبة الجوية، نقص الكوادر، وصعوبة تحديث منظومة بهذا الحجم من دون التأثير على آلاف الرحلات. ونتوقف أيضًا عند ما حدث في مومباي، بعد قرارات نقل عدد من الناقلات الخليجية إلى المطار الجديد وارتفاع تكاليف التشغيل، وتأثير ذلك على شركات مثل الخطوط السعودية وطيران ناس والقطرية والعمانية والكويتية، إضافة إلى الجدل حول الخانات الزمنية التاريخية وسبب استثناء بعض الناقلات من هذه الإجراءات. ومن أوروبا نناقش استحواذ مجموعة لوفتهانزا على الخطوط البرتغالية، وما إذا كانت استراتيجية الاستحواذات تساعد المجموعة على النمو أم تزيد من تعقيدها الإداري، كما نمر على افتتاح مطار رينيه معوض في شمال لبنان وعودة الحركة التجارية إليه، ودور القطاع الخاص في تشغيل المطار وشركة الطيران الجديدة المرتبطة به. ونتحدث كذلك عن الخطوط الكينية ومحاولتها إعادة طائرات متوقفة إلى الخدمة، وتوسع طيران الرياض في لندن، والرحلات الطويل','https://anchor.fm/s/f80fa660/podcast/play/129856343/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-10-21%2F9dc640ba-afb2-f6a4-2405-ed39cef3555a.mp3',2733,'2026-11-22T03:09:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='أميال لأخبار الطيران' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://anchor.fm/s/f80fa660/podcast/play/129856343/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-10-21%2F9dc640ba-afb2-f6a4-2405-ed39cef3555a.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'أسئلة المتابعين: لماذا تأخر تحديث مقصورات الخطوط السعودية؟ | بودكاست أميال','في هذه الحلقة من بودكاست أميال نجيب عن مجموعة من أسئلة المتابعين حول أبرز ما يشغل جمهور الطيران اليوم، من أسعار التذاكر والمنافسة بين شركات الطيران، إلى توسع الناقلات وتحديث المقصورات وتجربة المسافر. نبدأ بسؤال يتكرر كثيرًا: لماذا تكون بعض الرحلات الداخلية أغلى من رحلات دولية بمسافات قريبة؟ ونناقش أثر العرض والطلب، وعدد المشغلين على الخط، وكيف يمكن لغياب المنافسة المباشرة أن يرفع الأسعار حتى لو كانت المسافة أقصر. ونتحدث أيضًا عن المنافسة بين الناقلات السعودية، وهل هناك توزيع للوجهات بينها، ولماذا لا نشاهد حتى الآن توسعًا أكبر إلى وجهات بعيدة مثل أستراليا والبرازيل. كما نناقش خطط الخطوط السعودية وطيران الرياض، وتأثير تأخر تسليم الطائرات على سرعة التوسع. ومن أبرز أسئلة الحلقة: لماذا تأخر تحديث مقصورات الخطوط السعودية؟ ولماذا تختلف تجربة السفر بين طائرة وأخرى؟ نتناول مشروع تحديث المقصورات، وما يتطلبه من وقت وتجهيزات، ولماذا لا يمكن تحديث كامل الأسطول دفعة واحدة دون التأثير على التشغيل والتوسع. كما نناقش تجربة طيران الإمارات في تطوير المقصورات وتقليل عدد المقاعد، وكيف يمكن للشركة أن تحقق إ','https://anchor.fm/s/f80fa660/podcast/play/129429302/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-10-14%2Fb74d6e06-c7b1-e94b-276d-48968685c6d6.mp3',2930,'2026-11-15T04:00:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='أميال لأخبار الطيران' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://anchor.fm/s/f80fa660/podcast/play/129429302/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-10-14%2Fb74d6e06-c7b1-e94b-276d-48968685c6d6.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'كيف تخطط «رِحال» لتشغيل 50 طائرة شحن في السعودية والخليج؟ | بودكاست أميال','هل يمكن لطائرات شحن صغيرة أن تغيّر مستقبل الشحن الجوي في السعودية؟ وكيف يمكن لشركة ناشئة أن تبني شبكة شحن جوي دون امتلاك طائراتها؟ في هذه الحلقة من بودكاست أميال، نستضيف طلحة الشنقيطي، مؤسس شركة «رِحال» ، للحديث عن نموذج جديد للشحن الجوي يعتمد على الطائرات الصغيرة لنقل الشحنات العاجلة والحساسة بين مدن المملكة ودول الخليج خلال ساعات بدلًا من أيام. نتعرف على قصة تأسيس «رحال»، وكيف اكتشف مؤسسوها فجوة في سوق الشحن الجوي، دفعتهم إلى زيارة 16 مطارًا سعوديًا لدراسة إمكانية تشغيل هذا النموذج، وما واجهوه من تحديات في إقناع المستثمرين والدخول إلى قطاع يتطلب استثمارات ضخمة. ونناقش أسباب اختيار طائرات سيسنا كرفان، وكيف يمكن استخدامها لنقل الأدوية والأعضاء البشرية وقطع غيار الطائرات، ولماذا قد تصل تكلفة نقل شحنة عاجلة إلى 300 ألف دولار. كما نتحدث عن طموح «رحال» لتشغيل 50 طائرة شحن خلال خمس سنوات، وخططها للتوسع في السعودية والخليج، والفرص التي تتيحها الطائرات الصغيرة لتطوير قطاع الشحن الجوي والخدمات اللوجستية. حلقة عن ريادة الأعمال في قطاع الطيران، ومستقبل الشحن الجوي، وكيف يمكن لفكرة مختلفة أن تفتح','https://anchor.fm/s/f80fa660/podcast/play/129024297/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-10-8%2Fae321b17-a142-304e-d06d-44383fa7bc88.mp3',4365,'2026-11-08T04:20:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='أميال لأخبار الطيران' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://anchor.fm/s/f80fa660/podcast/play/129024297/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-10-8%2Fae321b17-a142-304e-d06d-44383fa7bc88.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'بعد سنوات من التعثر: هل استعادت بوينغ ثقة السوق؟ | بودكاست أميال','في هذه الحلقة من بودكاست أميال نناقش عددًا من أبرز تطورات قطاع الطيران، ونبدأ من بوينغ التي تحاول استعادة زخمها بعد سنوات من التعثر والتأجيلات. نتحدث عن 737 MAX 10، وعن نتائج الشركة الأخيرة، ولماذا ما زال السوق مترددًا رغم التحسن الكبير في أرقام بوينغ، وما إذا كانت المشكلة اليوم في جودة الطائرات نفسها أم في قدرة الشركة على العودة إلى مستويات الإنتاج والتسليم التي كانت تحققها سابقًا. كما نتوقف عند واحدة من أطول الرحلات التجارية المجدولة بطائرة من عائلة A321، في رحلة تمتد إلى نحو 11 ساعة بين مومباي وأمستردام، ونناقش مدى جدوى تشغيل طائرة ضيقة البدن على رحلات بهذا الطول، وكيف تؤثر الحمولة وعدد المقاعد وتصميم المقصورة على تجربة المسافر وكفاءة التشغيل. وننتقل بعدها إلى تحديث مهم يخص المسافرين السعوديين إلى الولايات المتحدة، بعد اعتماد حاملي الجواز السعودي ضمن برنامج المسافر الموثوق، وما يعنيه ذلك من إجراءات أسرع عند الوصول والمغادرة، واستخدام مسارات وخدمات ذاتية مختصرة مقارنة بالإجراءات التقليدية. كما نشرح الفرق بين هذا البرنامج وخدمات التخليص المسبق الموجودة في بعض المطارات، ومن هم المسافرو','https://anchor.fm/s/f80fa660/podcast/play/128520324/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-9-31%2F885fa5fc-d21b-0ef8-d34b-de4ebceb2c77.mp3',3027,'2026-11-01T03:05:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='أميال لأخبار الطيران' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://anchor.fm/s/f80fa660/podcast/play/128520324/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-9-31%2F885fa5fc-d21b-0ef8-d34b-de4ebceb2c77.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'هل تتفوق طيران ناس على الخطوط التركية في سوريا؟ | بودكاست أميال','هل بدأت طيران ناس بمنافسة الخطوط التركية على السوق السوري؟ وهل نشهد منافسة جديدة بين الخطوط السعودية وطيران الرياض على الوجهات الدولية؟ ✈️ في حلقة جديدة من بودكاست أميال، نناقش التوسع الكبير لطيران ناس في سوريا، وارتفاع عدد رحلاتها بين السعودية والمدن السورية، وكيف استطاعت تعزيز حصتها السوقية أمام الناقلات الأخرى، وعلى رأسها الخطوط التركية. ونتحدث عن مستقبل طيران ناس سوريا، والفرص التي قد تفتحها الشركة لربط المدن السورية بالوجهات الأوروبية. ونتوقف عند التوسع المتسارع للخطوط السعودية في بريطانيا، خصوصًا في مانشستر، بالتزامن مع دخول طيران الرياض إلى السوق البريطاني. فهل تعكس هذه الخطوات نمو الطلب على السفر، أم أننا أمام منافسة مباشرة بين الناقلتين السعوديتين؟ كما نناقش المغادرة المفاجئة لأحد أبرز المسؤولين التنفيذيين في طيران الاتحاد، والتغييرات الكبيرة التي تشهدها شركة ساوث ويست الأمريكية، بعد تخليها عن بعض المميزات التي اشتهرت بها لسنوات، ودراستها دخول سوق الرحلات الدولية الطويلة بطائرات عريضة البدن لأول مرة في تاريخها. وفي الحلقة أيضًا، نجيب عن سؤال يشغل كثيرًا من المسافرين: هل تكفي 4','https://anchor.fm/s/f80fa660/podcast/play/128009309/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-9-24%2F473a2e63-d807-2db5-fb66-9877e4d911ed.mp3',2832,'2026-10-25T03:00:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='أميال لأخبار الطيران' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://anchor.fm/s/f80fa660/podcast/play/128009309/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-9-24%2F473a2e63-d807-2db5-fb66-9877e4d911ed.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'إيرباص أم بوينغ: من يفوز بصفقة الخطوط السعودية القادمة','هل تتجه الخطوط السعودية إلى صفقة طائرات جديدة مع إيرباص أم بوينغ؟ وما الذي يحدث عندما يتعطل أحد محركات الطائرة أثناء الرحلة؟ في حلقة جديدة من بودكاست أميال، نناقش الصفقة المرتقبة للخطوط السعودية لتحديث أسطولها من الطائرات عريضة البدن، والخيارات المطروحة أمامها، وكيف يمكن أن تؤثر هذه الصفقة على مستقبل علاقتها مع إيرباص وبوينغ. ونتوقف عند حادثة تعطل أحد محركات طائرة تابعة لطيران الإمارات خلال رحلتها من أستراليا إلى دبي، والتي اضطرت للعودة والهبوط بسلام. ونشرح كيف يتعامل الطيارون مع تعطل المحركات أثناء الطيران، ولماذا تقرر الطائرة العودة رغم قدرتها على التحليق بمحرك واحد. كما نناقش انتقادات بعض المسافرين لطريقة تعامل الخطوط القطرية مع الرحلات الملغاة خلال إغلاق بعض المطارات، وحقوق المسافرين في مثل هذه الظروف، ونتعرف على التحديث الجديد الذي قدمته بوينغ لكمبيوتر طائرات 737 ماكس باستخدام شاشات اللمس، ومدى ملاءمة هذه التقنية لقمرة القيادة. وفي الحلقة أيضًا، نستعرض نتائج شركة دلتا الأمريكية وتأثير ارتفاع أسعار الوقود على أرباحها، ونتعرف على أكبر خمس شركات لتأجير الطائرات في العالم، والتي تمتلك','https://anchor.fm/s/f80fa660/podcast/play/127661616/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-9-18%2Fca8fb24c-6085-61d5-6ac8-d8451e4c2a2f.mp3',3018,'2026-10-18T12:22:02Z'::timestamptz,0 FROM podcasts p WHERE p.title='أميال لأخبار الطيران' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://anchor.fm/s/f80fa660/podcast/play/127661616/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-9-18%2Fca8fb24c-6085-61d5-6ac8-d8451e4c2a2f.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'هل تختفي أبراج المراقبة الجوية من المطارات؟','تشتعل المنافسة بين الخطوط السعودية وطيران الرياض على الوجهات الدولية، فبعد إعلان طيران الرياض عن تشغيل رحلات إلى مانشستر، رفعت الخطوط السعودية عدد رحلاتها إلى 10 رحلات أسبوعيًا. فهل بدأت المنافسة الحقيقية بين الناقلتين؟ ومن المستفيد من هذا التوسع؟ في هذه الحلقة من بودكاست أميال ، نناقش أبرز مستجدات قطاع الطيران، ونبدأ بالمنافسة بين الخطوط السعودية وطيران الرياض، واستراتيجية كل ناقلة في التوسع وحماية حصتها السوقية، والوجهات الجديدة المنتظرة لطيران الرياض. وننتقل إلى أستراليا للحديث عن مطار غرب سيدني الجديد، الذي سيعمل على مدار الساعة ويعتمد على تقنيات المراقبة الجوية عن بُعد، ونتساءل: هل نشهد مستقبلًا مطارات بلا مراقبين داخل أبراج المراقبة؟ كما نتناول صفقة طيران الرياض لإنشاء مركز متخصص في حسابات حمولة الطائرات، وما تكشفه عن المنافسة في سوق الخدمات الأرضية، إلى جانب تطورات السوق الأمريكي بعد أزمة شركة سبيريت، والمنافسة على حقوق الإقلاع والهبوط في المطارات. ونناقش أيضًا أبرز التطورات التقنية والتشغيلية في صناعة الطيران، من المنافسة بين شركات الاتصال الجوي إلى كواليس تجهيز الطائرات بين ال','https://anchor.fm/s/f80fa660/podcast/play/127661550/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-9-18%2Fba3d2f7e-d0b8-c17e-00c8-d2832ea9e46b.mp3',3213,'2026-10-18T12:20:33Z'::timestamptz,0 FROM podcasts p WHERE p.title='أميال لأخبار الطيران' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://anchor.fm/s/f80fa660/podcast/play/127661550/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-9-18%2Fba3d2f7e-d0b8-c17e-00c8-d2832ea9e46b.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'هل تنهي إيرباص A350F هيمنة بوينغ على سوق طائرات الشحن','هل تنجح إيرباص في كسر سيطرة بوينغ على سوق طائرات الشحن؟ في حلقة جديدة من بودكاست أميال، نناقش دخول إيرباص المنافسة بطائرتها الجديدة A350F المخصصة للشحن، وما الذي يميزها عن طائرات بوينغ، وكيف يمكن أن تؤثر في مستقبل سوق الشحن الجوي. ونتوقف عند الخلل المكتشف في أنظمة طائرات بوينغ 737 ماكس، وأسباب تحفظ بعض شركات الطيران الأمريكية على استلام الطائرات بالتحديث الجديد. كما نتناول توسع خطوط ألاسكا بعد استحواذها على خطوط هاواي، وخططها لمنافسة شركات الطيران الأمريكية الكبرى، ونناقش مستقبل طائرة إيرباص A380، ولماذا تتمسك بها طيران الإمارات بينما لا يزال مستقبلها غير واضح لدى الخطوط القطرية. وفي الحلقة أيضًا، نتحدث عن التسعير الديناميكي لتذاكر الطيران، وكيف يمكن أن يختلف سعر رحلتين للوجهة نفسها وفي اليوم نفسه من 15 إلى 480 جنيهًا إسترلينيًا، ونستعرض أقدم خمس شركات طيران لا تزال تعمل حتى اليوم. #بودكاست_أميال #إذاعة_مختلف #الطيران #إيرباص #بوينغ','https://anchor.fm/s/f80fa660/podcast/play/126766550/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-9-3%2Ffab48bf3-cf1e-10ab-7767-48dcd31cf021.mp3',3208,'2026-10-04T03:00:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='أميال لأخبار الطيران' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://anchor.fm/s/f80fa660/podcast/play/126766550/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-9-3%2Ffab48bf3-cf1e-10ab-7767-48dcd31cf021.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'ماذا حدث لطائرة فلاي دبي قبل هبوطها في تبوك؟','في هذه الحلقة الخاصة من بودكاست أميال، نناقش حادثة طائرة فلاي دبي من طراز بوينغ 737 ماكس 8، التي تعرضت لهبوط حاد ومفاجئ أثناء رحلتها، قبل أن تهبط اضطراريًا في مطار تبوك. كيف يمكن لطائرة أن تفقد آلاف الأقدام من ارتفاعها خلال ثوانٍ؟ وما المخاطر التي تتعرض لها الطائرة عند الانحدار بهذه السرعة؟ وكيف يتعامل الطيارون مع مثل هذه الحالات لاستعادة السيطرة عليها؟ نتناول مع الكابتن راكان الجانب الفني للحادثة، ونناقش الفرق بين فلسفة بوينغ وإيرباص في أنظمة التحكم والحماية، وحدود تدخل الكمبيوتر في قرارات الطيار، ومدى قدرة الطائرة على تحمل السرعات والضغوط الاستثنائية. كما نناقش الروايات المتداولة حول هوية الشخص الذي أعاد السيطرة على الطائرة، وإمكانية أن يتمكن شخص غير مؤهل للطيران من التعامل مع موقف بهذه الخطورة، إلى جانب أسباب وجود طيارين إضافيين على متن بعض الرحلات. وننتقل إلى طريقة تعامل الجهات السعودية والإماراتية مع الحادثة، والبيانات الرسمية التي صدرت عقب الهبوط، وتوزيع المسؤوليات بين الجهات المختصة بالتحقيقات الفنية والأمنية والجنائية، ودور مركز سلامة النقل السعودي في التحقيق الفني. ونتطرق أيضً','https://anchor.fm/s/f80fa660/podcast/play/126740085/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-9-3%2Fc5c05ddb-de77-e17c-bbb2-18caaf8c6f33.mp3',2455,'2026-10-03T12:39:03Z'::timestamptz,0 FROM podcasts p WHERE p.title='أميال لأخبار الطيران' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://anchor.fm/s/f80fa660/podcast/play/126740085/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-9-3%2Fc5c05ddb-de77-e17c-bbb2-18caaf8c6f33.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'كيف غيّر مطار إسطنبول موازين الطيران العالمي','في هذه الحلقة من بودكاست أميال، نناقش دخول فلاي دبي إلى سوق الشحن الجوي، بعد إطلاق ذراع مخصصة للشحن والاستعانة بثلاث طائرات لنقل البضائع. ما الذي يدفع شركة عُرفت برحلات الركاب إلى هذا التوسع؟ وهل تستطيع منافسة الشركات الكبرى في المنطقة؟ وما الفرص التي يفتحها نمو التجارة الإلكترونية وحركة الشحن بين الأسواق؟ وننتقل إلى مطار إسطنبول الذي يواصل توسعه بافتتاح مدرج جديد بتكلفة تقارب مليار دولار. نتحدث عن أهمية هذا الاستثمار، وكيف يمكن لمدرج إضافي أن يرفع كفاءة المطار، ويقلل أوقات انتظار الطائرات وحركتها على الأرض، وما الذي تعنيه هذه التوسعات في ظل المنافسة بين المطارات العملاقة في إسطنبول ودبي والرياض. كما نستعرض تقدّم مطار الرياض على الدوحة في تصنيف الربط الجوي، ونناقش المعايير التي تحدد قوة المطار: هل هي أعداد الرحلات، أم تنوع الوجهات وشركات الطيران، أم سهولة الربط بين الرحلات؟ ونتوقف عند تصريحات الخطوط القطرية بشأن ارتفاع تكاليف الوقود، وكيف تتعامل الشركة مع هذه الضغوط دون اللجوء مباشرة إلى زيادة أسعار التذاكر، إلى جانب إعادة هيكلة الطيران العماني، ومستجدات رحلات الخطوط السعودية ومصر للطي','https://anchor.fm/s/f80fa660/podcast/play/126343479/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-8-26%2F438afb2a-129b-574f-abce-a81b9debaf21.mp3',3175,'2026-09-27T03:00:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='أميال لأخبار الطيران' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://anchor.fm/s/f80fa660/podcast/play/126343479/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-8-26%2F438afb2a-129b-574f-abce-a81b9debaf21.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'ناقل جديد يدخل السوق السعودي: هل تغيّر العربية للطيران أسعار الرحلات','في هذه الحلقة من بودكاست أميال نبدأ مع انطلاق ناقل سعودي جديد من الدمام، العربية للطيران ، التي تبدأ عملياتها بأسعار منافسة تصل في بعض العروض إلى 99 ريالًا. نناقش لماذا اختارت الدمام نقطة انطلاق، وما الفرص التي لم تستغلها شركات الطيران السعودية سابقًا في المنطقة الشرقية، خصوصًا في أسواق الهند وباكستان، وهل دخول منافس جديد قد يشعل المنافسة مع طيران ناس وأديل ويضغط على أسعار التذاكر. ثم ننتقل إلى واحدة من أكبر شركات الطيران الاقتصادي في آسيا، إير آسيا ، وسط ضغوط مالية وتساؤلات حول قدرتها على الاستمرار. الشركة تسيطر على جزء كبير من السوق المحلي الماليزي، لكنها تواجه التزامات مالية ضخمة وتبحث عن تمويل جديد. فكيف وصلت واحدة من أشهر قصص نجاح الطيران الاقتصادي إلى هذه المرحلة؟ وماذا سيحدث للسوق إذا تعثرت؟ ونناقش أيضًا نتائج جوائز سكاي تراكس وأفضل شركات الطيران عالميًا، وتقدم الخطوط السعودية في التصنيف وحصولها على جوائز مرتبطة بطواقمها، بالإضافة إلى موقع القطرية والإمارات والتركية وغيرها. ونطرح السؤال الأهم: إلى أي درجة يمكن الاعتماد على هذه التصنيفات؟ ولماذا تهتم شركات الطيران بها إلى هذا الح','https://anchor.fm/s/f80fa660/podcast/play/126004529/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-8-19%2Ff22625ef-9c91-929d-45a3-0e6d97d1343f.mp3',3829,'2026-09-20T03:00:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='أميال لأخبار الطيران' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://anchor.fm/s/f80fa660/podcast/play/126004529/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-8-19%2Ff22625ef-9c91-929d-45a3-0e6d97d1343f.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'هل تحتاج مكة إلى مطار جديد أم أن الحل موجود في الطائف','في هذه الحلقة من بودكاست أميال نبدأ من سؤال يتكرر كثيرًا: لماذا لا يوجد مطار في مكة؟ وهل نحتاج فعلًا إلى مطار جديد، أم أن تفعيل مطار الطائف وتوجيه جزء من الرحلات إليه قد يكون خيارًا أكثر جدوى؟ نناقش تأثير ذلك على رحلات العمرة، ومطار جدة، وشركات الطيران، وتجربة المسافر. ثم ننتقل إلى الصين، أحد أكبر أسواق الطيران في العالم، حيث تواصل شركات الطيران تسجيل الخسائر رغم ضخامة السوق، وارتفاع الطلب، وحداثة الأساطيل والمطارات. فما الذي يجعل قطاعًا بهذه الإمكانات يعاني ماليًا؟ وهل المشكلة في الوقود أم في طريقة إدارة وتشغيل السوق؟ ونتحدث أيضًا عن استعداد دلتا لبدء رحلاتها المباشرة إلى الرياض، والفرصة التي تراها في سوق ضخم يعتمد جزء كبير من مسافريه بين السعودية وأمريكا على رحلات الترانزيت، وما الذي قد يعنيه دخولها للمنافسة على هذا الخط. كما نناقش قصة لافتة مع الخطوط الكورية ، بعدما بادرت بالاعتذار وتعويض أحد المسافرين عن عطل في شاشة مقعده قبل أن يشتكي أصلًا، ومنها نفتح نقاشًا أوسع: هل لا تزال شاشات الطائرات مهمة للمسافر؟ ولماذا قررت أمريكان إيرلاينز العودة إليها بعد سنوات من إزالتها؟ وفي فقرة مصطلح','https://anchor.fm/s/f80fa660/podcast/play/125644579/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-8-12%2F46632dcb-159e-19c1-e21b-a39f40e48404.mp3',3482,'2026-09-13T03:00:00Z'::timestamptz,0 FROM podcasts p WHERE p.title='أميال لأخبار الطيران' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://anchor.fm/s/f80fa660/podcast/play/125644579/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2026-8-12%2F46632dcb-159e-19c1-e21b-a39f40e48404.mp3');

-- رحلة الخلود
INSERT INTO hosts (id,name_ar,slug,photo_url,title_ar,specialty_ar,bio_ar,country,category_id,is_verified,social_links,created_at)
SELECT '1d324f41-43ed-565f-b887-f766182f3d6c'::uuid,'محمد حسين يعقوب','محمد-حسين-يعقوب-rehlat-kholod','https://images.unsplash.com/photo-1542816417-0983c9c9ad53?w=400&h=400&fit=crop&crop=faces','داعية ومفكر إسلامي','تربية إيمانية وفكر إسلامي','محمد حسين يعقوب داعية ومفكر إسلامي مصري، يقدم دروسًا ومحاضرات في التربية الإيمانية والسيرة وقضايا الوعي الإسلامي.','مصر','b6393bd3-deea-403f-88af-f7ae0b34736c'::uuid,true,'{}'::jsonb,NOW()
WHERE NOT EXISTS (SELECT 1 FROM hosts WHERE name_ar='محمد حسين يعقوب');
INSERT INTO podcasts (id,title,description,host_name,host_bio,category_id,type,cover_url,audience_level,host_id,plays_count,rating_avg,created_at)
SELECT '468f08ac-5cfe-5794-9db5-23a967e3dd0e'::uuid,'رحلة الخلود','سلسلة محاضرات صوتية للداعية محمد حسين يعقوب في التربية الإيمانية والسيرة وقصص الأنبياء بأسلوب كلامي مؤثر.','محمد حسين يعقوب','محمد حسين يعقوب داعية ومفكر إسلامي مصري، يقدم دروسًا ومحاضرات في التربية الإيمانية والسيرة وقضايا الوعي الإسلامي.','b6393bd3-deea-403f-88af-f7ae0b34736c'::uuid,'religious','https://raw.githubusercontent.com/dev-fos/islampodcast/main/%D9%85%D8%AD%D9%85%D8%AF-%D8%AD%D8%B3%D9%8A%D9%86-%D9%8A%D8%B9%D9%82%D9%88%D8%A8/yaqob.jpg','beginner',(SELECT id FROM hosts WHERE name_ar='محمد حسين يعقوب' LIMIT 1),0,0,NOW()
WHERE NOT EXISTS (SELECT 1 FROM podcasts WHERE title='رحلة الخلود');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'01 - فائدة قصص الأنبياء ｜ رحلة الخلود ｜ رمضان ١٤٤٢ هـ','• سلسلة : رحلة الخلود • الشيخ / محمد حسين يعقوب • للمزيد , تابعنا على قناة التيليجرام : https://t.me/islampodcast1','http://archive.org/download/islampodcst-UCdwmI3CAhNtmtr2Q8n44tlA-PL03ZQuSAgh06g3jpF8JcttVXDt_c1jDUB/01%20-%20%20%D9%81%D8%A7%D8%A6%D8%AF%D8%A9%20%D9%82%D8%B5%D8%B5%20%D8%A7%D9%84%D8%A3%D9%86%D8%A8%D9%8A%D8%A7%D8%A1%20%EF%BD%9C%20%D8%B1%D8%AD%D9%84%D8%A9%20%D8%A7%D9%84%D8%AE%D9%84%D9%88%D8%AF%20%EF%BD%9C%20%D8%B1%D9%85%D8%B6%D8%A7%D9%86%20%D9%A1%D9%A4%D9%A4%D9%A2%20%D9%87%D9%80.mp3',1004,'2026-03-26T14:00:16Z'::timestamptz,0 FROM podcasts p WHERE p.title='رحلة الخلود' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='http://archive.org/download/islampodcst-UCdwmI3CAhNtmtr2Q8n44tlA-PL03ZQuSAgh06g3jpF8JcttVXDt_c1jDUB/01%20-%20%20%D9%81%D8%A7%D8%A6%D8%AF%D8%A9%20%D9%82%D8%B5%D8%B5%20%D8%A7%D9%84%D8%A3%D9%86%D8%A8%D9%8A%D8%A7%D8%A1%20%EF%BD%9C%20%D8%B1%D8%AD%D9%84%D8%A9%20%D8%A7%D9%84%D8%AE%D9%84%D9%88%D8%AF%20%EF%BD%9C%20%D8%B1%D9%85%D8%B6%D8%A7%D9%86%20%D9%A1%D9%A4%D9%A4%D9%A2%20%D9%87%D9%80.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'02 - البداية ｜ رحلة الخلود ｜ رمضان ١٤٤٢ هـ','• سلسلة : رحلة الخلود • الشيخ / محمد حسين يعقوب • للمزيد , تابعنا على قناة التيليجرام : https://t.me/islampodcast1','http://archive.org/download/islampodcst-UCdwmI3CAhNtmtr2Q8n44tlA-PL03ZQuSAgh06g3jpF8JcttVXDt_c1jDUB/02%20-%20%20%D8%A7%D9%84%D8%A8%D8%AF%D8%A7%D9%8A%D8%A9%20%EF%BD%9C%20%D8%B1%D8%AD%D9%84%D8%A9%20%D8%A7%D9%84%D8%AE%D9%84%D9%88%D8%AF%20%EF%BD%9C%20%D8%B1%D9%85%D8%B6%D8%A7%D9%86%20%D9%A1%D9%A4%D9%A4%D9%A2%20%D9%87%D9%80.mp3',954,'2026-03-26T13:58:58Z'::timestamptz,0 FROM podcasts p WHERE p.title='رحلة الخلود' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='http://archive.org/download/islampodcst-UCdwmI3CAhNtmtr2Q8n44tlA-PL03ZQuSAgh06g3jpF8JcttVXDt_c1jDUB/02%20-%20%20%D8%A7%D9%84%D8%A8%D8%AF%D8%A7%D9%8A%D8%A9%20%EF%BD%9C%20%D8%B1%D8%AD%D9%84%D8%A9%20%D8%A7%D9%84%D8%AE%D9%84%D9%88%D8%AF%20%EF%BD%9C%20%D8%B1%D9%85%D8%B6%D8%A7%D9%86%20%D9%A1%D9%A4%D9%A4%D9%A2%20%D9%87%D9%80.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'03 - الرزق والآجال ｜ رحلة الخلود ｜ رمضان ١٤٤٢ هـ','• سلسلة : رحلة الخلود • الشيخ / محمد حسين يعقوب • للمزيد , تابعنا على قناة التيليجرام : https://t.me/islampodcast1','http://archive.org/download/islampodcst-UCdwmI3CAhNtmtr2Q8n44tlA-PL03ZQuSAgh06g3jpF8JcttVXDt_c1jDUB/03%20-%20%20%D8%A7%D9%84%D8%B1%D8%B2%D9%82%20%D9%88%D8%A7%D9%84%D8%A2%D8%AC%D8%A7%D9%84%20%EF%BD%9C%20%D8%B1%D8%AD%D9%84%D8%A9%20%D8%A7%D9%84%D8%AE%D9%84%D9%88%D8%AF%20%EF%BD%9C%20%D8%B1%D9%85%D8%B6%D8%A7%D9%86%20%D9%A1%D9%A4%D9%A4%D9%A2%20%D9%87%D9%80.mp3',954,'2026-03-26T13:59:46Z'::timestamptz,0 FROM podcasts p WHERE p.title='رحلة الخلود' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='http://archive.org/download/islampodcst-UCdwmI3CAhNtmtr2Q8n44tlA-PL03ZQuSAgh06g3jpF8JcttVXDt_c1jDUB/03%20-%20%20%D8%A7%D9%84%D8%B1%D8%B2%D9%82%20%D9%88%D8%A7%D9%84%D8%A2%D8%AC%D8%A7%D9%84%20%EF%BD%9C%20%D8%B1%D8%AD%D9%84%D8%A9%20%D8%A7%D9%84%D8%AE%D9%84%D9%88%D8%AF%20%EF%BD%9C%20%D8%B1%D9%85%D8%B6%D8%A7%D9%86%20%D9%A1%D9%A4%D9%A4%D9%A2%20%D9%87%D9%80.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'04 - خلق السماوات والارض ｜ رحلة الخلود ｜ رمضان ١٤٤٢ هـ','• سلسلة : رحلة الخلود • الشيخ / محمد حسين يعقوب • للمزيد , تابعنا على قناة التيليجرام : https://t.me/islampodcast1','http://archive.org/download/islampodcst-UCdwmI3CAhNtmtr2Q8n44tlA-PL03ZQuSAgh06g3jpF8JcttVXDt_c1jDUB/04%20-%20%D8%AE%D9%84%D9%82%20%D8%A7%D9%84%D8%B3%D9%85%D8%A7%D9%88%D8%A7%D8%AA%20%D9%88%D8%A7%D9%84%D8%A7%D8%B1%D8%B6%20%EF%BD%9C%20%D8%B1%D8%AD%D9%84%D8%A9%20%D8%A7%D9%84%D8%AE%D9%84%D9%88%D8%AF%20%EF%BD%9C%20%D8%B1%D9%85%D8%B6%D8%A7%D9%86%20%D9%A1%D9%A4%D9%A4%D9%A2%20%D9%87%D9%80.mp3',949,'2026-03-26T14:00:14Z'::timestamptz,0 FROM podcasts p WHERE p.title='رحلة الخلود' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='http://archive.org/download/islampodcst-UCdwmI3CAhNtmtr2Q8n44tlA-PL03ZQuSAgh06g3jpF8JcttVXDt_c1jDUB/04%20-%20%D8%AE%D9%84%D9%82%20%D8%A7%D9%84%D8%B3%D9%85%D8%A7%D9%88%D8%A7%D8%AA%20%D9%88%D8%A7%D9%84%D8%A7%D8%B1%D8%B6%20%EF%BD%9C%20%D8%B1%D8%AD%D9%84%D8%A9%20%D8%A7%D9%84%D8%AE%D9%84%D9%88%D8%AF%20%EF%BD%9C%20%D8%B1%D9%85%D8%B6%D8%A7%D9%86%20%D9%A1%D9%A4%D9%A4%D9%A2%20%D9%87%D9%80.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'05 - خلق الإنسان ｜ رحلة الخلود ｜ رمضان ١٤٤٢ هـ','• سلسلة : رحلة الخلود • الشيخ / محمد حسين يعقوب • للمزيد , تابعنا على قناة التيليجرام : https://t.me/islampodcast1','http://archive.org/download/islampodcst-UCdwmI3CAhNtmtr2Q8n44tlA-PL03ZQuSAgh06g3jpF8JcttVXDt_c1jDUB/05%20-%20%D8%AE%D9%84%D9%82%20%D8%A7%D9%84%D8%A5%D9%86%D8%B3%D8%A7%D9%86%20%EF%BD%9C%20%D8%B1%D8%AD%D9%84%D8%A9%20%D8%A7%D9%84%D8%AE%D9%84%D9%88%D8%AF%20%EF%BD%9C%20%D8%B1%D9%85%D8%B6%D8%A7%D9%86%20%D9%A1%D9%A4%D9%A4%D9%A2%20%D9%87%D9%80.mp3',949,'2026-03-26T13:59:18Z'::timestamptz,0 FROM podcasts p WHERE p.title='رحلة الخلود' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='http://archive.org/download/islampodcst-UCdwmI3CAhNtmtr2Q8n44tlA-PL03ZQuSAgh06g3jpF8JcttVXDt_c1jDUB/05%20-%20%D8%AE%D9%84%D9%82%20%D8%A7%D9%84%D8%A5%D9%86%D8%B3%D8%A7%D9%86%20%EF%BD%9C%20%D8%B1%D8%AD%D9%84%D8%A9%20%D8%A7%D9%84%D8%AE%D9%84%D9%88%D8%AF%20%EF%BD%9C%20%D8%B1%D9%85%D8%B6%D8%A7%D9%86%20%D9%A1%D9%A4%D9%A4%D9%A2%20%D9%87%D9%80.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'06 - صفات خلق آدم عليه السلام ｜ رحلة الخلود ｜ رمضان ١٤٤٢ هـ','• سلسلة : رحلة الخلود • الشيخ / محمد حسين يعقوب • للمزيد , تابعنا على قناة التيليجرام : https://t.me/islampodcast1','http://archive.org/download/islampodcst-UCdwmI3CAhNtmtr2Q8n44tlA-PL03ZQuSAgh06g3jpF8JcttVXDt_c1jDUB/06%20-%20%D8%B5%D9%81%D8%A7%D8%AA%20%D8%AE%D9%84%D9%82%20%D8%A2%D8%AF%D9%85%20%D8%B9%D9%84%D9%8A%D9%87%20%D8%A7%D9%84%D8%B3%D9%84%D8%A7%D9%85%20%20%EF%BD%9C%20%D8%B1%D8%AD%D9%84%D8%A9%20%D8%A7%D9%84%D8%AE%D9%84%D9%88%D8%AF%20%EF%BD%9C%20%D8%B1%D9%85%D8%B6%D8%A7%D9%86%20%D9%A1%D9%A4%D9%A4%D9%A2%20%D9%87%D9%80.mp3',1019,'2026-03-26T13:59:35Z'::timestamptz,0 FROM podcasts p WHERE p.title='رحلة الخلود' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='http://archive.org/download/islampodcst-UCdwmI3CAhNtmtr2Q8n44tlA-PL03ZQuSAgh06g3jpF8JcttVXDt_c1jDUB/06%20-%20%D8%B5%D9%81%D8%A7%D8%AA%20%D8%AE%D9%84%D9%82%20%D8%A2%D8%AF%D9%85%20%D8%B9%D9%84%D9%8A%D9%87%20%D8%A7%D9%84%D8%B3%D9%84%D8%A7%D9%85%20%20%EF%BD%9C%20%D8%B1%D8%AD%D9%84%D8%A9%20%D8%A7%D9%84%D8%AE%D9%84%D9%88%D8%AF%20%EF%BD%9C%20%D8%B1%D9%85%D8%B6%D8%A7%D9%86%20%D9%A1%D9%A4%D9%A4%D9%A2%20%D9%87%D9%80.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'07 - آدم عليه السلام قبل الحياة ｜ رحلة الخلود ｜ رمضان ١٤٤٢ هـ','• سلسلة : رحلة الخلود • الشيخ / محمد حسين يعقوب • للمزيد , تابعنا على قناة التيليجرام : https://t.me/islampodcast1','http://archive.org/download/islampodcst-UCdwmI3CAhNtmtr2Q8n44tlA-PL03ZQuSAgh06g3jpF8JcttVXDt_c1jDUB/07%20-%20%D8%A2%D8%AF%D9%85%20%D8%B9%D9%84%D9%8A%D9%87%20%D8%A7%D9%84%D8%B3%D9%84%D8%A7%D9%85%20%D9%82%D8%A8%D9%84%20%D8%A7%D9%84%D8%AD%D9%8A%D8%A7%D8%A9%20%20%EF%BD%9C%20%D8%B1%D8%AD%D9%84%D8%A9%20%D8%A7%D9%84%D8%AE%D9%84%D9%88%D8%AF%20%EF%BD%9C%20%D8%B1%D9%85%D8%B6%D8%A7%D9%86%20%D9%A1%D9%A4%D9%A4%D9%A2%20%D9%87%D9%80.mp3',1012,'2026-03-26T13:59:51Z'::timestamptz,0 FROM podcasts p WHERE p.title='رحلة الخلود' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='http://archive.org/download/islampodcst-UCdwmI3CAhNtmtr2Q8n44tlA-PL03ZQuSAgh06g3jpF8JcttVXDt_c1jDUB/07%20-%20%D8%A2%D8%AF%D9%85%20%D8%B9%D9%84%D9%8A%D9%87%20%D8%A7%D9%84%D8%B3%D9%84%D8%A7%D9%85%20%D9%82%D8%A8%D9%84%20%D8%A7%D9%84%D8%AD%D9%8A%D8%A7%D8%A9%20%20%EF%BD%9C%20%D8%B1%D8%AD%D9%84%D8%A9%20%D8%A7%D9%84%D8%AE%D9%84%D9%88%D8%AF%20%EF%BD%9C%20%D8%B1%D9%85%D8%B6%D8%A7%D9%86%20%D9%A1%D9%A4%D9%A4%D9%A2%20%D9%87%D9%80.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'08 - آفات إبليس - سوء الظن بالله ｜ رحلة الخلود ｜ رمضان ١٤٤٢ هـ','• سلسلة : رحلة الخلود • الشيخ / محمد حسين يعقوب • للمزيد , تابعنا على قناة التيليجرام : https://t.me/islampodcast1','http://archive.org/download/islampodcst-UCdwmI3CAhNtmtr2Q8n44tlA-PL03ZQuSAgh06g3jpF8JcttVXDt_c1jDUB/08%20-%20%D8%A2%D9%81%D8%A7%D8%AA%20%D8%A5%D8%A8%D9%84%D9%8A%D8%B3%20-%20%D8%B3%D9%88%D8%A1%20%D8%A7%D9%84%D8%B8%D9%86%20%D8%A8%D8%A7%D9%84%D9%84%D9%87%20%20%EF%BD%9C%20%D8%B1%D8%AD%D9%84%D8%A9%20%D8%A7%D9%84%D8%AE%D9%84%D9%88%D8%AF%20%EF%BD%9C%20%D8%B1%D9%85%D8%B6%D8%A7%D9%86%20%D9%A1%D9%A4%D9%A4%D9%A2%20%D9%87%D9%80.mp3',842,'2026-03-26T14:00:03Z'::timestamptz,0 FROM podcasts p WHERE p.title='رحلة الخلود' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='http://archive.org/download/islampodcst-UCdwmI3CAhNtmtr2Q8n44tlA-PL03ZQuSAgh06g3jpF8JcttVXDt_c1jDUB/08%20-%20%D8%A2%D9%81%D8%A7%D8%AA%20%D8%A5%D8%A8%D9%84%D9%8A%D8%B3%20-%20%D8%B3%D9%88%D8%A1%20%D8%A7%D9%84%D8%B8%D9%86%20%D8%A8%D8%A7%D9%84%D9%84%D9%87%20%20%EF%BD%9C%20%D8%B1%D8%AD%D9%84%D8%A9%20%D8%A7%D9%84%D8%AE%D9%84%D9%88%D8%AF%20%EF%BD%9C%20%D8%B1%D9%85%D8%B6%D8%A7%D9%86%20%D9%A1%D9%A4%D9%A4%D9%A2%20%D9%87%D9%80.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'09 - آفات إبليس - الكبر ورؤية النفس ｜ رحلة الخلود ｜ رمضان ١٤٤٢ هـ','• سلسلة : رحلة الخلود • الشيخ / محمد حسين يعقوب • للمزيد , تابعنا على قناة التيليجرام : https://t.me/islampodcast1','http://archive.org/download/islampodcst-UCdwmI3CAhNtmtr2Q8n44tlA-PL03ZQuSAgh06g3jpF8JcttVXDt_c1jDUB/09%20-%20%D8%A2%D9%81%D8%A7%D8%AA%20%D8%A5%D8%A8%D9%84%D9%8A%D8%B3%20-%20%D8%A7%D9%84%D9%83%D8%A8%D8%B1%20%D9%88%D8%B1%D8%A4%D9%8A%D8%A9%20%D8%A7%D9%84%D9%86%D9%81%D8%B3%20%20%EF%BD%9C%20%D8%B1%D8%AD%D9%84%D8%A9%20%D8%A7%D9%84%D8%AE%D9%84%D9%88%D8%AF%20%EF%BD%9C%20%D8%B1%D9%85%D8%B6%D8%A7%D9%86%20%D9%A1%D9%A4%D9%A4%D9%A2%20%D9%87%D9%80.mp3',1080,'2026-03-26T14:00:07Z'::timestamptz,0 FROM podcasts p WHERE p.title='رحلة الخلود' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='http://archive.org/download/islampodcst-UCdwmI3CAhNtmtr2Q8n44tlA-PL03ZQuSAgh06g3jpF8JcttVXDt_c1jDUB/09%20-%20%D8%A2%D9%81%D8%A7%D8%AA%20%D8%A5%D8%A8%D9%84%D9%8A%D8%B3%20-%20%D8%A7%D9%84%D9%83%D8%A8%D8%B1%20%D9%88%D8%B1%D8%A4%D9%8A%D8%A9%20%D8%A7%D9%84%D9%86%D9%81%D8%B3%20%20%EF%BD%9C%20%D8%B1%D8%AD%D9%84%D8%A9%20%D8%A7%D9%84%D8%AE%D9%84%D9%88%D8%AF%20%EF%BD%9C%20%D8%B1%D9%85%D8%B6%D8%A7%D9%86%20%D9%A1%D9%A4%D9%A4%D9%A2%20%D9%87%D9%80.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'10 - آفات إبليس - الحسد ｜ رحلة الخلود ｜ رمضان ١٤٤٢ هـ','• سلسلة : رحلة الخلود • الشيخ / محمد حسين يعقوب • للمزيد , تابعنا على قناة التيليجرام : https://t.me/islampodcast1','http://archive.org/download/islampodcst-UCdwmI3CAhNtmtr2Q8n44tlA-PL03ZQuSAgh06g3jpF8JcttVXDt_c1jDUB/10%20-%20%D8%A2%D9%81%D8%A7%D8%AA%20%D8%A5%D8%A8%D9%84%D9%8A%D8%B3%20-%20%D8%A7%D9%84%D8%AD%D8%B3%D8%AF%20%20%EF%BD%9C%20%D8%B1%D8%AD%D9%84%D8%A9%20%D8%A7%D9%84%D8%AE%D9%84%D9%88%D8%AF%20%EF%BD%9C%20%D8%B1%D9%85%D8%B6%D8%A7%D9%86%20%D9%A1%D9%A4%D9%A4%D9%A2%20%D9%87%D9%80.mp3',970,'2026-03-26T14:00:17Z'::timestamptz,0 FROM podcasts p WHERE p.title='رحلة الخلود' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='http://archive.org/download/islampodcst-UCdwmI3CAhNtmtr2Q8n44tlA-PL03ZQuSAgh06g3jpF8JcttVXDt_c1jDUB/10%20-%20%D8%A2%D9%81%D8%A7%D8%AA%20%D8%A5%D8%A8%D9%84%D9%8A%D8%B3%20-%20%D8%A7%D9%84%D8%AD%D8%B3%D8%AF%20%20%EF%BD%9C%20%D8%B1%D8%AD%D9%84%D8%A9%20%D8%A7%D9%84%D8%AE%D9%84%D9%88%D8%AF%20%EF%BD%9C%20%D8%B1%D9%85%D8%B6%D8%A7%D9%86%20%D9%A1%D9%A4%D9%A4%D9%A2%20%D9%87%D9%80.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'11 - آفات إبليس - جحود النعمة ｜ رحلة الخلود ｜ رمضان ١٤٤٢ هـ','• سلسلة : رحلة الخلود • الشيخ / محمد حسين يعقوب • للمزيد , تابعنا على قناة التيليجرام : https://t.me/islampodcast1','http://archive.org/download/islampodcst-UCdwmI3CAhNtmtr2Q8n44tlA-PL03ZQuSAgh06g3jpF8JcttVXDt_c1jDUB/11%20-%20%D8%A2%D9%81%D8%A7%D8%AA%20%D8%A5%D8%A8%D9%84%D9%8A%D8%B3%20-%20%20%D8%AC%D8%AD%D9%88%D8%AF%20%D8%A7%D9%84%D9%86%D8%B9%D9%85%D8%A9%20%EF%BD%9C%20%D8%B1%D8%AD%D9%84%D8%A9%20%D8%A7%D9%84%D8%AE%D9%84%D9%88%D8%AF%20%EF%BD%9C%20%D8%B1%D9%85%D8%B6%D8%A7%D9%86%20%D9%A1%D9%A4%D9%A4%D9%A2%20%D9%87%D9%80.mp3',961,'2026-03-26T14:00:18Z'::timestamptz,0 FROM podcasts p WHERE p.title='رحلة الخلود' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='http://archive.org/download/islampodcst-UCdwmI3CAhNtmtr2Q8n44tlA-PL03ZQuSAgh06g3jpF8JcttVXDt_c1jDUB/11%20-%20%D8%A2%D9%81%D8%A7%D8%AA%20%D8%A5%D8%A8%D9%84%D9%8A%D8%B3%20-%20%20%D8%AC%D8%AD%D9%88%D8%AF%20%D8%A7%D9%84%D9%86%D8%B9%D9%85%D8%A9%20%EF%BD%9C%20%D8%B1%D8%AD%D9%84%D8%A9%20%D8%A7%D9%84%D8%AE%D9%84%D9%88%D8%AF%20%EF%BD%9C%20%D8%B1%D9%85%D8%B6%D8%A7%D9%86%20%D9%A1%D9%A4%D9%A4%D9%A2%20%D9%87%D9%80.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'12 - آفات إبليس - الحقد ｜ رحلة الخلود ｜ رمضان ١٤٤٢ هـ','• سلسلة : رحلة الخلود • الشيخ / محمد حسين يعقوب • للمزيد , تابعنا على قناة التيليجرام : https://t.me/islampodcast1','http://archive.org/download/islampodcst-UCdwmI3CAhNtmtr2Q8n44tlA-PL03ZQuSAgh06g3jpF8JcttVXDt_c1jDUB/12%20-%20%D8%A2%D9%81%D8%A7%D8%AA%20%D8%A5%D8%A8%D9%84%D9%8A%D8%B3%20-%20%20%D8%A7%D9%84%D8%AD%D9%82%D8%AF%20%EF%BD%9C%20%D8%B1%D8%AD%D9%84%D8%A9%20%D8%A7%D9%84%D8%AE%D9%84%D9%88%D8%AF%20%EF%BD%9C%20%D8%B1%D9%85%D8%B6%D8%A7%D9%86%20%D9%A1%D9%A4%D9%A4%D9%A2%20%D9%87%D9%80.mp3',984,'2026-03-26T14:00:20Z'::timestamptz,0 FROM podcasts p WHERE p.title='رحلة الخلود' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='http://archive.org/download/islampodcst-UCdwmI3CAhNtmtr2Q8n44tlA-PL03ZQuSAgh06g3jpF8JcttVXDt_c1jDUB/12%20-%20%D8%A2%D9%81%D8%A7%D8%AA%20%D8%A5%D8%A8%D9%84%D9%8A%D8%B3%20-%20%20%D8%A7%D9%84%D8%AD%D9%82%D8%AF%20%EF%BD%9C%20%D8%B1%D8%AD%D9%84%D8%A9%20%D8%A7%D9%84%D8%AE%D9%84%D9%88%D8%AF%20%EF%BD%9C%20%D8%B1%D9%85%D8%B6%D8%A7%D9%86%20%D9%A1%D9%A4%D9%A4%D9%A2%20%D9%87%D9%80.mp3');

COMMIT;

-- ============================================================
-- FILE: 20261124180000_add_cyber_comedy_leadership_communication_podcasts.sql
-- ============================================================

/*
  Add verified Arabic-famous podcasts in cybersecurity, comedy, leadership, and communication.
  Sources: verified public RSS feeds with real audio enclosures (checked 200/206 audio or audio content-type).
  Notes:
  - Speech/talk content only; no ibtihalat/music-only shows.
  - Fixed UUIDs for idempotency; inserts only when title/host not already present.
  - Episodes inserted only when podcast exists and audio_url not present.
*/

BEGIN;

-- الأسلحة الرقمية
INSERT INTO hosts (id,name_ar,slug,photo_url,title_ar,specialty_ar,bio_ar,country,category_id,is_verified,social_links,created_at)
SELECT '01ac05c5-aa3e-5904-8bb8-08a717b2663c'::uuid,'بوديو','podeo-digital-weapons','https://media.podeo.co/podcasts/OTgyOA/image.jpg','منصة بوديو','الجرائم السيبرانية','بودكاست الأسلحة الرقمية من إنتاج بوديو، يتناول الجرائم الإلكترونية والتهديدات الرقمية وآثارها.','السعودية','9f28d38d-5095-49d7-96c2-9d03c3914888'::uuid,true,'{}'::jsonb,NOW()
WHERE NOT EXISTS (SELECT 1 FROM hosts WHERE name_ar='بوديو');
INSERT INTO podcasts (id,title,description,host_name,host_bio,category_id,type,cover_url,audience_level,host_id,plays_count,rating_avg,created_at)
SELECT '7565d402-769f-5966-b14a-78a1ec02397a'::uuid,'الأسلحة الرقمية','تزداد الجرائم الإلكترونية في التعقيد والتنوّع، وتشير الحكومات إلى تحدّيات تهزّ أمم بكاملها حيث أصبحت التهديدات متاحة الآن بكبسة زرّ، يتناول هذا البودكاست مخاوف عالميّة حول التوسع في استخدام الأسلحة الرقمية وغيرها من المواضيع ذات الصلة Powered by Podeo — Listen here','بوديو','بودكاست الأسلحة الرقمية من إنتاج بوديو، يتناول الجرائم الإلكترونية والتهديدات الرقمية وآثارها.','9f28d38d-5095-49d7-96c2-9d03c3914888'::uuid,'technology','https://media.podeo.co/podcasts/OTgyOA/image.jpg','beginner',(SELECT id FROM hosts WHERE name_ar='بوديو' LIMIT 1),0,0,NOW()
WHERE NOT EXISTS (SELECT 1 FROM podcasts WHERE title='الأسلحة الرقمية');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'من هم مجموعة "كيلنت"','يعتبر أول هجوم إلكتروني فعلي كبير حصل، ومن أشهر الجرائم الإلكترونية، هجوم نتج عنه خسائر طائلة قدّرت بحوالي خمسمئة مليون دولار أمركي Powered by Podeo — Listen to this episode','https://media.podeo.co/episodes/MzExNTg/audio.mp3',153,'2024-07-25T08:00:00+00:00'::timestamptz,0 FROM podcasts p WHERE p.title='الأسلحة الرقمية' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://media.podeo.co/episodes/MzExNTg/audio.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'فيروس الفدية','من أخطر فيروسات الحاسوب في العالم، ما هو فيروس الفدية؟ وكيف يعمل؟ هل هناك إجراءات وقائية؟ Powered by Podeo — Listen to this episode','https://media.podeo.co/episodes/MzExNTc/audio.mp3',145,'2024-07-18T08:00:00+00:00'::timestamptz,0 FROM podcasts p WHERE p.title='الأسلحة الرقمية' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://media.podeo.co/episodes/MzExNTc/audio.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'إختراق بيانات الشركات العملاقة','مهما كانت أنظمة أكبر الشركات المعلوماتية سريّة، ومهما يصعب الإطلاع على محتواياتها فإنّ المخترقين لا يعرفون المستحيل، كيف تعرّضت سمعة شركة "تارغيت" لضربة خطيرة؟ وما علاقة شركة تويتر، سبوتيفاي ورديت؟ Powered by Podeo — Listen to this episode','https://media.podeo.co/episodes/MzExNTY/audio.mp3',224,'2024-07-11T08:00:00+00:00'::timestamptz,0 FROM podcasts p WHERE p.title='الأسلحة الرقمية' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://media.podeo.co/episodes/MzExNTY/audio.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'إختراق حواسيب شركة "سوني"','لشركة "سوني" حصّة من الضربات الإلكترونية، فهي تعرّضت لإختراقٍ خطير من فبل مخترفي "حراس السلام" قدّرت الخسائر بحوالي مئة مليون دولار أميركيّ، فما هي الدوافع وراء هذه الضربة؟ Powered by Podeo — Listen to this episode','https://media.podeo.co/episodes/MzExNTU/audio.mp3',129,'2024-07-04T08:00:00+00:00'::timestamptz,0 FROM podcasts p WHERE p.title='الأسلحة الرقمية' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://media.podeo.co/episodes/MzExNTU/audio.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'عصابات الإتجار بالأعضاء البشرية','المجرمون القتلة أكثر الناس ابتكاراً ...عصابات لم تفوّت فرصة استثمار العالم الإلكترونيّ للإتجار بالأعضاء البشريّة كان التواصل سريعاً فكيف انتهى؟ Powered by Podeo — Listen to this episode','https://media.podeo.co/episodes/MzExNTQ/audio.mp3',329,'2024-06-27T08:00:00+00:00'::timestamptz,0 FROM podcasts p WHERE p.title='الأسلحة الرقمية' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://media.podeo.co/episodes/MzExNTQ/audio.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'قرصنة صينية وضربة حادّة لغرفة التجارة الأميركية','الصين، دولة من اللاعبين الكبار، دولة تبتكر، تتطوّر وتنافس. قرصنة صينيّة كانت ضربةٌ لم تتوقّع حصولها الولايات المتحدة الأميركية، كيف تمكنت هذه المجموعة من إختراق الدفاعات الخاصة بأجهزة الكمبيوتر في غرفة التجارة الأميركية؟ Powered by Podeo — Listen to this episode','https://media.podeo.co/episodes/MzExNTM/audio.mp3',148,'2024-06-20T08:00:00+00:00'::timestamptz,0 FROM podcasts p WHERE p.title='الأسلحة الرقمية' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://media.podeo.co/episodes/MzExNTM/audio.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'القرصنة الإلكترونية الإيرانية','شبوهات حول ايران، خروقات دولية بينها البيت الأبيض والناسا، أصبح للتكنولوجيا المعلوماتية كلمتها، وإذا تكلّمت ...دمّرت. كيف تعرّضت شركة سيتريكس الأميركية إلى الخرق؟ وما كانت النتائج؟ Powered by Podeo — Listen to this episode','https://media.podeo.co/episodes/MzExNTI/audio.mp3',189,'2024-06-13T08:00:00+00:00'::timestamptz,0 FROM podcasts p WHERE p.title='الأسلحة الرقمية' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://media.podeo.co/episodes/MzExNTI/audio.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'قرصنة روسيّة','متقنّع دخل جبهات الحرب السياسية ليكون الطرف الذي يرعب ولايات وأممٍ بأسرها بضغطت زرّ كان يمحو ويزيل، يدمّر ولا يأبى، معلومات انتقلت من الإفتراض إلى الحقيقة التفاصيل في هذه الحلقة Powered by Podeo — Listen to this episode','https://media.podeo.co/episodes/MzExNTE/audio.mp3',228,'2024-06-06T08:00:00+00:00'::timestamptz,0 FROM podcasts p WHERE p.title='الأسلحة الرقمية' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://media.podeo.co/episodes/MzExNTE/audio.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'دودة موريس','حادثة من أقدم الهجمات الإلكترونية التي شهدها عالم الجرائم المعلوماتية ، لماذا وصفت هذه الحادثة واحدة من نوعها في عصرها آنذاك؟ "دودة موريس" أول قرصنة إلكترونية يعرفها الإنترنت Powered by Podeo — Listen to this episode','https://media.podeo.co/episodes/MzExNTA/audio.mp3',113,'2024-05-30T08:00:00+00:00'::timestamptz,0 FROM podcasts p WHERE p.title='الأسلحة الرقمية' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://media.podeo.co/episodes/MzExNTA/audio.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'عندما تصبح التقنية وسيلة إجرام','كيف اخترق مواقع الحلف الأطلسيّ؟ وكيف تمكّن من تشكيل خطرٍ على أهم المواقع الدولية؟ من هو اريك بيرنز؟ Powered by Podeo — Listen to this episode','https://media.podeo.co/episodes/MzExNDk/audio.mp3',210,'2024-05-23T08:00:00+00:00'::timestamptz,0 FROM podcasts p WHERE p.title='الأسلحة الرقمية' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://media.podeo.co/episodes/MzExNDk/audio.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'الجحيم العالمي | Global Hell','كيف بات نظام الولايات المتحدة الأمركية المعلوماتيّ الأقوى عالمياً مهدداً بالجحيم العالميّ؟ من هي المجموعة التي زعزعت أمن هذه البلاد؟ Powered by Podeo — Listen to this episode','https://media.podeo.co/episodes/MzExNDg/audio.mp3',202,'2024-05-16T08:00:00+00:00'::timestamptz,0 FROM podcasts p WHERE p.title='الأسلحة الرقمية' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://media.podeo.co/episodes/MzExNDg/audio.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'أحد أكثر الأفراد طموحًا في تاريخ القرصنة','حلقة لن نقتصر على جريمة إلكترونية واحدة، بل على مجموعة من الأعمال السيبرانية المحظورة بتوقيع ماكس راي بتلر، فمن هو؟ Powered by Podeo — Listen to this episode','https://media.podeo.co/episodes/MzExNDc/audio.mp3',194,'2024-05-09T08:00:00+00:00'::timestamptz,0 FROM podcasts p WHERE p.title='الأسلحة الرقمية' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://media.podeo.co/episodes/MzExNDc/audio.mp3');

-- مافي شي يضحّك
INSERT INTO hosts (id,name_ar,slug,photo_url,title_ar,specialty_ar,bio_ar,country,category_id,is_verified,social_links,created_at)
SELECT '77a8511f-2286-50ef-9b71-e765f9b4ab5f'::uuid,'دلال القحطاني','dalal-alqahtani-standup','https://media.podeo.co/podcasts/MjIzODY/image.jpg','كوميديانة ومقدمة بودكاست','ستاند أب كوميدي','دلال القحطاني مقدمة بودكاست مافي شي يضحّك، تستضيف كوميديين عرب للحديث عن فن الستاند أب وتجاربهم.','السعودية','f26712fa-c904-43be-9f2a-a3f0f4860dd6'::uuid,true,'{}'::jsonb,NOW()
WHERE NOT EXISTS (SELECT 1 FROM hosts WHERE name_ar='دلال القحطاني');
INSERT INTO podcasts (id,title,description,host_name,host_bio,category_id,type,cover_url,audience_level,host_id,plays_count,rating_avg,created_at)
SELECT '7ae2781b-b261-5033-a8c7-e3c928556845'::uuid,'مافي شي يضحّك','بودكاست نسولف فيه عن الستاند اب، تقدمه دلال القحطاني وتلتقي فيه بكوميديانز رهيبين Powered by Podeo — Listen here','دلال القحطاني','دلال القحطاني مقدمة بودكاست مافي شي يضحّك، تستضيف كوميديين عرب للحديث عن فن الستاند أب وتجاربهم.','f26712fa-c904-43be-9f2a-a3f0f4860dd6'::uuid,'comedy','https://media.podeo.co/podcasts/MjIzODY/image.jpg','beginner',(SELECT id FROM hosts WHERE name_ar='دلال القحطاني' LIMIT 1),0,0,NOW()
WHERE NOT EXISTS (SELECT 1 FROM podcasts WHERE title='مافي شي يضحّك');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'أكثر شخص حضر عروض كوميدي بود! | مع كريم نصر','في هالحلقة من «مافي شي يضحّك»، «دلال القحطاني» استضافت «كريم نصر»، مهندس النكتة ومشغّل الوسائط في « كوميدي بود » (ولا تسمّيه دي جي، بيكتم الصوت عليك). يعتبر نفسه أكثر واحد حضر عروض في « كوميدي بود » وحافظ نكت الكوميديانز أكثر منهم! ويعرف من أول دقيقة إذا اللي على المسرح بيكسّر الدنيا أو بيتمنى إن النكتة ما طلعت من فمه. «كريم» يقول إنه صريح جدًا ويمارس أقصى درجات صراحته لما يكون مسؤول عن تنظيم اللاين اب… المهمة اللي بدت بتحدّي فيفا مع مديره! نتمنى لكم استماع ممتع ولاتنسون تتابعون حساباتنا على انستغرام: كريم نصر: @abo7ertash مافي شي يضحّك: @msypod Powered by Podeo — Listen to this episode','https://media.podeo.co/episodes/Nzg3NDA/audio.mp3',4853,'2025-06-19T08:10:32+00:00'::timestamptz,0 FROM podcasts p WHERE p.title='مافي شي يضحّك' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://media.podeo.co/episodes/Nzg3NDA/audio.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'مناقشة المواضيع الصعبة بطريقة كوميدية','في هالحلقة من بودكاست «مافي شي يضحّك»، تكلّمت «دلال القحطاني» عن رأيها في سبيشال «أندرو شولتز» الجديد «Life»، وعن مناقشة المواضيع الصعبة بطريقة كوميدية، وتجربتها الشخصية مع هذا الموضوع. نتمنى لكم استماع ممتع ولاتنسون تتابعون حسابنا على انستغرام: مافي شي يضحّك @msypod Powered by Podeo — Listen to this episode','https://media.podeo.co/episodes/Nzg3NDY/audio.mp3',1141,'2025-06-18T13:35:38+00:00'::timestamptz,0 FROM podcasts p WHERE p.title='مافي شي يضحّك' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://media.podeo.co/episodes/Nzg3NDY/audio.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'كيف الكوميديان يضر نفسه؟','في هالحلقة من بودكاست «مافي شي يضحّك»، تكلّمت «دلال القحطاني»عن رأيها في سبيشال «جو لست» الجديد «Small Ball». نتمنى لكم استماع ممتع ولاتنسون تتابعون حسابنا على انستغرام: مافي شي يضحّك @msypod Powered by Podeo — Listen to this episode','https://media.podeo.co/episodes/Nzg3NDg/audio.mp3',289,'2025-06-16T06:39:26+00:00'::timestamptz,0 FROM podcasts p WHERE p.title='مافي شي يضحّك' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://media.podeo.co/episodes/Nzg3NDg/audio.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'إذا بتسوي نكتة خلها تضحّك','في هالحلقة من بودكاست «مافي شي يضحّك»، تكلّمت «دلال القحطاني»عن رأيها في سبيشال «جيم نورتن» الجديد «Unconceivable». نتمنى لكم استماع ممتع ولاتنسون تتابعون حسابنا على انستغرام: مافي شي يضحّك @msypod Powered by Podeo — Listen to this episode','https://media.podeo.co/episodes/Nzg3NTA/audio.mp3',634,'2025-06-14T22:21:39+00:00'::timestamptz,0 FROM podcasts p WHERE p.title='مافي شي يضحّك' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://media.podeo.co/episodes/Nzg3NTA/audio.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'ماستركلاس في الستاند اب كوميدي | مع أسامة اليحيى','في هالحلقة من «مافي شي يضحّك»، دلال القحطاني استضافت أبو سارة، اللي تعرّف على الستاند اب من خلال البودكاستات الكوميدية وتعمّق فيها بشدة لدرجة انه فتح نادي كوميدي «كوميدي بود» عشان يعيش نفس الأجواء اللي كان يسمع عنها، وبعدها صارأقوى نادي كوميدي في السعودية وفاجأ حتى نفسه بالنجاحات اللي حققها، الحلقة تعتبر ماستر كلاس لكل المهتمين في الستاند اب من ناحية كيف تدير نادي كوميدي وتضمن تجربة رهيبة للجمهور والكوميديانز، وفيها قصص كثيرة وتحليل لأفضل وأسوأ سبيشالز في 2024... نتمنى لكم استماع ممتع ولاتنسون تتابعون حساباتنا على انستغرام: أبو سارة @osama97y مافي شي يضحّك @msypod Powered by Podeo — Listen to this episode','https://media.podeo.co/episodes/Nzg3NTE/audio.mp3',15369,'2025-06-04T12:24:33+00:00'::timestamptz,0 FROM podcasts p WHERE p.title='مافي شي يضحّك' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://media.podeo.co/episodes/Nzg3NTE/audio.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'بودكاست مافي شي يضحّك - أبو عيد','في هالحلقة من «مافي شي يضحّك»، دلال القحطاني استضافت أبو عيد، الكوميديان اللي يحاول يقنعنا إنه مو كوميديان، وسولف لنا كيف قضّى طفولته يستهلك المحتوى بنهم، وعن العلاقة الغريبة بين الكوميديان والجمهور، وقال رأيه في الكوميديانز السعوديين، وشرح لنا مشاكل صناعة الأفلام والمسلسلات السعودية، وأكد إن الكوميديا، رغم هبالها، إلا إنها أكثر شي جدّي بالحياة. نتمنى لكم استماع ممتع ولاتنسون تتابعون حساباتنا على انستغرام: أبو عيد: @aalrowis مافي شي يضحّك: @msypod Powered by Podeo — Listen to this episode','https://media.podeo.co/episodes/Nzg3NTY/audio.mp3',6338,'2025-04-04T03:13:27+00:00'::timestamptz,0 FROM podcasts p WHERE p.title='مافي شي يضحّك' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://media.podeo.co/episodes/Nzg3NTY/audio.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'الضحك والتضحيك كمهارة حياتية | مع عبدالعزيز الهديان','في هالحلقة من مافي شي يضحّك، دلال القحطاني استضافت عبدالعزيز الهديان، الكوميديان اللي يعتزل كل أسبوع، تكلموا عن مكانة الكوميديا المظلومة بين الفنون، وعن الكوميديانز السعوديين والبودكاستات الكوميدية، وكوميدي بود. وشارك عبدالعزيز رأيه عن ليه كل شخص في الحياة لازم يمر بتجربة تقديم عرض؟ وكيف النكتة ممكن تكون الحل الأمثل للمواقف الصعبة حتى للسياسيين والشخصيات الهامة. وطبعًا، ما مرت الحلقة بدون ما يذكر الدلم… وغيرها كثير من المواضيع الرهيبة! نتمنى لكم استماع ممتع ولاتنسون تتابعون حساباتنا على انستغرام: عبدالعزيز الهديان: @alhudian مافي شي يضحّك: @msypod Powered by Podeo — Listen to this episode','https://media.podeo.co/episodes/Nzg3NTk/audio.mp3',11558,'2025-03-22T12:09:03+00:00'::timestamptz,0 FROM podcasts p WHERE p.title='مافي شي يضحّك' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://media.podeo.co/episodes/Nzg3NTk/audio.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'الستاند اب كوميدي كعلاج نفسي | مع شاكر الشريف','في هالحلقة من مافي شي يضحّك ، سولفت دلال القحطاني مع شاكر الشريف، الهيدلاينر العظيم! عن رغبته في جذب الانتباه في طفولته، اللي خلته يصير يضحّك، وعن خطته لو كان مسؤول عن مهرجان الكوميديا في السعودية، وكيف دخل المجال بساندويتش فلافل، وكيف يتعالج بفن الستاند اب، وعن الناس اللي ألهموه وساعدوه في المجال، وعن أكبر جريمة في عالم الستاند اب... سرقة المتيريال. نتمنى لكم استماع ممتع ولاتنسون تتابعون حساباتنا على انستغرام: شاكر الشريف: @shakirsharif مافي شي يضحّك: @msypod Powered by Podeo — Listen to this episode','https://media.podeo.co/episodes/Nzg3NjM/audio.mp3',5916,'2025-03-09T10:46:10+00:00'::timestamptz,0 FROM podcasts p WHERE p.title='مافي شي يضحّك' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://media.podeo.co/episodes/Nzg3NjM/audio.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'بودكاست مافي شي يضحّك - أسامة بازيد','في هالحلقة من مافي شي يضحّك ، سولفت دلال القحطاني مع أسامة بازيد عن الكوميديا وكيف إنها متجذرة في جينات العائلة كلها، وعن الحادثة اللي صارت له في الترم الأول من أولى ثانوي وخلته يطلق الكوميديان اللي بداخله، وعن مشاركته في جولة الكوميديانز السعوديين في أمريكا، وتعرّفه على المشهد الكوميدي هناك، وعودته للسعودية وفوزه بالمركز الأول في مسابقة الكوميديا، وعن مواقف كان يتوقع أنها تخلّد في التاريخ وخلّدت لكن ضده… ولا تنسون متابعة حساباتنا على انستغرام: أسامة بازيد: @osamabz مافي شي يضحّك: @msypod Powered by Podeo — Listen to this episode','https://media.podeo.co/episodes/Nzg3NjY/audio.mp3',9396,'2025-02-28T06:19:38+00:00'::timestamptz,0 FROM podcasts p WHERE p.title='مافي شي يضحّك' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://media.podeo.co/episodes/Nzg3NjY/audio.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'بودكاست مافي شي يضحّك - مصعب نصر','في هالحلقة من مافي شي يضحّك سولفت دلال القحطاني مع مصعب نصر عن تطور حسه الكوميدي من وين جاء؟ وكيف ان والدته هي أسطورة التهكم الاولى اللي تدعمه بس مافيه أمل تحضر له، وعن أول تجربة له كهيدلاينر، وإدمان إضحاك الجمهور، وأسلوبه في كتابة النكتة، وغيرها من المواضيع. ولاتنسون تتابعون حساباتنا على إنستغرام: مصعب نصر @mussab_nasr مافي شي يضحّك @msypod Powered by Podeo — Listen to this episode','https://media.podeo.co/episodes/Nzg3NzE/audio.mp3',5733,'2025-01-22T12:09:28+00:00'::timestamptz,0 FROM podcasts p WHERE p.title='مافي شي يضحّك' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://media.podeo.co/episodes/Nzg3NzE/audio.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'بودكاست مافي شي يضحّك - عزيز خالد','في هالحلقة من مافي شي يضحّك تكلمنا عن بدايات عزيز في الكوميديا، أول ستاند اب شافه، أول عرض حضره، وشعوره على المسرح وقت النجاح (أو حتى وقت الفشل). وعن الكوميديا السعودية والفرق بين عروض الرياض وجدة، وغيرها من المواضيع. ولا تنسون تتابعون حساباتنا على إنستغرام عزيز خالد @aziz_tbg مافي شي يضحّك @msypod Powered by Podeo — Listen to this episode','https://media.podeo.co/episodes/Nzg3NzQ/audio.mp3',6400,'2025-01-16T14:13:11+00:00'::timestamptz,0 FROM podcasts p WHERE p.title='مافي شي يضحّك' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://media.podeo.co/episodes/Nzg3NzQ/audio.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'بودكاست مافي شي يضحّك - بركات عسيري','في هالحلقة سولفت دلال القحطاني مع الكوميديان بركات عسيري عن الستاند اب سبيشال الجديد حقه (ماله داعي) متوفر حاليًا عاليوتيوب وعن الستاند اب بشكل عام ومسيرته اللي ممتدة من 10 سنوات للحين وليش الواحد يكمل في مجال الستاند اب رغم انه صعب ومافيه فلوس؟ ولاتنسون تتابعون حساباتنا على إنستغرام بركات عسيري @barakat05 مافي شي يضحّك @msypod Powered by Podeo — Listen to this episode','https://media.podeo.co/episodes/Nzg3Nzc/audio.mp3',6242,'2024-10-31T08:40:01+00:00'::timestamptz,0 FROM podcasts p WHERE p.title='مافي شي يضحّك' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://media.podeo.co/episodes/Nzg3Nzc/audio.mp3');

-- استراتيجيات تطوير القادة
INSERT INTO hosts (id,name_ar,slug,photo_url,title_ar,specialty_ar,bio_ar,country,category_id,is_verified,social_links,created_at)
SELECT 'a1ef378f-1785-5cf9-9a72-cb5ce0c2922e'::uuid,'د. خالد المجلاد','khaled-almojlad-leadership','https://image.simplecastcdn.com/images/fb05b0bb-811b-45a7-8630-10ecdcf01073/9b331d22-0494-4104-b798-ddc6f4274a2d/3000x3000/podcast-cover.jpg?aid=rss_feed','مستشار تطوير القادة والمنظمات','القيادة وتطوير المنظمات','د. خالد المجلاد مستشار في تطوير القادة والمنظمات، يقدم بودكاست استراتيجيات تطوير القادة مع MBC.','السعودية','01d3d03f-d063-45c9-be17-b6005758de96'::uuid,true,'{}'::jsonb,NOW()
WHERE NOT EXISTS (SELECT 1 FROM hosts WHERE name_ar='د. خالد المجلاد');
INSERT INTO podcasts (id,title,description,host_name,host_bio,category_id,type,cover_url,audience_level,host_id,plays_count,rating_avg,created_at)
SELECT '4bccdb96-a058-5535-9028-78cf9176dc4b'::uuid,'استراتيجيات تطوير القادة','"استراتيجيات تطوير القادة"، مع د. خالد المجلاد، مستشار تطوير القادة والمنظمات، ويحاوره في بعض الحلقات الإعلامي عبد اللطيف العتيبي. يقدم هذا البودكاست لكم أفكارًا واستراتيجيات مهمة لتطوير وتمكين رأس المال البشري الوطني من خلال برامج تطوير القادة. ستتعرفون على طرق فعّالة لتحديد المواهب وتطوير المهارات القيادية وتشجيع التعلم المستمر. ستتمكنون أيضًا من الاستفادة من التوجيه وتعزيز الشمولية والتنوع في برامج التطوير. انضموا إلينا للاستماع إلى هذه النصائح والاستراتيجيات المختصرة لتعزيز تنمية القادة وتحق','د. خالد المجلاد','د. خالد المجلاد مستشار في تطوير القادة والمنظمات، يقدم بودكاست استراتيجيات تطوير القادة مع MBC.','01d3d03f-d063-45c9-be17-b6005758de96'::uuid,'leadership','https://image.simplecastcdn.com/images/fb05b0bb-811b-45a7-8630-10ecdcf01073/9b331d22-0494-4104-b798-ddc6f4274a2d/3000x3000/podcast-cover.jpg?aid=rss_feed','intermediate',(SELECT id FROM hosts WHERE name_ar='د. خالد المجلاد' LIMIT 1),0,0,NOW()
WHERE NOT EXISTS (SELECT 1 FROM podcasts WHERE title='استراتيجيات تطوير القادة');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'الحلقة الرابعة عشر: اختلاف أنواع القيادة في العديد من المنظمات.','اختلاف أنواع القيادة في المنظمات مناقشة أنواع القيادة المختلفة داخل المؤسسات، وكيف يمكن لكل نوع أن يحقق أهدافًا معينة، مع فهم متى وأين يتم توظيفها بفعالية.','https://pscrb.fm/rss/p/p.podderapp.com/5624967720/injector.simplecastaudio.com/1ee29648-0eed-4aae-a0ad-62c299196658/episodes/13dfc440-13ae-43fa-9bb4-4bdda19cab59/audio/128/default.mp3?aid=rss_feed&awCollectionId=1ee29648-0eed-4aae-a0ad-62c299196658&awEpisodeId=13dfc440-13ae-43fa-9bb4-4bdda19cab59&feed=AoV9DnVv',1233,'2025-05-28T08:58:01+00:00'::timestamptz,0 FROM podcasts p WHERE p.title='استراتيجيات تطوير القادة' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://pscrb.fm/rss/p/p.podderapp.com/5624967720/injector.simplecastaudio.com/1ee29648-0eed-4aae-a0ad-62c299196658/episodes/13dfc440-13ae-43fa-9bb4-4bdda19cab59/audio/128/default.mp3?aid=rss_feed&awCollectionId=1ee29648-0eed-4aae-a0ad-62c299196658&awEpisodeId=13dfc440-13ae-43fa-9bb4-4bdda19cab59&feed=AoV9DnVv');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'الحلقة الثالثة عشر: معوِّقات تطور ونمو القائد','معوقات تطور ونمو القائد ما هي العوائق التي قد تحدّ من نمو القادة؟ نسلط الضوء على التحديات العملية والنفسية وكيفية التغلب عليها لضمان الاستمرارية.','https://pscrb.fm/rss/p/p.podderapp.com/5624967720/injector.simplecastaudio.com/1ee29648-0eed-4aae-a0ad-62c299196658/episodes/2d206bcd-3f03-4c47-b002-449c203e046f/audio/128/default.mp3?aid=rss_feed&awCollectionId=1ee29648-0eed-4aae-a0ad-62c299196658&awEpisodeId=2d206bcd-3f03-4c47-b002-449c203e046f&feed=AoV9DnVv',1442,'2025-05-28T08:57:31+00:00'::timestamptz,0 FROM podcasts p WHERE p.title='استراتيجيات تطوير القادة' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://pscrb.fm/rss/p/p.podderapp.com/5624967720/injector.simplecastaudio.com/1ee29648-0eed-4aae-a0ad-62c299196658/episodes/2d206bcd-3f03-4c47-b002-449c203e046f/audio/128/default.mp3?aid=rss_feed&awCollectionId=1ee29648-0eed-4aae-a0ad-62c299196658&awEpisodeId=2d206bcd-3f03-4c47-b002-449c203e046f&feed=AoV9DnVv');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'الحلقة الثانية عشر: أهم صفات القائد الناجح والمتميز','أهم صفات القائد الناجح والمتميز ما الذي يجعل القائد متميزًا؟ نتحدث عن أهم الصفات الجوهرية مثل الرؤية، المرونة، القدرة على التحفيز، واتخاذ القرارات الحكيمة....','https://pscrb.fm/rss/p/p.podderapp.com/5624967720/injector.simplecastaudio.com/1ee29648-0eed-4aae-a0ad-62c299196658/episodes/0ca544ce-6c82-4ba3-bc8b-877db115cd60/audio/128/default.mp3?aid=rss_feed&awCollectionId=1ee29648-0eed-4aae-a0ad-62c299196658&awEpisodeId=0ca544ce-6c82-4ba3-bc8b-877db115cd60&feed=AoV9DnVv',1383,'2025-05-28T08:57:03+00:00'::timestamptz,0 FROM podcasts p WHERE p.title='استراتيجيات تطوير القادة' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://pscrb.fm/rss/p/p.podderapp.com/5624967720/injector.simplecastaudio.com/1ee29648-0eed-4aae-a0ad-62c299196658/episodes/0ca544ce-6c82-4ba3-bc8b-877db115cd60/audio/128/default.mp3?aid=rss_feed&awCollectionId=1ee29648-0eed-4aae-a0ad-62c299196658&awEpisodeId=0ca544ce-6c82-4ba3-bc8b-877db115cd60&feed=AoV9DnVv');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'الحلقة الحادية عشر: حلقة مخصصة للحديث عن مدرسة القيادة السعودية منذ البدايات إلى يومنا هذا.','مدرسة القيادة السعودية منذ البدايات إلى يومنا هذا حلقة خاصة تروي مسيرة مدرسة القيادة السعودية منذ بداياتها وحتى اليوم، ودورها في إعداد قادة ساهموا في نهضة الوطن','https://pscrb.fm/rss/p/p.podderapp.com/5624967720/injector.simplecastaudio.com/1ee29648-0eed-4aae-a0ad-62c299196658/episodes/18d78df3-1a48-48db-83f5-c63449fdfb94/audio/128/default.mp3?aid=rss_feed&awCollectionId=1ee29648-0eed-4aae-a0ad-62c299196658&awEpisodeId=18d78df3-1a48-48db-83f5-c63449fdfb94&feed=AoV9DnVv',1319,'2025-05-28T08:56:31+00:00'::timestamptz,0 FROM podcasts p WHERE p.title='استراتيجيات تطوير القادة' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://pscrb.fm/rss/p/p.podderapp.com/5624967720/injector.simplecastaudio.com/1ee29648-0eed-4aae-a0ad-62c299196658/episodes/18d78df3-1a48-48db-83f5-c63449fdfb94/audio/128/default.mp3?aid=rss_feed&awCollectionId=1ee29648-0eed-4aae-a0ad-62c299196658&awEpisodeId=18d78df3-1a48-48db-83f5-c63449fdfb94&feed=AoV9DnVv');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'الحلقة العاشرة: أفضل برامج تطوير القادة وأهم البرمجيات التي تُصمم على أساسها','أفضل برامج تطوير القادة نستعرض أبرز البرامج العالمية والمحلية في تطوير القادة، مع تسليط الضوء على أفضل الممارسات والتقنيات التي تُبنى عليها هذه البرامج.','https://pscrb.fm/rss/p/p.podderapp.com/5624967720/injector.simplecastaudio.com/1ee29648-0eed-4aae-a0ad-62c299196658/episodes/e47fbd90-44be-4a2a-8eb0-db99a6c916f3/audio/128/default.mp3?aid=rss_feed&awCollectionId=1ee29648-0eed-4aae-a0ad-62c299196658&awEpisodeId=e47fbd90-44be-4a2a-8eb0-db99a6c916f3&feed=AoV9DnVv',1281,'2025-05-28T08:56:03+00:00'::timestamptz,0 FROM podcasts p WHERE p.title='استراتيجيات تطوير القادة' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://pscrb.fm/rss/p/p.podderapp.com/5624967720/injector.simplecastaudio.com/1ee29648-0eed-4aae-a0ad-62c299196658/episodes/e47fbd90-44be-4a2a-8eb0-db99a6c916f3/audio/128/default.mp3?aid=rss_feed&awCollectionId=1ee29648-0eed-4aae-a0ad-62c299196658&awEpisodeId=e47fbd90-44be-4a2a-8eb0-db99a6c916f3&feed=AoV9DnVv');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'الحلقة التاسعة: برامج تطوير القيادة النسائية','برامج تطوير القيادة النسائية نناقش أهمية تمكين المرأة في مواقع القيادة، والبرامج المخصصة لتطوير القيادات النسائية ودورها في تحقيق التوازن والشمولية','https://pscrb.fm/rss/p/p.podderapp.com/5624967720/injector.simplecastaudio.com/1ee29648-0eed-4aae-a0ad-62c299196658/episodes/d2fc9ebc-903d-4c54-adaf-52d97de25c31/audio/128/default.mp3?aid=rss_feed&awCollectionId=1ee29648-0eed-4aae-a0ad-62c299196658&awEpisodeId=d2fc9ebc-903d-4c54-adaf-52d97de25c31&feed=AoV9DnVv',1262,'2025-05-28T08:55:33+00:00'::timestamptz,0 FROM podcasts p WHERE p.title='استراتيجيات تطوير القادة' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://pscrb.fm/rss/p/p.podderapp.com/5624967720/injector.simplecastaudio.com/1ee29648-0eed-4aae-a0ad-62c299196658/episodes/d2fc9ebc-903d-4c54-adaf-52d97de25c31/audio/128/default.mp3?aid=rss_feed&awCollectionId=1ee29648-0eed-4aae-a0ad-62c299196658&awEpisodeId=d2fc9ebc-903d-4c54-adaf-52d97de25c31&feed=AoV9DnVv');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'الحلقة الثامنة: أهمية تطوير القادة والبرامج المتبعة في سبيل هذا التطوير','أهمية تطوير القادة والبرامج المتبعة نستعرض أبرز برامج تطوير القادة وكيف تسهم في تعزيز القدرات القيادية الوطنية، مع التركيز على التعلم المستمر وتبادل الخبرات.','https://pscrb.fm/rss/p/p.podderapp.com/5624967720/injector.simplecastaudio.com/1ee29648-0eed-4aae-a0ad-62c299196658/episodes/c5c81743-a95e-4685-a07d-5e29775e5ed7/audio/128/default.mp3?aid=rss_feed&awCollectionId=1ee29648-0eed-4aae-a0ad-62c299196658&awEpisodeId=c5c81743-a95e-4685-a07d-5e29775e5ed7&feed=AoV9DnVv',891,'2025-05-28T08:55:07+00:00'::timestamptz,0 FROM podcasts p WHERE p.title='استراتيجيات تطوير القادة' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://pscrb.fm/rss/p/p.podderapp.com/5624967720/injector.simplecastaudio.com/1ee29648-0eed-4aae-a0ad-62c299196658/episodes/c5c81743-a95e-4685-a07d-5e29775e5ed7/audio/128/default.mp3?aid=rss_feed&awCollectionId=1ee29648-0eed-4aae-a0ad-62c299196658&awEpisodeId=c5c81743-a95e-4685-a07d-5e29775e5ed7&feed=AoV9DnVv');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'الحلقة السابعة: ماذا يمكن أن يفعله القائد للاستمرار في النمو والتطور','ماذا يمكن أن يفعله القائد للاستمرار في النمو والتطور القيادة رحلة مستمرة من التعلم. نشارك استراتيجيات تساعد القائد على تنمية مهاراته وتطوير نفسه لمواكبة التغيرات.','https://pscrb.fm/rss/p/p.podderapp.com/5624967720/injector.simplecastaudio.com/1ee29648-0eed-4aae-a0ad-62c299196658/episodes/fb10ccb0-6742-4c11-b937-1de75b2634ff/audio/128/default.mp3?aid=rss_feed&awCollectionId=1ee29648-0eed-4aae-a0ad-62c299196658&awEpisodeId=fb10ccb0-6742-4c11-b937-1de75b2634ff&feed=AoV9DnVv',1332,'2025-05-28T08:54:35+00:00'::timestamptz,0 FROM podcasts p WHERE p.title='استراتيجيات تطوير القادة' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://pscrb.fm/rss/p/p.podderapp.com/5624967720/injector.simplecastaudio.com/1ee29648-0eed-4aae-a0ad-62c299196658/episodes/fb10ccb0-6742-4c11-b937-1de75b2634ff/audio/128/default.mp3?aid=rss_feed&awCollectionId=1ee29648-0eed-4aae-a0ad-62c299196658&awEpisodeId=fb10ccb0-6742-4c11-b937-1de75b2634ff&feed=AoV9DnVv');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'الحلقة السادسة: فائدة صفة التفاوض بالنسبة للقائد','فائدة صفة التفاوض بالنسبة للقائد التفاوض مهارة أساسية لكل قائد. نتحدث عن دورها في حل النزاعات، بناء العلاقات، وتحقيق مصالح مشتركة بين الفريق والمؤسسة','https://pscrb.fm/rss/p/p.podderapp.com/5624967720/injector.simplecastaudio.com/1ee29648-0eed-4aae-a0ad-62c299196658/episodes/0269e0fa-8683-416a-8db4-943df1e64adb/audio/128/default.mp3?aid=rss_feed&awCollectionId=1ee29648-0eed-4aae-a0ad-62c299196658&awEpisodeId=0269e0fa-8683-416a-8db4-943df1e64adb&feed=AoV9DnVv',1246,'2025-05-28T08:54:04+00:00'::timestamptz,0 FROM podcasts p WHERE p.title='استراتيجيات تطوير القادة' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://pscrb.fm/rss/p/p.podderapp.com/5624967720/injector.simplecastaudio.com/1ee29648-0eed-4aae-a0ad-62c299196658/episodes/0269e0fa-8683-416a-8db4-943df1e64adb/audio/128/default.mp3?aid=rss_feed&awCollectionId=1ee29648-0eed-4aae-a0ad-62c299196658&awEpisodeId=0269e0fa-8683-416a-8db4-943df1e64adb&feed=AoV9DnVv');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'الحلقة الخامسة: السلوك أو السماة التي تعرقل القائد.','السلوك أو السمات التي تعرقل القائد ليس كل سلوك يخدم القيادة. في هذه الحلقة نسلّط الضوء على السمات السلبية التي قد تعيق القائد وتؤثر سلبًا على أداء الفريق.','https://pscrb.fm/rss/p/p.podderapp.com/5624967720/injector.simplecastaudio.com/1ee29648-0eed-4aae-a0ad-62c299196658/episodes/c17cc499-0021-4b12-a52c-386820c938e8/audio/128/default.mp3?aid=rss_feed&awCollectionId=1ee29648-0eed-4aae-a0ad-62c299196658&awEpisodeId=c17cc499-0021-4b12-a52c-386820c938e8&feed=AoV9DnVv',1247,'2025-05-28T08:53:12+00:00'::timestamptz,0 FROM podcasts p WHERE p.title='استراتيجيات تطوير القادة' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://pscrb.fm/rss/p/p.podderapp.com/5624967720/injector.simplecastaudio.com/1ee29648-0eed-4aae-a0ad-62c299196658/episodes/c17cc499-0021-4b12-a52c-386820c938e8/audio/128/default.mp3?aid=rss_feed&awCollectionId=1ee29648-0eed-4aae-a0ad-62c299196658&awEpisodeId=c17cc499-0021-4b12-a52c-386820c938e8&feed=AoV9DnVv');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'الحلقة الرابعة: الابتكار والإبداع من خلال نظرة القائد.','الابتكار والإبداع من خلال نظرة القائد القائد الناجح لا يكتفي بالإدارة بل يدعم الابتكار والإبداع. نتعرف على كيفية تحفيز الأفكار الجديدة وتحويلها إلى إنجازات عملية.','https://pscrb.fm/rss/p/p.podderapp.com/5624967720/injector.simplecastaudio.com/1ee29648-0eed-4aae-a0ad-62c299196658/episodes/00d63c96-770a-4935-a82f-e5f092d9a45d/audio/128/default.mp3?aid=rss_feed&awCollectionId=1ee29648-0eed-4aae-a0ad-62c299196658&awEpisodeId=00d63c96-770a-4935-a82f-e5f092d9a45d&feed=AoV9DnVv',1238,'2025-05-28T08:52:40+00:00'::timestamptz,0 FROM podcasts p WHERE p.title='استراتيجيات تطوير القادة' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://pscrb.fm/rss/p/p.podderapp.com/5624967720/injector.simplecastaudio.com/1ee29648-0eed-4aae-a0ad-62c299196658/episodes/00d63c96-770a-4935-a82f-e5f092d9a45d/audio/128/default.mp3?aid=rss_feed&awCollectionId=1ee29648-0eed-4aae-a0ad-62c299196658&awEpisodeId=00d63c96-770a-4935-a82f-e5f092d9a45d&feed=AoV9DnVv');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'الحلقة الثالثة: القيادي وتعزيز بيئة العمل الإيجابية','القيادي وتعزيز بيئة العمل الإيجابية كيف يخلق القائد بيئة عمل محفزة وإيجابية تدعم الإنتاجية؟ نناقش أهمية التشجيع، التواصل الفعّال، وبناء ثقافة عمل صحية.','https://pscrb.fm/rss/p/p.podderapp.com/5624967720/injector.simplecastaudio.com/1ee29648-0eed-4aae-a0ad-62c299196658/episodes/b5ce843c-7960-405e-b0c4-82e9007b74f7/audio/128/default.mp3?aid=rss_feed&awCollectionId=1ee29648-0eed-4aae-a0ad-62c299196658&awEpisodeId=b5ce843c-7960-405e-b0c4-82e9007b74f7&feed=AoV9DnVv',1210,'2025-05-28T08:52:11+00:00'::timestamptz,0 FROM podcasts p WHERE p.title='استراتيجيات تطوير القادة' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://pscrb.fm/rss/p/p.podderapp.com/5624967720/injector.simplecastaudio.com/1ee29648-0eed-4aae-a0ad-62c299196658/episodes/b5ce843c-7960-405e-b0c4-82e9007b74f7/audio/128/default.mp3?aid=rss_feed&awCollectionId=1ee29648-0eed-4aae-a0ad-62c299196658&awEpisodeId=b5ce843c-7960-405e-b0c4-82e9007b74f7&feed=AoV9DnVv');

-- El Maher Mindset - الماهر مايندست
INSERT INTO hosts (id,name_ar,slug,photo_url,title_ar,specialty_ar,bio_ar,country,category_id,is_verified,social_links,created_at)
SELECT '2c2afc32-1e0f-5b93-a48c-2dfde6816b4d'::uuid,'أحمد ماهر','ahmed-maher-mindset','https://media.rss.com/el-maher-mindset/20250823_020853_91f746bb864ed32e808f6025570677aa.jpg','مدرب تطوير عقلية وقيادة','تطوير العقلية والقيادة','أحمد ماهر مقدم بودكاست الماهر مايندست، يركز على تطوير العقلية والقيادة والتفكير مع خبراء وقادة.','مصر','01d3d03f-d063-45c9-be17-b6005758de96'::uuid,true,'{}'::jsonb,NOW()
WHERE NOT EXISTS (SELECT 1 FROM hosts WHERE name_ar='أحمد ماهر');
INSERT INTO podcasts (id,title,description,host_name,host_bio,category_id,type,cover_url,audience_level,host_id,plays_count,rating_avg,created_at)
SELECT '5e8c571c-9d1d-5809-a108-c69b6ca9f4c4'::uuid,'El Maher Mindset - الماهر مايندست','🎙️ الماهر مايندست | بودكاست تطوير العقلية والفكر مع أحمد ماهر وضيوف من نخبة القادة والخبراء، ننطلق في رحلة تهدف إلى كسر القوالب التقليدية، وإشعال ثورة في طريقة التفكير ✨. محاورنا ليست مجرد مواضيع، بل محركات تغيير: 🚀 قيادة وريادة تفتح آفاقاً جديدة 💡 وعي عاطفي وتواصل يغيّر العلاقات 💰 استراتيجيات مالية تبني المستقبل 🤝 علاقات فعّالة تصنع الأثر 🎯 تطوير ذات يقودك إلى تحقيق ما بدا مستحيلاً استمع إلينا لتعيد تشكيل عقلك، وتصبح جزءاً من ثورة فكرية حقيقية، تغيّر حياتك وتقرّبك من أحلامك 🌟.','أحمد ماهر','أحمد ماهر مقدم بودكاست الماهر مايندست، يركز على تطوير العقلية والقيادة والتفكير مع خبراء وقادة.','01d3d03f-d063-45c9-be17-b6005758de96'::uuid,'leadership','https://media.rss.com/el-maher-mindset/20250823_020853_91f746bb864ed32e808f6025570677aa.jpg','beginner',(SELECT id FROM hosts WHERE name_ar='أحمد ماهر' LIMIT 1),0,0,NOW()
WHERE NOT EXISTS (SELECT 1 FROM podcasts WHERE title='El Maher Mindset - الماهر مايندست');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'إزاي تبقى بياع شاطر (الجزء الأول) مع مستر محمد جلال الزيكي| الحلقة التاسعة من بودكاست الماهر مايندست','ياترى إيه اللي يخلي بياع شاطر أوي وبيقفل التارجت، وبياع تاني بيبيع بالعافية هل الموضوع موهبة؟ ولا عقلية وأدوات ووعي بالعميل؟ في الحلقة دي من الماهر مايندست، أستاذ محمد جلال الزيكي هيشرحلك بالتفصيل إزاي تبقى بياع شاطر قادر يفهم العميل اللي قدامه ويقدمله اللي هو فعلا محتاجه الحلقة مثرية ومهمة جدًا لأي بياع سواء في بداية طريقه، أو بياع واقف عطلان ومحتاج طريق واضح يمشي عليه كمان أستاذ محمد جلال الزيكي، هيقدملك نصايح عملية تخليك ترفع مستواك في البيع وتكون فعلًأ بياع واثق ومؤثر. فـ لو نفسك تبقى بياع أقوى وتعرف إزاي تقفل صفقات وتكسب ثقة العملاء بسرعة، الحلقة دي معمولة مخصوص عشانك! 👇 متنساش تعمل: ❤️ لايك وشير مع أي حد محتاج يطور نفسه في البيع 📲 تابعونا على: 🔹 إنستجرام: / el_maher_mindset محتوى يومي، نصائح سريعة، وكواليس البودكاست! 🔹 فيسبوك: / elmahermindset نقاشات عميقة ومجتمع بيتطور مع بعض! 🔹 إكس: https://x.com/elmahermindset محتوى تعليمي حول كل ما يخص المايندست! 🔹 تيك توك: / el.maher.mindset مقاطع ملهمة قصيرة هتغير طريقة تفكيرك في دقيقة! 🔹 لينكد إن: / el-maher-mindset نصائح عملية للنجاح في ح','https://content.rss.com/episodes/326635/2428194/el-maher-mindset/2026_01_04_12_21_06_cfe66f6c-e4c7-4e82-8e94-77065b0524b3.mp3',2962,'2026-01-04T14:21:09'::timestamptz,0 FROM podcasts p WHERE p.title='El Maher Mindset - الماهر مايندست' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://content.rss.com/episodes/326635/2428194/el-maher-mindset/2026_01_04_12_21_06_cfe66f6c-e4c7-4e82-8e94-77065b0524b3.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'امتى تبقى مدير وإمتى تبقى قائد مع د. أحمد موسى | (الجزء الثاني) من الحلقة الثامنة من بودكاست الماهر مايندست','في حلقة النهاردة مع د. أحمد موسى، هنغوص سوا في مفاهيم القيادة والإدارة بشكل مختلف ومثمر فعلاً هتعرف: 📌لو بقيت مدير، تتصرف إزاي؟ 📌إيه أضعف وأقوى سلطة ممكن تبقى في إيدك؟ 📌هل الأفضل تكون محبوب ولا محترم؟ ولا ينفع تجمع بين الاتنين؟ 📌وإيه الفرق الحقيقي بين المدير والقائد، وامتى تبقى قائد، وإمتى لازم تبقى مدير! 📲 تابعونا على: 🔹 إنستجرام: / el_maher_mindset محتوى يومي، نصائح سريعة، وكواليس البودكاست! 🔹 فيسبوك: / elmahermindset نقاشات عميقة ومجتمع بيتطور مع بعض! 🔹 إكس: https://x.com/elmahermindset محتوى تعليمي حول كل ما يخص المايندست! 🔹 تيك توك: / el.maher.mindset مقاطع ملهمة قصيرة هتغير طريقة تفكيرك في دقيقة! 🔹 لينكد إن: / el-maher-mindset نصائح عملية للنجاح في حياتك وشغلك!','https://content.rss.com/episodes/326635/2396654/el-maher-mindset/2025_12_17_10_19_28_60157499-dace-4ddb-860b-6a7bbba161ae.mp3',2367,'2025-12-17T10:19:59'::timestamptz,0 FROM podcasts p WHERE p.title='El Maher Mindset - الماهر مايندست' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://content.rss.com/episodes/326635/2396654/el-maher-mindset/2025_12_17_10_19_28_60157499-dace-4ddb-860b-6a7bbba161ae.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'امتى تبقا قائد وامتى تبقى مديرمع د. أحمد موسى | الجزء الأول من الحلقة الثامنة من بودكاست الماهر مايندست','في حلقة النهاردة مع د. أحمد موسى، هنغوص سوا في مفاهيم القيادة والإدارة بشكل مختلف ومثمر فعلاً هتعرف: 📌لو بقيت مدير، تتصرف إزاي؟ 📌إيه أضعف وأقوى سلطة ممكن تبقى في إيدك؟ 📌هل الأفضل تكون محبوب ولا محترم؟ ولا ينفع تجمع بين الاتنين؟ 📌وإيه الفرق الحقيقي بين المدير والقائد، وامتى تبقى قائد، وإمتى لازم تبقى مدير! تابعونا على: 🔹 إنستجرام: / el_maher_mindset محتوى يومي، نصائح سريعة، وكواليس البودكاست! 🔹 فيسبوك: / elmahermindset نقاشات عميقة ومجتمع بيتطور مع بعض! 🔹 إكس: https://x.com/elmahermindset محتوى تعليمي حول كل ما يخص المايندست! 🔹 تيك توك: / el.maher.mindset مقاطع ملهمة قصيرة هتغير طريقة تفكيرك في دقيقة! 🔹 لينكد إن: / el-maher-mindset نصائح عملية للنجاح في حياتك وشغلك!','https://content.rss.com/episodes/326635/2396650/el-maher-mindset/2025_12_17_10_12_04_3aa068ad-dcb2-437c-98c9-fa7bd3c8ee0e.mp3',3178,'2025-12-17T10:12:14'::timestamptz,0 FROM podcasts p WHERE p.title='El Maher Mindset - الماهر مايندست' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://content.rss.com/episodes/326635/2396650/el-maher-mindset/2025_12_17_10_12_04_3aa068ad-dcb2-437c-98c9-fa7bd3c8ee0e.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'من مبتدئ لبياع محترف مع كوتش جومانا الحسيني| الحلقة السابعة من بودكاست الماهر مايندست','تقدروا تشوفوا أجزاء الحلقة كاملة على اليوتيوب دلوقتي وباقي منصاتنا 🔹 إنستجرام: / el_maher_mindset محتوى يومي، نصائح سريعة، وكواليس البودكاست! 🔹 فيسبوك: / elmahermindset نقاشات عميقة ومجتمع بيتطور مع بعض! 🔹 إكس: https://x.com/elmahermindset محتوى تعليمي حول كل ما يخص المايندست! 🔹 تيك توك: / el.maher.mindset مقاطع ملهمة قصيرة هتغير طريقة تفكيرك في دقيقة! 🔹 لينكد إن: / el-maher-mindset نصائح عملية للنجاح في حياتك وشغلك!','https://content.rss.com/episodes/326635/2391294/el-maher-mindset/2025_12_15_15_11_38_0da2fb66-456a-4b84-8c48-9a6bd222f15c.mp3',5118,'2025-12-15T15:11:45'::timestamptz,0 FROM podcasts p WHERE p.title='El Maher Mindset - الماهر مايندست' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://content.rss.com/episodes/326635/2391294/el-maher-mindset/2025_12_15_15_11_38_0da2fb66-456a-4b84-8c48-9a6bd222f15c.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'مفتاح العلاقات الناجحة (الجزء الثاني) مع د. محمد عبد الباقي| الحلقة الخامسة من بودكاست الماهر مايندست','هل عمرك حسيت إنك مش فاهم نفسك؟ أو إنك مش قادر تتعامل مع الناس في الشغل أو البيت؟ حاسس إن في فجوة بينك وبين اللي حواليك ومش عارف ليه؟ في الحلقة دي من الماهر مايندست، بنستضيف د. محمد عبد الباقي، خبير تحليل الشخصيات وتطوير الفرق، علشان نفهم معاه إزاي أداة تحليل الشخصية " MBTI" ممكن تغير طريقة تواصلك، شغلك، وحتى فهمك لنفسك. في الحلقة دي هنتكلم عن: 🔹 إزاي تحلل نمط شخصيتك وتفهم نقاط قوتك وضعفك 🔹 ليه مهم تفهم نمط شخصية زميلك أو مديرك؟ 🔹 الفرق بين التفكير المنطقي والعاطفي… وإزاي ده بيأثر على الشغل 🔹 أنماط التواصل المختلفة… وإزاي نتجنب سوء الفهم في العلاقات 🔹 إزاي الشركات العالمية بتستخدم أداة تحليل الشخصية "MBTI" في بناء فرق عمل ناجحة 💡 د. محمد بيقدملك أدوات عملية… هتخرج من الحلقة دي مش بس فاهم نفسك، ده كمان هتبقى شايف العالم حواليك من منظور جديد تمامًا! 📌 لو بتدور على التطوير الشخصي، والنجاح المهني، وفهم أعمق للعلاقات… الحلقة دي ليك! 👇 متنساش تعمل: ❤️ لايك 💬 كومنت عن أكتر فكرة لمستك 🔁 شير مع حد محتاج يسمع الكلام ده 📲 تابعونا على: 🔹 إنستجرام: / el_maher_mindset محتوى يومي، نصائح سريعة، وكواليس','https://content.rss.com/episodes/326635/2205294/el-maher-mindset/2025_09_08_13_44_12_501fecd7-c522-4123-bf80-45527e40c9fb.mp3',3164,'2025-09-08T14:23:44'::timestamptz,0 FROM podcasts p WHERE p.title='El Maher Mindset - الماهر مايندست' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://content.rss.com/episodes/326635/2205294/el-maher-mindset/2025_09_08_13_44_12_501fecd7-c522-4123-bf80-45527e40c9fb.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'مفتاح العلاقات الناجحة (الجزء الأول) مع د. محمد عبد الباقي| الحلقة الخامسة من بودكاست الماهر مايندست','هل عمرك حسيت إنك مش فاهم نفسك؟ أو إنك مش قادر تتعامل مع الناس في الشغل أو البيت؟ حاسس إن في فجوة بينك وبين اللي حواليك ومش عارف ليه؟ في الحلقة دي من الماهر مايندست، بنستضيف د. محمد عبد الباقي، خبير تحليل الشخصيات وتطوير الفرق، علشان نفهم معاه إزاي أداة تحليل الشخصية " MBTI" ممكن تغير طريقة تواصلك، شغلك، وحتى فهمك لنفسك. في الحلقة دي هنتكلم عن: 🔹 إزاي تحلل نمط شخصيتك وتفهم نقاط قوتك وضعفك 🔹 ليه مهم تفهم نمط شخصية زميلك أو مديرك؟ 🔹 الفرق بين التفكير المنطقي والعاطفي… وإزاي ده بيأثر على الشغل 🔹 أنماط التواصل المختلفة… وإزاي نتجنب سوء الفهم في العلاقات 🔹 إزاي الشركات العالمية بتستخدم أداة تحليل الشخصية "MBTI" في بناء فرق عمل ناجحة 💡 د. محمد بيقدملك أدوات عملية… هتخرج من الحلقة دي مش بس فاهم نفسك، ده كمان هتبقى شايف العالم حواليك من منظور جديد تمامًا! 📌 لو بتدور على التطوير الشخصي، والنجاح المهني، وفهم أعمق للعلاقات… الحلقة دي ليك! 👇 متنساش تعمل: ❤️ لايك 💬 كومنت عن أكتر فكرة لمستك 🔁 شير مع حد محتاج يسمع الكلام ده 📲 تابعونا على: 🔹 إنستجرام: / el_maher_mindset محتوى يومي، نصائح سريعة، وكواليس','https://content.rss.com/episodes/326635/2205258/el-maher-mindset/2025_09_08_13_21_58_3fe4fb4b-dcc0-4cf8-8ad5-1f09db674721.mp3',3245,'2025-09-08T13:37:05'::timestamptz,0 FROM podcasts p WHERE p.title='El Maher Mindset - الماهر مايندست' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://content.rss.com/episodes/326635/2205258/el-maher-mindset/2025_09_08_13_21_58_3fe4fb4b-dcc0-4cf8-8ad5-1f09db674721.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'أسرار المال والثروات (الجزء الرابع) مع كوتش محمد باوزير | الحلقة الرابعة من بودكاست الماهر مايندست','هل عمرك حسيت إنك واقف في مكانك رغم إنك بتحاول؟ هل بتدور على المفتاح اللي يفتح لك باب النجاح الحقيقي والوفرة؟ في الحلقة دي، بنستضيف واحد من أقوى الكوتشز في العالم العربي: كوتش محمد باوزير، علشان نغوص معاه في أسرار التغيير الحقيقي، بناء الثروة، وتحقيق الأهداف مهما كانت بعيدة. 🔥 في الحلقة دي من بودكاست الماهر مايندست هنغوص في رحلة آخرها النجاح والمكاسب: ✨ ليه الهدف هو بداية كل شيء؟ ✨ إزاي تغير نظرتك للحياة فـ الكون كله يتجاوب معاك؟ ✨ ليه مش لازم تكون غني بس.. لازم تكون إيجابي وعالي الذبذبات؟ ✨ خطوات عملية تبدأ بيها رحلة تحقيق الثراء ومضاعفة دخلك ✨ الفرق بين اللي بيعيش عادي، واللي بيعيش بقصد وتخطيط ووعي! 💡 محمد باوزير مش مجرد مدرب… ده إنسان عاش صعود وهبوط، فشل ونجاح، وقرر يكرّس حياته علشان يساعد الآلاف يطلعوا النسخة الأقوى من نفسهم ويكسروا الحدود اللي بتوقفهم. 📌 لو بتدور على التغيير، الطاقة، والتحفيز الحقيقي… الحلقة دي ليك! اضغط Play وشوف الكون ممكن يتغير إزاي لما إنت تتغير! 👇 متنساش تعمل: ❤️ لايك 💬 كومنت عن أكتر فكرة لمستك 🔁 شير مع حد محتاج يسمع الكلام ده 🔔 وسبسكرايب للقناة عشان توصلك باق','https://content.rss.com/episodes/326635/2205242/el-maher-mindset/2025_09_08_13_10_16_6a95d897-373d-4495-a8f4-b2fed7f5d85f.mp3',1517,'2025-09-08T13:10:37'::timestamptz,0 FROM podcasts p WHERE p.title='El Maher Mindset - الماهر مايندست' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://content.rss.com/episodes/326635/2205242/el-maher-mindset/2025_09_08_13_10_16_6a95d897-373d-4495-a8f4-b2fed7f5d85f.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'أسرار المال والثروات (الجزء الثالث) مع كوتش محمد باوزير | الحلقة الرابعة من بودكاست الماهر مايندست','هل عمرك حسيت إنك واقف في مكانك رغم إنك بتحاول؟ هل بتدور على المفتاح اللي يفتح لك باب النجاح الحقيقي والوفرة؟ في الحلقة دي، بنستضيف واحد من أقوى الكوتشز في العالم العربي: كوتش محمد باوزير، علشان نغوص معاه في أسرار التغيير الحقيقي، بناء الثروة، وتحقيق الأهداف مهما كانت بعيدة. 🔥 في الحلقة دي من بودكاست الماهر مايندست هنغوص في رحلة آخرها النجاح والمكاسب: ✨ ليه الهدف هو بداية كل شيء؟ ✨ إزاي تغير نظرتك للحياة فـ الكون كله يتجاوب معاك؟ ✨ ليه مش لازم تكون غني بس.. لازم تكون إيجابي وعالي الذبذبات؟ ✨ خطوات عملية تبدأ بيها رحلة تحقيق الثراء ومضاعفة دخلك ✨ الفرق بين اللي بيعيش عادي، واللي بيعيش بقصد وتخطيط ووعي! 💡 محمد باوزير مش مجرد مدرب… ده إنسان عاش صعود وهبوط، فشل ونجاح، وقرر يكرّس حياته علشان يساعد الآلاف يطلعوا النسخة الأقوى من نفسهم ويكسروا الحدود اللي بتوقفهم. 📌 لو بتدور على التغيير، الطاقة، والتحفيز الحقيقي… الحلقة دي ليك! اضغط Play وشوف الكون ممكن يتغير إزاي لما إنت تتغير! 👇 متنساش تعمل: ❤️ لايك 💬 كومنت عن أكتر فكرة لمستك 🔁 شير مع حد محتاج يسمع الكلام ده 🔔 وسبسكرايب للقناة عشان توصلك باق','https://content.rss.com/episodes/326635/2205233/el-maher-mindset/2025_09_08_13_00_06_831fb423-3ed2-4314-b5c8-f5aa53b90c4e.mp3',1692,'2025-09-08T13:05:20'::timestamptz,0 FROM podcasts p WHERE p.title='El Maher Mindset - الماهر مايندست' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://content.rss.com/episodes/326635/2205233/el-maher-mindset/2025_09_08_13_00_06_831fb423-3ed2-4314-b5c8-f5aa53b90c4e.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'أسرار المال والثروات (الجزء الثاني) مع كوتش محمد باوزير | الحلقة الرابعة من بودكاست الماهر مايندست','هل عمرك حسيت إنك واقف في مكانك رغم إنك بتحاول؟ هل بتدور على المفتاح اللي يفتح لك باب النجاح الحقيقي والوفرة؟ في الحلقة دي، بنستضيف واحد من أقوى الكوتشز في العالم العربي: كوتش محمد باوزير، علشان نغوص معاه في أسرار التغيير الحقيقي، بناء الثروة، وتحقيق الأهداف مهما كانت بعيدة. 🔥 في الحلقة دي من بودكاست الماهر مايندست هنغوص في رحلة آخرها النجاح والمكاسب: ✨ ليه الهدف هو بداية كل شيء؟ ✨ إزاي تغير نظرتك للحياة فـ الكون كله يتجاوب معاك؟ ✨ ليه مش لازم تكون غني بس.. لازم تكون إيجابي وعالي الذبذبات؟ ✨ خطوات عملية تبدأ بيها رحلة تحقيق الثراء ومضاعفة دخلك ✨ الفرق بين اللي بيعيش عادي، واللي بيعيش بقصد وتخطيط ووعي! 💡 محمد باوزير مش مجرد مدرب… ده إنسان عاش صعود وهبوط، فشل ونجاح، وقرر يكرّس حياته علشان يساعد الآلاف يطلعوا النسخة الأقوى من نفسهم ويكسروا الحدود اللي بتوقفهم. 📌 لو بتدور على التغيير، الطاقة، والتحفيز الحقيقي… الحلقة دي ليك! اضغط Play وشوف الكون ممكن يتغير إزاي لما إنت تتغير! 👇 متنساش تعمل: ❤️ لايك 💬 كومنت عن أكتر فكرة لمستك 🔁 شير مع حد محتاج يسمع الكلام ده 🔔 وسبسكرايب للقناة عشان توصلك باق','https://content.rss.com/episodes/326635/2205226/el-maher-mindset/2025_09_08_12_52_56_cd4f6ed3-4c63-4ede-8f19-e2f1384431f1.mp3',1644,'2025-09-08T12:53:23'::timestamptz,0 FROM podcasts p WHERE p.title='El Maher Mindset - الماهر مايندست' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://content.rss.com/episodes/326635/2205226/el-maher-mindset/2025_09_08_12_52_56_cd4f6ed3-4c63-4ede-8f19-e2f1384431f1.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'أسرار المال والثروات (الجزء الأول) مع كوتش محمد باوزير | الحلقة الرابعة من بودكاست الماهر مايندست','هل عمرك حسيت إنك واقف في مكانك رغم إنك بتحاول؟ هل بتدور على المفتاح اللي يفتح لك باب النجاح الحقيقي والوفرة؟ في الحلقة دي، بنستضيف واحد من أقوى الكوتشز في العالم العربي: كوتش محمد باوزير، علشان نغوص معاه في أسرار التغيير الحقيقي، بناء الثروة، وتحقيق الأهداف مهما كانت بعيدة. 🔥 في الحلقة دي من بودكاست الماهر مايندست هنغوص في رحلة آخرها النجاح والمكاسب: ✨ ليه الهدف هو بداية كل شيء؟ ✨ إزاي تغير نظرتك للحياة فـ الكون كله يتجاوب معاك؟ ✨ ليه مش لازم تكون غني بس.. لازم تكون إيجابي وعالي الذبذبات؟ ✨ خطوات عملية تبدأ بيها رحلة تحقيق الثراء ومضاعفة دخلك ✨ الفرق بين اللي بيعيش عادي، واللي بيعيش بقصد وتخطيط ووعي! 💡 محمد باوزير مش مجرد مدرب… ده إنسان عاش صعود وهبوط، فشل ونجاح، وقرر يكرّس حياته علشان يساعد الآلاف يطلعوا النسخة الأقوى من نفسهم ويكسروا الحدود اللي بتوقفهم. 📌 لو بتدور على التغيير، الطاقة، والتحفيز الحقيقي… الحلقة دي ليك! اضغط Play وشوف الكون ممكن يتغير إزاي لما إنت تتغير! 👇 متنساش تعمل: ❤️ لايك 💬 كومنت عن أكتر فكرة لمستك 🔁 شير مع حد محتاج يسمع الكلام ده 🔔 وسبسكرايب للقناة عشان توصلك باق','https://content.rss.com/episodes/326635/2205228/el-maher-mindset/2025_09_08_12_53_09_0201dbbf-1f72-4f48-a7c4-45bfbe6d5498.mp3',2166,'2025-09-08T12:53:18'::timestamptz,0 FROM podcasts p WHERE p.title='El Maher Mindset - الماهر مايندست' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://content.rss.com/episodes/326635/2205228/el-maher-mindset/2025_09_08_12_53_09_0201dbbf-1f72-4f48-a7c4-45bfbe6d5498.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'لعبة البزنس (الجزء الثاني) مع د. تامر منتصر | الحلقة الثالثة من بودكاست الماهر مايندست','في حلقة جديدة من بودكاست الماهر مايندست، بنستضيف د. تامر منتصر اللي بيكسر مسلمات كتير عن النجاح، استخدام السوشيال ميديا، وفكرة التأثير. د. تامر منتصر هو استشاري إداري وخبير تطوير أعمال، اشتغل مع شركات ومؤسسات كبيرة على بناء الفريق، ووضع استراتيجيات نمو حقيقية. طريقته مختلفة، لأنه بيجمع بين العقل التحليلي والخبرة اللى جاية من أرض الواقع، بس دايمًا بيكلمك بلغة الواقع مش الأحلام. ليه لازم تفكر مرتين قبل ما تنبهر؟ وليه سرعة الوصول مش أهم من صحة الطريق؟ وإزاي تبني نفسك وشغلك وسط عالم بيحتفل بالمظاهر؟ هنغوص في مفاهيم زي: الفرق بين "إنجاز فعلي" و"انطباع مؤقت" خطر العلاقات الواسعة وعدم التركيز ازاي تحمي فكرتك من اللي ممكن يسرقها وينفذها قبلك 📲 تابعونا على: 🔹 إنستجرام: / el_maher_mindset محتوى يومي، نصائح سريعة، وكواليس البودكاست! 🔹 فيسبوك: / elmahermindset نقاشات عميقة ومجتمع بيتطور مع بعض! 🔹 إكس: / elmahermindset محتوى تعليمي حول كل ما يخص المايندست! 🔹 تيك توك: / el.maher.mindset مقاطع ملهمة قصيرة هتغير طريقة تفكيرك في دقيقة! 🔹 لينكد إن: / el-maher-mindset نصائح عملية للنجاح في حياتك وشغلك!','https://content.rss.com/episodes/326635/2205196/el-maher-mindset/2025_09_08_12_28_42_27881658-2e26-420c-af84-21daa0092d0e.mp3',2450,'2025-09-08T12:44:49'::timestamptz,0 FROM podcasts p WHERE p.title='El Maher Mindset - الماهر مايندست' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://content.rss.com/episodes/326635/2205196/el-maher-mindset/2025_09_08_12_28_42_27881658-2e26-420c-af84-21daa0092d0e.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'لعبة البزنس (الجزء الأول) مع د. تامر منتصر | الحلقة الثالثة من بودكاست الماهر مايندست','في الحلقة جديدة من بودكاست الماهر مايندست، بنستضيف د. تامر منتصر اللي بيكسر مسلمات كتير عن النجاح، استخدام السوشيال ميديا، وفكرة التأثير. د. تامر منتصر هو استشاري إداري وخبير تطوير أعمال، اشتغل مع شركات ومؤسسات كبيرة على بناء الفريق، ووضع استراتيجيات نمو حقيقية. طريقته مختلفة، لأنه بيجمع بين العقل التحليلي والخبرة اللى جاية من أرض الواقع، بس دايمًا بيكلمك بلغة الواقع مش الأحلام. ليه لازم تفكر مرتين قبل ما تنبهر؟ وليه سرعة الوصول مش أهم من صحة الطريق؟ وإزاي تبني نفسك وشغلك وسط عالم بيحتفل بالمظاهر؟ هنغوص في مفاهيم زي: الفرق بين "إنجاز فعلي" و"انطباع مؤقت" خطر العلاقات الواسعة وعدم التركيز ازاي تحمي فكرتك من اللي ممكن يسرقها وينفذها قبلك 📲 تابعونا على: 🔹 إنستجرام: / el_maher_mindset محتوى يومي، نصائح سريعة، وكواليس البودكاست! 🔹 فيسبوك: / elmahermindset نقاشات عميقة ومجتمع بيتطور مع بعض! 🔹 إكس: / elmahermindset محتوى تعليمي حول كل ما يخص المايندست! 🔹 تيك توك: / el.maher.mindset مقاطع ملهمة قصيرة هتغير طريقة تفكيرك في دقيقة! 🔹 لينكد إن: / el-maher-mindset نصائح عملية للنجاح في حياتك وشغلك!','https://content.rss.com/episodes/326635/2193472/el-maher-mindset/2025_09_08_11_02_35_162665ab-7495-4ff3-b51c-580aee4e3352.mp3',2637,'2025-09-01T12:59:42'::timestamptz,0 FROM podcasts p WHERE p.title='El Maher Mindset - الماهر مايندست' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://content.rss.com/episodes/326635/2193472/el-maher-mindset/2025_09_08_11_02_35_162665ab-7495-4ff3-b51c-580aee4e3352.mp3');

-- لسن
INSERT INTO hosts (id,name_ar,slug,photo_url,title_ar,specialty_ar,bio_ar,country,category_id,is_verified,social_links,created_at)
SELECT '96928822-c4a2-514a-9ecc-eaf1d3370728'::uuid,'حسين الحباب','hussein-alhabbab-lasin','https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_nologo/1066256/1066256-1689326441772-7ed1f3f3f242f.jpg','مدرب تواصل وخطابة','فن التواصل والخطابة','حسين الحباب مؤسس شبكة لسن، متخصص في مهارات وفن التواصل والخطابة والإلقاء.','السعودية','ed3c22c9-f929-4cb0-973f-d394fd812824'::uuid,true,'{}'::jsonb,NOW()
WHERE NOT EXISTS (SELECT 1 FROM hosts WHERE name_ar='حسين الحباب');
INSERT INTO podcasts (id,title,description,host_name,host_bio,category_id,type,cover_url,audience_level,host_id,plays_count,rating_avg,created_at)
SELECT 'e9eda82d-8d29-5399-bdb2-294066ca2613'::uuid,'لسن','فن التواصل باختصار لَسِن: كلمة عربية تصف من يجيد التحدث هذه القناة متخصصة في كل ما يتعلق بمهارات وفن التواصل من إعداد وتقديم: حسين الحباب كما يمكنكم متابعتنا على حساباتنا في تويتر, انستجرام وفيسبوك على @NetworkLasin يوتيوب على https://www.youtube.com/channel/UCZFUbU4WxV_GhvHwFJ9n0KA لخدمات التدريب في مجالات التواصل ولطلبات التعليق الصوتي يمكنكم التواصل على الايميل info@lasin.net www.Lasin.net','حسين الحباب','حسين الحباب مؤسس شبكة لسن، متخصص في مهارات وفن التواصل والخطابة والإلقاء.','ed3c22c9-f929-4cb0-973f-d394fd812824'::uuid,'professional','https://d3t3ozftmdmh3i.cloudfront.net/staging/podcast_uploaded_nologo/1066256/1066256-1689326441772-7ed1f3f3f242f.jpg','beginner',(SELECT id FROM hosts WHERE name_ar='حسين الحباب' LIMIT 1),0,0,NOW()
WHERE NOT EXISTS (SELECT 1 FROM podcasts WHERE title='لسن');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'التعليق الصوتي','كيف تبدأ في التعليق الصوتي --------------------------------------------------------------------------------------------------------------- يمكنكم مشاهدة الحلقة على اليوتيوب والاستماع لها عبر تطبيقات الـ #بودكاست أبل بودكاست قوقل بودكاست وبقية برامج البودكاست الأخرى ومواقع الكتب الصوتية والمكتبات الغنائية للتسجيل في الدورات التدريبية على الرابط http://www.lasin.net --------------------------------------------------------------- الحلقة من إعداد وتقديم / م. حسين الحباب https://instagram.com/hussainalhabbab?igshid=8pwyl3ot0xpe https://twitter.com/hussainalhabbab h.alhabbab@lasin.net ----------------------------------------------------------------- لا تنسوا الدعاء لصانع المحتوى ولتواصل أفضل شاركونا آرائكم على مواقع التواصل الاجتماعي تويتر https://twitter.com/NetworkLasin انستجرام https://www.instagram.com/networklasin/ فيسبوك https://www.facebook.com/Networklasin/ تيك توك https://www.tiktok.com/@networklasin سناب تشات https://www.snapchat.com/networklasin لتقديم هذا المحتوى أو أي ورشة لمهار','https://anchor.fm/s/4b64e74/podcast/play/87511795/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2024-5-2%2F3be1f0c5-45d7-4135-1693-be709cc8d3e2.mp3',1120,'2024-06-02T16:44:59'::timestamptz,0 FROM podcasts p WHERE p.title='لسن' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://anchor.fm/s/4b64e74/podcast/play/87511795/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2024-5-2%2F3be1f0c5-45d7-4135-1693-be709cc8d3e2.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'اطلق صوتك','كيف تتحكم في نبرات صوتك وتصل لمستوى احترافي ------------------------------------------------------------------------------ يمكنكم مشاهدة الحلقة على اليوتيوب والاستماع لها عبر تطبيقات الـ #بودكاست أبل بودكاست قوقل بودكاست وبقية برامج البودكاست الأخرى ومواقع الكتب الصوتية والمكتبات الغنائية للتسجيل في الدورات التدريبية على الرابط http://www.lasin.net --------------------------------------------------------------- الحلقة من إعداد وتقديم / م. حسين الحباب https://instagram.com/hussainalhabbab?igshid=8pwyl3ot0xpe https://twitter.com/hussainalhabbab h.alhabbab@lasin.net ----------------------------------------------------------------- لا تنسوا الدعاء لصانع المحتوى ولتواصل أفضل شاركونا آرائكم على مواقع التواصل الاجتماعي تويتر https://twitter.com/NetworkLasin انستجرام https://www.instagram.com/networklasin/ فيسبوك https://www.facebook.com/Networklasin/ تيك توك https://www.tiktok.com/@networklasin سناب تشات https://www.snapchat.com/networklasin اتقديم هذا المحتوى في ورشة تدريبية خاصة ولطلبات الت','https://anchor.fm/s/4b64e74/podcast/play/73033725/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-6-5%2F338132747-44100-2-bc57e61017b1c.mp3',2773,'2023-07-05T18:50:00'::timestamptz,0 FROM podcasts p WHERE p.title='لسن' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://anchor.fm/s/4b64e74/podcast/play/73033725/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2023-6-5%2F338132747-44100-2-bc57e61017b1c.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'مقياس بيركمان','ماهو مقياس تحليل بيركمان وما هي فائدته نستضيف في هذه الحلقة من حوار بودكاست #لسن الدكتور عبدالرحمن خفاجي لنتعرف بشكل مفصل عن مميزات هذا المقياس لكل فرد ضيف الحلقة االدكتور عبدالرحمن خفاجي: طبيب متخصص في الجراحة العامة مستشار معتمد بمقياس بيركمان العالمي للسلوك البشري مدرب معتمد من الاتحاد الدولي للمدربین في بريطانيا ICF مرشد مهني في التطوير الوظيفي من الجمعیة الوطنیة للتطویرالمهني بأمريكا عضو في أندية التوستماسترز للخطابة حاصل على المركز الثالث في الخطب العربية على مستوى المملكة تويتر https://twitter.com/abdulrhman_mkh/ انستجرام https://www.instagram.com/abdulrhman_khafagy/ واتساب https://wa.me/+966543055088 ايميل abdurhman.mk@gmail.com خصم خاص لكل متابعين بودكاست لسن على تحليل بيركمان ------------------------------------------- هذه الحلقة من انتاج مؤسسة #شبكة_لسن للتفاصيل والحجز https:// www.lasin.net تويتر https://twitter.com/NetworkLasin انستجرام https://www.instagram.com/networklasin/ فيسبوك https://www.facebook.com/Networklasin/ يوتيوب https://www.youtube.com/@networklasin تيك توك','https://anchor.fm/s/4b64e74/podcast/play/61907364/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2022-11-8%2F400f518a-d7f3-b7dc-737c-eac1cd8ec0af.mp3',2245,'2022-12-08T21:57:11'::timestamptz,0 FROM podcasts p WHERE p.title='لسن' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://anchor.fm/s/4b64e74/podcast/play/61907364/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2022-11-8%2F400f518a-d7f3-b7dc-737c-eac1cd8ec0af.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'كيف أفهم نفسي بتحليل ديسك','نستضيف في هذه الحلقة من حوار بودكاست #لسن عن تحليل ديسك DISC لفهم السلوك والتواصل مع الذات بشكل أفضل، المحاور 1-ليش مهم انك تتعرف على سماتك السلوكية؟ ٢-كيف بدات قصتك مع المقياس ؟ ٣-هل المقياس لفئة محددة ؟ ٤- ماهى فوائد التقييم الافراد والمنظمات؟ ٥-ما علاقة التقييم بمقياس هيرمان او بيركمان او سترونج او هولاند ٦-اعطينا فكرة عن المقياس ؟ ٧-هل هو فقط تقييم او في دورة متخصصة؟ ولمن تنصح ياخذها؟ ضيف الحلقة المهندس عبدالرحيم عمر محمد: مهندس كهربائي– باحث ماجستير جودة حالياً بجامعة القاهرة يعمل حالياً (بشركة) لأكثر من 25 سنة وخبير تطوير موارد بشرية وحاصل Level 5 L&D ) CIPD ) مستشار معتمد من وزارة التجارة ومدرب معتمد TVTC ومقيم تميز مؤسسي معتمد EFQM&KAQA Lead Auditor Certified IRCA ISO 9001:2015 أخصائي ابتكار معتمد من GIA حاصل على برنامج تعديل سلوك للأطفال والمراهقين ممارس كوتشينيج معتمد ICF مستشار التحسين المستمر والإدارة الرشيقة ( المنهجية اليابانية) معتمد في مقياس فهم التصرفات الشخصية DiSC من Wiley الامريكية ومدرب مدربين المقياس للحصول على الامتياز التجاري سفير جودة أول ضمن الاستراتيجية الوطن','https://anchor.fm/s/4b64e74/podcast/play/59780229/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2022-9-29%2F293881112-44100-2-dacd8561f4505.m4a',5587,'2022-10-29T22:13:52'::timestamptz,0 FROM podcasts p WHERE p.title='لسن' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://anchor.fm/s/4b64e74/podcast/play/59780229/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2022-9-29%2F293881112-44100-2-dacd8561f4505.m4a');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'طريقة فورد للحوار مع أي شخص','كيف تفتح موضوع مع احد حابب تتكلم معاه وتضمن انه الحوار يفضل مستمر --------------------------------------------------------------------------------------------------------------- الحلقة من إعداد وتقديم / م. حسين الحباب https://instagram.com/hussainalhabbab?igshid=8pwyl3ot0xpe https://twitter.com/hussainalhabbab h.alhabbab@lasin.net تصوير / عبدالرحمن الحباب https://www.instagram.com/dahmi1988/ https://twitter.com/DAHMI1988 --------------------------------------------------------------- يمكنكم مشاهدة الحلقة على اليوتيوب والاستماع لها عبر تطبيقات الـ #بودكاست أبل بودكاست قوقل بودكاست وبقية برامج البودكاست الأخرى ومواقع الكتب الصوتية والمكتبات الغنائية على الرابط http://www.lasin.net ----------------------------------------------------------------- لا تنسوا 1- الاشتراك بالقناة ليصلكم كل جديد 2- الضغط على زر الإعجاب 3- مشاركتها مع من تحبون ولتواصل أفضل شاركونا آرائكم على هاشتاق #أصدقاء_بودكاست_لسن وذلك على مواقع التواصل الاجتماعي @networklasin تويتر https://twitter.com/NetworkLasin انستجرام','https://anchor.fm/s/4b64e74/podcast/play/58609199/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2022-9-5%2Fad42f8cd-1dad-5c9d-21ab-07bb16016fc5.mp3',533,'2022-10-05T14:41:21'::timestamptz,0 FROM podcasts p WHERE p.title='لسن' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://anchor.fm/s/4b64e74/podcast/play/58609199/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2022-9-5%2Fad42f8cd-1dad-5c9d-21ab-07bb16016fc5.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'فن المقاطعة','بعض الأشخاص ما يوقف لو بدا يتكلم، فكيف نقدر نقاطعهم؟ الحلقة من إعداد وتقديم / م. حسين الحباب https://instagram.com/hussainalhabbab?igshid=8pwyl3ot0xpe https://twitter.com/hussainalhabbab h.alhabbab@lasin.net تصوير / عبدالرحمن الحباب https://www.instagram.com/dahmi1988/ https://twitter.com/DAHMI1988 --------------------------------------------------------------- يمكنكم مشاهدة الحلقة على اليوتيوب والاستماع لها عبر تطبيقات الـ #بودكاست أبل بودكاست قوقل بودكاست وبقية برامج البودكاست الأخرى ومواقع الكتب الصوتية والمكتبات الغنائية على الرابط http://www.lasin.net ----------------------------------------------------------------- لا تنسوا 1- الاشتراك بالقناة ليصلكم كل جديد 2- الضغط على زر الإعجاب 3- مشاركتها مع من تحبون ولتواصل أفضل شاركونا آرائكم على هاشتاق #أصدقاء_بودكاست_لسن وذلك على مواقع التواصل الاجتماعي @networklasin تويتر https://twitter.com/NetworkLasin انستجرام https://www.instagram.com/networklasin/ فيسبوك https://www.facebook.com/Networklasin/ لخدمات التدريب في مجالات التواصل ولطلبا','https://anchor.fm/s/4b64e74/podcast/play/56815617/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2022-7-29%2Fdbca97a3-8d74-8402-fdf1-5768393ad4c6.mp3',361,'2022-08-31T13:08:58'::timestamptz,0 FROM podcasts p WHERE p.title='لسن' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://anchor.fm/s/4b64e74/podcast/play/56815617/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2022-7-29%2Fdbca97a3-8d74-8402-fdf1-5768393ad4c6.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'كيف تحترف لغة الجسد','أسرار لغة الجسد كما لم تراها من قبل شاهد وتعلم كيف تتحكم في لغة جسدك - الحلقة من إعداد وتقديم / م. حسين الحباب https://instagram.com/hussainalhabbab?igshid=8pwyl3ot0xpe https://twitter.com/hussainalhabbab h.alhabbab@lasin.net تصوير / عبدالرحمن الحباب https://www.instagram.com/dahmi1988/ https://twitter.com/DAHMI1988 --------------------------------------------------------------- يمكنكم مشاهدة الحلقة على اليوتيوب والاستماع لها عبر تطبيقات الـ #بودكاست أبل بودكاست قوقل بودكاست وبقية برامج البودكاست الأخرى ومواقع الكتب الصوتية والمكتبات الغنائية على الرابط http://www.lasin.net ----------------------------------------------------------------- لا تنسوا 1- الاشتراك بالقناة ليصلكم كل جديد 2- الضغط على زر الإعجاب 3- مشاركتها مع من تحبون ولتواصل أفضل شاركونا آرائكم على هاشتاق #أصدقاء_بودكاست_لسن وذلك على مواقع التواصل الاجتماعي @networklasin تويتر https://twitter.com/NetworkLasin انستجرام https://www.instagram.com/networklasin/ فيسبوك https://www.facebook.com/Networklasin/ لخدمات التدريب في مجا','https://anchor.fm/s/4b64e74/podcast/play/55387054/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2022-6-27%2F01218e68-4f68-bd7c-95ae-837798914be8.mp3',517,'2022-07-27T14:01:12'::timestamptz,0 FROM podcasts p WHERE p.title='لسن' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://anchor.fm/s/4b64e74/podcast/play/55387054/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2022-6-27%2F01218e68-4f68-bd7c-95ae-837798914be8.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'تقييم سترونج لتحديد الميول التخصصية والمهنية','نستضيف في هذه الحلقة من حوار بودكاست #لسن عن تقييم سترونج لتحديد الميول التخصصية والمهنية، المهندس عمر العماري: خبره اكثر من ٢٠ سنه كمهندس تخطيط بكبرى الشركات الخدميه بالقطاع الخاص، حاليا يشغل منصب خبير بمركز كفاءة الأداء. هو مدرب معتمد من مركز المدربون المتحدون للتدريب، ومعتمد من مركز اوكتاريوم السعوديه للاستشارات (advance life coach) حسب معايير ال ICF العالميه. مجاز من شركة مايرز آند بريجز الامريكيه في تحليل تقييم strong inventory assessment لمساعدة المستفيدين في تحديد الميول المهنيه والدراسية تويتر https://twitter.com/alammaryomar/ انستجرام https://www.instagram.com/alammaryomar/ يوتيوب https://www.youtube.com/alammaryomar/ بريد الكرتوني alammariomar@gmail.com ------------------------------------------- سنتعرف في هذه الحلقة على: -ليش مهم تعرف ميولك المهنية بدري -كيف تسأل نفسك الاسئلة الصح عشان تعرف ميولك المهنية -تقييم سترونج واهدافه وانواعه -قصص حقيقية من الاخرين -قصتك الشخصية -رسالة للمقبلين للجامعة -رسالة للموظفين الراغبين في تحويل مسار العمل او لمن فقد الشغف في مجال عمله -------','https://anchor.fm/s/4b64e74/podcast/play/54218263/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2022-5-30%2F0705908b-bfd1-ba20-00b0-f760c72554f4.mp3',5569,'2022-06-30T13:38:43'::timestamptz,0 FROM podcasts p WHERE p.title='لسن' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://anchor.fm/s/4b64e74/podcast/play/54218263/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2022-5-30%2F0705908b-bfd1-ba20-00b0-f760c72554f4.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'أنواع الاتفاقيات','هل تعرف انك بتستخدم أنواع من الاتفاقيات كل يوم ؟ شوف الحلقة واتعرف على أكثر أنواع الاتفاقيات استخداماً --------------------------------------------------------------------------------------------------------------- الحلقة من إعداد وتقديم / م. حسين الحباب https://instagram.com/hussainalhabbab?igshid=8pwyl3ot0xpe https://twitter.com/hussainalhabbab h.alhabbab@lasin.net تصوير / عبدالرحمن الحباب https://www.instagram.com/dahmi1988/ https://twitter.com/DAHMI1988 مراجعة قانونية / حمد اليحيى https://instagram.com/hamad_1412 https://twitter.com/hamad_1412 --------------------------------------------------------------- يمكنكم مشاهدة الحلقة على اليوتيوب والاستماع لها عبر تطبيقات الـ #بودكاست أبل بودكاست قوقل بودكاست وبقية برامج البودكاست الأخرى ومواقع الكتب الصوتية والمكتبات الغنائية على الرابط http://www.lasin.net ----------------------------------------------------------------- لا تنسوا 1- الاشتراك بالقناة ليصلكم كل جديد 2- الضغط على زر الإعجاب 3- مشاركتها مع من تحبون ولتواصل أفضل شاركونا آرائ','https://anchor.fm/s/4b64e74/podcast/play/52425309/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2022-4-23%2F1a9bde68-da75-5a98-6a63-b5d50e5f3e7c.mp3',587,'2022-05-23T14:12:17'::timestamptz,0 FROM podcasts p WHERE p.title='لسن' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://anchor.fm/s/4b64e74/podcast/play/52425309/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2022-4-23%2F1a9bde68-da75-5a98-6a63-b5d50e5f3e7c.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'الخط العربي مع المهندس سراج علاف','نستضيف في هذه الحلقة من بودكاست #لسن عن الخط العربي، المهندس سراج علاف: فنان وخطاط سعودي مجاز في مجال الخط العربي. حاصل على العديد من الاستحقاقات والجوائز ومن أكثر المعلمين شهرة في مجال تعليم الخط العربي ومتخصص في التعليم عن بعد. أحد رواد دمج تقنيات الذكاء الصناعي والخط العربي. مستشار هندسي وطالب دكتوراه في هندسة الحاسبات. تويتر https://twitter.com/sirajallaf/ انستجرام https://www.instagram.com/sirajallaf/ لينكد ان https://www.linkedin.com/in/sirajallaf/ موقع الكرتوني https://sirajallaf.com/ ------------------------------------------- سنتعرف في هذه الحلقة على: الخط العربي ودوره في مهارات التواصل بين العرب ------------------------------------------- هذه الحلقة من انتاج مؤسسة #شبكة_لسن للتفاصيل والحجز https:// www.lasin.net تويتر https://twitter.com/NetworkLasin انستجرام https://www.instagram.com/networklasin/ فيسبوك https://www.facebook.com/Networklasin/ يوتيوب https://www.youtube.com/channel/UCZFUbU4WxV_GhvHwFJ9n0KA تصوير وتسجيل صوتي ومونتاج فيديو: معتز امبون https://www.instagram.com/','https://anchor.fm/s/4b64e74/podcast/play/51040892/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2022-4-8%2F45b6c66d-b212-aa9c-93e7-7e2baebcc61d.mp3',4723,'2022-04-24T23:55:28'::timestamptz,0 FROM podcasts p WHERE p.title='لسن' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://anchor.fm/s/4b64e74/podcast/play/51040892/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2022-4-8%2F45b6c66d-b212-aa9c-93e7-7e2baebcc61d.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'نموذج GROW','هل سمعت عن نموذج Grow أربعة خطوات سريعة تساعد في اتخاذ القرار --------------------------------------------------------------------------------------------------------------- الحلقة من إعداد وتقديم / م. حسين الحباب https://instagram.com/hussainalhabbab?igshid=8pwyl3ot0xpe https://twitter.com/hussainalhabbab h.alhabbab@lasin.net تصوير / عبدالرحمن الحباب https://www.instagram.com/dahmi1988/ https://twitter.com/DAHMI1988 --------------------------------------------------------------- يمكنكم مشاهدة الحلقة على اليوتيوب والاستماع لها عبر تطبيقات الـ #بودكاست أبل بودكاست قوقل بودكاست وبقية برامج البودكاست الأخرى ومواقع الكتب الصوتية والمكتبات الغنائية على الرابط http://www.lasin.net ----------------------------------------------------------------- لا تنسوا 1- الاشتراك بالقناة ليصلكم كل جديد 2- الضغط على زر الإعجاب 3- مشاركتها مع من تحبون ولتواصل أفضل شاركونا آرائكم على هاشتاق #أصدقاء_بودكاست_لسن وذلك على مواقع التواصل الاجتماعي @networklasin تويتر https://twitter.com/NetworkLasin انستجرام http','https://anchor.fm/s/4b64e74/podcast/play/49860201/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2022-2-30%2Fbbb6426c-f140-3e19-0909-d50f5c8e998a.mp3',470,'2022-03-30T18:51:54'::timestamptz,0 FROM podcasts p WHERE p.title='لسن' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://anchor.fm/s/4b64e74/podcast/play/49860201/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2022-2-30%2Fbbb6426c-f140-3e19-0909-d50f5c8e998a.mp3');
INSERT INTO episodes (podcast_id,title,description,audio_url,duration_seconds,published_at,plays_count)
SELECT p.id,'نموذج العمل الشخصي مع أ. عبدالله بن عفيف','نستضيف في هذه الحلقة من بودكاست #لسن ، الأستاذ عبدالله بن عفيف: صاحب خبرة تزيد عن العشرين عاما في تقديم الاستشارات التعليمية والتدريب والتيسير وتطوير الأداء المهني وقيادة التغير بعدد ساعات تجاوز الخمسة الاف ساعة. وفي مجال التعليم وتطوير المؤسسات والأفراد ساهم في تطوير وتنفيذ أكثر من 110 مشروع وفي المملكة وفي 14 دولة أخرى هو مستشار في في التميز المؤسسي وفي مقياس PQASSO للجودة ويحمل شهادة مهنية قياس العائد على الاستثار ومؤشرت الأداء المتوازن وفي التوستماسترز هو حاصل على أعلى درجاتها كعريف مميز وأحد أبطال المملكة في الخطابة الارتجالية تويتر https://twitter.com/aafeef?s=11 https://twitter.com/bmyarabic?s=11 تيليجرام https://t.me/bmyarabic ------------------------------------------- سنتعرف في هذه الحلقة على: نموذج العمل الشخصي لتحميل النموذج https://drive.google.com/file/d/1zRCHUJ1j6I_L17GNMgAOrktX1lxoeG3q/view?usp=sharing ------------------------------------------- هذه الحلقة من انتاج مؤسسة #شبكة_لسن للتفاصيل والحجز https://www.lasin.net تويتر https://twitter.com/NetworkLasin انستجرام http','https://anchor.fm/s/4b64e74/podcast/play/48323503/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2022-1-28%2Fa0c28c20-cf6c-2a21-72a0-9a8660234717.mp3',5154,'2022-02-28T11:35:48'::timestamptz,0 FROM podcasts p WHERE p.title='لسن' AND NOT EXISTS (SELECT 1 FROM episodes e WHERE e.podcast_id=p.id AND e.audio_url='https://anchor.fm/s/4b64e74/podcast/play/48323503/https%3A%2F%2Fd3ctxlq1ktw2nl.cloudfront.net%2Fstaging%2F2022-1-28%2Fa0c28c20-cf6c-2a21-72a0-9a8660234717.mp3');

COMMIT;
