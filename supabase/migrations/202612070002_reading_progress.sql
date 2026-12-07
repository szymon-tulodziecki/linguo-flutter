create table public.reading_progress (
  user_id uuid not null default auth.uid()
    references auth.users(id) on delete cascade,
  book_key text not null check (char_length(book_key) between 1 and 512),
  chapter integer not null default 0 check (chapter >= 0),
  chapter_offset integer not null default 0 check (chapter_offset >= 0),
  progress double precision check (progress between 0 and 1),
  chapter_count integer check (chapter_count >= 0),
  opened_at timestamptz,
  primary key (user_id, book_key)
);

alter table public.reading_progress enable row level security;
revoke all on public.reading_progress from public, anon, authenticated;
grant select, insert, update, delete on public.reading_progress to authenticated;
create policy read_own_progress on public.reading_progress
  for select to authenticated
  using (user_id = (select auth.uid()));
create policy insert_own_progress on public.reading_progress
  for insert to authenticated
  with check (user_id = (select auth.uid()));
create policy update_own_progress on public.reading_progress
  for update to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));
create policy delete_own_progress on public.reading_progress
  for delete to authenticated
  using (user_id = (select auth.uid()));
