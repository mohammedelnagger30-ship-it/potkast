-- Safe catalog dedupe after `supabase db push` replayed old seed migrations on
-- a database that already had data.
--
-- It removes only rows that are duplicates by a stable natural key, keeps the
-- oldest row, and remaps every foreign key that pointed at a removed row.
-- User data is merged (progress, listening state, history) or de-duplicated
-- (favorites, mission assignments) before the parent row is deleted.
--
-- Review carefully before running: this deletes duplicate catalog rows.

drop table if exists pg_temp.category_remap;
drop table if exists pg_temp.remainder_merge;
drop table if exists pg_temp.tip_remap;
drop table if exists pg_temp.episode_remap;
drop table if exists pg_temp.podcast_remap;
drop table if exists pg_temp.mission_remap;

-- ---------------------------------------------------------------------------
-- 1) Remap tables
-- ---------------------------------------------------------------------------

create temp table category_remap as
select
  id as old_id,
  first_value(id) over (
    partition by btrim(name_ar)
    order by created_at asc nulls last, id asc
  ) as new_id
from public.categories;

-- Remainders split across duplicate category IDs must be merged, not just
-- repointed, because (user_id, category_id) is a primary key.
create temp table remainder_merge as
select
  r.user_id,
  m.new_id as category_id,
  sum(r.remainder)::integer as total_remainder
from public.listening_minute_remainder r
join pg_temp.category_remap m on r.category_id = m.old_id
where m.old_id <> m.new_id
group by r.user_id, m.new_id;

-- Tips are deduped by copy, not by category: category IDs themselves are being
-- merged below, so including category_id here would leave conflicting rows.
create temp table tip_remap as
select
  id as old_id,
  first_value(id) over (
    partition by
      btrim(text_ar),
      btrim(coalesce(author_or_source, '')),
      type
    order by created_at asc nulls last, id asc
  ) as new_id
from public.tips;

-- Match the evidence-based cleanup already used in
-- 20261129000000_catalog_integrity_and_real_numbers.sql: normalise HTML
-- entities and compare a case-insensitive title, never a title alone.
create temp table episode_remap as
select
  id as old_id,
  first_value(id) over (
    partition by
      replace(coalesce(audio_url, ''), '&amp;', '&'),
      lower(btrim(title))
    order by published_at asc nulls last, id asc
  ) as new_id
from public.episodes
where audio_url is not null
  and btrim(audio_url) <> ''
  and btrim(title) <> '';

create temp table podcast_remap as
select
  id as old_id,
  first_value(id) over (
    partition by
      btrim(title),
      btrim(coalesce(host_name, '')),
      btrim(coalesce(description, '')),
      coalesce(type, '')
    order by created_at asc nulls last, id asc
  ) as new_id
from public.podcasts;

create temp table mission_remap as
select
  id as old_id,
  first_value(id) over (
    partition by
      btrim(title),
      btrim(coalesce(description, '')),
      coalesce(type, ''),
      coalesce(difficulty, ''),
      xp_reward,
      duration_minutes
    order by created_at asc nulls last, id asc
  ) as new_id
from public.missions;

-- ---------------------------------------------------------------------------
-- 2) Tips: remove copy duplicates and replace the category-aware unique index
-- ---------------------------------------------------------------------------

delete from public.tips t
using pg_temp.tip_remap m
where t.id = m.old_id
  and m.old_id <> m.new_id;

drop index if exists public.tips_unique_copy_idx;

create unique index tips_unique_copy_idx
  on public.tips (
    btrim(text_ar),
    btrim(coalesce(author_or_source, '')),
    type
  );

-- ---------------------------------------------------------------------------
-- 3) Categories: merge per-user progress, remap all other FKs, delete dupes
-- ---------------------------------------------------------------------------

insert into public.category_progress (
  user_id, category_id, xp, missions_completed, minutes_listened,
  created_at, updated_at
)
select
  cp.user_id,
  m.new_id,
  sum(coalesce(cp.xp, 0)),
  sum(coalesce(cp.missions_completed, 0)),
  sum(coalesce(cp.minutes_listened, 0)),
  min(cp.created_at),
  max(cp.updated_at)
from public.category_progress cp
join pg_temp.category_remap m on cp.category_id = m.old_id
where m.old_id <> m.new_id
group by cp.user_id, m.new_id
on conflict (user_id, category_id) do update set
  xp = coalesce(category_progress.xp, 0) + coalesce(excluded.xp, 0),
  missions_completed = coalesce(category_progress.missions_completed, 0) + coalesce(excluded.missions_completed, 0),
  minutes_listened = coalesce(category_progress.minutes_listened, 0) + coalesce(excluded.minutes_listened, 0),
  updated_at = greatest(category_progress.updated_at, excluded.updated_at);

delete from public.category_progress cp
using pg_temp.category_remap m
where cp.category_id = m.old_id
  and m.old_id <> m.new_id;

-- Merge remainder seconds and carry completed minutes into category_progress.
do $$
declare
  r record;
  v_old integer;
  v_total integer;
  v_minutes integer;
