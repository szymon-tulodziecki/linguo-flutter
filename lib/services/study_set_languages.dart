part of 'study_preferences.dart';

extension StudySetLanguages on StudyPreferences {
  Future<void> storeTranslatedSet(
    WordCollection source,
    String sourceId,
    WordCollection destination,
    SetCopy translated, {
    required bool duplicate,
  }) => _change((draft) {
    draft._collections[destination.id] = draft
        .collection(destination.id)
        .withAddedSet(destination, translated);
    if (duplicate) return;
    draft._collections[source.id] = draft
        .collection(source.id)
        .withoutSet(source, sourceId);
  });
}
