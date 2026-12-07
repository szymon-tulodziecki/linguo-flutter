part of 'study_preferences.dart';

extension StudySetLanguages on StudyPreferences {
  Future<void> storeTranslatedSet(
    WordCollection source,
    String sourceId,
    WordCollection destination,
    SetCopy translated, {
    required bool duplicate,
  }) => _change(
    updateCollections: (collections) {
      final targetOptions = collection(destination.id);
      collections[destination.id] = CollectionOptions(
        size: targetOptions.size,
        detached: targetOptions.detached,
        layout: [...targetOptions.setsFor(destination), translated],
      );
      if (!duplicate) {
        final options = collection(source.id);
        final sets = options.setsFor(source);
        collections[source.id] = CollectionOptions(
          size: options.size,
          layout: sets.where((set) => set.id != sourceId).toList(),
          detached: {
            ...options.detached,
            ...sets.firstWhere((set) => set.id == sourceId).words,
          }.toList(),
        );
      }
    },
  );
}
