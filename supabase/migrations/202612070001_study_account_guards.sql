alter table public.study_accounts
  add constraint study_accounts_words_size
    check (pg_column_size(words) <= 5 * 1024 * 1024),
  add constraint study_accounts_preferences_size
    check (pg_column_size(preferences) <= 1024 * 1024);

-- Every client must advance the revision it read, so a stale device can
-- never overwrite newer edits, whatever filter it sends.
create function public.study_accounts_next_revision()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.revision <> old.revision + 1 then
    raise exception 'study data changed on another device'
      using errcode = '40001';
  end if;
  return new;
end;
$$;

create trigger study_accounts_next_revision
  before update on public.study_accounts
  for each row execute function public.study_accounts_next_revision();
