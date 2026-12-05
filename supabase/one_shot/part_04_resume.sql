-- Resume after the part 04 episodes.image_url failure.
-- Run only when resuming from the first migration listed below.
-- Files in order:
--   20261125180100_real_series_covers.sql
--   20261125185000_truthful_featured_hosts.sql
--   20261125190000_admin_dashboard.sql
--   20261125193500_use_official_ahmed_abdelmoneim_photo.sql
--   20261125201500_add_ahmed_arabi_presenter.sql
--   20261125210000_add_basel_mounes_presenter.sql
--   20261126120000_add_ibrahim_hegazy_presenter.sql
--   20261126130000_repair_listening_time.sql
--   20261126140000_fix_xp_levels.sql
--   20261126150000_add_hesham_esmat_presenter.sql
--   20261126160000_seed_missions_safe.sql
--   20261126170000_auto_assign_daily_missions.sql
--   20261126180000_upgrade_mission_catalogue.sql
--   20261126210000_cleanup_empty_learning_paths.sql
--   20261127120000_admin_lifetime_listening.sql
--   20261127130000_repair_daily_mission_assignment.sql
--   20261127140000_expanded_learning_paths.sql
--   20261127140100_fix_listening_accounting.sql



-- ============================================================
-- FILE: 20261125180100_real_series_covers.sql
-- ============================================================

-- Replace portraits reused as series artwork with the real cover of each show.
-- Idempotent: safe to run more than once.

BEGIN;

ALTER TABLE public.episodes
  ADD COLUMN IF NOT EXISTS image_url text;

-- د. أحمد عبد المنعم — artwork of the playlists linked from the imported feeds.
UPDATE public.podcasts
SET cover_url = 'https://i.ytimg.com/vi/PCvkBlD_wvs/maxresdefault.jpg'
WHERE id = '0fec59ca-1f6e-52a8-af96-bab6c7c57bce'; -- تربويات

UPDATE public.podcasts
SET cover_url = 'https://i.ytimg.com/vi/FD2pnGsMEcY/maxresdefault.jpg'
WHERE id = 'b22031ab-10ac-5f81-9f92-ff1f8cd0035f'; -- عن القرآن

UPDATE public.podcasts
SET cover_url = 'https://i.ytimg.com/vi/U_BAOVorAnQ/maxresdefault.jpg'
WHERE id = '07d7b7ba-b3a0-5d81-b4db-7ea06b6352ad'; -- هدى للناس

-- عبد الرحمن منصور — artwork of the matching series/episodes.
UPDATE public.podcasts
SET cover_url = 'https://i.ytimg.com/vi/TyaO8XGQp5g/sddefault.jpg'
WHERE id = '6d2b4b52-fa59-5699-bc59-2e16a7fd08a0'; -- الناس والسحر

UPDATE public.podcasts
SET cover_url = 'https://i.ytimg.com/vi/7jTyTU04R5o/mqdefault.jpg'
WHERE id = 'c1dcf32b-2e15-5713-926d-cb0fb7e9a09e'; -- للبيوت أسرار

UPDATE public.podcasts
SET cover_url = 'https://i.ytimg.com/vi/uyKVwqs3iIY/maxresdefault.jpg'
WHERE id = '053d2ac3-bb78-5607-afde-e4342aca6cc4'; -- قصة التأهيل

UPDATE public.podcasts
SET cover_url = 'https://i.ytimg.com/vi/RkHvi2E8NnE/sddefault.jpg'
WHERE id = '87bc3a87-dbaa-5311-ac97-ba2f0c9f6b23'; -- أضلني صاحبي

UPDATE public.podcasts
SET cover_url = 'https://i.ytimg.com/vi/BE5-FL-t1R8/maxresdefault.jpg'
WHERE id = '97e440b7-bef7-597c-a67c-40dbfa6ef98a'; -- محاضرات متنوعة

-- Where a feed supplied real episode artwork, use the earliest one as the cover.
UPDATE public.podcasts p
SET cover_url = (
  SELECT e.image_url
  FROM public.episodes e
  WHERE e.podcast_id = p.id
    AND e.image_url IS NOT NULL
    AND btrim(e.image_url) <> ''
  ORDER BY e.published_at ASC NULLS LAST
  LIMIT 1
)
WHERE EXISTS (
  SELECT 1
  FROM public.episodes e
  WHERE e.podcast_id = p.id
    AND e.image_url IS NOT NULL
    AND btrim(e.image_url) <> ''
);

COMMIT;

-- ============================================================
-- FILE: 20261125185000_truthful_featured_hosts.sql
-- ============================================================

-- Replace invented seed follower counts, stock photos and mismatched slugs
-- with publicly verifiable presenters. Idempotent: safe to run more than once.
--
-- Sources are listed in src/lib/featuredHosts.ts and shown as card tooltips.

BEGIN;

-- أحمد الشقيري — official pages: Instagram 17M, Facebook 20.7M, X 18.2M.
UPDATE public.hosts
SET followers_count = 20711341,
    photo_url = 'https://upload.wikimedia.org/wikipedia/commons/thumb/1/15/Ahmad_Al-Shukairy_2010.jpg/500px-Ahmad_Al-Shugairi_2010.jpg',
    social_links = jsonb_build_object(
      'instagram', 'https://www.instagram.com/ahmadalshugairi/',
      'twitter', 'https://x.com/shugairi',
      'facebook', 'https://www.facebook.com/AhmadAlShugairi/'
    )
WHERE id = '369332a2-0ca9-4ec2-9544-600140e7e4eb';

-- ياسر الحزيمي — official Instagram @ybh.100 (5M).
UPDATE public.hosts
SET followers_count = 5000000,
    photo_url = 'https://unavatar.io/x/ybh_100',
    social_links = jsonb_build_object(
      'instagram', 'https://www.instagram.com/ybh.100/',
      'twitter', 'https://x.com/ybh_100'
    )
WHERE id = '75474ef0-7037-4424-b0c2-23c22d94dda9';

-- بدر صالح — YouTube 2.6M + X 1.8M + Instagram 1M.
UPDATE public.hosts
SET followers_count = 4400000,
    photo_url = 'https://upload.wikimedia.org/wikipedia/commons/6/65/Bader_Saleh_Profile_Picture.jpg',
    social_links = jsonb_build_object(
      'youtube', 'https://www.youtube.com/@BaderSaleh',
      'instagram', 'https://www.instagram.com/bidzsaleh/',
      'twitter', 'https://x.com/bidzsaleh'
    )
WHERE id = '1bf0a7b9-59d7-4b11-99ff-287bcbcee621';

-- مشهور الدبيان — verified X account and «سوالف بزنس».
UPDATE public.hosts
SET followers_count = 1900000,
    photo_url = 'https://unavatar.io/x/dubayan',
    social_links = jsonb_build_object('twitter', 'https://x.com/dubayan')
WHERE id = '08fbe1c7-aa6d-448b-aab3-2d7f4af891f0';

-- د. خالد المنيف — official Instagram @khalids225 (71K).
UPDATE public.hosts
SET followers_count = 71300,
    photo_url = 'https://unavatar.io/x/khalids225',
    social_links = jsonb_build_object(
      'instagram', 'https://www.instagram.com/khalids225/',
      'twitter', 'https://x.com/khalids225'
    )
WHERE id = '74c7d2b5-df37-49bc-ad60-339c71f82b62';

-- سجى الجلعود — the seed row carried a completely different person's slug.
UPDATE public.hosts
SET slug = 'saja-aljulaud',
    followers_count = 5000,
    photo_url = 'https://unavatar.io/x/SajaAljulaud',
    social_links = jsonb_build_object(
      'twitter', 'https://x.com/SajaAljulaud',
      'website', 'https://www.buzzsprout.com/2369623'
    )
WHERE id = 'd7c9090d-950f-49ae-ae08-1501521744f3';

-- Seed rows that were attributed to the wrong people or had invented reach.
UPDATE public.hosts
SET slug = 'abdullah-alhussein', followers_count = 50000
WHERE id = '01771849-271d-459f-bfa9-be32cd633246';

UPDATE public.hosts
SET slug = 'nadeem-barakat', followers_count = 79939
WHERE id = '4e55ce27-2499-4ca1-b7eb-68d5a8b4b7e4';

UPDATE public.hosts
SET slug = 'kheir-jalis', followers_count = 20000
WHERE id = '8a0beb34-5fad-46dd-aade-a8a33986ddef';

UPDATE public.hosts
SET slug = 'ertigal-podcast', followers_count = 10000
WHERE id = 'f1aa902c-b72b-4b10-a99a-5f2c2bfa9466';

COMMIT;

-- ============================================================
-- FILE: 20261125190000_admin_dashboard.sql
-- ============================================================

/*
  Admin control panel.

  - `admin_emails`: allowlist of accounts allowed to open /admin. Emails are
    matched against the caller's JWT claim, so a normal user cannot grant
    themselves access by editing a profile.
  - `admin_is_admin()`: tiny helper used by the UI guard.
  - `admin_get_dashboard()`: one SECURITY DEFINER RPC that returns everything
    the admin screen needs (users + emails, progress, activity, catalog stats).
  - `admin_*` action RPCs: every one re-checks `admin_is_admin()` before doing
    anything, so keeping the anon key in the browser is safe.

  Run this file in the Supabase SQL editor (or `supabase db push`).
  Then sign up / sign in in the app with the admin email below.
*/

