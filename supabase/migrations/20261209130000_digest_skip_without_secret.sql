-- The daily-digest Edge Function was never deployed and CRON_SECRET is not in
-- app_secrets yet, but trigger_daily_digest() kept POSTing to it every minute.
-- Each run produced an HTTP 404 and a row in net._http_response (360 rows in
-- six hours). Skip the call until a secret exists; the cron keeps running and
-- resumes on the next minute after the secret is inserted and the function is
-- deployed.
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

  select nullif(btrim(value), '') into v_cron_secret
  from public.app_secrets
  where name = 'cron_secret';

  if v_cron_secret is null then
    v_cron_secret := nullif(current_setting('app.cron_secret', true), '');
  end if;

  if v_cron_secret is null then
    -- The Edge Function fails closed without CRON_SECRET, so there is no point
    -- in making the request (and leaving a 401/404 behind every minute).
    return 0;
  end if;

  return net.http_post(
    url := 'https://exoopcahdfyawdeawpbq.supabase.co/functions/v1/daily-digest',
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'apikey', 'sb_publishable_0EzcXk4tawQ55P2ICNcq_w_A9bhHLfl',
      'Authorization', 'Bearer sb_publishable_0EzcXk4tawQ55P2ICNcq_w_A9bhHLfl',
      'x-sada-cron-secret', v_cron_secret
    ),
    body := '{}'::jsonb,
    timeout_milliseconds := 60000
  );
end;
$digest$;

revoke all on function public.trigger_daily_digest() from public;
grant execute on function public.trigger_daily_digest() to service_role;
