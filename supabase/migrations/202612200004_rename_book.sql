create function public.rename_book(old_key text, new_key text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller uuid := (select auth.uid());
  old_book public.books;
  new_book uuid;
begin
  if caller is null then
    raise exception 'sign in to rename a book' using errcode = '42501';
  end if;

  perform pg_advisory_xact_lock(hashtextextended(caller::text, 0));

  select * into old_book from public.books
  where user_id = caller and book_key = old_key;
  if old_book.id is null or old_key = new_key then
    return;
  end if;
  select id into new_book from public.books
  where user_id = caller and book_key = new_key;

  if new_book is null then
    update public.books set book_key = new_key where id = old_book.id;
  else
    update public.collections c
    set book_id = new_book
    where c.book_id = old_book.id
      and not exists (
        select 1 from public.collections kept
        where kept.book_id = new_book
          and kept.source_language = c.source_language
          and kept.target_language = c.target_language
      );

    delete from public.words duplicate
    using public.collections kept, public.collections c, public.words w
    where kept.book_id = new_book
      and c.book_id = old_book.id
      and kept.source_language = c.source_language
      and kept.target_language = c.target_language
      and duplicate.collection_id = kept.id
      and w.collection_id = c.id
      and w.word = duplicate.word
      and w.reps > duplicate.reps;

    update public.words w
    set collection_id = kept.id
    from public.collections c
    join public.collections kept
      on kept.book_id = new_book
      and kept.source_language = c.source_language
      and kept.target_language = c.target_language
    where c.book_id = old_book.id
      and w.collection_id = c.id
      and not exists (
        select 1 from public.words duplicate
        where duplicate.collection_id = kept.id and duplicate.word = w.word
      );

    update public.reading_progress
    set book_id = new_book
    where book_id = old_book.id
      and not exists (
        select 1 from public.reading_progress where book_id = new_book
      );

    insert into public.reading_days (book_id, day)
    select new_book, day from public.reading_days where book_id = old_book.id
    on conflict do nothing;

    update public.books
    set title = coalesce(title, old_book.title)
    where id = new_book;

    update public.books
    set source_language = old_book.source_language,
      detect_language = old_book.detect_language
    where id = new_book and source_language is null and not detect_language;

    delete from public.books where id = old_book.id;
  end if;

  update public.profiles set revision = revision + 1 where user_id = caller;
end;
$$;

revoke all on function public.rename_book(text, text) from public, anon;
grant execute on function public.rename_book(text, text) to authenticated;