-- ============================================================
-- 1. Admin allowlist
-- ============================================================
CREATE TABLE IF NOT EXISTS public.admin_emails (
  email text PRIMARY KEY,
  label text NOT NULL DEFAULT 'مدير الموقع',
  active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.admin_emails ENABLE ROW LEVEL SECURITY;

-- No SELECT/INSERT/UPDATE/DELETE policies for anon or authenticated:
-- normal users cannot even see who the admins are. The SECURITY DEFINER
-- functions below (owned by postgres) can read it.
REVOKE ALL ON public.admin_emails FROM anon, authenticated;
GRANT SELECT ON public.admin_emails TO service_role;

-- The admin account. The password is never stored in this repo — create the
-- account from /auth in the app with this email and your password.
INSERT INTO public.admin_emails (email, label, active)
VALUES ('mohammedibrahim12@gmail.com', 'مدير الموقع', true)
ON CONFLICT (email) DO UPDATE SET active = true, label = excluded.label;

-- ============================================================
-- 2. Access check
-- ============================================================
CREATE OR REPLACE FUNCTION public.admin_is_admin()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
  SELECT coalesce((
    SELECT true
    FROM public.admin_emails e
    WHERE e.active
      AND lower(e.email) = lower(coalesce(auth.jwt() ->> 'email', ''))
  ), false);
$$;

REVOKE ALL ON FUNCTION public.admin_is_admin() FROM public, anon;
GRANT EXECUTE ON FUNCTION public.admin_is_admin() TO authenticated, service_role;

-- ============================================================
-- 3. Full dashboard payload
-- ============================================================
CREATE OR REPLACE FUNCTION public.admin_get_dashboard()
RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
DECLARE
  v_users jsonb;
  v_totals jsonb;
  v_activity jsonb;
  v_levels jsonb;
  v_interests jsonb;
  v_recent jsonb;
  v_top_podcasts jsonb;
  v_top_hosts jsonb;
  v_admins jsonb;
BEGIN
  IF NOT public.admin_is_admin() THEN
    RAISE EXCEPTION 'Admin access required' USING ERRCODE = '42501';
  END IF;

  -- Per-user aggregation -------------------------------------------------
  WITH base AS (
    SELECT
      p.id,
      p.name,
      p.avatar,
      p.interests,
      p.daily_goal_minutes,
      p.reminder_time,
      p.onboarded,
      p.xp,
      p.created_at,
      p.updated_at,
      u.email,
      u.last_sign_in_at,
      u.email_confirmed_at,
      u.banned_until
    FROM public.profiles p
    JOIN auth.users u ON u.id = p.id
  ),
  listen AS (
    SELECT user_id,
           count(*) AS episodes_started,
           count(*) FILTER (WHERE completed) AS episodes_completed,
           coalesce(sum(progress_seconds), 0)::bigint AS progress_seconds,
           max(updated_at) AS last_listen_at
    FROM public.listening_history GROUP BY user_id
  ),
  missions AS (
    SELECT user_id,
           count(*) FILTER (WHERE status = 'completed') AS missions_completed,
           count(*) FILTER (WHERE status = 'assigned') AS missions_pending,
           max(completed_at) AS last_mission_at
    FROM public.user_missions GROUP BY user_id
  ),
  favs AS (
    SELECT user_id, count(*) AS podcast_favorites FROM public.favorites GROUP BY user_id
  ),
  ep_favs AS (
    SELECT user_id, count(*) AS episode_favorites FROM public.episode_favorites GROUP BY user_id
  ),
  follows AS (
    SELECT user_id, count(*) AS hosts_followed FROM public.host_follows GROUP BY user_id
  ),
  achievements AS (
    SELECT user_id, count(*) AS achievements FROM public.user_achievements GROUP BY user_id
  ),
  journals AS (
    SELECT user_id, count(*) AS journal_entries, max(created_at) AS last_journal_at
    FROM public.journal_entries GROUP BY user_id
  ),
  wheels AS (
    SELECT user_id, count(*) AS wheel_spins FROM public.wheel_spins GROUP BY user_id
  ),
  paths AS (
    SELECT user_id, count(*) AS paths_enrolled FROM public.user_path_enrollments GROUP BY user_id
  ),
  bookmarks AS (
    SELECT user_id, count(*) AS bookmarks FROM public.episode_bookmarks GROUP BY user_id
  ),
  notes AS (
    SELECT user_id, count(*) AS episode_notes FROM public.episode_notes GROUP BY user_id
  ),
  notifs AS (
    SELECT user_id, count(*) AS notifications, max(created_at) AS last_notification_at
    FROM public.notifications GROUP BY user_id
  ),
  stats AS (
    SELECT user_id,
           total_xp,
           level,
           current_streak,
           longest_streak,
           last_active_date,
           total_listening_seconds,
           missions_completed AS stats_missions_completed,
           updated_at AS stats_updated_at
    FROM public.user_stats
  )
  SELECT coalesce(jsonb_agg(
    jsonb_build_object(
      'id', b.id,
      'email', b.email,
      'name', coalesce(nullif(btrim(coalesce(b.name, '')), ''), split_part(b.email, '@', 1)),
      'avatar', b.avatar,
      'interests', to_jsonb(coalesce(b.interests, '{}'::text[])),
      'dailyGoalMinutes', b.daily_goal_minutes,
      'reminderTime', b.reminder_time,
      'onboarded', b.onboarded,
      'emailConfirmed', b.email_confirmed_at IS NOT NULL,
      'banned', b.banned_until IS NOT NULL AND b.banned_until > now(),
      'isAdmin', EXISTS (
        SELECT 1 FROM public.admin_emails e
        WHERE e.active AND lower(e.email) = lower(coalesce(b.email, ''))
      ),
      'xp', greatest(coalesce(b.xp, 0), 0),
      'level', greatest(1, floor(sqrt(greatest(coalesce(b.xp, 0), 0)::numeric / 50.0))::int + 1),
      'streak', coalesce(s.current_streak, 0),
      'longestStreak', coalesce(s.longest_streak, 0),
      'listeningSeconds', greatest(coalesce(s.total_listening_seconds, 0), coalesce(l.progress_seconds, 0)::int),
      'episodesStarted', coalesce(l.episodes_started, 0),
      'episodesCompleted', coalesce(l.episodes_completed, 0),
      'missionsCompleted', coalesce(m.missions_completed, 0),
      'missionsPending', coalesce(m.missions_pending, 0),
      'podcastFavorites', coalesce(f.podcast_favorites, 0),
      'episodeFavorites', coalesce(ef.episode_favorites, 0),
      'hostsFollowed', coalesce(fo.hosts_followed, 0),
      'achievements', coalesce(a.achievements, 0),
      'journalEntries', coalesce(j.journal_entries, 0),
      'wheelSpins', coalesce(w.wheel_spins, 0),
      'pathsEnrolled', coalesce(pa.paths_enrolled, 0),
      'bookmarks', coalesce(bm.bookmarks, 0),
      'episodeNotes', coalesce(n.episode_notes, 0),
      'notifications', coalesce(nf.notifications, 0),
      'createdAt', b.created_at,
      'updatedAt', b.updated_at,
      'lastSignInAt', b.last_sign_in_at,
      'lastActiveAt', greatest(
        b.last_sign_in_at,
        l.last_listen_at,
        m.last_mission_at,
        j.last_journal_at,
        nf.last_notification_at,
        s.last_active_date::timestamptz,
        b.updated_at
      )
    ) ORDER BY greatest(coalesce(b.xp, 0), 0) DESC
  ), '[]'::jsonb)
  INTO v_users
  FROM base b
  LEFT JOIN listen l ON l.user_id = b.id
  LEFT JOIN missions m ON m.user_id = b.id
  LEFT JOIN favs f ON f.user_id = b.id
  LEFT JOIN ep_favs ef ON ef.user_id = b.id
  LEFT JOIN follows fo ON fo.user_id = b.id
  LEFT JOIN achievements a ON a.user_id = b.id
  LEFT JOIN journals j ON j.user_id = b.id
  LEFT JOIN wheels w ON w.user_id = b.id
  LEFT JOIN paths pa ON pa.user_id = b.id
  LEFT JOIN bookmarks bm ON bm.user_id = b.id
  LEFT JOIN notes n ON n.user_id = b.id
  LEFT JOIN notifs nf ON nf.user_id = b.id
  LEFT JOIN stats s ON s.user_id = b.id;

  -- Headline numbers -----------------------------------------------------
  SELECT jsonb_build_object(
    'users', (SELECT count(*) FROM auth.users),
    'profiles', (SELECT count(*) FROM public.profiles),
    'onboarded', (SELECT count(*) FROM public.profiles WHERE onboarded),
    'admins', (SELECT count(*) FROM public.admin_emails WHERE active),
    'activeToday', (
      SELECT count(DISTINCT user_id) FROM (
        SELECT user_id, updated_at AS at FROM public.listening_history
        UNION ALL SELECT user_id, completed_at FROM public.user_missions WHERE completed_at IS NOT NULL
        UNION ALL SELECT user_id, created_at FROM public.journal_entries
        UNION ALL SELECT id, last_sign_in_at FROM auth.users
      ) e WHERE e.at >= current_date AND e.at < current_date + 1
    ),
    'activeWeek', (
      SELECT count(DISTINCT user_id) FROM (
        SELECT user_id, updated_at AS at FROM public.listening_history
        UNION ALL SELECT user_id, completed_at FROM public.user_missions WHERE completed_at IS NOT NULL
        UNION ALL SELECT user_id, created_at FROM public.journal_entries
        UNION ALL SELECT id, last_sign_in_at FROM auth.users
      ) e WHERE e.at >= now() - interval '7 days'
    ),
    'listeningHours', coalesce((
      SELECT round(sum(coalesce(total_listening_seconds, 0)) / 3600.0, 1) FROM public.user_stats
    ), 0),
    'missionsCompleted', (SELECT count(*) FROM public.user_missions WHERE status = 'completed'),
    'episodesCompleted', (SELECT count(*) FROM public.listening_history WHERE completed),
    'totalXp', coalesce((SELECT sum(greatest(coalesce(xp, 0), 0)) FROM public.profiles), 0),
    'hosts', (SELECT count(*) FROM public.hosts),
    'podcasts', (SELECT count(*) FROM public.podcasts),
    'episodes', (SELECT count(*) FROM public.episodes),
    'categories', (SELECT count(*) FROM public.categories),
    'notifications', (SELECT count(*) FROM public.notifications),
    'journalEntries', (SELECT count(*) FROM public.journal_entries),
    'achievementsUnlocked', (SELECT count(*) FROM public.user_achievements)
  ) INTO v_totals;

  -- Last 30 days of activity --------------------------------------------
  WITH days AS (
    SELECT generate_series(current_date - interval '29 days', current_date, interval '1 day')::date AS day
  ),
  listened AS (
    SELECT updated_at::date AS day, count(*) AS c FROM public.listening_history GROUP BY 1
  ),
  completed AS (
    SELECT completed_at::date AS day, count(*) AS c FROM public.user_missions
    WHERE completed_at IS NOT NULL GROUP BY 1
  ),
  act AS (
    SELECT at::date AS day, count(DISTINCT user_id) AS c FROM (
      SELECT user_id, updated_at AS at FROM public.listening_history
      UNION ALL SELECT user_id, completed_at FROM public.user_missions WHERE completed_at IS NOT NULL
      UNION ALL SELECT user_id, created_at FROM public.journal_entries
    ) e GROUP BY 1
  )
  SELECT coalesce(jsonb_agg(jsonb_build_object(
    'day', to_char(d.day, 'YYYY-MM-DD'),
    'label', to_char(d.day, 'DD/MM'),
    'listens', coalesce(li.c, 0),
    'missions', coalesce(co.c, 0),
    'activeUsers', coalesce(ac.c, 0)
  ) ORDER BY d.day), '[]'::jsonb)
  INTO v_activity
  FROM days d
  LEFT JOIN listened li ON li.day = d.day
  LEFT JOIN completed co ON co.day = d.day
  LEFT JOIN act ac ON ac.day = d.day;

  -- Level distribution (same formula as src/lib/gamification.ts) ---------
  -- The per-level counts are computed in a separate query level: Postgres
  -- does not allow count() to be nested directly inside jsonb_agg().
  WITH levels AS (
    SELECT greatest(1, least(20, floor(sqrt(greatest(coalesce(xp, 0), 0)::numeric / 50.0))::int + 1)) AS level
    FROM public.profiles
  ),
  level_counts AS (
    SELECT g.level, count(l.level) AS c
    FROM generate_series(1, 20) g(level)
    LEFT JOIN levels l ON l.level = g.level
    GROUP BY g.level
  )
  SELECT coalesce(jsonb_agg(jsonb_build_object('level', level, 'count', c) ORDER BY level), '[]'::jsonb)
  INTO v_levels
  FROM level_counts;

  -- Interest distribution ------------------------------------------------
  SELECT coalesce(jsonb_agg(jsonb_build_object('name', t.name, 'count', t.c) ORDER BY t.c DESC), '[]'::jsonb)
  INTO v_interests
  FROM (
    SELECT unnest(coalesce(interests, '{}'::text[])) AS name, count(*) AS c
    FROM public.profiles GROUP BY 1
  ) t;

  -- Recent activity feed -------------------------------------------------
  WITH users AS (
    SELECT p.id,
           coalesce(nullif(btrim(coalesce(p.name, '')), ''), split_part(u.email, '@', 1)) AS name,
           u.email
    FROM public.profiles p JOIN auth.users u ON u.id = p.id
  ),
  events AS (
    SELECT 'listen' AS type, 'استماع حلقة' AS label, e.title AS item, us.name, us.email, l.updated_at AS at
    FROM public.listening_history l JOIN public.episodes e ON e.id = l.episode_id JOIN users us ON us.id = l.user_id
    UNION ALL
    SELECT 'mission', 'مهمة مكتملة', m.title, us.name, us.email, um.completed_at
    FROM public.user_missions um JOIN public.missions m ON m.id = um.mission_id JOIN users us ON us.id = um.user_id
    WHERE um.completed_at IS NOT NULL
    UNION ALL
    SELECT 'favorite', 'إضافة للمفضلة', p.title, us.name, us.email, f.created_at
    FROM public.favorites f JOIN public.podcasts p ON p.id = f.podcast_id JOIN users us ON us.id = f.user_id
    UNION ALL
    SELECT 'journal', 'تسجيل يوميات', 'تأمل يومي', us.name, us.email, j.created_at
    FROM public.journal_entries j JOIN users us ON us.id = j.user_id
    UNION ALL
    SELECT 'signup', 'حساب جديد', us.email, us.name, us.email, us2.created_at
    FROM auth.users us2 JOIN users us ON us.id = us2.id
  )
  SELECT coalesce(jsonb_agg(jsonb_build_object(
    'type', type, 'label', label, 'item', item, 'name', name, 'email', email, 'at', at
  ) ORDER BY at DESC), '[]'::jsonb)
  INTO v_recent
  FROM (SELECT * FROM events ORDER BY at DESC LIMIT 25) top_events;

  -- Most played content --------------------------------------------------
  -- Counts are precomputed in derived tables so the outer jsonb_agg() never
  -- wraps another aggregate call.
  WITH top_podcasts AS (
    SELECT p.*, (SELECT count(*) FROM public.episodes e WHERE e.podcast_id = p.id) AS episode_count
    FROM public.podcasts p
    ORDER BY p.plays_count DESC
    LIMIT 8
  )
  SELECT coalesce(jsonb_agg(jsonb_build_object(
    'id', p.id, 'title', p.title, 'hostName', p.host_name,
    'coverUrl', p.cover_url, 'plays', p.plays_count, 'episodes', p.episode_count
  ) ORDER BY p.plays_count DESC), '[]'::jsonb)
  INTO v_top_podcasts
  FROM top_podcasts p;

  WITH top_hosts AS (
    SELECT h.*, (SELECT count(*) FROM public.host_follows hf WHERE hf.host_id = h.id) AS follower_count
    FROM public.hosts h
    ORDER BY h.followers_count DESC
    LIMIT 8
  )
  SELECT coalesce(jsonb_agg(jsonb_build_object(
    'id', h.id, 'name', h.name_ar, 'slug', h.slug,
    'photoUrl', h.photo_url, 'specialty', h.specialty_ar, 'followers', h.follower_count
  ) ORDER BY h.follower_count DESC), '[]'::jsonb)
  INTO v_top_hosts
  FROM top_hosts h;

  SELECT coalesce(jsonb_agg(jsonb_build_object(
    'email', e.email, 'label', e.label, 'active', e.active, 'createdAt', e.created_at
  ) ORDER BY e.email), '[]'::jsonb)
  INTO v_admins
  FROM public.admin_emails e;

  RETURN jsonb_build_object(
    'generatedAt', now(),
    'isAdmin', true,
    'totals', v_totals,
    'users', v_users,
    'activity', v_activity,
    'levels', v_levels,
    'interests', v_interests,
    'recentActivity', v_recent,
    'topPodcasts', v_top_podcasts,
    'topHosts', v_top_hosts,
    'admins', v_admins
  );
END;
$$;

REVOKE ALL ON FUNCTION public.admin_get_dashboard() FROM public, anon;
GRANT EXECUTE ON FUNCTION public.admin_get_dashboard() TO authenticated, service_role;

-- ============================================================
-- 4. Admin actions (each one re-checks access)
-- ============================================================

CREATE OR REPLACE FUNCTION public.admin_send_notification(
  p_user_id uuid, p_title text, p_body text, p_link text DEFAULT NULL
)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
BEGIN
  IF NOT public.admin_is_admin() THEN
    RAISE EXCEPTION 'Admin access required' USING ERRCODE = '42501';
  END IF;
  IF p_title IS NULL OR btrim(p_title) = '' THEN
    RAISE EXCEPTION 'العنوان مطلوب';
  END IF;

  INSERT INTO public.notifications (user_id, type, title, body, link)
  VALUES (p_user_id, 'admin', left(p_title, 200), left(coalesce(p_body, ''), 1000), p_link);

  RETURN jsonb_build_object('success', true);
END;
$$;

CREATE OR REPLACE FUNCTION public.admin_broadcast_notification(
  p_title text, p_body text, p_link text DEFAULT NULL
)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
DECLARE v_count int;
BEGIN
  IF NOT public.admin_is_admin() THEN
    RAISE EXCEPTION 'Admin access required' USING ERRCODE = '42501';
  END IF;
  IF p_title IS NULL OR btrim(p_title) = '' THEN
    RAISE EXCEPTION 'العنوان مطلوب';
  END IF;

  INSERT INTO public.notifications (user_id, type, title, body, link)
  SELECT u.id, 'admin', left(p_title, 200), left(coalesce(p_body, ''), 1000), p_link
  FROM auth.users u;

  GET DIAGNOSTICS v_count = ROW_COUNT;
  RETURN jsonb_build_object('success', true, 'sent', v_count);
END;
$$;

CREATE OR REPLACE FUNCTION public.admin_set_user_xp(p_user_id uuid, p_xp int)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
DECLARE v_xp int; v_level int;
BEGIN
  IF NOT public.admin_is_admin() THEN
    RAISE EXCEPTION 'Admin access required' USING ERRCODE = '42501';
  END IF;

  v_xp := greatest(coalesce(p_xp, 0), 0);
  v_level := greatest(1, floor(sqrt(v_xp::numeric / 50.0))::int + 1);

  UPDATE public.profiles SET xp = v_xp, updated_at = now() WHERE id = p_user_id;
  INSERT INTO public.user_stats (user_id, total_xp, level, updated_at)
  VALUES (p_user_id, v_xp, v_level, now())
  ON CONFLICT (user_id) DO UPDATE
    SET total_xp = excluded.total_xp, level = excluded.level, updated_at = now();

  RETURN jsonb_build_object('success', true, 'xp', v_xp, 'level', v_level);
END;
$$;

CREATE OR REPLACE FUNCTION public.admin_reset_user(p_user_id uuid)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
BEGIN
  IF NOT public.admin_is_admin() THEN
    RAISE EXCEPTION 'Admin access required' USING ERRCODE = '42501';
  END IF;

  DELETE FROM public.listening_history WHERE user_id = p_user_id;
  DELETE FROM public.user_missions WHERE user_id = p_user_id;
  DELETE FROM public.category_progress WHERE user_id = p_user_id;
  DELETE FROM public.favorites WHERE user_id = p_user_id;
  DELETE FROM public.episode_favorites WHERE user_id = p_user_id;
  DELETE FROM public.host_follows WHERE user_id = p_user_id;
  DELETE FROM public.user_achievements WHERE user_id = p_user_id;
  DELETE FROM public.journal_entries WHERE user_id = p_user_id;
  DELETE FROM public.life_wheel_assessments WHERE user_id = p_user_id;
  DELETE FROM public.wheel_spins WHERE user_id = p_user_id;
  DELETE FROM public.user_path_enrollments WHERE user_id = p_user_id;
  DELETE FROM public.user_path_step_progress WHERE user_id = p_user_id;
  DELETE FROM public.episode_bookmarks WHERE user_id = p_user_id;
  DELETE FROM public.episode_notes WHERE user_id = p_user_id;
  DELETE FROM public.leaderboard_opt_outs WHERE user_id = p_user_id;
  DELETE FROM public.notifications WHERE user_id = p_user_id;

  UPDATE public.profiles SET xp = 0, updated_at = now() WHERE id = p_user_id;
  INSERT INTO public.user_stats (user_id, total_xp, level, updated_at)
  VALUES (p_user_id, 0, 1, now())
  ON CONFLICT (user_id) DO UPDATE SET
    total_xp = 0, level = 1, current_streak = 0, longest_streak = 0,
    last_active_date = NULL, total_listening_seconds = 0, missions_completed = 0,
    updated_at = now();

  RETURN jsonb_build_object('success', true);
END;
$$;

CREATE OR REPLACE FUNCTION public.admin_set_user_ban(p_user_id uuid, p_banned boolean)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
BEGIN
  IF NOT public.admin_is_admin() THEN
    RAISE EXCEPTION 'Admin access required' USING ERRCODE = '42501';
  END IF;
  IF p_user_id = auth.uid() THEN
    RAISE EXCEPTION 'لا يمكنك حظر حسابك أنت';
  END IF;

  UPDATE auth.users
  SET banned_until = CASE WHEN p_banned THEN now() + interval '100 years' ELSE NULL END
  WHERE id = p_user_id;

  RETURN jsonb_build_object('success', true, 'banned', p_banned);
END;
$$;

CREATE OR REPLACE FUNCTION public.admin_delete_user(p_user_id uuid)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
DECLARE v_email text;
BEGIN
  IF NOT public.admin_is_admin() THEN
    RAISE EXCEPTION 'Admin access required' USING ERRCODE = '42501';
  END IF;
  IF p_user_id = auth.uid() THEN
    RAISE EXCEPTION 'لا يمكنك حذف حسابك أنت';
  END IF;

  SELECT email INTO v_email FROM auth.users WHERE id = p_user_id;
  IF v_email IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'المستخدم غير موجود');
  END IF;
  IF EXISTS (
    SELECT 1 FROM public.admin_emails e
    WHERE e.active AND lower(e.email) = lower(v_email)
  ) THEN
    RAISE EXCEPTION 'لا يمكن حذف حساب أدمن';
  END IF;

  -- All public tables reference auth.users with ON DELETE CASCADE.
  DELETE FROM auth.users WHERE id = p_user_id;
  RETURN jsonb_build_object('success', true);
END;
$$;

CREATE OR REPLACE FUNCTION public.admin_set_admin_email(p_email text, p_active boolean DEFAULT true)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
DECLARE v_email text := lower(btrim(coalesce(p_email, '')));
BEGIN
  IF NOT public.admin_is_admin() THEN
    RAISE EXCEPTION 'Admin access required' USING ERRCODE = '42501';
  END IF;
  IF v_email !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' THEN
    RAISE EXCEPTION 'إيميل غير صالح';
  END IF;
  IF NOT p_active AND v_email = lower(coalesce(auth.jwt() ->> 'email', '')) THEN
    RAISE EXCEPTION 'لا يمكنك إلغاء صلاحيتك أنت';
  END IF;

  INSERT INTO public.admin_emails (email, label, active)
  VALUES (v_email, 'مدير الموقع', p_active)
  ON CONFLICT (email) DO UPDATE SET active = excluded.active;

  RETURN jsonb_build_object('success', true, 'email', v_email, 'active', p_active);
END;
$$;

REVOKE ALL ON FUNCTION
  public.admin_send_notification(uuid, text, text, text),
  public.admin_broadcast_notification(text, text, text),
  public.admin_set_user_xp(uuid, integer),
  public.admin_reset_user(uuid),
  public.admin_set_user_ban(uuid, boolean),
  public.admin_delete_user(uuid),
  public.admin_set_admin_email(text, boolean)
FROM public, anon;

GRANT EXECUTE ON FUNCTION
  public.admin_send_notification(uuid, text, text, text),
  public.admin_broadcast_notification(text, text, text),
  public.admin_set_user_xp(uuid, integer),
  public.admin_reset_user(uuid),
  public.admin_set_user_ban(uuid, boolean),
  public.admin_delete_user(uuid),
  public.admin_set_admin_email(text, boolean)
TO authenticated, service_role;

-- ============================================================
-- FILE: 20261125193500_use_official_ahmed_abdelmoneim_photo.sql
-- ============================================================

/*
  Replace the outdated SoundCloud avatar for د. أحمد عبد المنعم with his
  verified public profile photo (@A_Abdelmonem82, linked from إنه القرآن).
  Idempotent: safe to run more than once in Supabase SQL Editor.
*/

BEGIN;

UPDATE hosts
SET photo_url = 'https://unavatar.io/x/A_Abdelmonem82'
WHERE id = '05e7036b-03df-54a2-9223-166bffd1fe16'::uuid
  AND photo_url IS DISTINCT FROM 'https://unavatar.io/x/A_Abdelmonem82';

UPDATE hosts
SET photo_url = 'https://unavatar.io/x/A_Abdelmonem82'
WHERE slug = 'ahmed-abdelmoneim'
  AND photo_url IS DISTINCT FROM 'https://unavatar.io/x/A_Abdelmonem82';

COMMIT;

-- ============================================================
-- FILE: 20261125201500_add_ahmed_arabi_presenter.sql
-- ============================================================

/*
  د. أحمد العربي — real presenter profile + verified episode credits.

  Source checks:
  - Official Telegram channel: https://t.me/Ahmed_Elaraby
    ("هذه القناة الرسمية الوحيدة للدكتور أحمد العربي", 179K subscribers).
  - Every credited episode below is an existing Sada episode whose title names
    him, and its public audio enclosure returned HTTP 200 on 2026-11-25.
  - Quran recitations come from the public reciter page
    https://way2quran.com/ar/reciters/ahmed-al-arabi (48 surahs, حفص عن عاصم).
    All 48 MP3 enclosures returned 200/206 and stay client-side only; they are
    not added to podcasts or episodes and never change a show's real host.

  IMPORTANT: This does NOT change podcasts.host_id. فاهم remains hosted by
  هلال السيد and بدون ورق remains hosted by فيصل العقل. The credit rows only
  gather Ahmed's verified series/guest appearances under his own presenter page.
*/

-- 1. The presenter row. Fixed UUID makes the migration idempotent.
INSERT INTO hosts (
  id,
  name_ar,
  slug,
  photo_url,
  cover_url,
  title_ar,
  specialty_ar,
  bio_ar,
  country,
  category_id,
  is_verified,
  followers_count,
  social_links,
  created_at
)
VALUES (
  'b1e57f4c-6d2a-4d0b-8a6f-3f6d0f0a5c11',
  'د. أحمد العربي',
  'ahmed-arabi',
  'https://cdn4.telesco.pe/file/L3Ah5Pcj6ubfigYzV8UHI5uiCnsGbNdD6ubUtSI3rA_JjBDFM8X1F6TID7lwJ6zVub_4t5KDNPtNu4y3F21mVWXmSsbeod9ptBeaPZpEAZtdwd530aqnb0B8j-hmMZdsfRqNtEwQqpEdmekDY3NxlZEHyMz53HpZ4FSu90D7U4ufxgN1-pp7O9kNLo-0ItgXk6HgM3rRfOW0_rAsrB7pkAoXgla6EZ23k468yPPh-ylFhlUoM5PdNiogd5S6kHVS9ASOrsh7F1jevKeLFZf9dL94RzCUk8dZhHBrTuvfRc3ZTCbUwo4lln-Ga1Me7rado3At2OxmaxG-1RfWZBoEAA.jpg',
  'https://cdn4.telesco.pe/file/qeiNSs1bDpDs3kCiKhyTbMXcfzHQ2W5veLQsWog4lnG96XPRwzKnXnOPx2CijFu7-wfsw_Rk0mwPeKVHk_WMIp742lNZ059ArhoWO6p0OjIvHt-xiX0yirvFMd8XIUXST8VfTnNW3w0du2KVhUtnDeKXeR_JKo3iGPIvwrBZ6oKn1KOC6BHe8hQHLcUkimda0hJwe6MOnViFwRneqYg5vajjSsjmeFX_o3W8zQjJM3gzRW_QU4b6UADLkbw7gCjko2NNuiD_hUzhykQ0NqLbHJ2q2Jg-7IYyrad5ysSfc_oE-n5XJR0iTt5_YwlmiWiVml6BqYuq7SmtI-0zPIE6Dg.jpg',
  '',
  'داعية ومحاضر — العبادات والتزكية',
  'داعية ومحاضر، حاصل على الماجستير في الفقه الإسلامي. يقدّم سلسلة «تذوق العبادات» و«رحلة الخلود» مع بودكاست فاهم، إلى جانب لقاءات ومحاضرات عن القلب السليم والتزكية وتلاوات قرآنية بصوته. قناته الرسمية الوحيدة: t.me/Ahmed_Elaraby.',
  'مصر',
  'b6393bd3-deea-403f-88af-f7ae0b34736c',
  true,
  179000,
  '{
    "telegram": "https://t.me/Ahmed_Elaraby",
    "quran": "https://way2quran.com/ar/reciters/ahmed-al-arabi",
    "youtube": "https://youtube.com/@Drahmedelarabyofficial",
    "instagram": "https://instagram.com/drahmedelarabyofficial",
    "facebook": "https://facebook.com/drahmedelarabyofficial/"
  }'::jsonb,
  '2026-11-25T00:00:00.000Z'
)
ON CONFLICT (slug) DO UPDATE SET
  name_ar = EXCLUDED.name_ar,
  photo_url = EXCLUDED.photo_url,
  cover_url = EXCLUDED.cover_url,
  specialty_ar = EXCLUDED.specialty_ar,
  bio_ar = EXCLUDED.bio_ar,
  country = EXCLUDED.country,
  category_id = EXCLUDED.category_id,
  is_verified = true,
  followers_count = EXCLUDED.followers_count,
  social_links = EXCLUDED.social_links;

-- 2. Guest/presenter credits. No episode or podcast row is duplicated.
CREATE TABLE IF NOT EXISTS episode_credits (
  episode_id uuid NOT NULL REFERENCES episodes(id) ON DELETE CASCADE,
  host_id uuid NOT NULL REFERENCES hosts(id) ON DELETE CASCADE,
  role text NOT NULL DEFAULT 'presenter' CHECK (role IN ('presenter', 'guest', 'host')),
  source_url text NOT NULL DEFAULT '',
  created_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (episode_id, host_id, role)
);

ALTER TABLE episode_credits ENABLE ROW LEVEL SECURITY;
GRANT SELECT ON episode_credits TO anon, authenticated;

DROP POLICY IF EXISTS "read_episode_credits" ON episode_credits;
CREATE POLICY "read_episode_credits"
ON episode_credits FOR SELECT
TO anon, authenticated
USING (true);

CREATE INDEX IF NOT EXISTS idx_episode_credits_host ON episode_credits(host_id, role);

