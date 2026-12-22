create table public.users (
  email text primary key
    check (email = lower(btrim(email)) and email ~ '^[^@\s]+@[^@\s]+$'),
  user_id uuid unique references auth.users (id) on delete cascade,
  created_at timestamptz not null default now()
);

alter table public.users enable row level security;
revoke all on public.users from public, anon, authenticated;
grant select, insert, update, delete on public.users to service_role;

insert into public.users (email, user_id, created_at)
select lower(btrim(email)), id, created_at
from auth.users
where email <> '';

create function public.claim_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.users
  set user_id = new.id
  where email = lower(new.email)
    and (user_id is null or user_id = new.id);
  if not found then
    raise exception 'this address has no Linguo account'
      using errcode = '42501';
  end if;
  return new;
end;
$$;

revoke all on function public.claim_user() from public, anon, authenticated;

create trigger users_claim_created
  after insert on auth.users
  for each row
  when (not new.is_anonymous or new.email <> '')
  execute function public.claim_user();

create trigger users_claim_changed
  after update of email on auth.users
  for each row
  when (new.email <> '' and new.email is distinct from old.email)
  execute function public.claim_user();