begin
  for r in select * from pg_temp.remainder_merge loop
    select remainder into v_old
    from public.listening_minute_remainder
    where user_id = r.user_id and category_id = r.category_id
    for update;

    v_old := coalesce(v_old, 0);
    v_total := v_old + r.total_remainder;
    v_minutes := floor(v_total::numeric / 60.0)::integer;

    insert into public.listening_minute_remainder (user_id, category_id, remainder)
    values (r.user_id, r.category_id, v_total % 60)
    on conflict (user_id, category_id) do update
      set remainder = excluded.remainder;

    if v_minutes > 0 then
      insert into public.category_progress (
        user_id, category_id, xp, missions_completed, minutes_listened
      )
      values (r.user_id, r.category_id, 0, 0, 0)
      on conflict (user_id, category_id) do nothing;

      update public.category_progress
         set minutes_listened = coalesce(minutes_listened, 0) + v_minutes,
             updated_at = now()
       where user_id = r.user_id
         and category_id = r.category_id;
    end if;
  end loop;
end $$;

delete from public.listening_minute_remainder r
using pg_temp.category_remap m
where r.category_id = m.old_id
  and m.old_id <> m.new_id;

do $$
declare r record;
begin
  for r in
    select n.nspname as table_schema, c.relname as table_name, a.attname as column_name
    from pg_constraint con
    join pg_class c on c.oid = con.conrelid
    join pg_namespace n on n.oid = c.relnamespace
    join pg_attribute a on a.attrelid = c.oid and a.attnum = any(con.conkey)
    join pg_class ref on ref.oid = con.confrelid
    join pg_namespace rn on rn.oid = ref.relnamespace
    where con.contype = 'f'
      and n.nspname = 'public'
      and rn.nspname = 'public'
      and ref.relname = 'categories'
      and c.relname not in ('category_progress', 'listening_minute_remainder')
  loop
    execute format(
      'update %I.%I t set %I = m.new_id from pg_temp.category_remap m where t.%I = m.old_id and m.old_id <> m.new_id',
      r.table_schema, r.table_name, r.column_name, r.column_name
    );
  end loop;
end $$;

delete from public.categories c
using pg_temp.category_remap m
where c.id = m.old_id
  and m.old_id <> m.new_id;

-- ---------------------------------------------------------------------------
-- 4) Episodes: merge user state, remap all other FKs, delete dupes
-- ---------------------------------------------------------------------------

insert into public.listening_history (
  user_id, episode_id, progress_seconds, completed, updated_at
)
select
  lh.user_id,
  m.new_id,
  max(lh.progress_seconds),
  bool_or(lh.completed),
  max(lh.updated_at)
from public.listening_history lh
join pg_temp.episode_remap m on lh.episode_id = m.old_id
where m.old_id <> m.new_id
group by lh.user_id, m.new_id
on conflict (user_id, episode_id) do update set
  progress_seconds = greatest(listening_history.progress_seconds, excluded.progress_seconds),
  completed = listening_history.completed or excluded.completed,
  updated_at = greatest(listening_history.updated_at, excluded.updated_at);

delete from public.listening_history lh
using pg_temp.episode_remap m
where lh.episode_id = m.old_id
  and m.old_id <> m.new_id;

insert into public.episode_favorites (user_id, episode_id, created_at)
select f.user_id, m.new_id, min(f.created_at)
from public.episode_favorites f
join pg_temp.episode_remap m on f.episode_id = m.old_id
where m.old_id <> m.new_id
group by f.user_id, m.new_id
on conflict (user_id, episode_id) do nothing;

delete from public.episode_favorites f
using pg_temp.episode_remap m
where f.episode_id = m.old_id
  and m.old_id <> m.new_id;

insert into public.listening_credit_state (
  user_id, episode_id, last_credit_at, window_started_at, window_seconds, total_credited
)
select
  s.user_id,
  m.new_id,
  max(s.last_credit_at),
  max(s.window_started_at),
  max(s.window_seconds),
  sum(s.total_credited)
from public.listening_credit_state s
join pg_temp.episode_remap m on s.episode_id = m.old_id
where m.old_id <> m.new_id
group by s.user_id, m.new_id
on conflict (user_id, episode_id) do update set
  last_credit_at = greatest(listening_credit_state.last_credit_at, excluded.last_credit_at),
  window_started_at = greatest(listening_credit_state.window_started_at, excluded.window_started_at),
  window_seconds = greatest(listening_credit_state.window_seconds, excluded.window_seconds),
  total_credited = listening_credit_state.total_credited + excluded.total_credited;

delete from public.listening_credit_state s
using pg_temp.episode_remap m
where s.episode_id = m.old_id
  and m.old_id <> m.new_id;