-- 3. Eight verified appearances. Series episodes are "presenter"; the two
--    standalone interviews are "guest" so they stay visibly separate.
INSERT INTO episode_credits (episode_id, host_id, role, source_url) VALUES
  ('28a8a724-aa5a-4180-a003-8d30046340c5', 'b1e57f4c-6d2a-4d0b-8a6f-3f6d0f0a5c11', 'presenter', 'https://t.me/Ahmed_Elaraby'),
  ('c3294549-1e07-4f59-b0a9-c68a683ed90c', 'b1e57f4c-6d2a-4d0b-8a6f-3f6d0f0a5c11', 'presenter', 'https://t.me/Ahmed_Elaraby'),
  ('ddf5a224-80b0-4875-ae8e-62ac3c5029f8', 'b1e57f4c-6d2a-4d0b-8a6f-3f6d0f0a5c11', 'presenter', 'https://t.me/Ahmed_Elaraby'),
  ('59b22732-50fe-4cbe-ab6e-835e95fb81de', 'b1e57f4c-6d2a-4d0b-8a6f-3f6d0f0a5c11', 'presenter', 'https://t.me/Ahmed_Elaraby'),
  ('95516406-ec25-47c1-bbed-a3420576ee95', 'b1e57f4c-6d2a-4d0b-8a6f-3f6d0f0a5c11', 'presenter', 'https://t.me/Ahmed_Elaraby'),
  ('00c31a96-ae9b-4c48-a0c6-4dbcf200f3bf', 'b1e57f4c-6d2a-4d0b-8a6f-3f6d0f0a5c11', 'presenter', 'https://t.me/Ahmed_Elaraby'),
  ('0de87e72-d7af-46c6-8698-1399b62544aa', 'b1e57f4c-6d2a-4d0b-8a6f-3f6d0f0a5c11', 'guest', 'https://t.me/Ahmed_Elaraby'),
  ('d8c4ee4f-aeec-470c-b822-78344b9ee228', 'b1e57f4c-6d2a-4d0b-8a6f-3f6d0f0a5c11', 'guest', 'https://t.me/Ahmed_Elaraby')
ON CONFLICT (episode_id, host_id, role) DO NOTHING;

-- ============================================================
-- FILE: 20261125210000_add_basel_mounes_presenter.sql
-- ============================================================

/*
  م. باسل محمد مؤنس (رحمه الله) — real presenter profile only.

  Source checks (2026-11-25):
  - His own Telegram channel: https://t.me/ttbasil
    ("تلاوات ودروس باسل مؤنس", 39,280 subscribers).
  - إنه القرآن independently republishes his named lessons:
    https://t.me/itsthequraan
  - 41 distinct talks and 70 surahs come from public Internet Archive items
    whose file names include his name. Every MP3 enclosure returned HTTP 200/206
    on a byte-range check. Exact duplicate uploads were omitted.

  The lessons/recitations stay client-side curated rows. This migration only
  adds the presenter so follows and the hosts list can resolve him; no podcast
  or episode is duplicated and no existing host is relabelled.
*/

INSERT INTO hosts (
  id,
  name_ar,
  slug,
  photo_url,
  cover_url,
  title_ar,
  specialty_ar,
  bio_ar,
  country,
  category_id,
  is_verified,
  followers_count,
  social_links,
  created_at
)
VALUES (
  'd8a9c4f2-7b61-4e30-a95c-6f2e1b7d408a',
  'م. باسل مؤنس',
  'basel-mounes',
  'https://cdn4.telesco.pe/file/CI5VTOPv585fu6hP3s0YCUe3v1gz0FVkejvpy2qkWWCAPg03TJUuWwLnOhVKBvNEuE0EzmEr6VW4iU68BitZ4gW4hYtnfxOolgrgggaFPL8CbfoPHBqJ1UTQ0AH3r2dSShY_-U_vWU3bxk_dq1FOBf6_vfrdjOGuU4pnjqOczkpuQ_LNuBoazWOpSVmilU-_bfTg6WOj0cz5qUnQj1AxlxkO8509vHwVXWrVuy7YWFU4LKKvgmcbi7wuSaMy2JfKcEq2k3IFWGCH3QjoOl0gHwnlKNLiCbkoPgt6oGcW4xh0a5mwVk2IHFJWgE5LoVt8U_zsrUQyQzQTnr0fsrwVVA.jpg',
  'https://archive.org/services/img/basil-mounes',
  'قارئ ومحاضر',
  'التدبر والتلاوة — رحمه الله',
  'م. باسل محمد مؤنس (رحمه الله)، قارئ ومحاضر مصري عُرف بتلاوته الخاشعة ومجالسه في تدبر القرآن. تلاواته ودروسه منشورة في قناته «تلاوات ودروس باسل مؤنس»، وتنشر قناة «إنه القرآن» الرسمية محاضراته باسمه. كل ما هنا من ملفات صوت عامة موثّقة، والدروس والتلاوات معروضة منفصلة.',
  'مصر',
  'b6393bd3-deea-403f-88af-f7ae0b34736c',
  true,
  39280,
  '{
    "telegram": "https://t.me/ttbasil",
    "quran": "https://archive.org/details/basil-mounes"
  }'::jsonb,
  '2026-11-25T00:00:00.000Z'
)
ON CONFLICT (slug) DO UPDATE SET
  name_ar = EXCLUDED.name_ar,
  photo_url = EXCLUDED.photo_url,
  cover_url = EXCLUDED.cover_url,
  title_ar = EXCLUDED.title_ar,
  specialty_ar = EXCLUDED.specialty_ar,
  bio_ar = EXCLUDED.bio_ar,
  country = EXCLUDED.country,
  category_id = EXCLUDED.category_id,
  is_verified = true,
  followers_count = EXCLUDED.followers_count,
  social_links = EXCLUDED.social_links;

-- ============================================================
-- FILE: 20261126120000_add_ibrahim_hegazy_presenter.sql
-- ============================================================

/*
  المهندس إبراهيم حجازي (Zigoo0) — presenter profile only.

  Source checks (2026-11-26):
  - Official YouTube channel: https://www.youtube.com/@Zigoo0
    Bio: "Ebrahim Hegazy (Zigoo0) is an Egyptian information security expert".
  - X: https://x.com/Zigoo0 (34.8K followers); company: https://darkentry.net/
  - Five real, full-length interviews name him in the title/show notes and have
    public non-expiring MP3 enclosures (all returned HTTP 206 on a byte-range
    check): PodCAT S03 E01, two Droos Podcast episodes, and two
    سكيوريتي بالعربي episodes.

  The interviews stay in their original shows and are curated client-side in
  src/lib/ebrahimHegazy.ts. This migration adds ONLY the presenter row so
  follows and the hosts list can resolve him. No podcast, episode, fake
  artwork, or repeated audio URL is inserted. He is not a Quran reciter.
*/

-- Never leave the disabled fake seed behind if an older migration was applied.
DELETE FROM hosts
WHERE slug = 'ibrahim-hegazy'
  AND (photo_url LIKE '%unsplash%' OR photo_url LIKE '%picsum%');

INSERT INTO hosts (
  id,
  name_ar,
  slug,
  photo_url,
  cover_url,
  title_ar,
  specialty_ar,
  bio_ar,
  country,
  category_id,
  is_verified,
  followers_count,
  social_links,
  created_at
)
SELECT
  '2f0d4a78-3c91-4b6e-9a17-5d8c2e4b7f13',
  'إبراهيم حجازي',
  'ibrahim-hegazy',
  'https://yt3.googleusercontent.com/ytc/AIdro_na2IVjWCbShQCWauJvq2BlaEN-hj2wSTiN_FwsxUdomuE=s900-c-k-c0x00ffffff-no-rj',
  'https://yt3.googleusercontent.com/ytc/AIdro_na2IVjWCbShQCWauJvq2BlaEN-hj2wSTiN_FwsxUdomuE=s900-c-k-c0x00ffffff-no-rj',
  'المهندس',
  'خبير الأمن السيبراني — Zigoo0',
  'خبير أمن معلومات مصري (Zigoo0)، مؤسس مشارك ومدير تقني في DarkEntry، وعالم ثغرات يعمل في مجال حماية المعلومات منذ ٢٠١٣. لقاءاته هنا من برامج أخرى ظهر فيها كضيف، وليست حلقات يقدّمها.',
  'مصر',
  '9f28d38d-5095-49d7-96c2-9d03c3914888',
  true,
  34800,
  '{"youtube":"https://www.youtube.com/@Zigoo0","twitter":"https://x.com/Zigoo0","linkedin":"https://www.linkedin.com/in/ebrahimhegazy/","website":"https://darkentry.net/"}'::jsonb,
  '2026-11-26T00:00:00.000Z'
WHERE NOT EXISTS (SELECT 1 FROM hosts WHERE slug = 'ibrahim-hegazy');

-- ============================================================
-- FILE: 20261126130000_repair_listening_time.sql
-- ============================================================

-- Repair listening time inflated by the old client-side stats update.
--
-- The player used to send the ABSOLUTE playback position to
-- updateStatsOnListen() on every 5-second autosave, so a 7-minute episode
-- added 7 minutes to user_stats again and again. listening_history already
-- stores one row per episode with the furthest progress reached, so it is the
-- reliable source for rebuilding both totals and per-category minutes.
--
-- Run this in Supabase SQL Editor (direct writes from the app are blocked).

UPDATE public.user_stats s
SET total_listening_seconds = COALESCE(h.total, 0),
    updated_at = now()
FROM (
  SELECT user_id,
         SUM(GREATEST(COALESCE(progress_seconds, 0), 0))::int AS total
  FROM public.listening_history
  GROUP BY user_id
) h
WHERE s.user_id = h.user_id;

-- Users without history had inflated values from the same bug.
UPDATE public.user_stats
SET total_listening_seconds = 0,
    updated_at = now()
WHERE NOT EXISTS (
  SELECT 1
  FROM public.listening_history lh
  WHERE lh.user_id = user_stats.user_id
);

WITH per_category AS (
  SELECT lh.user_id,
         p.category_id,
         FLOOR(SUM(GREATEST(COALESCE(lh.progress_seconds, 0), 0)) / 60.0)::int AS minutes
  FROM public.listening_history lh
  JOIN public.episodes e ON e.id = lh.episode_id
  JOIN public.podcasts p ON p.id = e.podcast_id
  WHERE p.category_id IS NOT NULL
  GROUP BY lh.user_id, p.category_id
)
UPDATE public.category_progress cp
SET minutes_listened = pc.minutes,
    updated_at = now()
FROM per_category pc
WHERE cp.user_id = pc.user_id
  AND cp.category_id = pc.category_id;

WITH per_category AS (
  SELECT lh.user_id,
         p.category_id,
         FLOOR(SUM(GREATEST(COALESCE(lh.progress_seconds, 0), 0)) / 60.0)::int AS minutes
  FROM public.listening_history lh
  JOIN public.episodes e ON e.id = lh.episode_id
  JOIN public.podcasts p ON p.id = e.podcast_id
  WHERE p.category_id IS NOT NULL
  GROUP BY lh.user_id, p.category_id
)
UPDATE public.category_progress cp
SET minutes_listened = 0,
    updated_at = now()
WHERE NOT EXISTS (
  SELECT 1
  FROM per_category pc
  WHERE pc.user_id = cp.user_id
    AND pc.category_id = cp.category_id
);

-- ============================================================
-- FILE: 20261126140000_fix_xp_levels.sql
-- ============================================================

-- One authoritative, atomic XP source and a hard level cap at 20.
--
-- Before this migration three screens did a read-modify-write on profiles.xp
-- (missions, daily wheel, learning paths), so two fast awards could overwrite
-- each other. user_stats.total_xp was updated only for missions, so stores
-- drifted apart, and admin could show level 21+ while the app capped at 20.
--
-- Run this in Supabase SQL Editor (direct writes from the app are blocked).

-- Atomic award: the increment happens in the database, not from a stale client
-- read. profiles.xp and user_stats stay in sync in the same transaction.
CREATE OR REPLACE FUNCTION public.add_xp(p_user_id uuid, p_amount int)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
DECLARE v_amount int; v_xp int; v_level int;
BEGIN
  IF auth.uid() IS NULL OR auth.uid() <> p_user_id THEN
    RAISE EXCEPTION 'Not allowed to change this user XP' USING ERRCODE = '42501';
  END IF;

  v_amount := greatest(coalesce(p_amount, 0), 0);

  SELECT greatest(coalesce(xp, 0), 0) INTO v_xp
  FROM public.profiles
  WHERE id = p_user_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Profile not found' USING ERRCODE = 'P0002';
  END IF;

  v_xp := v_xp + v_amount;
  v_level := least(20, greatest(1, floor(sqrt(v_xp::numeric / 50.0))::int + 1));

  UPDATE public.profiles
  SET xp = v_xp, updated_at = now()
  WHERE id = p_user_id;

  INSERT INTO public.user_stats (user_id, total_xp, level, updated_at)
  VALUES (p_user_id, v_xp, v_level, now())
  ON CONFLICT (user_id) DO UPDATE
    SET total_xp = excluded.total_xp,
        level = excluded.level,
        updated_at = now();

  RETURN jsonb_build_object('success', true, 'xp', v_xp, 'level', v_level);
END;
$$;

REVOKE ALL ON FUNCTION public.add_xp(uuid, integer) FROM public, anon;
GRANT EXECUTE ON FUNCTION public.add_xp(uuid, integer) TO authenticated, service_role;

-- Admin-set XP uses the same cap.
CREATE OR REPLACE FUNCTION public.admin_set_user_xp(p_user_id uuid, p_xp int)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
DECLARE v_xp int; v_level int;
BEGIN
  IF NOT public.admin_is_admin() THEN
    RAISE EXCEPTION 'Admin access required' USING ERRCODE = '42501';
  END IF;

  v_xp := greatest(coalesce(p_xp, 0), 0);
  v_level := least(20, greatest(1, floor(sqrt(v_xp::numeric / 50.0))::int + 1));

  UPDATE public.profiles SET xp = v_xp, updated_at = now() WHERE id = p_user_id;
  INSERT INTO public.user_stats (user_id, total_xp, level, updated_at)
  VALUES (p_user_id, v_xp, v_level, now())
  ON CONFLICT (user_id) DO UPDATE
    SET total_xp = excluded.total_xp, level = excluded.level, updated_at = now();

  RETURN jsonb_build_object('success', true, 'xp', v_xp, 'level', v_level);
END;
$$;

-- Repair existing drift: profiles.xp is the value shown across the app and
-- used by the leaderboard/admin, so user_stats is reconciled from it.
UPDATE public.user_stats s
SET total_xp = greatest(coalesce(p.xp, 0), 0),
    level = least(20, greatest(1, floor(sqrt(greatest(coalesce(p.xp, 0), 0)::numeric / 50.0))::int + 1)),
    updated_at = now()
FROM public.profiles p
WHERE s.user_id = p.id;

INSERT INTO public.user_stats (user_id, total_xp, level, updated_at)
SELECT p.id,
       greatest(coalesce(p.xp, 0), 0),
       least(20, greatest(1, floor(sqrt(greatest(coalesce(p.xp, 0), 0)::numeric / 50.0))::int + 1)),
       now()
FROM public.profiles p
WHERE NOT EXISTS (
  SELECT 1 FROM public.user_stats s WHERE s.user_id = p.id
);

-- ============================================================
-- FILE: 20261126150000_add_hesham_esmat_presenter.sql
-- ============================================================

-- Add د. هشام عصمت as a verified presenter profile only.
--
-- Verified 2026-11-26:
-- - official channel: https://www.youtube.com/@DrHeshamEsmat
-- - public video index: https://www.drheshamesmat.com/ (fan-made index which
--   embeds the original YouTube videos; not an official account)
-- - avatar and channel banner load directly from yt3.googleusercontent.com.
--
-- No stable unsigned MP3/RSS feed was found for his lessons, so there are
-- deliberately NO podcasts or episode rows here. The verified YouTube videos
-- live client-side in src/lib/heshamEsmatVideos.ts and use YouTube's official
-- iframe player. They are never counted as Sada episodes or listening time.

INSERT INTO public.hosts (
  id,
  name_ar,
  slug,
  photo_url,
  cover_url,
  title_ar,
  specialty_ar,
  bio_ar,
  country,
  category_id,
  is_verified,
  followers_count,
  social_links,
  created_at
)
VALUES (
  'c9a2e77b-1d4a-4d2f-9a5e-7b0c4f26a1d3'::uuid,
  'هشام عصمت',
  'hesham-esmat',
  'https://yt3.googleusercontent.com/bwOY3aQgbFXSMijSQxAzB0vln0epNT1WU28gxOe0bgBvJYfmN4XzekVF9zrbKS42rbbXsAjug90=s900-c-k-c0x00ffffff-no-rj',
  'https://yt3.googleusercontent.com/N2ravDpn6yKliYdWdjLxMROvPUYlvovakoWbq2PyKA6S6k9wSqTnwDphugt0-pAyykvNexARvWo=w1707-fcrop64=1,00005a57ffffa5a8-k-c0xffffffff-no-nd-rj',
  'الدكتور',
  'طبيب ومحاضر العلوم الطبية الأساسية',
  'طبيب ومحاضر مصري يشرح الكيمياء الحيوية والأحياء الدقيقة لطلاب كليات الطب، ويقدّم حلقات في السيرة النبوية ومقاطع توعوية قصيرة. محاضراته ولقاءاته المتاحة بصوته على يوتيوب؛ لا توجد ملفات صوت ثابتة منشورة باسمه يمكن تشغيلها هنا، لذلك لا تُضاف كحلقات صوت في سدى.',
  'مصر',
  (SELECT id FROM public.categories WHERE name_ar = 'العلوم' ORDER BY created_at LIMIT 1),
  true,
  38600,
  '{"youtube":"https://www.youtube.com/@DrHeshamEsmat"}'::jsonb,
  '2026-11-26T00:00:00.000Z'::timestamptz
)
ON CONFLICT (slug) DO UPDATE SET
  name_ar = EXCLUDED.name_ar,
  photo_url = EXCLUDED.photo_url,
  cover_url = EXCLUDED.cover_url,
  title_ar = EXCLUDED.title_ar,
  specialty_ar = EXCLUDED.specialty_ar,
  bio_ar = EXCLUDED.bio_ar,
  country = EXCLUDED.country,
  category_id = EXCLUDED.category_id,
  is_verified = true,
  followers_count = EXCLUDED.followers_count,
  social_links = EXCLUDED.social_links;

-- ============================================================
-- FILE: 20261126160000_seed_missions_safe.sql
-- ============================================================

-- Idempotent missions seed without PL/pgSQL variables or dollar quoting.
-- Run once in Supabase SQL Editor. The WHERE guard prevents duplicates.

INSERT INTO public.missions
  (title, description, category_id, difficulty, xp_reward, duration_minutes, type)
