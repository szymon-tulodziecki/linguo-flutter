import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/learning_path.dart';
import 'package:linguo/data/review_algorithm.dart';
import 'package:linguo/data/study_plan.dart';
import 'package:linguo/data/word_collection.dart';
import 'package:linguo/services/review_scheduler.dart';
import 'package:linguo/services/study_preferences.dart';
import 'package:linguo/utils/day.dart';

final now = DateTime(2026, 12, 20, 12);

CapturedWord word(
  int index, {
  String book = 'Moby-Dick',
  String? translation = 'x',
  double? stability,
}) => CapturedWord(
  word:
      'word${String.fromCharCode(97 + index ~/ 26)}'
      '${String.fromCharCode(97 + index % 26)}',
  translation: translation,
  sentence: '',
  bookTitle: book,
  addedAt: DateTime(2026, 12, book == 'Moby-Dick' ? 1 : 2, 0, index),
  due: stability == null ? now : now.add(const Duration(days: 9)),
  reps: stability == null ? 0 : 3,
  fsrsState: stability == null ? 1 : 2,
  stability: stability,
  difficulty: stability == null ? null : 5,
  lastReview: stability == null ? null : DateTime(2026, 12, 10),
  recallDays: {
    if (stability != null)
      for (final day in [1, 4, 10]) dayNumber(DateTime(2026, 12, day)),
  },
);

List<CapturedWord> range(int from, int to, {String book = 'Moby-Dick'}) => [
  for (var i = from; i < to; i++) word(i, book: book),
];

List<String> spelled(Iterable<CapturedWord> words) => [
  for (final word in words) word.word,
];

