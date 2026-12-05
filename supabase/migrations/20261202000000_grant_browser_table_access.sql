-- PostgREST requires SQL privileges in addition to RLS policies.
-- These grants expose only the operations already constrained by table RLS.

BEGIN;

GRANT SELECT ON TABLE
  public.categories,
  public.episodes,
  public.hosts,
  public.missions,
  public.podcasts
TO anon, authenticated;

GRANT SELECT ON TABLE public.tips TO authenticated;

GRANT SELECT ON TABLE public.profiles TO authenticated;
GRANT UPDATE (name, avatar, interests, daily_goal_minutes, reminder_time, onboarded, updated_at)
ON TABLE public.profiles TO authenticated;

GRANT SELECT ON TABLE public.notification_settings TO authenticated;
GRANT INSERT, UPDATE ON TABLE public.notification_settings TO authenticated;

GRANT SELECT, INSERT, DELETE ON TABLE
  public.favorites,
  public.episode_favorites
TO authenticated;

GRANT SELECT ON TABLE
  public.listening_history,
  public.user_missions,
  public.user_path_step_progress,
  public.user_stats,
  public.category_progress,
  public.wheel_spins
TO authenticated;

GRANT SELECT ON TABLE public.notifications TO authenticated;

GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE
  public.episode_bookmarks,
  public.episode_notes,
  public.journal_entries
TO authenticated;

GRANT SELECT, INSERT, DELETE ON TABLE
  public.life_wheel_assessments,
  public.leaderboard_opt_outs
TO authenticated;

GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.user_path_enrollments TO authenticated;

COMMIT;