SELECT v.* FROM (VALUES
  ('تأمل لمدة 5 دقائق', 'اجلس في هدوء وتأمل في نعم الله عليك. ابدأ يومك بالطمأنينة.', (SELECT id FROM public.categories WHERE name_ar = 'روحاني / ديني' LIMIT 1), 'easy', 30, 5, 'daily'),
  ('اقرأ ورداً من القرآن', 'اقرأ صفحة من القرآن الكريم بتدبر وتأمل في معانيها.', (SELECT id FROM public.categories WHERE name_ar = 'روحاني / ديني' LIMIT 1), 'easy', 40, 10, 'daily'),
  ('اقرأ مقالاً علمياً واحداً', 'ابحث عن مقال علمي حديث واقرأه للاطلاع على جديد العلم.', (SELECT id FROM public.categories WHERE name_ar = 'العلوم' LIMIT 1), 'easy', 40, 15, 'daily'),
  ('اقرأ 10 صفحات من كتاب', 'القراءة اليومية تبني عادة الاستمرارية وتوسّع مداركك.', (SELECT id FROM public.categories WHERE name_ar = 'ثقافة وأدب' LIMIT 1), 'easy', 50, 20, 'daily'),
  ('اكتب اليوم في يومياتك', 'خصّص 5 دقائق لكتابة أفكارك ومشاعرك في دفتر يوميات.', (SELECT id FROM public.categories WHERE name_ar = 'ثقافة وأدب' LIMIT 1), 'easy', 30, 5, 'daily'),
  ('امشِ 20 دقيقة', 'المشي اليومي يحسّن صحتك البدنية والنفسية. اخرج وامشِ في الهواء الطلق.', (SELECT id FROM public.categories WHERE name_ar = 'الصحة واللياقة' LIMIT 1), 'easy', 50, 20, 'daily'),
  ('اشرب 8 أكواب ماء', 'اشرب كوبين ماء عند كل وجبة للحفاظ على ترطيب جسمك.', (SELECT id FROM public.categories WHERE name_ar = 'الصحة واللياقة' LIMIT 1), 'easy', 30, 0, 'daily'),
  ('تمرين 15 دقيقة في المنزل', 'قم بتمارين بسيطة: قفزات، ضغط، وتمارين بطن بدون معدات.', (SELECT id FROM public.categories WHERE name_ar = 'الصحة واللياقة' LIMIT 1), 'medium', 60, 15, 'daily'),
  ('تعلم مهارة جديدة لمدة 15 دقيقة', 'شاهد فيديو تعليمي أو اقرأ عن مهارة تريد إتقانها.', (SELECT id FROM public.categories WHERE name_ar = 'المسيرة المهنية' LIMIT 1), 'easy', 40, 15, 'daily'),
  ('خطط ليومك غداً', 'اكتب 3 أهم مهام لليوم التالي قبل النوم.', (SELECT id FROM public.categories WHERE name_ar = 'المسيرة المهنية' LIMIT 1), 'easy', 30, 5, 'daily'),
  ('سجّل مصروفات اليوم', 'اكتب كل ما أنفقته اليوم لمراقبة عاداتك المالية.', (SELECT id FROM public.categories WHERE name_ar = 'المال والاستثمار' LIMIT 1), 'easy', 30, 5, 'daily'),
  ('اتصل بقريب', 'اتصل بصديق أو قريب لم تتصل به منذ فترة وصفِّ يومك معه.', (SELECT id FROM public.categories WHERE name_ar = 'العلاقات والأسرة' LIMIT 1), 'easy', 40, 10, 'daily'),
  ('امضِ 15 دقيقة مع أسرتك بدون هاتف', 'ضع هاتفك بعيداً وامضِ وقتاً نوعياً مع عائلتك.', (SELECT id FROM public.categories WHERE name_ar = 'العلاقات والأسرة' LIMIT 1), 'easy', 40, 15, 'daily'),
  ('اكتب 3 أشياء أنت ممتنٌ لها', 'تدوين الامتنان يومياً يحسّن صحتك النفسية ويُريك ما تملكه من نِعم.', (SELECT id FROM public.categories WHERE name_ar = 'الصحة النفسية' LIMIT 1), 'easy', 30, 5, 'daily'),
  ('تنفّس بعمق لمدة دقيقتين', 'تقنية التنفس 4-7-8: شهيق 4 ثوانٍ، حبس 7، زفير 8.', (SELECT id FROM public.categories WHERE name_ar = 'الصحة النفسية' LIMIT 1), 'easy', 30, 2, 'daily'),
  ('تأمل في قرار اتخذته اليوم', 'راجع قراراً اتخذته اليوم: ما الذي جعله جيداً؟ ما الذي يمكنك تحسينه؟', (SELECT id FROM public.categories WHERE name_ar = 'القيادة' LIMIT 1), 'easy', 40, 10, 'daily'),
  ('تعلم مفهوماً تقنياً جديداً', 'ابحث عن مصطلح تقني لم تفهمه من قبل واقرأ عنه لمدة 10 دقائق.', (SELECT id FROM public.categories WHERE name_ar = 'التقنية' LIMIT 1), 'easy', 40, 10, 'daily'),
  ('استمع لحلقة بودكاست واكتب 3 ملاحظات', 'اختر حلقة من بودكاست نمّي واستمع لها ثم دوّن أهم 3 أفكار تعلمتها.', (SELECT id FROM public.categories WHERE name_ar = 'الصحة النفسية' LIMIT 1), 'medium', 80, 25, 'daily'),
  ('نم مبكراً قبل 11 مساءً', 'النوم المبكر يحسّن تركيزك وطاقتك في اليوم التالي.', (SELECT id FROM public.categories WHERE name_ar = 'الصحة واللياقة' LIMIT 1), 'easy', 40, 0, 'daily'),
  ('أتمم قراءة كتاب كامل', 'اختر كتاباً واقرأه من الغلاف للغلاف خلال الأسبوع.', (SELECT id FROM public.categories WHERE name_ar = 'ثقافة وأدب' LIMIT 1), 'hard', 150, 300, 'weekly'),
  ('تمرّن 4 مرات هذا الأسبوع', 'التزم بجدول رياضي: 4 جلسات تمرين لا تقل عن 30 دقيقة.', (SELECT id FROM public.categories WHERE name_ar = 'الصحة واللياقة' LIMIT 1), 'hard', 200, 120, 'weekly'),
  ('اكتب أهداف الأسبوع', 'حدد 5 أهداف رئيسية لهذا الأسبوع ورتّبها حسب الأولوية.', (SELECT id FROM public.categories WHERE name_ar = 'المسيرة المهنية' LIMIT 1), 'medium', 80, 20, 'weekly'),
  ('اجلس مع عائلتك على مائدة واحدة', 'نظّم اجتماعاً عائلياً أو وجبة جماعية بدون شاشات.', (SELECT id FROM public.categories WHERE name_ar = 'العلاقات والأسرة' LIMIT 1), 'medium', 80, 60, 'weekly'),
  ('تصدّق بصدقة', 'أطعم مسكيناً أو تبرّع لعمل خيري لو لم يكن مالاً.', (SELECT id FROM public.categories WHERE name_ar = 'روحاني / ديني' LIMIT 1), 'medium', 100, 0, 'weekly'),
  ('راجع ميزانية الأسبوع', 'اجلس مع نفسك وراجع ما أنفقته هذا الأسبوع وخطط للأسبوع القادم.', (SELECT id FROM public.categories WHERE name_ar = 'المال والاستثمار' LIMIT 1), 'medium', 80, 30, 'weekly'),
  ('تعلم مهارة جديدة لمدة ساعة', 'خصّص ساعة لتعلم مهارة عملية جديدة: لغة، برمجة، تصميم...', (SELECT id FROM public.categories WHERE name_ar = 'التقنية' LIMIT 1), 'medium', 100, 60, 'weekly'),
  ('مارس التأمل 5 أيام متتالية', 'تأمل لمدة 5 دقائق كل يوم لخمسة أيام في الأسبوع.', (SELECT id FROM public.categories WHERE name_ar = 'الصحة النفسية' LIMIT 1), 'medium', 100, 25, 'weekly'),
  ('قُد اجتماعاً أو مبادرة', 'نظّم نشاطاً جماعياً أو قُد اجتماعاً في عملك أو مجتمعك.', (SELECT id FROM public.categories WHERE name_ar = 'القيادة' LIMIT 1), 'hard', 150, 60, 'weekly'),
  ('شاهد فيلماً وثائقياً علمياً', 'اختر فيلماً وثائقياً عن موضوع علمي واكتب ملاحظة عنه.', (SELECT id FROM public.categories WHERE name_ar = 'العلوم' LIMIT 1), 'medium', 80, 60, 'weekly'),
  ('زُر مكاناً ثقافياً', 'زر متحفاً أو معرضاً أو موقعاً تاريخياً واكتب عن تجربتك.', (SELECT id FROM public.categories WHERE name_ar = 'ثقافة وأدب' LIMIT 1), 'medium', 100, 90, 'weekly'),
  ('تواصل مع 3 أشخاص من شبكتك المهنية', 'راسل 3 زملاء أو معارف لتقوية علاقاتك المهنية.', (SELECT id FROM public.categories WHERE name_ar = 'المسيرة المهنية' LIMIT 1), 'medium', 80, 30, 'weekly'),
  ('تحدي 30 يوماً: تأمل يومياً', 'تأمل لمدة 10 دقائق كل يوم لمدة 30 يوماً متتالية.', (SELECT id FROM public.categories WHERE name_ar = 'الصحة النفسية' LIMIT 1), 'hard', 500, 300, 'challenge'),
  ('تحدي 21 يوماً: اقرأ 20 صفحة يومياً', 'اقرأ 20 صفحة من كتاب كل يوم لمدة 3 أسابيع.', (SELECT id FROM public.categories WHERE name_ar = 'ثقافة وأدب' LIMIT 1), 'hard', 400, 420, 'challenge'),
  ('تحدي صيام 3 أيام', 'صم 3 أيام في هذا الشهر تقرباً وتهذيباً للنفس.', (SELECT id FROM public.categories WHERE name_ar = 'روحاني / ديني' LIMIT 1), 'hard', 300, 0, 'challenge'),
  ('تحدي اللياقة: 10,000 خطوة يومياً لمدة أسبوع', 'حقق 10,000 خطوة كل يوم لمدة أسبوع كامل.', (SELECT id FROM public.categories WHERE name_ar = 'الصحة واللياقة' LIMIT 1), 'hard', 350, 0, 'challenge'),
  ('تحدي المال: ادخر 10% من راتبك', 'ادخر 10% من دخلك هذا الشهر في حساب ادخار مستقل.', (SELECT id FROM public.categories WHERE name_ar = 'المال والاستثمار' LIMIT 1), 'hard', 300, 0, 'challenge'),
  ('تحدي القيادة: قُد مشروعاً تطوعياً', 'ابنِ فريقاً ونفّذ مشروعاً تطوعياً يخدم مجتمعك.', (SELECT id FROM public.categories WHERE name_ar = 'القيادة' LIMIT 1), 'hard', 500, 600, 'challenge'),
  ('تحدي التقنية: ابنِ مشروعاً صغيراً', 'استخدم مهارة تقنية لبناء مشروع بسيط (موقع، تطبيق، سكربت).', (SELECT id FROM public.categories WHERE name_ar = 'التقنية' LIMIT 1), 'hard', 400, 600, 'challenge'),
  ('تحدي العلاقات: اكتب رسالة شكر لـ 5 أشخاص', 'اكتب رسالة شكر صادقة لـ 5 أشخاص أثروا في حياتك.', (SELECT id FROM public.categories WHERE name_ar = 'العلاقات والأسرة' LIMIT 1), 'hard', 250, 60, 'challenge'),
  ('تحدي العلم: اقرأ كتاباً علمياً كاملاً', 'اختر كتاباً علمياً واقرأه كاملاً مع تدوين أهم الأفكار.', (SELECT id FROM public.categories WHERE name_ar = 'العلوم' LIMIT 1), 'hard', 400, 600, 'challenge'),
  ('تحدي المهنة: حدّث سيرتك الذاتية وملفك المهني', 'راجع وحدّث سيرتك الذاتية وملفك في لينكد إن.', (SELECT id FROM public.categories WHERE name_ar = 'المسيرة المهنية' LIMIT 1), 'medium', 120, 90, 'challenge')
) AS v(title, description, category_id, difficulty, xp_reward, duration_minutes, type)
WHERE NOT EXISTS (SELECT 1 FROM public.missions);

INSERT INTO public.missions
  (title, description, category_id, difficulty, xp_reward, duration_minutes, type, linked_episode_id)
SELECT v.* FROM (VALUES
  ('استمع لحلقة "العادات الذرية"', 'استمع للحلقة وطبّق فكرة واحدة منها في يومك.', (SELECT id FROM public.categories WHERE name_ar = 'الصحة النفسية' LIMIT 1), 'medium', 80, 20, 'daily', (SELECT id FROM public.episodes ORDER BY published_at DESC LIMIT 1 OFFSET 0))
) AS v(title, description, category_id, difficulty, xp_reward, duration_minutes, type, linked_episode_id)
WHERE NOT EXISTS (SELECT 1 FROM public.missions WHERE linked_episode_id IS NOT NULL);

-- ============================================================
-- FILE: 20261126170000_auto_assign_daily_missions.sql
-- ============================================================

-- Server-side daily mission assignment + daily digest scheduling.
-- Safe to re-run: functions are replaced and cron jobs are recreated by name.
-- Dates use UTC to match the app's today calculation (new Date().toISOString().split('T')[0]).

set search_path = public, extensions;

create extension if not exists pg_cron with schema extensions;
create extension if not exists pg_net with schema extensions;

-- Assign 3 daily missions to every profile that has none assigned for today.
-- Missions matching the profile interests are preferred, then random fillers.
create or replace function public.assign_daily_missions()
returns integer
language plpgsql
security definer
set search_path = public, extensions
as $assign$
declare
  v_today date := (now() at time zone 'UTC')::date;
  v_user record;
  v_inserted integer := 0;
  v_count integer;
begin
  for v_user in
    select id, coalesce(interests, '{}'::text[]) as interests
    from public.profiles
  loop
    if exists (
      select 1
      from public.user_missions
      where user_id = v_user.id
        and assigned_date = v_today
    ) then
      continue;
    end if;

    insert into public.user_missions (user_id, mission_id, status, assigned_date)
    select v_user.id, m.id, 'pending', v_today
    from public.missions as m
    left join public.categories as c on c.id = m.category_id
    where m.type = 'daily'
    order by
      coalesce((
        select bool_or(
          case lower(x.val)
            when 'spiritual' then 'روحاني / ديني'
            when 'science' then 'العلوم'
            when 'culture' then 'ثقافة وأدب'
            when 'health' then 'الصحة واللياقة'
            when 'career' then 'المسيرة المهنية'
            when 'finance' then 'المال والاستثمار'
            when 'relationships' then 'العلاقات والأسرة'
            when 'mental' then 'الصحة النفسية'
            when 'leadership' then 'القيادة'
            when 'technology' then 'التقنية'
            else null
          end = c.name_ar
        )
        from unnest(v_user.interests) as x(val)
      ), false) desc,
      random()
    limit 3;

    get diagnostics v_count = row_count;
    v_inserted := v_inserted + v_count;
  end loop;

  return v_inserted;
end;
$assign$;

revoke all on function public.assign_daily_missions() from public;
grant execute on function public.assign_daily_missions() to authenticated;

-- Invoke the daily-digest edge function from Postgres. verify_jwt = false in
-- supabase/config.toml, so the publishable key is enough to reach the function.
create or replace function public.trigger_daily_digest()
returns bigint
language plpgsql
security definer
set search_path = public, extensions
as $digest$
begin
  return net.http_post(
    url := 'https://exoopcahdfyawdeawpbq.supabase.co/functions/v1/daily-digest',
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'apikey', 'sb_publishable_0EzcXk4tawQ55P2ICNcq_w_A9bhHLfl',
      'Authorization', 'Bearer sb_publishable_0EzcXk4tawQ55P2ICNcq_w_A9bhHLfl'
    ),
    body := '{}'::jsonb,
    timeout_milliseconds := 10000
  );
end;
$digest$;

revoke all on function public.trigger_daily_digest() from public;

-- (Re)schedule both jobs. pg_cron times are UTC, same as the app and digest.
do $jobs$
begin
  begin
    perform cron.unschedule('sada-assign-daily-missions');
  exception when others then null;
  end;

  perform cron.schedule(
    'sada-assign-daily-missions',
    '5 * * * *',
    'select public.assign_daily_missions();'
  );

  begin
    perform cron.unschedule('sada-daily-digest');
  exception when others then null;
  end;

  perform cron.schedule(
    'sada-daily-digest',
    '10 * * * *',
    'select public.trigger_daily_digest();'
  );
end;
$jobs$;

-- Assign today's missions immediately for existing users (idempotent).
select public.assign_daily_missions();

-- Verify with:
-- select jobid, jobname, schedule, command from cron.job order by jobname;

-- ============================================================
-- FILE: 20261126180000_upgrade_mission_catalogue.sql
-- ============================================================

-- Science-grounded mission catalogue with balanced difficulty levels.
-- XP policy: difficulty sets the band; duration, cognitive load and consistency
-- raise the reward inside that band (easy 30-45 / medium 70-150 / hard 150-650).
-- Safe to re-run: existing titles are updated, new titles inserted, old catalogue archived.
-- No DO blocks or dollar-quoted command strings, so any SQL runner can execute it.

-- ---------------------------------------------------------------------------
-- 1) Balanced daily assignment: one easy + one medium + one hard, interest-first
-- ---------------------------------------------------------------------------
create or replace function public.assign_daily_missions()
returns integer
language plpgsql
security definer
set search_path = public, extensions
as $assign$
declare
  v_today date := (now() at time zone 'UTC')::date;
  v_user record;
  v_level text;
  v_user_count integer;
  v_rows integer;
  v_total integer := 0;
begin
  for v_user in
    select id, coalesce(interests, '{}'::text[]) as interests
    from public.profiles
  loop
    if exists (
      select 1 from public.user_missions
      where user_id = v_user.id and assigned_date = v_today
    ) then
      continue;
    end if;

    v_user_count := 0;

    foreach v_level in array array['easy', 'medium', 'hard'] loop
      insert into public.user_missions (user_id, mission_id, status, assigned_date)
      select v_user.id, m.id, 'pending', v_today
      from public.missions as m
      left join public.categories as c on c.id = m.category_id
      where m.type = 'daily'
        and m.difficulty = v_level
        and not exists (
          select 1 from public.user_missions as um
          where um.user_id = v_user.id
            and um.assigned_date = v_today
            and um.mission_id = m.id
        )
      order by
        coalesce((
          select bool_or(
            case lower(x.val)
              when 'spiritual' then 'روحاني / ديني'
              when 'science' then 'العلوم'
              when 'culture' then 'ثقافة وأدب'
              when 'health' then 'الصحة واللياقة'
              when 'career' then 'المسيرة المهنية'
              when 'finance' then 'المال والاستثمار'
              when 'relationships' then 'العلاقات والأسرة'
              when 'mental' then 'الصحة النفسية'
              when 'leadership' then 'القيادة'
              when 'technology' then 'التقنية'
              else null
            end = c.name_ar
          )
          from unnest(v_user.interests) as x(val)
        ), false) desc,
        random()
      limit 1;

      get diagnostics v_rows = row_count;
      v_user_count := v_user_count + v_rows;
      v_total := v_total + v_rows;
    end loop;

    if v_user_count < 3 then
      insert into public.user_missions (user_id, mission_id, status, assigned_date)
      select v_user.id, m.id, 'pending', v_today
      from public.missions as m
      left join public.categories as c on c.id = m.category_id
      where m.type = 'daily'
        and not exists (
          select 1 from public.user_missions as um
          where um.user_id = v_user.id
            and um.assigned_date = v_today
            and um.mission_id = m.id
        )
      order by
        coalesce((
          select bool_or(
            case lower(x.val)
              when 'spiritual' then 'روحاني / ديني'
              when 'science' then 'العلوم'
              when 'culture' then 'ثقافة وأدب'
              when 'health' then 'الصحة واللياقة'
              when 'career' then 'المسيرة المهنية'
              when 'finance' then 'المال والاستثمار'
              when 'relationships' then 'العلاقات والأسرة'
              when 'mental' then 'الصحة النفسية'
              when 'leadership' then 'القيادة'
              when 'technology' then 'التقنية'
              else null
            end = c.name_ar
          )
          from unnest(v_user.interests) as x(val)
        ), false) desc,
        random()
      limit 3 - v_user_count;

      get diagnostics v_rows = row_count;
      v_total := v_total + v_rows;
    end if;
  end loop;

  return v_total;
end;
$assign$;

revoke all on function public.assign_daily_missions() from public;
grant execute on function public.assign_daily_missions() to authenticated;

