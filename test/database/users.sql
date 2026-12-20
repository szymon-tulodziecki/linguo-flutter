begin;
create function pg_temp.check_true(ok boolean, label text)
returns void language plpgsql as $$
begin
  if ok is distinct from true then raise exception '%', label; end if;
end;
$$;
create function pg_temp.fails(command text, state text)
returns void language plpgsql as $$
begin
  begin
    execute command;
  exception when others then
    if sqlstate = state then return; end if;
    raise;
  end;
  raise exception 'Expected SQLSTATE %: %', state, command;
end;
$$;

insert into public.users (email) values ('reader@example.com'), ('guest@example.com');
select pg_temp.fails($q$insert into public.users (email) values ('Reader@Example.com')$q$, '23514');
select pg_temp.fails($q$insert into public.users (email) values ('not an address')$q$, '23514');

select pg_temp.fails($q$insert into auth.users (id, email)
  values ('00000000-0000-0000-0000-0000000000a1', 'stranger@example.com')$q$, '42501');
select pg_temp.fails($q$insert into auth.users (id)
  values ('00000000-0000-0000-0000-0000000000a1')$q$, '42501');

insert into auth.users (id, email)
  values ('00000000-0000-0000-0000-0000000000a1', 'Reader@example.com');
select pg_temp.check_true(user_id = '00000000-0000-0000-0000-0000000000a1', 'a new account is linked')
  from public.users where email = 'reader@example.com';
select pg_temp.fails($q$insert into auth.users (id, email)
  values ('00000000-0000-0000-0000-0000000000a2', 'reader@example.com')$q$, '42501');

insert into auth.users (id, is_anonymous)
  values ('00000000-0000-0000-0000-0000000000a3', true);
select pg_temp.fails($q$update auth.users set email = 'stranger@example.com'
  where id = '00000000-0000-0000-0000-0000000000a3'$q$, '42501');
select pg_temp.fails($q$update auth.users set email = 'reader@example.com', is_anonymous = false
  where id = '00000000-0000-0000-0000-0000000000a3'$q$, '42501');
update auth.users set is_anonymous = false
  where id = '00000000-0000-0000-0000-0000000000a3';
update auth.users set email = 'guest@example.com'
  where id = '00000000-0000-0000-0000-0000000000a3';
select pg_temp.check_true(user_id = '00000000-0000-0000-0000-0000000000a3', 'a guest given an address is linked')
  from public.users where email = 'guest@example.com';

delete from auth.users where id = '00000000-0000-0000-0000-0000000000a1';
select pg_temp.check_true(count(*) = 0, 'a deleted account gives up its address')
  from public.users where email = 'reader@example.com';

set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a3';
select pg_temp.fails('select * from public.users', '42501');
select pg_temp.fails($q$insert into public.users (email) values ('stranger@example.com')$q$, '42501');
set local role anon;
select pg_temp.fails('select * from public.users', '42501');
select pg_temp.fails($q$insert into public.users (email) values ('stranger@example.com')$q$, '42501');
rollback;
