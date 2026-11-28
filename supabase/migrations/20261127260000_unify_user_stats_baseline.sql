-- Every account must start from the same baseline as the admin account:
-- a real user_stats row with zero listening / zero XP / level 1, then real
-- increments from ledgers, missions and XP RPCs. Before this migration,
-- accounts created after a certain date had no user_stats row at all, so the
-- UI showed null activity instead of zero.
create or replace function public.ensure_user_stats_for_user()
returns trigger
language plpgsql
security definer
set search_path = 'public'
as $$
begin
  insert into public.user_stats (user_id)
  values (new.id)
  on conflict (user_id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created_user_stats on auth.users;
create trigger on_auth_user_created_user_stats
after insert on auth.users
for each row execute function public.ensure_user_stats_for_user();

-- Backfill accounts that were created before the trigger existed.
insert into public.user_stats (user_id)
select p.id
from public.profiles p
left join public.user_stats s on s.user_id = p.id
where s.user_id is null
on conflict (user_id) do nothing;

-- Legacy marker rows with no episode and zero seconds never represented any
-- listening. Leaving them made those accounts show a false "session" count.
delete from public.listening_sessions
where coalesce(seconds, 0) = 0
  and episode_id is null
  and is_legacy is true;