-- ---------------------------------------------------------------------------
-- 2) New catalogue (60 missions: 30 daily, 18 weekly, 12 challenge)
-- ---------------------------------------------------------------------------
-- One statement only: no temp table, so it works on pooled SQL runners.
with new_missions(title, description, category_name, difficulty, xp_reward, duration_minutes, type) as (
values
  ('تنفّس بإيقاع ٤-٦ لمدة ٦ دقائق', 'شهيق ٤ ثوانٍ وزفير ٦ ست مرات في الدقيقة. التنفس البطيء ينشّط الجهاز اللاودي ويرفع تباين معدل ضربات القلب (HRV)، المؤشر الفسيولوجي للاسترخاء.', 'روحاني / ديني', 'easy', 40, 6, 'daily'),
  ('اكتب ثلاث نِعم قبل النوم', 'تدوين الامتنان يومياً يرتبط بارتفاع الرفاه النفسي وتقليل أثر التوتر في دراسات الامتنان.', 'روحاني / ديني', 'easy', 30, 5, 'daily'),
  ('استدعِ معلومة قبل قراءتها', 'قبل فتح المصدر، حاول تذكّر ما تعرفه. الاسترجاع النشط أقوى من إعادة القراءة في ترسيخ الذاكرة (تأثير الاختبار).', 'العلوم', 'easy', 35, 5, 'daily'),
  ('اكتب سؤالاً علمياً واحداً', 'صياغة سؤال محدد تنشّط الفضول وتحسّن الترميز الذهني للمعلومة الجديدة مقارنة بالقراءة السلبية.', 'العلوم', 'easy', 30, 4, 'daily'),
  ('اقرأ ١٠ صفحات قراءة بطيئة', 'القراءة العميقة المتواصلة تبني تمثلاً ذهنياً للنص وتقلل التشتت مقارنة بالتصفح السريع.', 'ثقافة وأدب', 'easy', 40, 15, 'daily'),
  ('لخّص ما قرأته في جملتين', 'إعادة الصياغة قسراً تجبر الدماغ على معالجة المعنى بدل حفظ الكلمات، فتقوي الفهم والاحتفاظ.', 'ثقافة وأدب', 'easy', 35, 5, 'daily'),
  ('امشِ ١٠ دقائق بعد وجبة', 'المشي الخفيف بعد الأكل يقلل ذروة الجلوكوز في الدم عبر زيادة امتصاص العضلات له.', 'الصحة واللياقة', 'easy', 45, 10, 'daily'),
  ('قف وتحرك ثلاث دقائق الآن', 'كسر الجلوس الطويل بفواصل قصيرة يقلل آثاره الأيضية ويحسّن الدورة الدموية.', 'الصحة واللياقة', 'easy', 30, 3, 'daily'),
  ('اكتب أهم ثلاث مهام الغد', 'تحويل النية إلى خطة محددة يرفع احتمال التنفيذ ويقلل الاعتماد على قوة الإرادة.', 'المسيرة المهنية', 'easy', 35, 5, 'daily'),
  ('سجّل مصروفات اليوم في دقيقة', 'المراقبة الذاتية للسلوك المالي أول خطوة في تعديله؛ ما يُقاس يُدار.', 'المال والاستثمار', 'easy', 30, 2, 'daily'),
  ('أرسل رسالة شكر لشخص', 'التعبير عن الامتنان يقوّي الروابط الاجتماعية، والروابط الاجتماعية من أقوى المنبئات بالصحة والطول العمري.', 'العلاقات والأسرة', 'easy', 35, 4, 'daily'),
  ('أعد صياغة فكرة سلبية', 'إعادة التقييم المعرفي تغيّر تفسير الحدث بدل تغييره، فتقلل شدّة المشاعر السلبية.', 'الصحة النفسية', 'easy', 40, 5, 'daily'),
  ('دوّن قراراً اتخذته اليوم', 'سجّل القرار ومبرراته وتوقعه؛ مذكرات القرار تقلل الانحياز بأثر رجعي وتحسّن الحكم لاحقاً.', 'القيادة', 'easy', 40, 6, 'daily'),
  ('فعّل المصادقة الثنائية في حساب واحد', 'المصادقة الثنائية تمنع أغلب عمليات تسجيل الدخول غير المصرّح بها حتى لو تسربت كلمة المرور.', 'التقنية', 'easy', 45, 8, 'daily'),
  ('تأمل مراقبة ١٢ دقيقة', 'ملاحظة الأفكار دون الحكم عليها تقلل الاجترار؛ دراسات التأمل الذهني تُظهر أثراً متوسطاً على القلق.', 'روحاني / ديني', 'medium', 75, 12, 'daily'),
  ('طبّق التكرار المتباعد', 'راجع ما تعلّمته اليوم بعد يومين ثم بعد أسبوع. منحنى النسيان يفسّر لماذا يفوق التكرار المتباعد الحشو.', 'العلوم', 'medium', 85, 20, 'daily'),
  ('اكتب ١٥٠ كلمة عن يومك', 'الكتابة التعبيرية عن المشاعر تقلل عبء التفكير المصاحب للضغوط وتحسّن التنظيم الانفعالي.', 'ثقافة وأدب', 'medium', 80, 15, 'daily'),
  ('تمرين مقاومة ٢٠ دقيقة', 'تمارين المقاومة تحسّن كتلة العضل وحساسية الأنسولين، وتوصيات الصحة العالمية تشير إلى جلستين أسبوعياً على الأقل.', 'الصحة واللياقة', 'medium', 95, 20, 'daily'),
  ('احمِ نومك الليلة', 'النوم ٧-٩ ساعات بانتظام يدعم الذاكرة وتنظيم المزاج؛ حدد موعد نومك الآن وأوقف الشاشة قبله بـ٣٠ دقيقة.', 'الصحة واللياقة', 'medium', 70, 10, 'daily'),
  ('جلسة عمل عميق ٤٥ دقيقة', 'أظهرت أبحاث الانتباه أن التبديل المتكرر بين المهام يهدر جزءاً كبيراً من الوقت، فالعمل المتواصل أعلى إنتاجية.', 'المسيرة المهنية', 'medium', 110, 45, 'daily'),
  ('احسب ادخارك بعد عشر سنوات', 'استخدم الفائدة المركّبة لحساب قيمة ادخارك بعد ١٠ سنوات؛ إدراك الزمن يغيّر القرار اليوم.', 'المال والاستثمار', 'medium', 80, 15, 'daily'),
  ('استمع عشر دقائق بلا مقاطعة', 'العقل يحتاج وقتاً لمعالجة كلام الطرف الآخر قبل الرد؛ الاستماع الكامل يقلل سوء الفهم ويرفع جودة العلاقة.', 'العلاقات والأسرة', 'medium', 75, 10, 'daily'),
  ('اكتب مخاوفك ثم حدد وقتاً لها', 'تأجيل القلق إلى وقت محدد تقنية معرفية مُثبتة لتقليل اجترار القلق طوال اليوم.', 'الصحة النفسية', 'medium', 85, 12, 'daily'),
  ('اطلب تغذية راجعة صادقة', 'التغذية الراجعة المحددة والقابلة للتنفيذ أسرع في تحسين الأداء من التقييم العام.', 'القيادة', 'medium', 90, 15, 'daily'),
  ('تعلّم مفهوماً تقنياً بتطبيق', 'التعلّم بالمشروع يرسّخ الفهم أكثر من المشاهدة وحدها لأنه يربط المعرفة بقرارات فعلية.', 'التقنية', 'medium', 95, 25, 'daily'),
  ('جلسة تعلّم مكثفة ٦٠ دقيقة', 'قسّمها إلى دورات استرجاع وتغذية راجعة. التدريب المتعمّد يعتمد على تحدٍّ فوق مستوى الراحة وتصحيح فوري.', 'العلوم', 'hard', 170, 60, 'daily'),
  ('أنجز أصعب مهمة في ٩٠ دقيقة', 'ابدأ بالمهمة الأعلى تكلفة معرفية قبل تراكم القرارات؛ قوة الإرادة تتعرض للإرهاق مع كثرة الاختيارات.', 'المسيرة المهنية', 'hard', 200, 90, 'daily'),
  ('قوة + مشي ٤٥ دقيقة', 'مزج تمارين المقاومة مع المشي يجمع فوائد القوة واللياقة القلبية في جلسة واحدة.', 'الصحة واللياقة', 'hard', 160, 45, 'daily'),
  ('مراجعة معرفية ٤٠ دقيقة', 'راجع ما تعلّمته، ما شعرت به، والقرارات التي اتخذتها؛ المراجعة الواعية تحوّل الخبرة إلى نموذج قابل للتحسين.', 'الصحة النفسية', 'hard', 150, 40, 'daily'),
  ('ابنِ سكربتاً يحل مشكلة يومية', 'طبّق مفهوماً تقنياً في أداة صغيرة تستخدمها فعلاً؛ النقل المعرفي يحدث عند التطبيق لا عند الحفظ.', 'التقنية', 'hard', 190, 60, 'daily'),
  ('تأمل ٥ دقائق يومياً ٧ أيام', 'انتظام الجرعة الصغيرة أهم من طول الجلسة؛ التكرار اليومي في نفس السياق يرسّخ العادة.', 'روحاني / ديني', 'easy', 90, 35, 'weekly'),
  ('امشِ ١٥ دقيقة خمسة أيام', 'المشي المنتظم يقلل خطر الأمراض القلبية الأيضية حتى بجرعات متوسطة.', 'الصحة واللياقة', 'easy', 100, 75, 'weekly'),
  ('اقرأ ملخص دراسة واحدة', 'افهم السؤال والعينة والحدود قبل النتيجة؛ القراءة النقدية تحميك من تعميم النتائج.', 'العلوم', 'medium', 120, 45, 'weekly'),
  ('اقرأ ١٠٠ صفحة هذا الأسبوع', 'وزّع القراءة على أيام بدل جلسة واحدة؛ التكرار المتباعد مع النص يحسّن الاحتفاظ.', 'ثقافة وأدب', 'medium', 130, 180, 'weekly'),
  ('ثلاث جلسات مقاومة هذا الأسبوع', 'توزيع التمرين على أيام يسمح للعضلات بالتعافي، وهو شرط لبناء القوة.', 'الصحة واللياقة', 'medium', 150, 120, 'weekly'),
  ('راجع أسبوعك وخطّط للتالي', 'المراجعة الأسبوعية تغلق المهام المفتوحة وتقلل الحمل الذهني المتبقي.', 'المسيرة المهنية', 'medium', 110, 40, 'weekly'),
  ('طبّق قاعدة ٥٠/٣٠/٢٠', 'قسّم الدخل إلى احتياجات ورغبات وادخار؛ القواعد البسيطة تقلل إرهاق القرار المالي.', 'المال والاستثمار', 'medium', 125, 45, 'weekly'),
  ('تواصل مع ثلاثة أشخاص باستماع', 'العلاقات الاجتماعية القوية ترتبط بصحة أفضل، وجودة الاستماع أهم من عدد الرسائل.', 'العلاقات والأسرة', 'medium', 115, 60, 'weekly'),
  ('خمسة أيام تدوين امتنان', 'جرعة أسبوعية من الامتنان تُظهر أثراً تراكمياً على المزاج يقوى مع الانتظام.', 'الصحة النفسية', 'medium', 105, 35, 'weekly'),
  ('قُد مبادرة صغيرة', 'إشراك الفريق في القرار يرفع الأمان النفسي، وهو من أقوى التنبئات بأداء الفرق.', 'القيادة', 'medium', 140, 90, 'weekly'),
  ('راجع خصوصية حساباتك', 'تحديث كلمات المرور ومراجعة الصلاحيات يقلل سطح الهجوم الرقمي بشكل ملموس.', 'التقنية', 'medium', 120, 60, 'weekly'),
  ('تعلّم موضوعاً كاملاً بالاسترجاع', 'خطّط سبعة أيام تقرأ فيها وتسترجع وتطبّق دون مراجعة نصية مباشرة.', 'العلوم', 'hard', 220, 210, 'weekly'),
  ('اكتب مقالاً ٨٠٠ كلمة ثم أعد كتابته', 'إعادة الكتابة تقوية للفكرة قبل الصياغة؛ المسودة الثانية دائماً أوضح من الأولى.', 'ثقافة وأدب', 'hard', 200, 180, 'weekly'),
  ('خمسة أيام نوم منتظم مع تمرين', 'انتظام النوم يضبط إيقاع الساعة البيولوجية، والتمرين في الوقت نفسه يحسّن جودة النوم العميق.', 'الصحة واللياقة', 'hard', 240, 180, 'weekly'),
  ('أنجز مشروعاً جانبياً صغيراً', 'مشروع مكتمل بقيمة قابلة للاستخدام يعلمك أكثر من ساعات التخطيط.', 'المسيرة المهنية', 'hard', 260, 240, 'weekly'),
  ('ابنِ صندوق طوارئ على أربعة أسابيع', 'وجود سيولة لثلاثة أشهر يقلل الضغط المالي ويمنع قرارات الاضطرار.', 'المال والاستثمار', 'hard', 230, 180, 'weekly'),
  ('أصلح خلافاً بحوار منظّم', 'عبّر عن الاحتياج لا عن الحكم، واستمع للطرف الآخر؛ هذا الأساس في حل النزاع.', 'العلاقات والأسرة', 'hard', 210, 90, 'weekly'),
  ('برنامج تقييم معرفي ٧ أيام', 'راقب الأفكار التلقائية وصنّفها واختبر بدائلها الأكثر واقعية.', 'الصحة النفسية', 'hard', 220, 140, 'weekly'),
  ('تحدي ١٤ يوماً: ٢٠ صفحة يومياً', 'الاستمرارية أهم من الكم، والجرعة اليومية الصغيرة تتراكم.', 'ثقافة وأدب', 'medium', 280, 280, 'challenge'),
  ('تحدي ٣٠ يوماً تأمل يومي', 'تراكم الجلسات القصيرة يغيّر استجابة الدماغ للمنبهات التوترية مع الوقت.', 'روحاني / ديني', 'hard', 420, 300, 'challenge'),
  ('تحدي ٣٠ يوماً تعلّم ٢٥ دقيقة', 'التراكم اليومي مع الاسترجاع المتباعد يتفوق على دفعات الحشو الطويلة.', 'العلوم', 'hard', 450, 750, 'challenge'),
  ('تحدي ٢١ يوماً كتابة ٣٠٠ كلمة', 'الكتابة اليومية المنتظمة تحسّن الوضوح الذهني وتقلل التشظي الانتباهي.', 'ثقافة وأدب', 'hard', 400, 630, 'challenge'),
  ('تحدي ٣٠ يوماً ٨٠٠٠ خطوة', 'النشاط اليومي المعتدل يقلل الوفيات لأسباب قلبية ويعزز حساسية الأنسولين.', 'الصحة واللياقة', 'hard', 480, 300, 'challenge'),
  ('تحدي ١٢ أسبوعاً قوة ٣ مرات', 'التقدّم التدريجي في الحمل هو المحرك الأساسي لنمو العضل والقوة.', 'الصحة واللياقة', 'hard', 650, 1440, 'challenge'),
  ('تحدي ٣٠ يوماً عمل عميق ٩٠ دقيقة', 'حماية فترة واحدة يومياً من المقاطعات تنتج أثراً تراكمياً في الإنتاج الإبداعي.', 'المسيرة المهنية', 'hard', 600, 2700, 'challenge'),
  ('تحدي ٩٠ يوماً ادخار ١٠٪', 'الادخار الآلي يحوّل القرار إلى نظام، ويستفيد من وقت أطول في الفائدة المركّبة.', 'المال والاستثمار', 'hard', 520, 180, 'challenge'),
  ('تحدي ٣٠ يوماً رسالة شكر', 'تكرار التعبير عن التقدير يبني رصيداً اجتماعياً يحمي من الوحدة.', 'العلاقات والأسرة', 'hard', 380, 150, 'challenge'),
  ('تحدي ٣٠ يوماً إعادة تأطير', 'تدريب إعادة التقييم يقلل الاستجابة التوترية ويجعل التفسير البديل أسهل تلقائياً.', 'الصحة النفسية', 'hard', 430, 300, 'challenge'),
  ('تحدي ٦٠ يوماً مشروع تطوعي', 'العمل التطوعي المنظّم يجمع بين الهدف الاجتماعي وتعلّم القيادة تحت قيود واقعية.', 'القيادة', 'hard', 620, 1200, 'challenge'),
  ('تحدي ٣٠ يوماً كود يومي', 'الممارسة اليومية القصيرة مع مراجعة الكود تبني مهارة أسرع من جلسات متفرقة.', 'التقنية', 'hard', 580, 900, 'challenge'),
  ('تحدي ٤٥ يوماً ساعة بلا شاشات', 'تقليل التحفيز الرقمي المسائي يخفف التشتت ويحسّن جودة النوم؛ البديل المعتاد يعيد بناء الانتباه.', 'الصحة النفسية', 'hard', 500, 1350, 'challenge')
),
updated as (
  update public.missions as m
  set description = n.description,
      category_id = (select id from public.categories where name_ar = n.category_name limit 1),
      difficulty = n.difficulty,
      xp_reward = n.xp_reward,
      duration_minutes = n.duration_minutes,
      type = n.type
  from new_missions as n
  where m.title = n.title
  returning m.id
),
inserted as (
  insert into public.missions (title, description, category_id, difficulty, xp_reward, duration_minutes, type)
  select n.title,
         n.description,
         (select id from public.categories where name_ar = n.category_name limit 1),
         n.difficulty,
         n.xp_reward,
         n.duration_minutes,
         n.type
  from new_missions as n
  where not exists (select 1 from public.missions as m where m.title = n.title)
  returning id
)
update public.missions as m
set type = 'archived'
where m.type in ('daily', 'weekly', 'challenge')
  and not exists (select 1 from new_missions as n where n.title = m.title);

-- Assign missions for today with the new balanced levels, immediately and idempotently.
select public.assign_daily_missions();

-- Verify with:
-- select type, difficulty, count(*), min(xp_reward), max(xp_reward)
-- from public.missions where type <> 'archived'
-- group by 1, 2 order by 1, 2;

-- ============================================================
-- FILE: 20261126210000_cleanup_empty_learning_paths.sql
-- ============================================================

-- Remove learning paths that have no steps.
--
-- Repeated runs of the old seed migration created 5 copies of each original
-- path (30 rows total). The later "professional" seed added 8 paths with
-- fixed IDs and real steps, but the older empty copies still sort first and
-- render as cards saying "0 خطوات" with nowhere to go.
--
-- Safe to re-run: after the first run there are no step-less paths left.
-- Run in Supabase SQL Editor.
--
-- NOTE: this deliberately avoids a TEMP TABLE. Some SQL clients (including
-- Supabase's editor) commit between statements, so ON COMMIT DROP removed the
-- temp table before the INSERT could read it -> 42P01.

with retired_enrollments as (
  select e.user_id, e.enrolled_at, p.title
  from user_path_enrollments e
  join learning_paths p on p.id = e.path_id
  where not exists (
    select 1 from learning_path_steps s where s.path_id = p.id
  )
), remapped as (
  select
    user_id,
    enrolled_at,
    case
      when title like '%30 يوماً لعادات أفضل%' then 'b1000001-0000-4000-8000-000000000001'::uuid
      when title like '%بناء الثقة بالنفس%' then 'b1000001-0000-4000-8000-000000000004'::uuid
      when title like '%أساسيات المال الذكي%' then 'b1000001-0000-4000-8000-000000000002'::uuid
      when title like '%رحلة القيادة%' then 'b1000001-0000-4000-8000-000000000008'::uuid
      when title like '%نمو روحي عميق%' then 'b1000001-0000-4000-8000-000000000005'::uuid
      when title like '%طاقة وصحة%' then 'b1000001-0000-4000-8000-000000000003'::uuid
      else null::uuid
    end as path_id
  from retired_enrollments
)
insert into user_path_enrollments (user_id, path_id, enrolled_at)
select user_id, path_id, enrolled_at
from remapped
where path_id is not null
on conflict (user_id, path_id) do nothing;

-- Deleting the path cascades to its enrollments (and any step progress).
delete from learning_paths p
where not exists (
  select 1 from learning_path_steps s where s.path_id = p.id
);

-- ============================================================
-- FILE: 20261127120000_admin_lifetime_listening.sql
-- ============================================================

-- Lifetime listening analytics for the admin panel.
--
-- The users table shows one number for "الاستماع". This migration makes that
-- number explicitly cumulative since the user first opened the app, and adds
-- the supporting report (first/last listen, active days, per-category and
-- per-episode breakdown) without changing the existing dashboard payload.
--
-- Safe to re-run. Depends on 20261125190000_admin_dashboard.sql.
-- No temp tables or DO blocks, so it works on pooled SQL runners.

-- ---------------------------------------------------------------------------
-- 1) Dashboard wrapper that adds a per-user lifetime listening summary
-- ---------------------------------------------------------------------------
create or replace function public.admin_get_dashboard_with_listening()
returns jsonb
language plpgsql
stable
security definer
set search_path = public, auth, pg_temp
as $fn$
declare
  v_dashboard jsonb;
  v_report jsonb;
