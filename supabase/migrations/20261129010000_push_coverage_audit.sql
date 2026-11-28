-- Push coverage must be truthful: a saved device token is not enough, the
-- user's master switch is authoritative for scheduled pushes as well.
--
-- Before this migration, enqueue_notification returned pushSubscription and
-- deviceToken even when push_enabled=false. The digest's drain path checked the
-- switch, but the scheduled tip/reminder/streak path did not, so a user who had
-- turned device notifications off could still receive one.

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
  v_push_enabled boolean;
begin
  if not p_force and not exists (
    select 1
    from public.notification_settings as s
    where s.user_id = p_user_id
      and coalesce(s.types_enabled, '{}'::text[]) @> array[p_type]
  ) then
    return jsonb_build_object('success', false, 'reason', 'disabled');
  end if;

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

  select push_subscription, push_platform, device_token, push_enabled
  into v_subscription, v_platform, v_device_token, v_push_enabled
  from public.notification_settings
  where user_id = p_user_id;

  return jsonb_build_object(
    'success', true,
    'notificationId', v_id,
    'pushSubscription', case when coalesce(v_push_enabled, false) then coalesce(v_subscription, 'null'::jsonb) else 'null'::jsonb end,
    'pushPlatform', case when coalesce(v_push_enabled, false) then coalesce(v_platform, 'web') else null end,
    'deviceToken', case when coalesce(v_push_enabled, false) then coalesce(v_device_token, '') else '' end
  );
end;
$fn$;

revoke all on function public.enqueue_notification(uuid, text, text, text, text, date, boolean)
  from public, anon, authenticated;
grant execute on function public.enqueue_notification(uuid, text, text, text, text, date, boolean)
  to service_role;

-- Read-only coverage report for operations. It counts only real, usable
-- devices; a stale token or a disabled switch is never counted as covered.
create or replace function public.push_coverage_report()
returns jsonb
language sql
stable
security definer
set search_path = public
as $fn$
  select jsonb_build_object(
    'users', (select count(*) from public.notification_settings),
    'enabled', (select count(*) from public.notification_settings where coalesce(push_enabled, false)),
    'androidTokens', (select count(*) from public.notification_settings where coalesce(push_enabled, false) and device_token is not null and btrim(device_token) <> ''),
    'webSubscriptions', (select count(*) from public.notification_settings where coalesce(push_enabled, false) and push_subscription is not null and push_subscription <> 'null'::jsonb),
    'coveredUsers', (select count(*) from public.notification_settings where coalesce(push_enabled, false) and ((device_token is not null and btrim(device_token) <> '') or (push_subscription is not null and push_subscription <> 'null'::jsonb))),
    'missingDevices', (select count(*) from public.notification_settings where coalesce(push_enabled, false) and ((device_token is null or btrim(device_token) = '') and (push_subscription is null or push_subscription = 'null'::jsonb)))
  );
$fn$;

revoke all on function public.push_coverage_report() from public, anon, authenticated;
grant execute on function public.push_coverage_report() to service_role;
