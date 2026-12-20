begin;
insert into auth.users (id, is_anonymous) values
  ('00000000-0000-0000-0000-0000000000e1', true);
create function pg_temp.check_true(ok boolean, label text)
returns void language plpgsql as $$
begin
  if ok is distinct from true then raise exception '%', label; end if;
end;
$$;

set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000e1';
select public.save_study_edit(0, '{
  "languages": {"source": "fr", "target": "de", "books": {"book": "it", "other": "auto", "bad": "xx"}}
}', '[]', '{}');
select pg_temp.check_true(
  public.load_study()->'preferences'->'languages' = '{"target": "de", "books": {"book": "it"}}',
  'only the native language and chosen book languages are stored');
select public.save_study_edit(1, '{"languages": {"target": "pl", "books": {"book": "auto"}}}', '[]', '{}');
select pg_temp.check_true(
  public.load_study()->'preferences'->'languages' = '{"target": "pl", "books": {}}',
  'Auto gives a book back the language of its EPUB');
reset role;
select pg_temp.check_true(
  not exists (
    select 1 from information_schema.columns
    where table_schema = 'public'
      and (table_name, column_name) in (('profiles', 'source_language'), ('books', 'detect_language'))
  ),
  'no account-wide reading language is stored');
rollback;