begin
  if not public.admin_is_admin() then
    raise exception 'Admin access required' using errcode = '42501';
  end if;

  v_dashboard := public.admin_get_dashboard();

  with history as (
    select lh.user_id,
           sum(greatest(coalesce(lh.progress_seconds, 0), 0))::bigint as history_seconds,
           min(lh.updated_at) as first_listen_at,
           max(lh.updated_at) as last_listen_at,
           count(*) filter (where greatest(coalesce(lh.progress_seconds, 0), 0) > 0) as episodes_started,
           count(*) filter (where lh.completed) as episodes_completed,
           count(distinct lh.updated_at::date) as active_days
    from public.listening_history lh
    group by lh.user_id
  ),
  stats as (
    select user_id, greatest(coalesce(total_listening_seconds, 0), 0)::bigint as stats_seconds
    from public.user_stats
  ),
  per_category as (
    select lh.user_id,
           coalesce(c.name_ar, 'غير مصنّف') as category,
           sum(greatest(coalesce(lh.progress_seconds, 0), 0))::bigint as seconds
    from public.listening_history lh
    join public.episodes e on e.id = lh.episode_id
    join public.podcasts p on p.id = e.podcast_id
    left join public.categories c on c.id = p.category_id
    group by 1, 2
  ),
  category_json as (
    select user_id,
           jsonb_agg(jsonb_build_object('category', category, 'seconds', seconds) order by seconds desc) as items
    from per_category
    group by user_id
  )
  select coalesce(jsonb_agg(jsonb_build_object(
    'userId', pr.id,
    'joinedAt', pr.created_at,
    'lifetimeSeconds', greatest(coalesce(s.stats_seconds, 0), coalesce(h.history_seconds, 0)),
    'historySeconds', coalesce(h.history_seconds, 0),
    'statsSeconds', coalesce(s.stats_seconds, 0),
    'firstListenAt', h.first_listen_at,
    'lastListenAt', h.last_listen_at,
    'episodesStarted', coalesce(h.episodes_started, 0),
    'episodesCompleted', coalesce(h.episodes_completed, 0),
    'activeDays', coalesce(h.active_days, 0),
    'byCategory', coalesce(cj.items, '[]'::jsonb)
  )), '[]'::jsonb)
  into v_report
  from public.profiles pr
  left join history h on h.user_id = pr.id
  left join stats s on s.user_id = pr.id
  left join category_json cj on cj.user_id = pr.id;

  return v_dashboard || jsonb_build_object('listeningReport', v_report);
end;
$fn$;

revoke all on function public.admin_get_dashboard_with_listening() from public, anon;
grant execute on function public.admin_get_dashboard_with_listening() to authenticated, service_role;

