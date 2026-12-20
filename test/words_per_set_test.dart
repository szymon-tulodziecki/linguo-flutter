import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/words_per_set.dart';
import 'package:linguo/services/study_preferences.dart';

void main() {
  Map<String, dynamic> sized(List<Object?> sizes) => {
    'collections': {
      for (final (index, size) in sizes.indexed)
        'book$index|en|pl': {'size': size},
    },
  };

  test('settings without a global size take the most used one', () {
    expect(wordsPerSetIn({}), 20);
    expect(wordsPerSetIn(sized([10])), 10);
    expect(wordsPerSetIn(sized([30, 10, 30])), 30);
    expect(wordsPerSetIn(sized([50, 5])), 5);
    expect(wordsPerSetIn(sized([7, 'x', null])), 20);
  });

  test('the global size wins and invalid ones are ignored', () {
    expect(
      wordsPerSetIn({
        ...sized([10]),
        'wordsPerSet': 50,
      }),
      50,
    );
    expect(
      wordsPerSetIn({
        ...sized([10]),
        'wordsPerSet': 7,
      }),
      10,
    );
  });

  test('restored collections use the global size', () {
    final preferences = StudyPreferences()..restore(sized([10, 10, 50]));
    addTearDown(preferences.dispose);
    expect(preferences.wordsPerSet, 10);
    expect(preferences.collection('book2|en|pl').size, 10);
  });
}
