part of 'study_preferences.dart';

extension StudySetLanguages on StudyPreferences {
  Future<void> storeTranslatedSet(
    WordCollection source,
    String sourceId,
    WordCollection destination,
    SetCopy translated, {
    required bool duplicate,
  }) => _change(
    (draft) => draft._collections.addAll(
      optionsWithTranslatedSet(
        draft.collection,
        source: source,
        sourceSetId: sourceId,
        destination: destination,
        translated: translated,
        duplicate: duplicate,
      ),
    ),
  );
}