-- ---------------------------------------------------------------------------
-- 2) Full listening report for one user (opened from the user detail modal)
-- ---------------------------------------------------------------------------
create or replace function public.admin_get_user_listening(p_user_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = public, auth, pg_temp
as $fn$
declare
  v_summary jsonb;
  v_episodes jsonb;
begin
  if not public.admin_is_admin() then
    raise exception 'Admin access required' using errcode = '42501';
  end if;

  with history as (
    select sum(greatest(coalesce(lh.progress_seconds, 0), 0))::bigint as history_seconds,
           min(lh.updated_at) as first_listen_at,
           max(lh.updated_at) as last_listen_at,
           count(*) filter (where greatest(coalesce(lh.progress_seconds, 0), 0) > 0) as episodes_started,
           count(*) filter (where lh.completed) as episodes_completed,
           count(distinct lh.updated_at::date) as active_days
    from public.listening_history lh
    where lh.user_id = p_user_id
  ),
  stats as (
    select greatest(coalesce(total_listening_seconds, 0), 0)::bigint as stats_seconds
    from public.user_stats
    where user_id = p_user_id
  ),
  per_category as (
    select coalesce(c.name_ar, 'غير مصنّف') as category,
           sum(greatest(coalesce(lh.progress_seconds, 0), 0))::bigint as seconds
    from public.listening_history lh
    join public.episodes e on e.id = lh.episode_id
    join public.podcasts p on p.id = e.podcast_id
    left join public.categories c on c.id = p.category_id
    where lh.user_id = p_user_id
    group by 1
  ),
  category_json as (
    select jsonb_agg(jsonb_build_object('category', category, 'seconds', seconds) order by seconds desc) as items
    from per_category
  )
  select jsonb_build_object(
    'userId', p_user_id,
    'joinedAt', (select created_at from public.profiles where id = p_user_id),
    'lifetimeSeconds', greatest(coalesce(s.stats_seconds, 0), coalesce(h.history_seconds, 0)),
    'historySeconds', coalesce(h.history_seconds, 0),
    'statsSeconds', coalesce(s.stats_seconds, 0),
    'firstListenAt', h.first_listen_at,
    'lastListenAt', h.last_listen_at,
    'episodesStarted', coalesce(h.episodes_started, 0),
    'episodesCompleted', coalesce(h.episodes_completed, 0),
    'activeDays', coalesce(h.active_days, 0),
    'byCategory', coalesce(cj.items, '[]'::jsonb)
  )
  into v_summary
  from (select 1) as one
  left join history h on true
  left join stats s on true
  left join category_json cj on true;

  select coalesce(jsonb_agg(jsonb_build_object(
    'episodeId', e.id,
    'title', e.title,
    'podcastTitle', p.title,
    'category', coalesce(c.name_ar, 'غير مصنّف'),
    'durationSeconds', coalesce(e.duration_seconds, 0),
    'progressSeconds', greatest(coalesce(lh.progress_seconds, 0), 0),
    'percent', case
      when coalesce(e.duration_seconds, 0) > 0
      then least(100, round(100.0 * greatest(coalesce(lh.progress_seconds, 0), 0) / e.duration_seconds))::int
      else 0
    end,
    'completed', coalesce(lh.completed, false),
    'updatedAt', lh.updated_at
  ) order by greatest(coalesce(lh.progress_seconds, 0), 0) desc), '[]'::jsonb)
  into v_episodes
  from public.listening_history lh
  join public.episodes e on e.id = lh.episode_id
  left join public.podcasts p on p.id = e.podcast_id
  left join public.categories c on c.id = p.category_id
  where lh.user_id = p_user_id;

  return jsonb_build_object('summary', v_summary, 'episodes', coalesce(v_episodes, '[]'::jsonb));
end;
$fn$;

revoke all on function public.admin_get_user_listening(uuid) from public, anon;
grant execute on function public.admin_get_user_listening(uuid) to authenticated, service_role;

-- Verify in the SQL editor (the RPC itself needs the admin JWT from the app):
-- select pr.id,
--        greatest(coalesce(s.total_listening_seconds, 0), coalesce(h.total, 0)) as lifetime_seconds
-- from public.profiles pr
-- left join public.user_stats s on s.user_id = pr.id
-- left join (select user_id, sum(greatest(coalesce(progress_seconds, 0), 0))::bigint as total
--            from public.listening_history group by 1) h on h.user_id = pr.id
-- order by lifetime_seconds desc;

-- ============================================================
-- FILE: 20261127130000_repair_daily_mission_assignment.sql
-- ============================================================

-- Repair daily mission assignment after the catalogue was replaced.
--
-- Problem: a user who already had `user_missions` rows for today was skipped by
-- assign_daily_missions(), even when those rows pointed at archived missions.
-- The daily tab hid them but the stats card still counted them, so the page
-- showed "3 مهام اليوم" together with an empty list.
--
-- This version counts only active daily missions, fills missing difficulty
-- levels, cleans up unfinished rows that point at archived missions, and then
-- reassigns. Completed rows are never deleted.
--
-- Safe to re-run. No temp tables or DO blocks, so any SQL runner works.

create or replace function public.assign_daily_missions()
returns integer
language plpgsql
security definer
set search_path = public, extensions
as $assign$
declare
  v_today date := (now() at time zone 'UTC')::date;
  v_user record;
  v_level text;
  v_daily_count integer;
  v_rows integer;
  v_total integer := 0;
begin
  for v_user in
    select id, coalesce(interests, '{}'::text[]) as interests
    from public.profiles
  loop
    select count(*) into v_daily_count
    from public.user_missions as um
    join public.missions as m on m.id = um.mission_id
    where um.user_id = v_user.id
      and um.assigned_date = v_today
      and m.type = 'daily';

    if v_daily_count >= 3 then
      continue;
    end if;

    foreach v_level in array array['easy', 'medium', 'hard'] loop
      if exists (
        select 1
        from public.user_missions as um
        join public.missions as m on m.id = um.mission_id
        where um.user_id = v_user.id
          and um.assigned_date = v_today
          and m.type = 'daily'
          and m.difficulty = v_level
      ) then
        continue;
      end if;

      insert into public.user_missions (user_id, mission_id, status, assigned_date)
      select v_user.id, m.id, 'pending', v_today
      from public.missions as m
      left join public.categories as c on c.id = m.category_id
      where m.type = 'daily'
        and m.difficulty = v_level
        and not exists (
          select 1 from public.user_missions as um
          where um.user_id = v_user.id
            and um.assigned_date = v_today
            and um.mission_id = m.id
        )
      order by
        coalesce((
          select bool_or(
            case lower(x.val)
              when 'spiritual' then 'روحاني / ديني'
              when 'science' then 'العلوم'
              when 'culture' then 'ثقافة وأدب'
              when 'health' then 'الصحة واللياقة'
              when 'career' then 'المسيرة المهنية'
              when 'finance' then 'المال والاستثمار'
              when 'relationships' then 'العلاقات والأسرة'
              when 'mental' then 'الصحة النفسية'
              when 'leadership' then 'القيادة'
              when 'technology' then 'التقنية'
              else null
            end = c.name_ar
          )
          from unnest(v_user.interests) as x(val)
        ), false) desc,
        random()
      limit 1;

      get diagnostics v_rows = row_count;
      v_daily_count := v_daily_count + v_rows;
      v_total := v_total + v_rows;
    end loop;

    if v_daily_count < 3 then
      insert into public.user_missions (user_id, mission_id, status, assigned_date)
      select v_user.id, m.id, 'pending', v_today
      from public.missions as m
      left join public.categories as c on c.id = m.category_id
      where m.type = 'daily'
        and not exists (
          select 1 from public.user_missions as um
          where um.user_id = v_user.id
            and um.assigned_date = v_today
            and um.mission_id = m.id
        )
      order by
        coalesce((
          select bool_or(
            case lower(x.val)
              when 'spiritual' then 'روحاني / ديني'
              when 'science' then 'العلوم'
              when 'culture' then 'ثقافة وأدب'
              when 'health' then 'الصحة واللياقة'
              when 'career' then 'المسيرة المهنية'
              when 'finance' then 'المال والاستثمار'
              when 'relationships' then 'العلاقات والأسرة'
              when 'mental' then 'الصحة النفسية'
              when 'leadership' then 'القيادة'
              when 'technology' then 'التقنية'
              else null
            end = c.name_ar
          )
          from unnest(v_user.interests) as x(val)
        ), false) desc,
        random()
      limit 3 - v_daily_count;

      get diagnostics v_rows = row_count;
      v_total := v_total + v_rows;
    end if;
  end loop;

  return v_total;
end;
$assign$;

revoke all on function public.assign_daily_missions() from public;
grant execute on function public.assign_daily_missions() to authenticated, service_role;

-- Drop only unfinished rows that point at archived missions from the old pool.
-- Completed rows stay in the history so XP and stats are never lost.
delete from public.user_missions as um
using public.missions as m
where m.id = um.mission_id
  and m.type = 'archived'
  and um.assigned_date = (now() at time zone 'UTC')::date
  and um.status in ('pending', 'in_progress');

-- Give everyone a fresh balanced set for today (idempotent).
select public.assign_daily_missions();

-- Verify with:
-- select um.user_id, count(*) filter (where m.type = 'daily') as daily,
--        count(*) filter (where m.type = 'archived') as archived
-- from public.user_missions um join public.missions m on m.id = um.mission_id
-- where um.assigned_date = (now() at time zone 'UTC')::date
-- group by 1 order by 1;

-- ============================================================
-- FILE: 20261127140000_expanded_learning_paths.sql
-- ============================================================

-- Expanded learning paths: 7 new professional paths, 3 stages each.
--
-- Run this in Supabase SQL Editor after 20261126210000_cleanup_empty_learning_paths.sql.
-- Idempotent: fixed UUIDs + ON CONFLICT, so re-running never duplicates rows.
--
-- Stages are stored on learning_path_steps.stage:
--   1 = التأسيس  2 = التطبيق  3 = الإتقان
-- The UI groups steps by this value and keeps the sequential lock: a step
-- (and its linked podcast) only opens after the previous step is completed.

begin;

alter table learning_path_steps
  add column if not exists stage integer not null default 1;

-- Give the existing 8 paths three stages too (2-2-2 or 2-2-1 steps).
update learning_path_steps
set stage = case
  when step_order <= 2 then 1
  when step_order <= 4 then 2
  else 3
end;

-- ---------------------------------------------------------------------------
-- New paths
-- ---------------------------------------------------------------------------
insert into learning_paths (id, title, description, category_id, duration_weeks, difficulty, cover_emoji)
values
  (
    'b1000002-0000-4000-8000-000000000001',
    'ريادة الأعمال وبناء المشروع',
    'من الفكرة إلى منتج يُباع: اقرأ تجارب حقيقية في المخزون والمحتوى وتحويل الخدمة إلى منتج، ثم طبّق ذلك على مشروعك.',
    (select id from categories where name_ar = 'المسيرة المهنية' order by id limit 1),
    9, 'beginner', '🚀'
  ),
  (
    'b1000002-0000-4000-8000-000000000002',
    'الذكاء الاصطناعي والمستقبل الرقمي',
    'رحلة في ثلاث مراحل لفهم الأدوات الذكية، أثرها على اللغة والعمل، وكيف تبقى صانعاً للتقنية لا مستهلكاً لها فقط.',
    (select id from categories where name_ar = 'التقنية' order by id limit 1),
    9, 'intermediate', '🤖'
  ),
  (
    'b1000002-0000-4000-8000-000000000003',
    'الاستثمار وإدارة المال بوعي',
    'تعلّم قراءة الصفقات والتصنيف الائتماني وأرباح الشركات، ثم ابنِ ميزانية تساعدك على المخاطرة بوعي لا عشوائياً.',
    (select id from categories where name_ar = 'المال والاستثمار' order by id limit 1),
    9, 'intermediate', '💰'
  ),
  (
    'b1000002-0000-4000-8000-000000000004',
    'الصحة النفسية والمرونة اليومية',
    'مسار عملي يربط بين البيئة والجسد والفكر، مع حلقات من المنصة وتطبيقات بسيطة تبني عادة هدوء قابلة للاستمرار.',
    (select id from categories where name_ar = 'الصحة النفسية' order by id limit 1),
    9, 'beginner', '🧠'
  ),
  (
    'b1000002-0000-4000-8000-000000000005',
    'التواصل الأسري والعلاقات',
    'من الإنصات إلى محاسبة النفس: خطوات مدعومة بحلقات من المنصة تساعدك على بناء بيت يتّسع للحوار والاحترام.',
    (select id from categories where name_ar = 'العلاقات والأسرة' order by id limit 1),
    9, 'beginner', '🤝'
  ),
  (
    'b1000002-0000-4000-8000-000000000006',
    'القراءة الواعية والثقافة العامة',
    'درّب نفسك على قراءة الخبر والقصة والبيانات بعين ناقدة، مع ملخّصات قصيرة تثبّت ما تعلّمته من كل حلقة.',
    (select id from categories where name_ar = 'ثقافة وأدب' order by id limit 1),
    9, 'intermediate', '📚'
  ),
  (
    'b1000002-0000-4000-8000-000000000007',
    'التأمل والترقي الروحي',
    'ثلاث مراحل من الإنابة والمحاسبة إلى معنى العبادة، مع حلقات من المنصة تفتح لك باب التأمل اليومي.',
    (select id from categories where name_ar = 'روحاني / ديني' order by id limit 1),
    9, 'beginner', '🕊️'
  ),
  (
    'b1000002-0000-4000-8000-000000000008',
    'صناعة القرار والقيادة الاستراتيجية',
    'مسار متقدم يدرّبك على قراءة الأرقام والصفقات والمنافسة طويلة الأمد، ثم تحويل ذلك إلى قرار تتحمّل مسؤوليته.',
    (select id from categories where name_ar = 'القيادة' order by id limit 1),
    9, 'advanced', '🧭'
  )
on conflict (id) do update set
  title = excluded.title,
  description = excluded.description,
  category_id = excluded.category_id,
  duration_weeks = excluded.duration_weeks,
  difficulty = excluded.difficulty,
  cover_emoji = excluded.cover_emoji;

-- ---------------------------------------------------------------------------
-- Steps: 9 per path = 3 stages x 3 steps.
-- podcast steps carry a real linked_episode_id; the other steps are
-- application / tip / reflection actions that must be done between episodes.
-- ---------------------------------------------------------------------------
insert into learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type, linked_episode_id, linked_mission_id, tip_text, xp_reward)
values
  -- Path 1: ريادة الأعمال وبناء المشروع
  ('b1000002-0000-4000-8000-000000000101', 'b1000002-0000-4000-8000-000000000001', 1, 1, 'المخزون قبل أول طلب', 'استمع إلى تجربة متجر إلكتروني وتعرّف على تكلفة تخزين البضاعة.', 'podcast', '1ef7b955-cecf-44df-a022-c76fe6918496', null, null, 20),
  ('b1000002-0000-4000-8000-000000000102', 'b1000002-0000-4000-8000-000000000001', 2, 1, 'حدّد مشكلة العميل', 'اكتب مشكلة واحدة تحلّها بمنتجك في جملة واحدة واضحة.', 'tip', null, null, 'إن لم تستطع شرح المشكلة في جملة، فالمنتج لم يتبلور بعد.', 15),
  ('b1000002-0000-4000-8000-000000000103', 'b1000002-0000-4000-8000-000000000001', 3, 1, 'تجربة الكتب الصوتية', 'حلقة عن بزنس المحتوى الصوتي: كيف تُبنى منتجات من معرفة موجودة.', 'podcast', '41f56651-f1a1-458e-a6ec-b6d41a23c676', null, null, 20),
  ('b1000002-0000-4000-8000-000000000104', 'b1000002-0000-4000-8000-000000000001', 4, 2, 'المحتوى المتخصص كمصدر دخل', 'استمع لكيف تحوّل خبرة ضيّقة إلى منتج يدفع مقابله الناس.', 'podcast', '9575b45c-b953-43cd-80c0-a8c846d64407', null, null, 25),
  ('b1000002-0000-4000-8000-000000000105', 'b1000002-0000-4000-8000-000000000001', 5, 2, 'ابنِ عرضاً من صفحة واحدة', 'حدّد العميل، المشكلة، الحل، والسعر في صفحة واحدة ثم اعرضها على شخص واحد.', 'mission', null, null, 'العرض الجيد يُختبر بالسؤال لا بالإعجاب.', 30),
  ('b1000002-0000-4000-8000-000000000106', 'b1000002-0000-4000-8000-000000000001', 6, 2, 'من الخدمة إلى المنتج', 'حلقة عن تحويل العمل اليدوي إلى منتج يمكن تكراره وبيعه.', 'podcast', 'f99e24ac-44e8-4c69-8b24-86e3b0347eb0', null, null, 25),
  ('b1000002-0000-4000-8000-000000000107', 'b1000002-0000-4000-8000-000000000001', 7, 3, 'إدارة المحتوى والبيانات', 'كيف تتحوّل البيانات اليومية إلى أصول يفهمها المستثمر والعميل.', 'podcast', 'c01f3764-0017-476a-b5a9-cb69b7aa9354', null, null, 30),
  ('b1000002-0000-4000-8000-000000000108', 'b1000002-0000-4000-8000-000000000001', 8, 3, 'راجع تجربتك', 'اكتب ما نجح وما فشل، والقرار الواحد الذي ستغيّره الأسبوع القادم.', 'reflection', null, null, 'المراجعة الصغيرة أسبوعياً تمنع الانحراف الكبير بعد سنة.', 25),
  ('b1000002-0000-4000-8000-000000000109', 'b1000002-0000-4000-8000-000000000001', 9, 3, 'الأداة التي صنعت فرقاً', 'حلقة ختامية عن الأدوات التي تضاعف أثر الفريق الصغير.', 'podcast', '9895026e-e3cd-44ea-b8ff-9e78799c1193', null, null, 30),

  -- Path 2: الذكاء الاصطناعي والمستقبل الرقمي
  ('b1000002-0000-4000-8000-000000000201', 'b1000002-0000-4000-8000-000000000002', 1, 1, 'الذكاء الاصطناعي في العمل', 'حلقة عن اكتشاف الأدوية: مثال حيّ على ما تستطيع النماذج فعله.', 'podcast', 'afa3492e-1d59-4d80-9ab1-d6a9e8c17b86', null, null, 20),
  ('b1000002-0000-4000-8000-000000000202', 'b1000002-0000-4000-8000-000000000002', 2, 1, 'افهم المصطلحات', 'الفرق بين البيانات، النموذج، والتدريب في ثلاث أسطر من عندك.', 'tip', null, null, 'من يفهم المصطلح يستطيع تقييم الأداة لا مجرد تشغيلها.', 15),
  ('b1000002-0000-4000-8000-000000000203', 'b1000002-0000-4000-8000-000000000002', 3, 1, 'الثورة في تطبيقات المراسلة', 'كيف تغيّر المساعدات الذكية طريقة استخدامنا للتطبيقات اليومية.', 'podcast', '5e0ae8bf-1ec9-4704-b153-98c68c3a2d35', null, null, 20),
  ('b1000002-0000-4000-8000-000000000204', 'b1000002-0000-4000-8000-000000000002', 4, 2, 'السيادة التقنية', 'حلقة عن المنافسة العالمية على التقنية وماذا يعني الاعتماد على الآخرين.', 'podcast', '56728b96-b14e-4085-951b-d7d08d5da898', null, null, 25),
  ('b1000002-0000-4000-8000-000000000205', 'b1000002-0000-4000-8000-000000000002', 5, 2, 'جرّب أداة في عملك', 'استخدم أداة ذكية في مهمة واحدة ووثّق الوقت الذي وفّرته مقابل الدقة.', 'mission', null, null, 'التجربة الصغيرة تعطيك قراراً أفضل من رأي عابر.', 30),
  ('b1000002-0000-4000-8000-000000000206', 'b1000002-0000-4000-8000-000000000002', 6, 2, 'العربية والروبوتات', 'حلقة خفيفة عن لهجة الروبوتات: لماذا اللغة جزء من تجربة المستخدم.', 'podcast', 'dc433437-ff5b-4f62-b9e0-a7604e4f0e76', null, null, 25),
  ('b1000002-0000-4000-8000-000000000207', 'b1000002-0000-4000-8000-000000000002', 7, 3, 'التقنية تخرج من الشاشة', 'حين تصبح الهواتف والسيارات منصة واحدة: حلقة عن تقارب الصناعات.', 'podcast', 'f6e9869b-87ed-4db8-bd2e-66e89b54767b', null, null, 30),
  ('b1000002-0000-4000-8000-000000000208', 'b1000002-0000-4000-8000-000000000002', 8, 3, 'أين تقف مهنتك؟', 'اكتب ثلاث مهام في عملك ستتغيّر خلال السنتين القادمتين وكيف تستعد لها.', 'reflection', null, null, 'المهارة التي لا تُؤتمت بالكامل تصبح أغلى مع الوقت.', 25),
  ('b1000002-0000-4000-8000-000000000209', 'b1000002-0000-4000-8000-000000000002', 9, 3, 'التحديث الأكبر', 'حلقة ختامية عن تحديث منصّة كبير: ماذا يتغيّر في عاداتنا اليومية.', 'podcast', '60e6f646-47e0-47f1-9258-43f73b0439f5', null, null, 30),

  -- Path 3: الاستثمار وإدارة المال بوعي
  ('b1000002-0000-4000-8000-000000000301', 'b1000002-0000-4000-8000-000000000003', 1, 1, 'قراءة الصفقة', 'حلقة عن استحواذ كبير: كيف تقرأ الخبر وراء الأرقام.', 'podcast', 'e8fe07d1-e867-4820-acc4-3f570daad4a5', null, null, 20),
  ('b1000002-0000-4000-8000-000000000302', 'b1000002-0000-4000-8000-000000000003', 2, 1, 'الأصل والورقة', 'الفرق بين ما يملكه المشروع وما يملكه المساهم: تدوين قصير.', 'tip', null, null, 'لا تخلط بين سعر السهم وقيمة الشركة.', 15),
  ('b1000002-0000-4000-8000-000000000303', 'b1000002-0000-4000-8000-000000000003', 3, 1, 'التصنيف الائتماني', 'ماذا يعني تحسّن التصنيف للاقتصاد وللقروض الفردية.', 'podcast', '1a30b86d-d08b-49b1-aa4b-e46c5768855e', null, null, 20),
  ('b1000002-0000-4000-8000-000000000304', 'b1000002-0000-4000-8000-000000000003', 4, 2, 'العملة ورمزها', 'حلقة عن رمز العملة: لماذا يهمّ الاستقرار والتسعير اليومي.', 'podcast', '45e8d8d6-c797-4393-a67a-58e898339e0a', null, null, 25),
  ('b1000002-0000-4000-8000-000000000305', 'b1000002-0000-4000-8000-000000000003', 5, 2, 'ميزانية من ثلاثة صناديق', 'قسّم دخلك إلى ضروريات، ادخار، وتعلّم، واكتب الأرقام فعلياً.', 'mission', null, null, 'الميزانية ليست حرماناً، بل قرار مسبق بدل ردّ فعل متأخر.', 30),
  ('b1000002-0000-4000-8000-000000000306', 'b1000002-0000-4000-8000-000000000003', 6, 2, 'أين تُوجَّه الاستثمارات', 'حلقة عن استثمار ضخم في الذكاء الاصطناعي وكيف تُقرأ مثل هذه الخطط.', 'podcast', 'fd63f75a-9647-4276-a087-9ac56b9c20f1', null, null, 25),
  ('b1000002-0000-4000-8000-000000000307', 'b1000002-0000-4000-8000-000000000003', 7, 3, 'قراءة أرباح الشركات', 'ماذا تعني أرباح كبيرة لشركة عملاقة، وكيف تقرأ الخبر بعيداً عن العناوين.', 'podcast', '5f9eea7e-bca1-4213-9e1a-fae10768f8a6', null, null, 30),
  ('b1000002-0000-4000-8000-000000000308', 'b1000002-0000-4000-8000-000000000003', 8, 3, 'حدّ المخاطرة', 'اكتب المبلغ الذي تستطيع خسارته دون أن يتأثر هدوؤك، والتزم به.', 'reflection', null, null, 'القرار المالي الجيد هو الذي تستطيع العيش معه في أسوأ سيناريو.', 25),
  ('b1000002-0000-4000-8000-000000000309', 'b1000002-0000-4000-8000-000000000003', 9, 3, 'الشركات الناشئة', 'حلقة ختامية عن الاستثمار في المشاريع الناشئة وما قبل التوقيع.', 'podcast', 'c8ddb282-46fd-4ac6-a0af-f9d1e4f0a315', null, null, 30),

  -- Path 4: الصحة النفسية والمرونة اليومية
  ('b1000002-0000-4000-8000-000000000401', 'b1000002-0000-4000-8000-000000000004', 1, 1, 'الصحة ليست ترفاً', 'حلقة عن تكلفة الخدمة الصحية وما يعنيه الاهتمام المبكر بالصحة.', 'podcast', '39361772-fbd4-422f-8a72-2a56491c55a8', null, null, 20),
  ('b1000002-0000-4000-8000-000000000402', 'b1000002-0000-4000-8000-000000000004', 2, 1, 'تنفّس قبل الرد', 'جرّب قاعدة: ثلاث شهيق وزفير قبل أي قرار سريع.', 'tip', null, null, 'الهدوء ليس غياب المشكلة، بل مساحة تفكير قبل التصرّف.', 15),
  ('b1000002-0000-4000-8000-000000000403', 'b1000002-0000-4000-8000-000000000004', 3, 1, 'البيئة والجسد', 'حلقة عن تلوّث الهواء: كيف يؤثر ما نتنفسه على طاقتنا اليومية.', 'podcast', '50dd87e2-0434-4b35-a57a-e793c030374a', null, null, 20),
  ('b1000002-0000-4000-8000-000000000404', 'b1000002-0000-4000-8000-000000000004', 4, 2, 'الغذاء والسعر', 'حلقة عن بدائل غذائية بسيطة حين ترتفع الأسعار.', 'podcast', '9e0bcb2f-06dd-47b7-923b-deb69e42a380', null, null, 25),
  ('b1000002-0000-4000-8000-000000000405', 'b1000002-0000-4000-8000-000000000004', 5, 2, 'عشر دقائق مشي', 'خصّص عشر دقائق يومياً للمشي بلا هاتف، وسجّلها سبعة أيام.', 'mission', null, null, 'الحركة الصغيرة المتكررة أفضل من البداية الكبيرة المتقطعة.', 30),
  ('b1000002-0000-4000-8000-000000000406', 'b1000002-0000-4000-8000-000000000004', 6, 2, 'التقنية تقرأ أفكارك', 'حلقة عن تقنيات تحليل الأفكار: أين تنتهي الخصوصية؟', 'podcast', '4eed3b53-feb3-463b-a43c-b3935b4776cf', null, null, 25),
  ('b1000002-0000-4000-8000-000000000407', 'b1000002-0000-4000-8000-000000000004', 7, 3, 'الأثر الإنساني للأزمات', 'حلقة عن المساعدات حين لا تصل: كيف نتعامل مع أخبار ثقيلة.', 'podcast', 'ff14967a-70c7-43b4-9139-0473a5ee30d1', null, null, 30),
  ('b1000002-0000-4000-8000-000000000408', 'b1000002-0000-4000-8000-000000000004', 8, 3, 'ما الذي يستنزفك؟', 'اكتب ثلاثة مصادر للضغط هذا الأسبوع وواحداً ستقرّر إيقافه.', 'reflection', null, null, 'تسمية الضغط أولى خطوات إدارته.', 25),
  ('b1000002-0000-4000-8000-000000000409', 'b1000002-0000-4000-8000-000000000004', 9, 3, 'سؤال المعنى', 'حلقة ختامية تُعيد طرح السؤال: لماذا نفعل ما نفعله؟', 'podcast', '584c6dca-2b90-4ea2-99ca-29cf4b053b3d', null, null, 30),

  -- Path 5: التواصل الأسري والعلاقات
  ('b1000002-0000-4000-8000-000000000501', 'b1000002-0000-4000-8000-000000000005', 1, 1, 'التعايش في الهجرة', 'حلقة عن دروس الهجرة في التعايش مع الآخرين.', 'podcast', '0d119914-1e40-484a-88ad-c90c6673fb41', null, null, 20),
  ('b1000002-0000-4000-8000-000000000502', 'b1000002-0000-4000-8000-000000000005', 2, 1, 'استمع قبل أن ترد', 'في الحوار القادم، لا ترد قبل أن تلخّص كلام الطرف الآخر بصوتك.', 'tip', null, null, 'الاستماع ليس انتظار دورك في الكلام.', 15),
  ('b1000002-0000-4000-8000-000000000503', 'b1000002-0000-4000-8000-000000000005', 3, 1, 'المسؤولية في الحج', 'حلقة عن دروس الحج في الصبر وتقاسم المسؤولية.', 'podcast', '925e060f-cbe5-4b70-b711-b2064fc1d9a3', null, null, 20),
  ('b1000002-0000-4000-8000-000000000504', 'b1000002-0000-4000-8000-000000000005', 4, 2, 'الذاكرة المشتركة', 'حلقة عن كربلاء وكيف تصبح الذاكرة جزءاً من هوية الأسرة.', 'podcast', '52f1b6ab-e35e-4654-a42b-1fd3992837b4', null, null, 25),
  ('b1000002-0000-4000-8000-000000000505', 'b1000002-0000-4000-8000-000000000005', 5, 2, 'جلسة حوار بلا شاشات', 'نظّم نصف ساعة حوار أسري بلا هواتف، واكتب ما تعلّمته.', 'mission', null, null, 'الوقت المتصل أهم من الوقت الطويل المشتت.', 30),
  ('b1000002-0000-4000-8000-000000000506', 'b1000002-0000-4000-8000-000000000005', 6, 2, 'المعنى المشترك', 'حلقة عن "سؤال المعنى" وكيف نبحث عنه داخل العلاقات.', 'podcast', '584c6dca-2b90-4ea2-99ca-29cf4b053b3d', null, null, 25),
  ('b1000002-0000-4000-8000-000000000507', 'b1000002-0000-4000-8000-000000000005', 7, 3, 'محاسبة النفس', 'حلقة عن منزلة المحاسبة قبل محاسبة الآخرين.', 'podcast', 'dd240dcd-9a28-4981-baac-e677c9e4fb39', null, null, 30),
  ('b1000002-0000-4000-8000-000000000508', 'b1000002-0000-4000-8000-000000000005', 8, 3, 'عادة تُتعب البيت', 'اكتب عادة واحدة تضيق بها الأسرة، واقترح بديلاً عملياً.', 'reflection', null, null, 'تغيير عادة واحدة يغيّر مزاج البيت كله.', 25),
  ('b1000002-0000-4000-8000-000000000509', 'b1000002-0000-4000-8000-000000000005', 9, 3, 'مراجعة العلاقات', 'حلقة ختامية عن المحاسبة المستمرة كوسيلة لحماية القرب.', 'podcast', '436e1120-a7c2-45f3-aec5-febfc2de9f9d', null, null, 30),

  -- Path 6: القراءة الواعية والثقافة العامة
  ('b1000002-0000-4000-8000-000000000601', 'b1000002-0000-4000-8000-000000000006', 1, 1, 'سنة غيّرت المنطقة', 'حلقة عن تحوّلات كبيرة في عام واحد: كيف نقرأ الزمن؟', 'podcast', '98767eed-737a-4fd9-8143-7ffbee7bb518', null, null, 20),
  ('b1000002-0000-4000-8000-000000000602', 'b1000002-0000-4000-8000-000000000006', 2, 1, 'اقرأ العنوان أولاً', 'قبل الاستماع، اكتب ما تتوقعه من العنوان ثم قارنه بما سمعته.', 'tip', null, null, 'القراءة الواعية تبدأ بسؤال تتوقّع إجابته.', 15),
  ('b1000002-0000-4000-8000-000000000603', 'b1000002-0000-4000-8000-000000000006', 3, 1, 'القصة الكاملة', 'حلقة عن قصة طويلة الأمد: ما الذي تغيّر في الرواية بين البداية والنهاية؟', 'podcast', '747dd6b6-2d68-44cc-8eb4-3a0da1ad10f0', null, null, 20),
  ('b1000002-0000-4000-8000-000000000604', 'b1000002-0000-4000-8000-000000000006', 4, 2, 'تاريخ الاغتيالات', 'حلقة خاصة عن أحداث متكررة في التاريخ: كيف نفهم السياق لا الحدث وحده.', 'podcast', '8c993ffd-7e9c-4d5c-97bf-52c66f2562c6', null, null, 25),
  ('b1000002-0000-4000-8000-000000000605', 'b1000002-0000-4000-8000-000000000006', 5, 2, 'لخّص في ثلاثة أسطر', 'بعد كل حلقة، اكتب ثلاثة أسطر: حدث، سبب، ورأيك.', 'mission', null, null, 'من لا يستطيع التلخيص لم يفهم بعد.', 30),
  ('b1000002-0000-4000-8000-000000000606', 'b1000002-0000-4000-8000-000000000006', 6, 2, 'الجرائم الرقمية', 'حلقة عن عصابات الفدية: ثقافة رقمية تحتاجها قبل أن تحتاجك.', 'podcast', '3935c962-1781-4585-9605-a8720d0e33c2', null, null, 25),
  ('b1000002-0000-4000-8000-000000000607', 'b1000002-0000-4000-8000-000000000006', 7, 3, 'العالم يعلّق', 'حلقة عن طرق تفكير مختلفة تجاه الأحداث نفسها.', 'podcast', '44d23236-8f90-460f-b7da-0afd9ee974c9', null, null, 30),
  ('b1000002-0000-4000-8000-000000000608', 'b1000002-0000-4000-8000-000000000006', 8, 3, 'أي رواية صدّقتها؟', 'اختر رواية من حلقات المسار، واكتب لماذا بدت لك مقنعة.', 'reflection', null, null, 'سؤال الشك ليس ضعفاً، بل بداية الفهم.', 25),
  ('b1000002-0000-4000-8000-000000000609', 'b1000002-0000-4000-8000-000000000006', 9, 3, 'المنصّة بعد التحوّل', 'حلقة ختامية عن تغيّر منصات المحتوى بعد الاستحواذ.', 'podcast', '7e90cc61-dfe4-4e2c-af00-9b8cfdba1562', null, null, 30),

  -- Path 7: التأمل والترقي الروحي
  ('b1000002-0000-4000-8000-000000000701', 'b1000002-0000-4000-8000-000000000007', 1, 1, 'منزلة الإنابة', 'حلقة عن معنى الإنابة والعودة إلى الله.', 'podcast', 'a00a92a6-f7a8-4b0b-b0a6-0aac7720c537', null, null, 20),
  ('b1000002-0000-4000-8000-000000000702', 'b1000002-0000-4000-8000-000000000007', 2, 1, 'نيّة التأمل', 'حدّد وقتاً ثابتاً للتأمل اليومي واكتب نيّة واحدة له.', 'tip', null, null, 'الانتظام الصغير أفضل من الساعات المتقطعة.', 15),
  ('b1000002-0000-4000-8000-000000000703', 'b1000002-0000-4000-8000-000000000007', 3, 1, 'دروس من الهجرة', 'حلقة عن الدروس العملية في السيرة والهجرة.', 'podcast', '0d119914-1e40-484a-88ad-c90c6673fb41', null, null, 20),
  ('b1000002-0000-4000-8000-000000000704', 'b1000002-0000-4000-8000-000000000007', 4, 2, 'دروس من الحج', 'حلقة عن أثر الحج في تزكية النفس.', 'podcast', '925e060f-cbe5-4b70-b711-b2064fc1d9a3', null, null, 25),
  ('b1000002-0000-4000-8000-000000000705', 'b1000002-0000-4000-8000-000000000007', 5, 2, 'ورد يومي صغير', 'التزم بذكر واحد عشر مرات يومياً لسبعة أيام وسجّل أثره.', 'mission', null, null, 'القليل الدائم أحبّ إلى الله من الكثير المنقطع.', 30),
  ('b1000002-0000-4000-8000-000000000706', 'b1000002-0000-4000-8000-000000000007', 6, 2, 'كربلاء', 'حلقة عن الذاكرة والوفاء في قصة كربلاء.', 'podcast', '52f1b6ab-e35e-4654-a42b-1fd3992837b4', null, null, 25),
  ('b1000002-0000-4000-8000-000000000707', 'b1000002-0000-4000-8000-000000000007', 7, 3, 'محاسبة النفس', 'حلقة عن منزلة المحاسبة ومراجعة الأعمال.', 'podcast', 'dd240dcd-9a28-4981-baac-e677c9e4fb39', null, null, 30),
  ('b1000002-0000-4000-8000-000000000708', 'b1000002-0000-4000-8000-000000000007', 8, 3, 'ما الذي تريد تغييره؟', 'اكتب عادة تريد تركها وأخرى تريد بناءها، وابدأ بالأصعب.', 'reflection', null, null, 'التغيير يبدأ بصدق السؤال لا بكثرة الخطط.', 25),
  ('b1000002-0000-4000-8000-000000000709', 'b1000002-0000-4000-8000-000000000007', 9, 3, 'المحاسبة المستمرة', 'حلقة ختامية عن مراجعة النفس بشكل أسبوعي.', 'podcast', '436e1120-a7c2-45f3-aec5-febfc2de9f9d', null, null, 30),

  -- Path 8: صناعة القرار والقيادة الاستراتيجية
  ('b1000002-0000-4000-8000-000000000801', 'b1000002-0000-4000-8000-000000000008', 1, 1, 'قراءة قرار كبير', 'حلقة عن استثمار ضخم في التقنية: كيف تُقرأ الخطة لا العنوان.', 'podcast', 'fd63f75a-9647-4276-a087-9ac56b9c20f1', null, null, 20),
  ('b1000002-0000-4000-8000-000000000802', 'b1000002-0000-4000-8000-000000000008', 2, 1, 'مصفوفة قرار بسيطة', 'اكتب الخيارات، تكلفة كل خيار، والمدة التي ستظهر فيها النتيجة.', 'tip', null, null, 'القرار الواضح يُكتب قبل أن يُنفّذ.', 15),
  ('b1000002-0000-4000-8000-000000000803', 'b1000002-0000-4000-8000-000000000008', 3, 1, 'الصفقة تكشف الأولويات', 'حلقة عن استحواذ كبير وماذا يقول عن اتجاه الشركة.', 'podcast', 'e8fe07d1-e867-4820-acc4-3f570daad4a5', null, null, 20),
  ('b1000002-0000-4000-8000-000000000804', 'b1000002-0000-4000-8000-000000000008', 4, 2, 'الإشارة في التصنيف', 'كيف يقرأ القائد التصنيف الائتماني كإشارة لا كحكم نهائي.', 'podcast', '1a30b86d-d08b-49b1-aa4b-e46c5768855e', null, null, 25),
  ('b1000002-0000-4000-8000-000000000805', 'b1000002-0000-4000-8000-000000000008', 5, 2, 'قرار بالبيانات', 'اختر قراراً معلّقاً واكتب ثلاثة أرقام تدعمه قبل تنفيذه.', 'mission', null, null, 'الانطباع يبدأ سريعاً، لكن البيانات تحسمه.', 30),
  ('b1000002-0000-4000-8000-000000000806', 'b1000002-0000-4000-8000-000000000008', 6, 2, 'الأرباح ليست كل القصة', 'حلقة عن أرباح شركة عملاقة وما وراء الرقم.', 'podcast', '5f9eea7e-bca1-4213-9e1a-fae10768f8a6', null, null, 25),
  ('b1000002-0000-4000-8000-000000000807', 'b1000002-0000-4000-8000-000000000008', 7, 3, 'منافسة طويلة الأمد', 'حلقة عن سباق التقنية بين دول: كيف يفكر القائد بمدى أطول.', 'podcast', '56728b96-b14e-4085-951b-d7d08d5da898', null, null, 30),
  ('b1000002-0000-4000-8000-000000000808', 'b1000002-0000-4000-8000-000000000008', 8, 3, 'قرار أتمنّى لو غيّرته', 'اكتب قراراً سابقاً وأعد تحليله ببيانات اليوم لا بانفعال الأمس.', 'reflection', null, null, 'القيادة هي القدرة على مراجعة القرار قبل أن يصبح عادة.', 25),
  ('b1000002-0000-4000-8000-000000000809', 'b1000002-0000-4000-8000-000000000008', 9, 3, 'قراءة التحولات', 'حلقة ختامية تجمع ما تعلّمته عن القرار في زمن متغيّر.', 'podcast', '98767eed-737a-4fd9-8143-7ffbee7bb518', null, null, 30)
