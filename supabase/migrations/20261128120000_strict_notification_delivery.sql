-- Strict notification delivery: retry failed pushes, never lose an event,
-- never push the same row twice, and keep per-type preferences authoritative.
-- Safe to re-run on top of 20261127160000 / 20261127200000 / 20261127210000.

alter table public.notifications
  add column if not exists push_attempts integer not null default 0,
  add column if not exists push_last_error text;

create index if not exists notifications_push_retry_idx
  on public.notifications (push_sent, push_attempts, created_at);

-- enqueue_notification is called by the daily digest (service_role). The
-- returned id lets the function mark the exact row as pushed, so a retry of
-- the cron cannot deliver the same notification to the device twice.
create or replace function public.enqueue_notification(
  p_user_id uuid,
  p_type text,
  p_title text,
  p_body text default '',
  p_link text default null,
  p_day date default current_date,
  p_force boolean default false
)
returns jsonb
language plpgsql
security definer
set search_path = public, auth
as $fn$
declare
  v_inserted integer;
  v_id uuid;
  v_subscription jsonb;
  v_platform text;
  v_device_token text;
begin
  if not p_force and not exists (
    select 1
    from public.notification_settings as s
    where s.user_id = p_user_id
      and coalesce(s.types_enabled, '{}'::text[]) @> array[p_type]
  ) then
    return jsonb_build_object('success', false, 'reason', 'disabled');
  end if;

  -- Only scheduled daily notifications are deduplicated per local day.
  -- Event notifications (missions, achievements, admin...) must all arrive.
  if p_type in ('tip', 'reminder', 'streak_lost') then
    insert into public.notification_deliveries (user_id, type, sent_on)
    values (p_user_id, p_type, p_day)
    on conflict do nothing;
    get diagnostics v_inserted = row_count;

    if v_inserted = 0 and not p_force then
      return jsonb_build_object('success', false, 'reason', 'duplicate');
    end if;
  end if;

  insert into public.notifications (user_id, type, title, body, link)
  values (p_user_id, p_type, p_title, coalesce(p_body, ''), p_link)
  returning id into v_id;

  select push_subscription, push_platform, device_token
  into v_subscription, v_platform, v_device_token
  from public.notification_settings
  where user_id = p_user_id;

  return jsonb_build_object(
    'success', true,
    'notificationId', v_id,
    'pushSubscription', coalesce(v_subscription, 'null'::jsonb),
    'pushPlatform', coalesce(v_platform, 'web'),
    'deviceToken', coalesce(v_device_token, '')
  );
end;
$fn$;

revoke all on function public.enqueue_notification(uuid, text, text, text, text, date, boolean)
  from public, anon, authenticated;
grant execute on function public.enqueue_notification(uuid, text, text, text, text, date, boolean)
  to service_role;

-- Called by the digest after each delivery attempt. Transient failures stay
-- pending (and are retried on the next cron run); permanent failures such as
-- an expired Web Push subscription or an opted-out user close the row.
create or replace function public.mark_notification_push_result(
  p_id uuid,
  p_delivered boolean,
  p_error text default null,
  p_permanent boolean default false
)
returns void
language plpgsql
security definer
set search_path = public
as $fn$
begin
  update public.notifications
     set push_attempts = push_attempts + 1,
         push_sent = case when p_delivered or p_permanent then true else push_sent end,
         push_last_error = case
           when p_delivered then null
           else left(coalesce(p_error, 'unknown'), 500)
         end
   where id = p_id;
end;
$fn$;

revoke all on function public.mark_notification_push_result(uuid, boolean, text, boolean)
  from public, anon, authenticated;
grant execute on function public.mark_notification_push_result(uuid, boolean, text, boolean)
  to service_role;

-- Never let two cron invocations deliver the same pending row concurrently.
-- The transaction-level advisory lock is released automatically when the HTTP
-- call finishes, and a second run simply skips while the first is still busy.
create or replace function public.trigger_daily_digest()
returns bigint
language plpgsql
security definer
set search_path = public, extensions
as $digest$
declare
  v_cron_secret text;
begin
  if not pg_try_advisory_xact_lock(hashtext('sada-daily-digest')::bigint) then
    return -1;
  end if;

  select value into v_cron_secret from public.app_secrets where name = 'cron_secret';

  return net.http_post(
    url := 'https://qmbblyzathrfvyqtisur.supabase.co/functions/v1/daily-digest',
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'apikey', 'sb_publishable_kjKBayc9CPDKiZmkG_jSSw_63vi_chU',
      'Authorization', 'Bearer sb_publishable_kjKBayc9CPDKiZmkG_jSSw_63vi_chU',
      'x-sada-cron-secret', coalesce(v_cron_secret, current_setting('app.cron_secret', true), '')
    ),
    body := '{}'::jsonb,
    timeout_milliseconds := 60000
  );
end;
$digest$;

revoke all on function public.trigger_daily_digest() from public;
grant execute on function public.trigger_daily_digest() to service_role;

-- Every minute instead of every five: the reminder is now idempotent, so a
-- tighter schedule means at most ~60s delay without any risk of duplicates.
select cron.unschedule(jobid) from cron.job where jobname = 'sada-daily-digest';
select cron.schedule(
  'sada-daily-digest',
  '* * * * *',
  'select public.trigger_daily_digest();'
);

-- Verify with:
--   select column_name from information_schema.columns
--   where table_name = 'notifications' and column_name like 'push%';
--   select schedule from cron.job where jobname = 'sada-daily-digest';
