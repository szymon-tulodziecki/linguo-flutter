import 'package:flutter/foundation.dart';

import 'language_settings.dart';

import '../data/captured_word.dart';
import '../data/collection_options.dart';
import '../data/learning_path.dart';
import '../data/review_algorithm.dart';
import '../data/set_translation.dart';
import '../data/study_rhythm.dart';
import '../data/word_collection.dart';
import '../data/words_per_set.dart';
import '../utils/day.dart';

part 'study_current_set.dart';
part 'study_set_options.dart';
part 'study_set_languages.dart';

typedef SavePreferences = Future<void> Function(
  void Function(StudyPreferences draft) edit,
);

class StudyPreferences extends ChangeNotifier {
  StudyPreferences({this.save});
  final SavePreferences? save;
  String cardDesign = 'botanical';
  bool retypeMistakes = true;
  bool quizInContext = true;
  bool einkMode = false;
  bool compactInterface = false;
  ReviewAlgorithm reviewAlgorithm = ReviewAlgorithm.fsrs;
  static const ({int hour, int minute}) defaultReminderTime = (
    hour: 18,
    minute: 0,
  );
  ClockTime reminderTime = defaultReminderTime;
  int wordsPerSet = CollectionOptions.defaultSize;
  SetRef? currentSet;
  StudyRhythm rhythm = const StudyRhythm();
  String targetLanguage = LanguageSettings.defaultTarget;
  Map<String, String> _bookSources = {};
  Map<String, CollectionOptions> _collections = {};
  Future<void> _pending = Future.value();

  CollectionOptions collection(String id) =>
      _collections[id] ?? CollectionOptions(size: wordsPerSet);

  String selectionFor(String? bookId) =>
      _bookSources[bookId] ?? LanguageSettings.automatic;

  String sourceFor(String? bookId, String? metadata) =>
      LanguageSettings.resolveSource(selectionFor(bookId), metadata);

  Map<String, dynamic> toJson() => {
    'cardDesign': cardDesign,
    'retypeMistakes': retypeMistakes,
    'quizInContext': quizInContext,
    'einkMode': einkMode,
    'compactInterface': compactInterface,
    'reviewAlgorithm': reviewAlgorithm.name,
    'reminderTime': clockName(reminderTime),
    'wordsPerSet': wordsPerSet,
    'sessionEvery': rhythm.every,
    'newWords': rhythm.newWords,
    'currentSet': currentSet == null
        ? null
        : {'collection': currentSet!.collection, 'set': currentSet!.set},
    'languages': {'target': targetLanguage, 'books': _bookSources},
    'collections': _collections.map(
      (key, value) => MapEntry(key, value.toJson()),
    ),
  };

  void restore(Map<String, dynamic> data) {
    final design = data['cardDesign'];
    retypeMistakes = data['retypeMistakes'] as bool? ?? true;
    quizInContext = data['quizInContext'] as bool? ?? true;
    einkMode = data['einkMode'] as bool? ?? false;
    compactInterface = data['compactInterface'] as bool? ?? false;
    reviewAlgorithm = reviewAlgorithmNamed(data['reviewAlgorithm']);
    reminderTime = clockNamed(data['reminderTime']) ?? defaultReminderTime;
    wordsPerSet = wordsPerSetIn(data);
    rhythm = StudyRhythm.fromPreferences(data);
    currentSet = _setRefFrom(data['currentSet']);
    cardDesign = design == 'celestial' ? 'celestial' : 'botanical';
    final languageData = data['languages'] as Map? ?? {};
    final target = languageData['target'];
    targetLanguage = languages.containsKey(target)
        ? target as String
        : LanguageSettings.defaultTarget;
    _bookSources = {
      for (final entry in (languageData['books'] as Map? ?? {}).entries)
        if (languages.containsKey(entry.value))
          entry.key as String: entry.value as String,
    };
    _collections = (data['collections'] as Map<String, dynamic>? ?? {}).map(
      (key, value) => MapEntry(
        key,
        CollectionOptions.fromJson(
          Map<String, dynamic>.from(value as Map),
          size: wordsPerSet,
        ),
      ),
    );
    notifyListeners();
  }

  Future<void> _change(void Function(StudyPreferences draft) edit) {
    final saveDraft = save;
    if (saveDraft != null) return saveDraft(edit);
    final result = _pending.then((_) {
      final draft = StudyPreferences()..restore(toJson());
      edit(draft);
      final next = draft.toJson();
      draft.dispose();
      restore(next);
    });
    _pending = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  Future<void> _changeCollection(
    String id,
    CollectionOptions Function(CollectionOptions) update,
  ) =>
      _change((draft) => draft._collections[id] = update(draft.collection(id)));

  Future<void> setDesign(String design) {
    if (!['botanical', 'celestial'].contains(design)) {
      throw ArgumentError.value(design);
    }
    return _change((draft) => draft.cardDesign = design);
  }

  Future<void> setRetypeMistakes(bool value) =>
      _change((draft) => draft.retypeMistakes = value);

  Future<void> setQuizInContext(bool value) =>
      _change((draft) => draft.quizInContext = value);

  Future<void> setEinkMode(bool value) =>
      _change((draft) => draft.einkMode = value);

  Future<void> setCompactInterface(bool value) =>
      _change((draft) => draft.compactInterface = value);

  Future<void> setReviewAlgorithm(ReviewAlgorithm value) =>
      _change((draft) => draft.reviewAlgorithm = value);

  Future<void> setReminderTime(ClockTime value) =>
      _change((draft) => draft.reminderTime = value);

  Future<void> setRhythm(StudyRhythm value) =>
      _change((draft) => draft.rhythm = value);

  Future<void> setNativeLanguage(String to) {
    if (!languages.containsKey(to)) throw FormatException(to);
    return _change((draft) => draft.targetLanguage = to);
  }

  Future<void> setLanguages({
    required String from,
    required String to,
    required String bookId,
    String? bookLanguage,
  }) {
    final refusal = LanguageSettings.refusal(
      from,
      to,
      bookLanguage: bookLanguage,
    );
    if (refusal != null) throw FormatException(refusal);
    return _change((draft) {
      if (from == LanguageSettings.automatic) {
        draft._bookSources.remove(bookId);
      } else {
        draft._bookSources[bookId] = from;
      }
      draft.targetLanguage = to;
    });
  }
}
