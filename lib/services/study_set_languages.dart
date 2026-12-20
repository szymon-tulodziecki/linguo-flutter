part of 'study_preferences.dart';

extension StudySetLanguages on StudyPreferences {
  Future<void> storeTranslatedSet(
    WordCollection source,
    String sourceId,
    WordCollection destination,
    SetCopy translated, {
    required bool duplicate,
    required List<CapturedWord> words,
  }) => _change((draft) {
    final current = draft.path(words).current?.ref;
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
    if (!duplicate && current == (collection: source.id, set: sourceId)) {
      draft.currentSet = (collection: destination.id, set: translated.id);
    }
  });
}
