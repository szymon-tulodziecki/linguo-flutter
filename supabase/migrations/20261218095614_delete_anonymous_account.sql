create or replace function public.delete_anonymous_account()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller uuid := (select auth.uid());
begin
  if caller is null then
    raise exception 'sign in to delete the account' using errcode = '42501';
  end if;
  delete from auth.users where id = caller and is_anonymous;
  if not found then
    raise exception 'only an anonymous account can be deleted'
      using errcode = '42501';
  end if;
end;
$$;

revoke all on function public.delete_anonymous_account() from public, anon;
grant execute on function public.delete_anonymous_account() to authenticated;
