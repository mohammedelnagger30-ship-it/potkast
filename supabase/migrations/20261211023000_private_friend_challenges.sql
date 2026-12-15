BEGIN;

CREATE TABLE IF NOT EXISTS public.private_challenge_groups (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_by uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  name text NOT NULL CHECK (char_length(btrim(name)) BETWEEN 2 AND 48),
  weekly_task_goal integer NOT NULL CHECK (weekly_task_goal BETWEEN 1 AND 200),
  timezone text NOT NULL DEFAULT 'UTC',
  invite_code uuid NOT NULL UNIQUE DEFAULT gen_random_uuid(),
  started_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.private_challenge_members (
  group_id uuid NOT NULL REFERENCES public.private_challenge_groups(id) ON DELETE CASCADE,
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  display_name text NOT NULL CHECK (char_length(btrim(display_name)) BETWEEN 1 AND 32),
  hide_activity boolean NOT NULL DEFAULT false,
  joined_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (group_id, user_id)
);

ALTER TABLE public.private_challenge_groups ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.private_challenge_members ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.private_challenge_groups FROM PUBLIC, anon, authenticated;
REVOKE ALL ON TABLE public.private_challenge_members FROM PUBLIC, anon, authenticated;

CREATE INDEX IF NOT EXISTS private_challenge_members_user_idx
  ON public.private_challenge_members (user_id, joined_at DESC);
CREATE INDEX IF NOT EXISTS user_missions_completed_user_idx
  ON public.user_missions (user_id, completed_at)
  WHERE status = 'completed' AND completed_at IS NOT NULL;

CREATE OR REPLACE FUNCTION public.create_my_private_challenge(
  p_name text,
  p_weekly_task_goal integer,
  p_display_name text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
DECLARE
  v_user uuid := auth.uid();
  v_name text := btrim(coalesce(p_name, ''));
  v_display_name text := btrim(coalesce(p_display_name, ''));
  v_timezone text := 'UTC';
  v_group public.private_challenge_groups;
BEGIN
  IF v_user IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;
  IF char_length(v_name) NOT BETWEEN 2 AND 48 THEN
    RAISE EXCEPTION 'اسم المجموعة يجب أن يكون بين حرفين و48 حرفاً';
  END IF;
  IF char_length(v_display_name) NOT BETWEEN 1 AND 32 THEN
    RAISE EXCEPTION 'الاسم الظاهر يجب أن يكون بين حرف و32 حرفاً';
  END IF;
  IF p_weekly_task_goal IS NULL OR p_weekly_task_goal NOT BETWEEN 1 AND 200 THEN
    RAISE EXCEPTION 'الهدف الأسبوعي يجب أن يكون بين 1 و200 مهمة';
  END IF;

  SELECT coalesce(nullif(btrim(ns.timezone), ''), 'UTC')
  INTO v_timezone
  FROM public.notification_settings ns
  WHERE ns.user_id = v_user;
  v_timezone := coalesce(v_timezone, 'UTC');
  IF NOT EXISTS (SELECT 1 FROM pg_timezone_names WHERE name = v_timezone) THEN
    v_timezone := 'UTC';
  END IF;

  INSERT INTO public.private_challenge_groups (created_by, name, weekly_task_goal, timezone)
  VALUES (v_user, v_name, p_weekly_task_goal, v_timezone)
  RETURNING * INTO v_group;

  INSERT INTO public.private_challenge_members (group_id, user_id, display_name)
  VALUES (v_group.id, v_user, v_display_name);

  RETURN jsonb_build_object(
    'success', true,
    'groupId', v_group.id,
    'inviteCode', v_group.invite_code
  );
END;
$$;

CREATE OR REPLACE FUNCTION public.get_my_private_challenges()
RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
DECLARE
  v_user uuid := auth.uid();
  v_groups jsonb;
BEGIN
  IF v_user IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;

  WITH group_bounds AS (
    SELECT
      g.*,
      date_trunc('week', now() AT TIME ZONE g.timezone)::date AS week_start
    FROM public.private_challenge_groups g
    JOIN public.private_challenge_members mine
      ON mine.group_id = g.id AND mine.user_id = v_user
  ),
  member_scores AS (
    SELECT
      m.group_id,
      m.user_id,
      m.display_name,
      m.hide_activity,
      m.joined_at,
      CASE
        WHEN m.hide_activity THEN 0
        ELSE count(um.id)::integer
      END AS completed_tasks
    FROM group_bounds g
    JOIN public.private_challenge_members m ON m.group_id = g.id
    LEFT JOIN public.user_missions um
      ON um.user_id = m.user_id
      AND um.status = 'completed'
      AND um.completed_at >= greatest(
        m.joined_at,
        g.started_at,
        g.week_start::timestamp AT TIME ZONE g.timezone
      )
      AND um.completed_at < (g.week_start + 7)::timestamp AT TIME ZONE g.timezone
      AND g.started_at IS NOT NULL
    GROUP BY m.group_id, m.user_id, m.display_name, m.hide_activity, m.joined_at
  ),
  visible_ranks AS (
    SELECT
      scores.*,
      rank() OVER (
        PARTITION BY scores.group_id
        ORDER BY scores.completed_tasks DESC
      ) AS member_rank
    FROM member_scores scores
    WHERE NOT scores.hide_activity
  ),
  ranked_members AS (
    SELECT
      ranks.group_id,
      ranks.user_id,
      ranks.display_name,
      ranks.hide_activity,
      ranks.joined_at,
      ranks.completed_tasks,
      ranks.member_rank
    FROM visible_ranks ranks
    UNION ALL
    SELECT
      scores.group_id,
      scores.user_id,
      scores.display_name,
      scores.hide_activity,
      scores.joined_at,
      scores.completed_tasks,
      NULL::bigint AS member_rank
    FROM member_scores scores
    WHERE scores.hide_activity
  )
  SELECT coalesce(
    jsonb_agg(
      jsonb_build_object(
        'id', g.id,
        'name', g.name,
        'weeklyTaskGoal', g.weekly_task_goal,
        'inviteCode', g.invite_code,
        'isCreator', g.created_by = v_user,
        'isActive', g.started_at IS NOT NULL,
        'weekStart', g.week_start::text,
        'weekEnd', (g.week_start + 6)::text,
        'memberCount', (
          SELECT count(*)::integer
          FROM public.private_challenge_members members
          WHERE members.group_id = g.id
        ),
        'completedTasks', (
          SELECT coalesce(sum(scores.completed_tasks), 0)::integer
          FROM member_scores scores
          WHERE scores.group_id = g.id AND NOT scores.hide_activity
        ),
        'members', coalesce((
          SELECT jsonb_agg(
            jsonb_build_object(
              'displayName', members.display_name,
              'completedTasks', CASE
                WHEN members.hide_activity THEN NULL
                ELSE members.completed_tasks
              END,
              'activityHidden', members.hide_activity,
              'rank', members.member_rank,
              'isMe', members.user_id = v_user
            )
            ORDER BY members.member_rank NULLS LAST, members.joined_at
          )
          FROM ranked_members members
          WHERE members.group_id = g.id
        ), '[]'::jsonb)
      )
      ORDER BY g.created_at DESC
    ),
    '[]'::jsonb
  )
  INTO v_groups
  FROM group_bounds g;

  RETURN jsonb_build_object('success', true, 'groups', v_groups);
END;
$$;

CREATE OR REPLACE FUNCTION public.get_private_challenge_invite(p_invite_code uuid)
RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
DECLARE
  v_user uuid := auth.uid();
  v_group public.private_challenge_groups;
  v_member_count integer;
  v_is_member boolean;
BEGIN
  IF v_user IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_group
  FROM public.private_challenge_groups g
  WHERE g.invite_code = p_invite_code;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('success', true, 'found', false);
  END IF;

  SELECT count(*)::integer INTO v_member_count
  FROM public.private_challenge_members m
  WHERE m.group_id = v_group.id;
  SELECT EXISTS (
    SELECT 1
    FROM public.private_challenge_members m
    WHERE m.group_id = v_group.id AND m.user_id = v_user
  ) INTO v_is_member;

  RETURN jsonb_build_object(
    'success', true,
    'found', true,
    'name', v_group.name,
    'weeklyTaskGoal', v_group.weekly_task_goal,
    'memberCount', v_member_count,
    'isMember', v_is_member,
    'isFull', v_member_count >= 10
  );
END;
$$;

CREATE OR REPLACE FUNCTION public.join_private_challenge(
  p_invite_code uuid,
  p_display_name text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
DECLARE
  v_user uuid := auth.uid();
  v_display_name text := btrim(coalesce(p_display_name, ''));
  v_group public.private_challenge_groups;
  v_member_count integer;
BEGIN
  IF v_user IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;
  IF char_length(v_display_name) NOT BETWEEN 1 AND 32 THEN
    RAISE EXCEPTION 'الاسم الظاهر يجب أن يكون بين حرف و32 حرفاً';
  END IF;

  SELECT * INTO v_group
  FROM public.private_challenge_groups g
  WHERE g.invite_code = p_invite_code
  FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'رابط الدعوة غير صالح أو تم إيقافه';
  END IF;

  IF EXISTS (
    SELECT 1
    FROM public.private_challenge_members m
    WHERE m.group_id = v_group.id AND m.user_id = v_user
  ) THEN
    RETURN jsonb_build_object('success', true, 'alreadyMember', true, 'groupId', v_group.id);
  END IF;

  SELECT count(*)::integer INTO v_member_count
  FROM public.private_challenge_members m
  WHERE m.group_id = v_group.id;
  IF v_member_count >= 10 THEN
    RAISE EXCEPTION 'اكتمل الحد الأقصى للمجموعة (10 أعضاء)';
  END IF;

  INSERT INTO public.private_challenge_members (group_id, user_id, display_name)
  VALUES (v_group.id, v_user, v_display_name);

  IF v_member_count = 1 THEN
    UPDATE public.private_challenge_groups
    SET started_at = now()
    WHERE id = v_group.id;
  END IF;

  RETURN jsonb_build_object('success', true, 'alreadyMember', false, 'groupId', v_group.id);
END;
$$;

CREATE OR REPLACE FUNCTION public.set_private_challenge_activity_hidden(
  p_group_id uuid,
  p_hide_activity boolean
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
DECLARE
  v_user uuid := auth.uid();
BEGIN
  IF v_user IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;
  IF p_hide_activity IS NULL THEN
    RAISE EXCEPTION 'اختَر إعداد خصوصية صالحاً';
  END IF;

  UPDATE public.private_challenge_members
  SET hide_activity = p_hide_activity
  WHERE group_id = p_group_id AND user_id = v_user;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'لم يتم العثور على عضويتك في هذه المجموعة';
  END IF;

  RETURN jsonb_build_object('success', true, 'activityHidden', p_hide_activity);
END;
$$;

CREATE OR REPLACE FUNCTION public.rotate_private_challenge_invite(p_group_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
DECLARE
  v_user uuid := auth.uid();
  v_invite_code uuid;
BEGIN
  IF v_user IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;

  UPDATE public.private_challenge_groups
  SET invite_code = gen_random_uuid()
  WHERE id = p_group_id AND created_by = v_user
  RETURNING invite_code INTO v_invite_code;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'تجديد رابط الدعوة متاح لمنشئ المجموعة فقط';
  END IF;

  RETURN jsonb_build_object('success', true, 'inviteCode', v_invite_code);
END;
$$;

CREATE OR REPLACE FUNCTION public.leave_private_challenge(p_group_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
DECLARE
  v_user uuid := auth.uid();
  v_creator uuid;
  v_remaining integer;
  v_new_creator uuid;
BEGIN
  IF v_user IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;

  SELECT g.created_by INTO v_creator
  FROM public.private_challenge_groups g
  JOIN public.private_challenge_members m ON m.group_id = g.id
  WHERE g.id = p_group_id AND m.user_id = v_user
  FOR UPDATE OF g;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'لم يتم العثور على عضويتك في هذه المجموعة';
  END IF;

  DELETE FROM public.private_challenge_members
  WHERE group_id = p_group_id AND user_id = v_user;

  SELECT count(*)::integer INTO v_remaining
  FROM public.private_challenge_members m
  WHERE m.group_id = p_group_id;

  IF v_remaining = 0 THEN
    DELETE FROM public.private_challenge_groups WHERE id = p_group_id;
    RETURN jsonb_build_object('success', true, 'groupDeleted', true);
  END IF;

  IF v_remaining < 2 THEN
    UPDATE public.private_challenge_groups
    SET started_at = NULL
    WHERE id = p_group_id;
  END IF;

  IF v_creator = v_user THEN
    SELECT m.user_id INTO v_new_creator
    FROM public.private_challenge_members m
    WHERE m.group_id = p_group_id
    ORDER BY m.joined_at, m.user_id
    LIMIT 1;
    UPDATE public.private_challenge_groups
    SET created_by = v_new_creator
    WHERE id = p_group_id;
  END IF;

  RETURN jsonb_build_object('success', true, 'groupDeleted', false);
END;
$$;

REVOKE ALL ON FUNCTION public.create_my_private_challenge(text, integer, text) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.get_my_private_challenges() FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.get_private_challenge_invite(uuid) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.join_private_challenge(uuid, text) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.set_private_challenge_activity_hidden(uuid, boolean) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.rotate_private_challenge_invite(uuid) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.leave_private_challenge(uuid) FROM PUBLIC, anon;

GRANT EXECUTE ON FUNCTION public.create_my_private_challenge(text, integer, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_my_private_challenges() TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_private_challenge_invite(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.join_private_challenge(uuid, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.set_private_challenge_activity_hidden(uuid, boolean) TO authenticated;
GRANT EXECUTE ON FUNCTION public.rotate_private_challenge_invite(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.leave_private_challenge(uuid) TO authenticated;

COMMIT;