on conflict (id) do update set
  step_order = excluded.step_order,
  stage = excluded.stage,
  title = excluded.title,
  description = excluded.description,
  step_type = excluded.step_type,
  linked_episode_id = excluded.linked_episode_id,
  linked_mission_id = excluded.linked_mission_id,
  tip_text = excluded.tip_text,
  xp_reward = excluded.xp_reward;

commit;

-- ============================================================
-- FILE: 20261127140100_fix_listening_accounting.sql
-- ============================================================

-- Deep fix for drifting/inflated listening numbers in the admin panel.
--
-- Root causes this migration removes:
--   1. user_stats.total_listening_seconds was written with a client-side
--      read-modify-write, so overlapping saves could overwrite each other.
--   2. The player credited the difference between absolute playback
--      positions, so seeking (or reloading) was counted as listening time.
--   3. listening_history.progress_seconds was overwritten with the current
--      position, so replaying/seeking backwards reduced "furthest progress".
--   4. The admin dashboard used greatest(user_stats, sum(progress_seconds)),
--      mixing credited seconds with episode positions. A data repair could
--      therefore make the displayed number suddenly drop.
--
-- New source of truth: public.listening_sessions is an append-only ledger of
-- real playback seconds. Existing stats are repaired once from listening_history
-- (capped at each episode's real duration) and copied into the ledger. From
-- then on the number only grows. listening_history remains resume/completion
-- state only and is monotonic.
--
-- Safe to re-run. No temp tables and no DO blocks (pooled SQL runner safe).

-- ---------------------------------------------------------------------------
-- 1) Ledger, repair marker and server-side minute remainder
-- ---------------------------------------------------------------------------
create table if not exists public.listening_sessions (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  episode_id uuid references public.episodes(id) on delete set null,
  seconds integer not null default 0 check (seconds >= 0),
  category_id uuid references public.categories(id) on delete set null,
  is_legacy boolean not null default false,
  created_at timestamptz not null default now()
);

create index if not exists listening_sessions_user_created_idx
  on public.listening_sessions (user_id, created_at desc);

create table if not exists public.listening_repair_state (
  user_id uuid primary key references auth.users(id) on delete cascade,
  repaired_at timestamptz not null default now()
);

create table if not exists public.listening_minute_remainder (
  user_id uuid not null references auth.users(id) on delete cascade,
  category_id uuid not null references public.categories(id) on delete cascade,
  remainder integer not null default 0 check (remainder >= 0 and remainder < 60),
  primary key (user_id, category_id)
);

alter table public.listening_sessions enable row level security;
alter table public.listening_repair_state enable row level security;
alter table public.listening_minute_remainder enable row level security;

revoke all on public.listening_sessions from anon, authenticated;
revoke all on public.listening_repair_state from anon, authenticated;
revoke all on public.listening_minute_remainder from anon, authenticated;
grant select on public.listening_sessions to service_role;
grant select on public.listening_repair_state to service_role;
grant select on public.listening_minute_remainder to service_role;

-- One-time repair: mark users, seed a legacy ledger row, and replace the
-- corrupted user_stats value with a capped sum of real progress. Because the
-- marker insert is ON CONFLICT DO NOTHING, re-running never rewrites new data.
with baseline as (
  select lh.user_id,
         sum(
           case
             when coalesce(e.duration_seconds, 0) > 0
               then least(greatest(coalesce(lh.progress_seconds, 0), 0), e.duration_seconds::bigint)
             else greatest(coalesce(lh.progress_seconds, 0), 0)
           end
         )::bigint as seconds
  from public.listening_history lh
  left join public.episodes e on e.id = lh.episode_id
  group by lh.user_id
),
marked as (
  insert into public.listening_repair_state (user_id)
  select u.id from auth.users u
  on conflict (user_id) do nothing
  returning user_id
),
ledger as (
  insert into public.listening_sessions (user_id, seconds, is_legacy)
  select m.user_id, coalesce(b.seconds, 0)::int, true
  from marked m
  left join baseline b on b.user_id = m.user_id
  returning user_id
),
stats_seed as (
  insert into public.user_stats (user_id, total_listening_seconds, updated_at)
  select l.user_id, 0, now() from ledger l
  on conflict (user_id) do nothing
  returning user_id
)
update public.user_stats s
set total_listening_seconds = coalesce(b.seconds, 0)::int,
    updated_at = now()
from ledger l
left join baseline b on b.user_id = l.user_id
where s.user_id = l.user_id;

-- ---------------------------------------------------------------------------
-- 2) Single safe write path for the player
-- ---------------------------------------------------------------------------
create or replace function public.record_listening_progress(
  p_episode_id uuid,
  p_position_seconds integer,
  p_listened_seconds integer,
  p_completed boolean default false
)
returns jsonb
language plpgsql
security definer
set search_path = public, auth, pg_temp
as $fn$
declare
  v_user uuid := auth.uid();
  v_position int := greatest(coalesce(p_position_seconds, 0), 0);
  v_seconds int := greatest(coalesce(p_listened_seconds, 0), 0);
  v_done boolean := coalesce(p_completed, false);
  v_category uuid;
  v_acc int;
  v_minutes int;
begin
  if v_user is null then
    raise exception 'Not authenticated' using errcode = '42501';
  end if;

  if not exists (select 1 from public.episodes where id = p_episode_id) then
    return jsonb_build_object('success', false, 'reason', 'unknown episode');
  end if;

  -- Resume/completion state is monotonic: never let a replay or a seek
  -- backwards erase the furthest position or a completed flag.
  insert into public.listening_history (user_id, episode_id, progress_seconds, completed, updated_at)
  values (v_user, p_episode_id, v_position, v_done, now())
  on conflict (user_id, episode_id) do update
    set progress_seconds = greatest(public.listening_history.progress_seconds, excluded.progress_seconds),
        completed = public.listening_history.completed or excluded.completed,
        updated_at = now();

  if v_seconds > 0 then
    select p.category_id into v_category
    from public.episodes e
    join public.podcasts p on p.id = e.podcast_id
    where e.id = p_episode_id;

    -- Append-only audit trail. This is what admin reads, so a stale client
    -- cannot roll the number backwards.
    insert into public.listening_sessions (user_id, episode_id, seconds, category_id, is_legacy)
    values (v_user, p_episode_id, v_seconds, v_category, false);

    -- Atomic increment for every other screen that reads user_stats.
    insert into public.user_stats (user_id, total_listening_seconds, updated_at)
    values (v_user, v_seconds, now())
    on conflict (user_id) do update
      set total_listening_seconds = greatest(coalesce(public.user_stats.total_listening_seconds, 0), 0) + v_seconds,
          updated_at = now();

    if v_category is not null then
      insert into public.category_progress (user_id, category_id, xp, missions_completed, minutes_listened)
      values (v_user, v_category, 0, 0, 0)
      on conflict (user_id, category_id) do nothing;

      insert into public.listening_minute_remainder (user_id, category_id, remainder)
      values (v_user, v_category, 0)
      on conflict (user_id, category_id) do nothing;

      update public.listening_minute_remainder
      set remainder = remainder + v_seconds
      where user_id = v_user and category_id = v_category
      returning remainder into v_acc;

      v_minutes := floor(v_acc / 60.0)::int;
      update public.listening_minute_remainder
      set remainder = v_acc % 60
      where user_id = v_user and category_id = v_category;

      if v_minutes > 0 then
        update public.category_progress
        set minutes_listened = coalesce(minutes_listened, 0) + v_minutes,
            updated_at = now()
        where user_id = v_user and category_id = v_category;
      end if;
    end if;
  end if;

  return jsonb_build_object('success', true, 'creditedSeconds', v_seconds);
end;
$fn$;

revoke all on function public.record_listening_progress(uuid, integer, integer, boolean) from public, anon;
grant execute on function public.record_listening_progress(uuid, integer, integer, boolean) to authenticated, service_role;

-- ---------------------------------------------------------------------------
-- 3) Canonical admin dashboard (patches the legacy payload in place)
-- ---------------------------------------------------------------------------
create or replace function public.admin_get_dashboard_v2()
returns jsonb
language plpgsql
stable
security definer
set search_path = public, auth, pg_temp
as $fn$
declare
  v_dashboard jsonb;
  v_users jsonb;
  v_total_seconds bigint;
begin
  if not public.admin_is_admin() then
    raise exception 'Admin access required' using errcode = '42501';
  end if;

  v_dashboard := public.admin_get_dashboard();

  with canon as (
    select user_id, sum(seconds)::bigint as seconds
    from public.listening_sessions
    group by user_id
  )
  select coalesce(jsonb_agg(
           u.value || jsonb_build_object('listeningSeconds', coalesce(c.seconds, 0))
         ), '[]'::jsonb)
  into v_users
  from jsonb_array_elements(v_dashboard->'users') as u(value)
  left join canon c on c.user_id = (u.value->>'id')::uuid;

  v_dashboard := jsonb_set(v_dashboard, '{users}', coalesce(v_users, '[]'::jsonb));

  select coalesce(sum(seconds), 0) into v_total_seconds from public.listening_sessions;
  v_dashboard := jsonb_set(
    v_dashboard,
    '{totals,listeningHours}',
    to_jsonb(round(v_total_seconds::numeric / 3600.0, 1))
  );

  return v_dashboard;
end;
$fn$;

revoke all on function public.admin_get_dashboard_v2() from public, anon;
grant execute on function public.admin_get_dashboard_v2() to authenticated, service_role;

-- ---------------------------------------------------------------------------
-- 4) Lifetime listening report, now backed by the ledger
-- ---------------------------------------------------------------------------
create or replace function public.admin_get_dashboard_with_listening()
returns jsonb
language plpgsql
stable
security definer
set search_path = public, auth, pg_temp
as $fn$
declare
  v_dashboard jsonb;
  v_report jsonb;
begin
  if not public.admin_is_admin() then
    raise exception 'Admin access required' using errcode = '42501';
  end if;

  v_dashboard := public.admin_get_dashboard_v2();

  with ledger as (
    select user_id, sum(greatest(seconds, 0))::bigint as lifetime_seconds
    from public.listening_sessions
    group by user_id
  ),
  history as (
    select lh.user_id,
           sum(greatest(coalesce(lh.progress_seconds, 0), 0))::bigint as progress_seconds,
           min(lh.updated_at) as first_listen_at,
           max(lh.updated_at) as last_listen_at,
           count(*) filter (where greatest(coalesce(lh.progress_seconds, 0), 0) > 0) as episodes_started,
           count(*) filter (where lh.completed) as episodes_completed,
           count(distinct lh.updated_at::date) as active_days
    from public.listening_history lh
    group by lh.user_id
  ),
  stats as (
    select user_id, greatest(coalesce(total_listening_seconds, 0), 0)::bigint as stats_seconds
    from public.user_stats
  ),
  per_category as (
    select s.user_id,
           coalesce(c.name_ar, 'بيانات سابقة') as category,
           sum(greatest(s.seconds, 0))::bigint as seconds
    from public.listening_sessions s
    left join public.categories c on c.id = s.category_id
    where s.seconds > 0
    group by 1, 2
  ),
  category_json as (
    select user_id,
           jsonb_agg(jsonb_build_object('category', category, 'seconds', seconds) order by seconds desc) as items
    from per_category
    group by user_id
  )
  select coalesce(jsonb_agg(jsonb_build_object(
    'userId', pr.id,
    'joinedAt', pr.created_at,
    'lifetimeSeconds', coalesce(l.lifetime_seconds, 0),
    'historySeconds', coalesce(h.progress_seconds, 0),
    'statsSeconds', coalesce(s.stats_seconds, 0),
    'firstListenAt', h.first_listen_at,
    'lastListenAt', h.last_listen_at,
    'episodesStarted', coalesce(h.episodes_started, 0),
    'episodesCompleted', coalesce(h.episodes_completed, 0),
    'activeDays', coalesce(h.active_days, 0),
    'byCategory', coalesce(cj.items, '[]'::jsonb)
  )), '[]'::jsonb)
  into v_report
  from public.profiles pr
  left join ledger l on l.user_id = pr.id
  left join history h on h.user_id = pr.id
  left join stats s on s.user_id = pr.id
  left join category_json cj on cj.user_id = pr.id;

  return v_dashboard || jsonb_build_object('listeningReport', v_report);
end;
$fn$;

revoke all on function public.admin_get_dashboard_with_listening() from public, anon;
grant execute on function public.admin_get_dashboard_with_listening() to authenticated, service_role;

create or replace function public.admin_get_user_listening(p_user_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = public, auth, pg_temp
as $fn$
declare
  v_summary jsonb;
  v_episodes jsonb;
begin
  if not public.admin_is_admin() then
    raise exception 'Admin access required' using errcode = '42501';
  end if;

  with ledger as (
    select sum(greatest(seconds, 0))::bigint as lifetime_seconds
    from public.listening_sessions
    where user_id = p_user_id
  ),
  history as (
    select sum(greatest(coalesce(lh.progress_seconds, 0), 0))::bigint as progress_seconds,
           min(lh.updated_at) as first_listen_at,
           max(lh.updated_at) as last_listen_at,
           count(*) filter (where greatest(coalesce(lh.progress_seconds, 0), 0) > 0) as episodes_started,
           count(*) filter (where lh.completed) as episodes_completed,
           count(distinct lh.updated_at::date) as active_days
    from public.listening_history lh
    where lh.user_id = p_user_id
  ),
  stats as (
    select greatest(coalesce(total_listening_seconds, 0), 0)::bigint as stats_seconds
    from public.user_stats
    where user_id = p_user_id
  ),
  per_category as (
    select coalesce(c.name_ar, 'بيانات سابقة') as category,
           sum(greatest(s.seconds, 0))::bigint as seconds
    from public.listening_sessions s
    left join public.categories c on c.id = s.category_id
    where s.user_id = p_user_id and s.seconds > 0
    group by 1
  ),
  category_json as (
    select jsonb_agg(jsonb_build_object('category', category, 'seconds', seconds) order by seconds desc) as items
    from per_category
  )
  select jsonb_build_object(
    'userId', p_user_id,
    'joinedAt', (select created_at from public.profiles where id = p_user_id),
    'lifetimeSeconds', coalesce(l.lifetime_seconds, 0),
    'historySeconds', coalesce(h.progress_seconds, 0),
    'statsSeconds', coalesce(s.stats_seconds, 0),
    'firstListenAt', h.first_listen_at,
    'lastListenAt', h.last_listen_at,
    'episodesStarted', coalesce(h.episodes_started, 0),
    'episodesCompleted', coalesce(h.episodes_completed, 0),
    'activeDays', coalesce(h.active_days, 0),
    'byCategory', coalesce(cj.items, '[]'::jsonb)
  )
  into v_summary
  from (select 1) as one
  left join ledger l on true
  left join history h on true
  left join stats s on true
  left join category_json cj on true;

  select coalesce(jsonb_agg(jsonb_build_object(
    'episodeId', e.id,
    'title', e.title,
    'podcastTitle', p.title,
    'category', coalesce(c.name_ar, 'غير مصنّف'),
    'durationSeconds', coalesce(e.duration_seconds, 0),
    'progressSeconds', greatest(coalesce(lh.progress_seconds, 0), 0),
    'percent', case
      when coalesce(e.duration_seconds, 0) > 0
      then least(100, round(100.0 * greatest(coalesce(lh.progress_seconds, 0), 0) / e.duration_seconds))::int
      else 0
    end,
    'completed', coalesce(lh.completed, false),
    'updatedAt', lh.updated_at
  ) order by greatest(coalesce(lh.progress_seconds, 0), 0) desc), '[]'::jsonb)
  into v_episodes
  from public.listening_history lh
  join public.episodes e on e.id = lh.episode_id
  left join public.podcasts p on p.id = e.podcast_id
  left join public.categories c on c.id = p.category_id
  where lh.user_id = p_user_id;

  return jsonb_build_object('summary', v_summary, 'episodes', coalesce(v_episodes, '[]'::jsonb));
end;
$fn$;

revoke all on function public.admin_get_user_listening(uuid) from public, anon;
grant execute on function public.admin_get_user_listening(uuid) to authenticated, service_role;

-- ---------------------------------------------------------------------------
-- 5) Admin reset must clear the ledger too
-- ---------------------------------------------------------------------------
create or replace function public.admin_reset_user(p_user_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public, auth, pg_temp
as $fn$
begin
  if not public.admin_is_admin() then
    raise exception 'Admin access required' using errcode = '42501';
  end if;

  delete from public.listening_history where user_id = p_user_id;
  delete from public.listening_sessions where user_id = p_user_id;
  delete from public.listening_minute_remainder where user_id = p_user_id;
  delete from public.listening_repair_state where user_id = p_user_id;
  delete from public.user_missions where user_id = p_user_id;
  delete from public.category_progress where user_id = p_user_id;
  delete from public.favorites where user_id = p_user_id;
  delete from public.episode_favorites where user_id = p_user_id;
  delete from public.host_follows where user_id = p_user_id;
  delete from public.user_achievements where user_id = p_user_id;
  delete from public.journal_entries where user_id = p_user_id;
  delete from public.life_wheel_assessments where user_id = p_user_id;
  delete from public.wheel_spins where user_id = p_user_id;
  delete from public.user_path_enrollments where user_id = p_user_id;
  delete from public.user_path_step_progress where user_id = p_user_id;
  delete from public.episode_bookmarks where user_id = p_user_id;
  delete from public.episode_notes where user_id = p_user_id;
  delete from public.leaderboard_opt_outs where user_id = p_user_id;
  delete from public.notifications where user_id = p_user_id;

  update public.profiles set xp = 0, updated_at = now() where id = p_user_id;
  insert into public.user_stats (user_id, total_xp, level, updated_at)
  values (p_user_id, 0, 1, now())
  on conflict (user_id) do update set
    total_xp = 0, level = 1, current_streak = 0, longest_streak = 0,
    last_active_date = NULL, total_listening_seconds = 0, missions_completed = 0,
    updated_at = now();

  return jsonb_build_object('success', true);
end;
$fn$;

revoke all on function public.admin_reset_user(uuid) from public, anon;
grant execute on function public.admin_reset_user(uuid) to authenticated, service_role;

-- Optional manual sync if user_stats ever drifts from the ledger.
create or replace function public.rebuild_listening_time_from_sessions()
returns integer
language plpgsql
security definer
set search_path = public, auth, pg_temp
as $fn$
declare v_count integer;
begin
  if not public.admin_is_admin() then
    raise exception 'Admin access required' using errcode = '42501';
  end if;

  update public.user_stats s
  set total_listening_seconds = coalesce(c.seconds, 0)::int,
      updated_at = now()
  from (
    select user_id, sum(greatest(seconds, 0))::bigint as seconds
    from public.listening_sessions
    group by user_id
  ) c
  where s.user_id = c.user_id;

  get diagnostics v_count = row_count;
  return v_count;
end;
$fn$;

revoke all on function public.rebuild_listening_time_from_sessions() from public, anon;
grant execute on function public.rebuild_listening_time_from_sessions() to authenticated, service_role;

-- Verification (run in SQL editor after applying):
-- select (select count(*) from public.listening_sessions where is_legacy) as legacy_rows,
--        (select count(*) from public.listening_sessions where not is_legacy) as live_rows;
-- select user_id, sum(seconds) as listening_seconds
-- from public.listening_sessions group by 1 order by 2 desc;
