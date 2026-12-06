create table public.study_accounts (
  user_id uuid primary key default auth.uid() references auth.users(id) on delete cascade,
  revision bigint not null check (revision > 0),
  words jsonb not null check (jsonb_typeof(words) = 'array'),
  preferences jsonb not null check (jsonb_typeof(preferences) = 'object')
);

alter table public.study_accounts enable row level security;
revoke all on public.study_accounts from public, anon, authenticated;
grant select, insert, update on public.study_accounts to authenticated;
create policy read_own_study on public.study_accounts for select to authenticated
  using (user_id = (select auth.uid()));
create policy insert_own_study on public.study_accounts for insert to authenticated
  with check (user_id = (select auth.uid()));
create policy update_own_study on public.study_accounts for update to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