do $$
declare r record;
begin
  for r in
    select n.nspname as table_schema, c.relname as table_name, a.attname as column_name
    from pg_constraint con
    join pg_class c on c.oid = con.conrelid
    join pg_namespace n on n.oid = c.relnamespace
    join pg_attribute a on a.attrelid = c.oid and a.attnum = any(con.conkey)
    join pg_class ref on ref.oid = con.confrelid
    join pg_namespace rn on rn.oid = ref.relnamespace
    where con.contype = 'f'
      and n.nspname = 'public'
      and rn.nspname = 'public'
      and ref.relname = 'episodes'
      and c.relname not in ('listening_history', 'episode_favorites', 'listening_credit_state')
  loop
    execute format(
      'update %I.%I t set %I = m.new_id from pg_temp.episode_remap m where t.%I = m.old_id and m.old_id <> m.new_id',
      r.table_schema, r.table_name, r.column_name, r.column_name
    );
  end loop;
end $$;

delete from public.episodes e
using pg_temp.episode_remap m
where e.id = m.old_id
  and m.old_id <> m.new_id;

-- ---------------------------------------------------------------------------
-- 5) Podcasts: merge favorites, remap all other FKs, delete dupes
-- ---------------------------------------------------------------------------

insert into public.favorites (user_id, podcast_id, created_at)
select f.user_id, m.new_id, min(f.created_at)
from public.favorites f
join pg_temp.podcast_remap m on f.podcast_id = m.old_id
where m.old_id <> m.new_id
group by f.user_id, m.new_id
on conflict (user_id, podcast_id) do nothing;

delete from public.favorites f
using pg_temp.podcast_remap m
where f.podcast_id = m.old_id
  and m.old_id <> m.new_id;

do $$
declare r record;
begin
  for r in
    select n.nspname as table_schema, c.relname as table_name, a.attname as column_name
    from pg_constraint con
    join pg_class c on c.oid = con.conrelid
    join pg_namespace n on n.oid = c.relnamespace
    join pg_attribute a on a.attrelid = c.oid and a.attnum = any(con.conkey)
    join pg_class ref on ref.oid = con.confrelid
    join pg_namespace rn on rn.oid = ref.relnamespace
    where con.contype = 'f'
      and n.nspname = 'public'
      and rn.nspname = 'public'
      and ref.relname = 'podcasts'
      and c.relname not in ('favorites')
  loop
    execute format(
      'update %I.%I t set %I = m.new_id from pg_temp.podcast_remap m where t.%I = m.old_id and m.old_id <> m.new_id',
      r.table_schema, r.table_name, r.column_name, r.column_name
    );
  end loop;
end $$;

delete from public.podcasts p
using pg_temp.podcast_remap m
where p.id = m.old_id
  and m.old_id <> m.new_id;

-- ---------------------------------------------------------------------------
-- 6) Missions: drop duplicate assignments, remap the rest, delete dupes
-- ---------------------------------------------------------------------------

delete from public.user_missions um
using pg_temp.mission_remap m
where um.mission_id = m.old_id
  and m.old_id <> m.new_id
  and exists (
    select 1
    from public.user_missions u2
    where u2.user_id = um.user_id
      and u2.mission_id = m.new_id
      and u2.assigned_date = um.assigned_date
  );

do $$
declare r record;
begin
  for r in
    select n.nspname as table_schema, c.relname as table_name, a.attname as column_name
    from pg_constraint con
    join pg_class c on c.oid = con.conrelid
    join pg_namespace n on n.oid = c.relnamespace
    join pg_attribute a on a.attrelid = c.oid and a.attnum = any(con.conkey)
    join pg_class ref on ref.oid = con.confrelid
    join pg_namespace rn on rn.oid = ref.relnamespace
    where con.contype = 'f'
      and n.nspname = 'public'
      and rn.nspname = 'public'
      and ref.relname = 'missions'
  loop
    execute format(
      'update %I.%I t set %I = m.new_id from pg_temp.mission_remap m where t.%I = m.old_id and m.old_id <> m.new_id',
      r.table_schema, r.table_name, r.column_name, r.column_name
    );
  end loop;
end $$;

delete from public.missions mi
using pg_temp.mission_remap m
where mi.id = m.old_id
  and m.old_id <> m.new_id;

-- ---------------------------------------------------------------------------
-- 7) Prevent the same duplicates from entering again
-- ---------------------------------------------------------------------------

drop index if exists public.episodes_audio_url_uidx;

create unique index if not exists categories_name_ar_uidx
  on public.categories (btrim(name_ar));

create unique index if not exists episodes_canonical_copy_idx
  on public.episodes (
    replace(coalesce(audio_url, ''), '&amp;', '&'),
    lower(btrim(title))
  )
  where audio_url is not null
    and btrim(audio_url) <> ''
    and btrim(title) <> '';

create unique index if not exists podcasts_natural_key_uidx
  on public.podcasts (
    btrim(title),
    btrim(coalesce(host_name, '')),
    btrim(coalesce(description, '')),
    coalesce(type, '')
  );

create unique index if not exists missions_natural_key_uidx
  on public.missions (
    btrim(title),
    btrim(coalesce(description, '')),
    coalesce(type, ''),
    coalesce(difficulty, ''),
    xp_reward,
    duration_minutes
  );