void main() {
  late StudyPreferences preferences;
  setUp(() => preferences = StudyPreferences());
  tearDown(() => preferences.dispose());

  WordCollection collectionOf(List<CapturedWord> words) =>
      WordCollection.group(words).firstWhere((c) => c.title == 'Moby-Dick');

  List<CapturedWord> practise(
    List<CapturedWord> words,
    Iterable<CapturedWord> practised, {
    int day = 0,
  }) {
    final done = spelled(practised).toSet();
    return [
      for (final word in words)
        done.contains(word.word)
            ? ReviewScheduler.grade(
                word,
                true,
                at: now.add(Duration(days: day)),
              )
            : word,
    ];
  }

  List<CapturedWord> master(
    List<CapturedWord> words,
    Iterable<CapturedWord> practised,
  ) {
    var mastered = words;
    for (var day = 1 - PathSet.recallGoal; day <= 0; day++) {
      mastered = practise(mastered, practised, day: day);
    }
    return mastered;
  }

  String? current(List<CapturedWord> words) =>
      preferences.path(words).current?.set.title;

  test('without a choice learning starts with the first set', () {
    final path = preferences.path(range(0, 45));
    expect(path.sets.map((item) => item.set.title), [
      'Set 1',
      'Set 2',
      'Set 3',
    ]);
    expect(path.current!.set.title, 'Set 1');
    expect(path.next!.set.title, 'Set 2');
    expect(spelled(path.planned), spelled(range(0, 20)));
  });

  test('a practised set stays current until it is marked as learned', () async {
    final words = master(range(0, 45), range(0, 20));
    expect(current(words), 'Set 1');
    expect(spelled(preferences.path(words).planned), spelled(range(0, 20)));
    await preferences.markSetLearned(collectionOf(words), 'batch-1', words);
    expect(current(words), 'Set 2');
    expect(spelled(preferences.path(words).planned), spelled(range(20, 40)));
  });

  test('marking sets as learned goes through the whole queue', () async {
    final words = master([
      ...range(0, 60),
      ...range(60, 70, book: 'Emma'),
    ], range(0, 70));
    await preferences.learnSet(collectionOf(words), 'batch-2');
    final order = <String>[];
    while (preferences.path(words).current != null) {
      final path = preferences.path(words);
      final item = path.current!;
      order.add('${item.collection.title} ${item.set.title}');
      await preferences.markSetLearned(item.collection, item.set.id, words);
      expect(preferences.path(words).current?.ref, path.next?.ref);
    }
    expect(order, [
      'Moby-Dick Set 2',
      'Moby-Dick Set 3',
      'Moby-Dick Set 1',
      'Emma Set 1',
    ]);
    expect(preferences.path(words).planned, isEmpty);
  });

  for (final days in [
    <int>[],
    [0],
    [0, 0, 0, 0],
    [-1, -1, 0, 0],
  ]) {
    test('a set practised on days $days cannot be marked as learned', () async {
      var words = range(0, 45);
      for (final day in days) {
        words = practise(words, range(0, 20), day: day);
      }
      expect(preferences.path(words).current!.canBeMarkedLearned, isFalse);
      expect(
        () => preferences.markSetLearned(collectionOf(words), 'batch-1', words),
        throwsStateError,
      );
      expect(current(words), 'Set 1');
      expect(preferences.path(words).sets.first.set.learned, isFalse);
    });
  }

  test('one word practised too little keeps the set from being learned', () {
    final words = master(range(0, 20), range(0, 19));
    expect(preferences.path(words).current!.canBeMarkedLearned, isFalse);
    expect(
      preferences.path(master(words, [word(19)])).current!.canBeMarkedLearned,
      isTrue,
    );
  });

  test('words without a translation do not block marking as learned', () {
    final words = [
      ...master(range(0, 5), range(0, 5)),
      word(5, translation: null),
    ];
    expect(preferences.path(words).current!.canBeMarkedLearned, isTrue);
  });

  test('a chosen set is the whole plan', () async {
    final words = [
      for (var i = 0; i < 20; i++) word(i, stability: 9),
      ...range(20, 60),
      ...range(60, 70, book: 'Emma'),
    ];
    await preferences.learnSet(collectionOf(words), 'batch-2');
    final path = preferences.path(words);
    expect(path.current!.set.title, 'Set 2');
    expect(path.next!.set.title, 'Set 3');
    final plan = StudyPlan.forecast(
      path,
      now: now,
      until: daysAfter(dayOf(now), 60),
      review: ReviewScheduler.expected,
    );
    expect(spelled(plan.days[dayOf(now)]!.words), spelled(range(20, 40)));
    expect(
      spelled(plan.days.values.expand((day) => day.words)).toSet(),
      spelled(range(20, 40)).toSet(),
    );
  });

  test('switching back restores the plan of the earlier set', () async {
    final words = practise(range(0, 60), range(0, 20));
    List<(DateTime, List<String>)> plan() {
      final days = StudyPlan.forecast(
        preferences.path(words),
        now: now,
        until: daysAfter(dayOf(now), 40),
        review: ReviewScheduler.expected,
      ).days;
      return [
        for (final MapEntry(:key, :value) in days.entries)
          (key, spelled(value.words)),
      ];
    }

    final before = plan().toString();
    await preferences.learnSet(collectionOf(words), 'batch-3');
    expect(plan().toString(), isNot(before));
    await preferences.learnSet(collectionOf(words), 'batch-1');
    expect(plan().toString(), before);
  });

  test(
    'practising another set changes neither the choice nor the day',
    () async {
      for (final chosen in [false, true]) {
        var words = range(0, 100);
        if (chosen) {
          await preferences.learnSet(collectionOf(words), 'batch-1');
        }
        final before = spelled(
          StudyPlan.wordsFor(dayOf(now), preferences.path(words), now: now),
        );
        words = master(words, range(20, 45));
        final path = preferences.path(words);
        expect(path.current!.set.title, 'Set 1');
        expect(path.next!.set.title, 'Set 2');
        expect(spelled(StudyPlan.wordsFor(dayOf(now), path, now: now)), before);
      }
    },
  );

  test('new words from reading do not move the choice', () async {
    final words = master(range(0, 60), range(0, 60));
    final collection = collectionOf(words);
    await preferences.learnSet(collection, 'batch-3');
    await preferences.markSetLearned(collection, 'batch-3', words);
    expect(current(words), 'Set 1');
    final grown = [...words, ...range(60, 90), ...range(90, 95, book: 'Emma')];
    expect(preferences.path(grown).sets, hasLength(6));
    expect(current(grown), 'Set 1');
    expect(preferences.path(grown).next!.set.title, 'Set 2');
  });

  test('a set in another book stays chosen after a reload', () async {
    final words = master([
      ...range(0, 20),
      ...range(20, 70, book: 'Emma'),
    ], range(0, 20));
    await preferences.markSetLearned(collectionOf(words), 'batch-1', words);
    final path = preferences.path(words);
    expect(path.current!.collection.title, 'Emma');
    final stored = preferences.toJson();
    expect(stored['currentSet'], {
      'collection': path.current!.collection.id,
      'set': 'batch-1',
    });
    final collections = stored['collections'] as Map;
    expect(
      (collections[path.current!.collection.id] as Map)['layout'],
      isNotEmpty,
    );
  });

  test('learning a learned set again makes it current', () async {
    final words = master(range(0, 60), range(0, 60));
    final collection = collectionOf(words);
    await preferences.markSetLearned(collection, 'batch-1', words);
    await preferences.markSetLearned(collection, 'batch-3', words);
    expect(current(words), 'Set 2');
    expect(preferences.path(words).next, isNull);
    await preferences.learnSet(collection, 'batch-3');
    expect(current(words), 'Set 3');
    expect(preferences.path(words).next!.set.title, 'Set 2');
  });

  test('a day is as large as the set, at most fifty words', () async {
    final words = range(0, 130);
    final collection = collectionOf(words);
    await preferences.setWordsPerSet(10, words);
    PlannedDay? day(List<CapturedWord> words, int after) => StudyPlan.forecast(
      preferences.path(words),
      now: now,
      until: daysAfter(dayOf(now), 3),
      review: ReviewScheduler.expected,
    ).days[daysAfter(dayOf(now), after)];
    expect(day(words, 0)!.words, hasLength(10));

    await preferences.mergeSets(collection, 'batch-1', {
      for (var i = 1; i <= 12; i++) 'batch-$i',
    }, words);
    expect(day(words, 0)!.words, hasLength(50));
    expect(day(words, 1)!.words, hasLength(50));
    final half = practise(words, range(0, 30));
    expect(spelled(day(half, 0)!.words), spelled(range(30, 50)));
    expect(day(practise(words, range(0, 50)), 0), isNull);
  });

  test('a learned set leaves the plan and can come back unchanged', () async {
    final words = [
      for (var i = 0; i < 20; i++) word(i, stability: 9),
      ...range(20, 45),
    ];
    final collection = collectionOf(words);
    final before = spelled(preferences.path(words).planned);
    await preferences.markSetLearned(collection, 'batch-1', words);
    var path = preferences.path(words);
    expect(spelled(path.planned), spelled(range(20, 40)));
    expect(path.stageOf(path.sets.first), SetStage.learned);

    await preferences.learnSet(collection, 'batch-1');
    path = preferences.path(words);
    expect(path.current!.set.title, 'Set 1');
    expect(spelled(path.planned), before);
    expect(path.sets.first.words.first.stability, 9);
  });

  test('a word shared with another set stays planned', () async {
    final words = master(range(0, 20), range(0, 20));
    final collection = collectionOf(words);
    final set = preferences.collection(collection.id).setsFor(collection).first;
    await preferences.duplicateSet(collection, set);
    await preferences.markSetLearned(collection, 'batch-1', words);
    final path = preferences.path(words);
    expect(path.current!.set.title, 'Set 1 · copy');
    expect(path.planned, hasLength(20));
  });

  test('new captures never join a learned set', () async {
    final words = master(range(0, 5), range(0, 5));
    await preferences.markSetLearned(collectionOf(words), 'batch-1', words);
    final path = preferences.path([...words, ...range(5, 8)]);
    expect(path.sets.map((item) => item.words.length), [5, 3]);
    expect(path.current!.set.title, 'Set 2');
    expect(path.planned, hasLength(3));
  });

  test('words removed from every set are not planned', () async {
    final words = range(0, 30);
    final collection = collectionOf(words);
    await preferences.removeSetWord(
      collection,
      'batch-1',
      words.first.identity,
    );
    final planned = spelled(preferences.path(words).planned);
    expect(planned, isNotEmpty);
    expect(planned, isNot(contains(words.first.word)));
  });

  test('a set without translations waits and does not block the next', () {
    final words = [
      for (var i = 0; i < 20; i++) word(i, translation: null),
      ...range(20, 25),
    ];
    final path = preferences.path(words);
    expect(path.stageOf(path.sets.first), SetStage.untranslated);
    expect(path.current!.set.title, 'Set 2');
  });

  test('a set whose words are all known says so', () {
    final path = preferences.path([
      for (var i = 0; i < 3; i++) word(i, stability: 40),
    ]);
    expect(path.sets.single.known, isTrue);
  });

  test('no words give an empty path', () {
    final path = preferences.path([]);
    expect((path.current, path.next), (null, null));
    expect(path.planned, isEmpty);
  });

  test('the choice survives a reload', () async {
    final words = master(range(0, 45), range(0, 20));
    await preferences.learnSet(collectionOf(words), 'batch-2');
    await preferences.markSetLearned(collectionOf(words), 'batch-1', words);
    final restored = StudyPreferences()..restore(preferences.toJson());
    addTearDown(restored.dispose);
    final path = restored.path(words);
    expect(path.current!.set.title, 'Set 2');
    expect(path.stageOf(path.sets.first), SetStage.learned);
  });

  test('deleting the current set moves on to the one after it', () async {
    final words = range(0, 60);
    final collection = collectionOf(words);
    await preferences.learnSet(collection, 'batch-2');
    await preferences.deleteSet(collection, 'batch-2', words);
    expect(current(words), 'Set 3');
    await preferences.deleteSet(collection, 'batch-3', words);
    expect(current(words), 'Set 1');
  });

  test('merging the current set continues with the merged one', () async {
    final words = range(0, 60);
    final collection = collectionOf(words);
    await preferences.learnSet(collection, 'batch-3');
    await preferences.mergeSets(collection, 'batch-2', {
      'batch-2',
      'batch-3',
    }, words);
    final path = preferences.path(words);
    expect(path.current!.set.id, 'batch-2');
    expect(path.current!.words, hasLength(40));
  });

  test('deleting the last set of a book stays in that book', () async {
    final words = [
      ...range(
        0,
        20,
        book: 'Emma',
      ).map((word) => word.copyWith(bookId: 'emma')),
      ...range(20, 80),
    ];
    final emma = WordCollection.group(words)
        .firstWhere((item) => item.title == 'Emma');
    final collection = collectionOf(words);
    await preferences.learnSet(emma, 'batch-1');
    await preferences.learnSet(collection, 'batch-3');
    await preferences.deleteSet(collection, 'batch-3', words);
    final path = preferences.path(words);
    expect(path.current!.collection.title, 'Moby-Dick');
    expect(path.current!.set.title, 'Set 1');
  });

  test('merging the suggested set keeps learning its words', () async {
    final words = range(0, 60);
    expect(preferences.currentSet, isNull);
    await preferences.mergeSets(collectionOf(words), 'batch-3', {
      'batch-1',
      'batch-3',
    }, words);
    final learning = preferences.path(words).current!;
    expect(learning.set.id, 'batch-3');
    expect(spelled(learning.words), containsAll(spelled(range(0, 20))));
  });

  for (final size in [5, 50]) {
    test('resizing to $size keeps learning the same words', () async {
      final words = practise(range(0, 60), range(20, 23));
      final collection = collectionOf(words);
      await preferences.learnSet(collection, 'batch-2');
      await preferences.setWordsPerSet(size, collection.words);
      final learning = preferences.path(words).current!;
      expect(spelled(learning.words), contains(words[23].word));
    });
  }

  test('resizing without a choice goes on with the next new word', () async {
    final words = practise(range(0, 60), range(0, 10));
    expect(preferences.currentSet, isNull);
    await preferences.setWordsPerSet(5, words);
    final restored = StudyPreferences()..restore(preferences.toJson());
    addTearDown(restored.dispose);
    for (final settings in [preferences, restored]) {
      final learning = settings.path(words).current!;
      expect(learning.set.title, 'Set 3');
      expect(spelled(learning.words), spelled(range(10, 15)));
    }
    expect(
      preferences.collection(collectionOf(words).id).layout,
      isNotNull,
      reason: 'a chosen set has to be stored',
    );
  });

  test('resizing before any practice chooses nothing', () async {
    final words = range(0, 60);
    await preferences.setWordsPerSet(5, words);
    expect(preferences.currentSet, isNull);
    expect(spelled(preferences.path(words).planned), spelled(range(0, 5)));
  });

  test('resizing leaves a learned set as it is', () async {
    final words = master(range(0, 60), range(0, 20));
    final collection = collectionOf(words);
    await preferences.markSetLearned(collection, 'batch-1', words);
    await preferences.setWordsPerSet(10, collection.words);
    final path = preferences.path(words);
    final learned = path.sets.where((item) => item.set.learned).single;
    expect(spelled(learned.words), spelled(range(0, 20)));
    expect(path.planned, hasLength(10));
    expect(path.sets.map((item) => item.ref).toSet(), hasLength(5));
  });

  List<CapturedWord> answer(
    List<CapturedWord> words,
    Iterable<CapturedWord> answered, {
    required bool known,
    int days = 0,
  }) {
    final chosen = spelled(answered).toSet();
    return [
      for (final word in words)
        chosen.contains(word.word)
            ? ReviewScheduler.grade(
                word,
                known,
                at: now.add(Duration(days: days)),
              )
            : word,
    ];
  }

  for (final algorithm in ReviewAlgorithm.values) {
    test('a missed word follows the learner until answered on a later day '
        '(${algorithm.label})', () async {
      var words = [
        for (final word in range(0, 45)) word.scheduledBy(algorithm),
      ];
      words = answer(words, range(0, 18), known: true);
      words = answer(words, range(18, 20), known: false);
      await preferences.learnSet(collectionOf(words), 'batch-2');
      var path = preferences.path(words);
      expect(path.current!.set.title, 'Set 2');
      expect(spelled(path.carried), spelled(range(18, 20)));
      expect(path.practice, hasLength(22));

      words = answer(words, [word(18)], known: true);
      expect(spelled(preferences.path(words).carried), contains(word(18).word));
      words = answer(words, [word(18)], known: true, days: 1);
      path = preferences.path(words);
      expect(spelled(path.carried), [word(19).word]);
      words = answer(words, [word(18)], known: false, days: 8);
      expect(preferences.path(words).carried, hasLength(2));
    });
  }

  test('words never practised stay in their own sets', () async {
    final words = answer(range(0, 60), range(0, 3), known: false);
    await preferences.learnSet(collectionOf(words), 'batch-3');
    final path = preferences.path(words);
    expect(spelled(path.carried), spelled(range(0, 3)));
    expect(spelled(path.practice.skip(3)), spelled(range(40, 60)));
  });

  test('missed words of the current set are not listed twice', () {
    final words = answer(range(0, 30), range(0, 5), known: false);
    final path = preferences.path(words);
    expect(path.current!.set.title, 'Set 1');
    expect(path.carried, isEmpty);
    expect(path.practice, hasLength(20));
  });

  test(
    'at most ten missed words come along, the longest waiting first',
    () async {
      var words = range(0, 1000);
      for (var i = 0; i < 49; i++) {
        words = answer(words, range(i * 20, i * 20 + 20), known: true);
        words = answer(words, [word(i * 20)], known: false, days: 60 - i);
      }
      await preferences.learnSet(collectionOf(words), 'batch-50');
      final path = preferences.path(words);
      expect(path.sets, hasLength(50));
      expect(path.toRelearn, hasLength(49));
      expect(path.carried, hasLength(LearningPath.carriedLimit));
      expect(path.carried.first.word, word(48 * 20).word);
      expect(path.practice, hasLength(30));
    },
  );

  test('missed words of another language stay out of the set', () async {
    final words = [
      ...answer(range(0, 1), range(0, 1), known: false).map(
        (word) => CapturedWord(
          word: word.word,
          translation: 'y',
          sentence: '',
          bookTitle: 'Der Prozess',
          sourceLanguage: 'de',
          addedAt: DateTime(2026, 11),
          due: word.fsrsDue,
          reps: word.reps,
          lapses: word.lapses,
          lastReview: word.lastReview,
          sm2: word.sm2,
        ),
      ),
      ...range(1, 5),
    ];
    await preferences.learnSet(collectionOf(words), 'batch-1');
    final path = preferences.path(words);
    expect(path.current!.collection.title, 'Moby-Dick');
    expect(path.toRelearn, isEmpty);
    expect(path.planned, hasLength(4));
  });

  test('a set marked as learned passes its missed words on', () async {
    var words = master(range(0, 45), range(0, 20));
    words = answer(words, range(0, 2), known: false, days: 1);
    await preferences.markSetLearned(collectionOf(words), 'batch-1', words);
    final path = preferences.path(words);
    expect(path.current!.set.title, 'Set 2');
    expect(spelled(path.carried), spelled(range(0, 2)));
    expect(spelled(path.practice), spelled([...range(0, 2), ...range(20, 40)]));
  });

  test('missed words remain to practise after every set is learned', () async {
    var words = master(range(0, 20), range(0, 20));
    words = answer(words, range(4, 6), known: false, days: 1);
    await preferences.markSetLearned(collectionOf(words), 'batch-1', words);
    final path = preferences.path(words);
    expect(path.current, isNull);
    expect(spelled(path.practice), spelled(range(4, 6)));
    final tomorrow = now.add(const Duration(days: 2));
    expect(
      spelled(StudyPlan.wordsFor(dayOf(tomorrow), path, now: tomorrow)),
      spelled(range(4, 6)),
    );
  });

  test('missed words go before reviews that wait longer', () {
    final tomorrow = now.add(const Duration(days: 1));
    final words = answer(
      [
        for (var i = 0; i < 30; i++)
          word(
            i,
            stability: 9,
          ).copyWith(fsrsDue: now.subtract(const Duration(days: 20))),
        word(30),
      ],
      [word(30)],
      known: false,
    );
    final planned = StudyPlan.wordsFor(
      dayOf(tomorrow),
      preferences.path(words),
      now: tomorrow,
    );
    expect(planned, hasLength(21));
    expect(planned.first.word, word(30).word);
  });

  test('a missed word of the set goes before its older reviews', () {
    final tomorrow = now.add(const Duration(days: 1));
    final words = answer(
      [
        for (var i = 0; i < 4; i++)
          word(
            i,
            stability: 9,
          ).copyWith(fsrsDue: now.subtract(const Duration(days: 20))),
      ],
      [word(3)],
      known: false,
    );
    final path = preferences.path(words);
    expect(path.toRelearn, isEmpty);
    expect(
      spelled(StudyPlan.wordsFor(dayOf(tomorrow), path, now: tomorrow)).first,
      word(3).word,
    );
  });

  test('missed words come ten a day and do not refill the same day', () async {
    var words = answer(range(0, 60), range(0, 25), known: false, days: -2);
    words = answer(words, range(0, 25), known: true, days: -2);
    await preferences.learnSet(collectionOf(words), 'batch-3');
    List<String> today() => [
      for (final word in StudyPlan.wordsFor(
        dayOf(now),
        preferences.path(words),
        now: now,
      ))
        if (word.reps > 0) word.word,
    ];
    final first = today();
    expect(first, hasLength(LearningPath.carriedLimit));
    words = [
      for (final word in words)
        first.contains(word.word)
            ? ReviewScheduler.grade(word, true, at: now)
            : word,
    ];
    expect(today(), isEmpty);
    expect(preferences.path(words).toRelearn, hasLength(15));
  });

  test('old misses practised in another set leave the places to relearn', () {
    final before = [
      ...range(0, 20),
      for (var i = 20; i < 32; i++) word(i, stability: 9).copyWith(lapses: 1),
      ...answer(range(40, 50), range(40, 50), known: false, days: -2),
    ];
    List<String> carried(List<CapturedWord> words) => spelled(
      StudyPlan.wordsFor(dayOf(now), preferences.path(words), now: now),
    ).take(10).toList();
    expect(carried(before), spelled(range(40, 50)));
    final after = practise(before, before.skip(20).take(12));
    expect(carried(after), spelled(range(40, 50)));
  });

  test('missed words outside every set are not planned', () async {
    final words = answer(range(0, 60), range(0, 5), known: false, days: -2);
    final collection = collectionOf(words);
    await preferences.learnSet(collection, 'batch-2');
    expect(preferences.path(words).toRelearn, hasLength(5));
    await preferences.removeSetWord(
      collection,
      'batch-1',
      words.first.identity,
    );
    expect(preferences.path(words).toRelearn, hasLength(4));
    await preferences.deleteSet(collection, 'batch-1', words);
    expect(preferences.path(words).toRelearn, isEmpty);
  });

  test('misses in another set join tomorrow and leave today as it was', () {
    final before = range(0, 60);
    final words = answer(before, range(20, 26), known: false);
    final tomorrow = now.add(const Duration(days: 1));
    List<String> on(List<CapturedWord> words, DateTime at) => spelled(
      StudyPlan.wordsFor(dayOf(at), preferences.path(words), now: at),
    );
    expect(on(words, now), on(before, now));
    expect(on(words, tomorrow), [
      ...spelled(range(20, 26)),
      ...on(before, tomorrow),
    ]);
    expect(current(words), 'Set 1');
  });

  test('the forecast treats a missed word as learned once practised', () {
    final missed = answer([word(0)], [word(0)], known: false).single;
    expect(missed.toRelearn, isTrue);
    final later = ReviewScheduler.expected(
      ReviewScheduler.expected(missed, now.add(const Duration(days: 1))),
      now.add(const Duration(days: 2)),
    );
    expect(later.toRelearn, isFalse);
  });

  for (final algorithm in ReviewAlgorithm.values) {
    test('more practice on the same day keeps the plan '
        '(${algorithm.label})', () {
      List<List<String>> plan(List<CapturedWord> words) => [
        for (var day = 0; day < 60; day++)
          spelled(
            StudyPlan.wordsFor(
              dayOf(now.add(Duration(days: day))),
              preferences.path(words),
              now: now,
            ),
          ),
      ];
      var words = [
        for (final word in range(0, 45)) word.scheduledBy(algorithm),
      ];
      words = answer(words, range(0, 16), known: true);
      words = answer(words, range(16, 20), known: false);
      final planned = plan(words);
      expect(planned.skip(1).any((day) => day.isNotEmpty), isTrue);

      for (final known in [true, false, true]) {
        words = answer(words, range(0, 20), known: known);
        expect(plan(words), planned);
      }
      words = answer(words, range(0, 20), known: true, days: 1);
      expect(plan(words), isNot(planned));
    });
  }
}
