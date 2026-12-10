create or replace function public.delete_my_account()
returns jsonb
language plpgsql
security definer
set search_path = public, auth, pg_temp
as $fn$
declare
  v_user uuid := auth.uid();
  v_email text;
begin
  if v_user is null then
    raise exception 'Not authenticated' using errcode = '42501';
  end if;

  select email into v_email
  from auth.users
  where id = v_user;

  if v_email is null then
    return jsonb_build_object('success', false, 'error', 'الحساب غير موجود');
  end if;

  if exists (
    select 1
    from public.admin_emails
    where active and lower(email) = lower(v_email)
  ) then
    raise exception 'لا يمكن حذف حساب أدمن ذاتياً' using errcode = '42501';
  end if;

  delete from auth.users where id = v_user;
  return jsonb_build_object('success', true);
end;
$fn$;

revoke all on function public.delete_my_account() from public, anon;
grant execute on function public.delete_my_account() to authenticated;
