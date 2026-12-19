create or replace function public.apply_preferences(owner uuid, preferences jsonb)
returns void
language plpgsql
set search_path = ''
as $$
declare
  chosen jsonb := coalesce(preferences->'languages', '{}'::jsonb);
  book_languages jsonb := case
    when jsonb_typeof(chosen->'books') = 'object' then chosen->'books'
    else '{}'::jsonb
  end;
  collection_options jsonb := case
    when jsonb_typeof(preferences->'collections') = 'object'
      then preferences->'collections'
    else '{}'::jsonb
  end;
  entry record;
  parts text[];
  book uuid;
  collection uuid;
begin
  update public.profiles set
    card_design = case preferences->>'cardDesign'
      when 'celestial' then 'celestial'
      else 'botanical'
    end,
    retype_mistakes = public.flag(preferences->'retypeMistakes', true),
    quiz_in_context = public.flag(preferences->'quizInContext', true),
    eink_mode = public.flag(preferences->'einkMode', false),
    compact_interface = public.flag(preferences->'compactInterface', false),
    review_algorithm = case
      when not preferences ? 'reviewAlgorithm' then review_algorithm
      when preferences->>'reviewAlgorithm' = 'sm2' then 'sm2'
      else 'fsrs'
    end,
    source_language = (
      select code from public.languages where code = chosen->>'source'
    ),
    native_language = coalesce(
      (select code from public.languages where code = chosen->>'target'),
      'pl'
    )
  where user_id = owner;

  update public.books
  set source_language = null, detect_language = false
  where user_id = owner and (source_language is not null or detect_language);

  for entry in
    select key, value from jsonb_each_text(book_languages)
    where value = 'auto'
      or value in (select code from public.languages)
  loop
    book := public.ensure_book(owner, entry.key, null);
    update public.books
    set source_language = nullif(entry.value, 'auto'),
      detect_language = entry.value = 'auto'
    where id = book;
  end loop;

  delete from public.study_sets s
  using public.collections c
  where s.collection_id = c.id and c.user_id = owner;

  update public.collections
  set set_size = 20, custom_layout = false
  where user_id = owner;

  update public.words w
  set detached = false
  from public.collections c
  where w.collection_id = c.id and c.user_id = owner and w.detached;

  for entry in select key, value from jsonb_each(collection_options) loop
    parts := regexp_match(entry.key, '^(.*)\|([^|]+)\|([^|]+)$');
    continue when parts is null
      or jsonb_typeof(entry.value) <> 'object'
      or not exists (select 1 from public.languages where code = parts[2])
      or not exists (select 1 from public.languages where code = parts[3]);
    book := case
      when parts[1] = 'unassigned' then null
      else public.ensure_book(owner, parts[1], null)
    end;
    collection := public.ensure_collection(owner, book, parts[2], parts[3]);
    update public.collections
    set set_size = case
        when entry.value->>'size' in ('5', '10', '15', '20', '30', '50')
          then (entry.value->>'size')::integer
        else 20
      end,
      custom_layout = jsonb_typeof(entry.value->'layout') is not distinct from 'array'
    where id = collection;
    perform public.store_sets(owner, collection, entry.value->'layout', false);
    perform public.store_sets(owner, collection, entry.value->'copies', true);
    if jsonb_typeof(entry.value->'detached') = 'array' then
      update public.words w
      set detached = true
      from public.word_identities i
      where i.id = w.id
        and i.collection_id = collection
        and i.identity in (
          select jsonb_array_elements_text(entry.value->'detached')
        );
    end if;
  end loop;

  delete from public.collections c
  where c.user_id = owner
    and c.set_size = 20
    and not c.custom_layout
    and not exists (select 1 from public.words w where w.collection_id = c.id)
    and not exists (
      select 1 from public.study_sets s where s.collection_id = c.id
    );
end;
$$;
