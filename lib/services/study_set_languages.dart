part of 'study_preferences.dart';

extension StudySetLanguages on StudyPreferences {
  Future<void> storeTranslatedSet(
    WordCollection source,
    String sourceId,
    WordCollection destination,
    SetCopy translated, {
    required bool duplicate,
  }) => _change((draft) {
    final targetOptions = draft.collection(destination.id);
    draft._collections[destination.id] = CollectionOptions(
      size: targetOptions.size,
      detached: targetOptions.detached,
      layout: [...targetOptions.setsFor(destination), translated],
    );
    if (duplicate) return;
    final options = draft.collection(source.id);
    final sets = options.setsFor(source);
    draft._collections[source.id] = CollectionOptions(
      size: options.size,
      layout: sets.where((set) => set.id != sourceId).toList(),
      detached: {
        ...options.detached,
        ...sets.firstWhere((set) => set.id == sourceId).words,
      }.toList(),
    );
  });
}
