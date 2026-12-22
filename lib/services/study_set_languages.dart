part of 'study_preferences.dart';

extension StudySetLanguages on StudyPreferences {
  Future<void> storeTranslatedSet(
    WordCollection source,
    String sourceId,
    WordCollection destination,
    SetCopy translated, {
    required bool duplicate,
  }) => _change((draft) {
    final chosen = draft.currentSet?.collection == source.id;
    draft._collections.addAll(
      optionsWithTranslatedSet(
        draft.collection,
        source: source,
        sourceSetId: sourceId,
        destination: destination,
        translated: translated,
        duplicate: duplicate,
      ),
    );
    if (!chosen) return;
    final emptied = draft.collection(source.id).setsFor(source).isEmpty;
    draft._chooseBook(emptied ? destination : source);
  });
}
