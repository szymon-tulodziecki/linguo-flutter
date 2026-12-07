import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/services/typing_session.dart';

final now = DateTime.utc(2026, 9, 11, 12);
CapturedWord word(String text, {String? translation = 'translation'}) =>
    CapturedWord(
      word: text,
      translation: translation,
      sentence: 'Unused context',
      addedAt: now,
      due: now,
    );

void main() {
  test('copying a shown correction is not a successful recall or another FSRS grade', () async {
    var writes = 0;
    final session = TypingSession(
      [word('apple'), word('pear')],
      requireCorrection: true,
      save: (_) async {
        writes++;
      },
    );
    await session.submit('pineapple');
    session.next();
    expect(session.current!.word, 'apple');
    expect(session.completed, 0);
    expect(session.copyCorrection('appl'), isFalse);
    session.next();
    expect(session.current!.word, 'apple');
    expect(session.copyCorrection('apple'), isTrue);
    session.next();
    expect(session.current!.word, 'pear');
    expect(writes, 1);
    expect(session.completed, 0);
    await session.submit('pear');
    session.next();
    expect(session.current!.word, 'apple');
    await session.submit('apple');
    session.next();
    expect(session.finished, isTrue);
    expect(writes, 3);
  });
  test(
    'unknown reveals a failed answer and repeats instead of finishing',
    () async {
      final session = TypingSession([
        word('one'),
        word('two'),
      ], save: (_) async {});
      await session.submit('', unknown: true);
      expect(session.correct, isFalse);
      expect(session.current!.lapses, 1);
      session.next();
      expect(session.current!.word, 'two');
      expect(session.completed, 0);
      await session.submit('two');
      session.next();
      expect(session.current!.word, 'one');
      expect(session.finished, isFalse);
      await session.submit('one');
      session.next();
      expect(session.finished, isTrue);
    },
  );
  test(
    'misses return after other words; every word must be answered correctly',
    () async {
      final saved = <CapturedWord>[];
      final session = TypingSession(
        [word('one'), word('two'), word('three')],
        save: (w) async => saved.add(w),
        clock: () => now,
      );
      await session.submit('won');
      session.next();
      expect(session.current!.word, 'two');
      await session.submit('two');
      session.next();
      expect(session.current!.word, 'three');
      await session.submit('three');
      session.next();
      expect(session.finished, isFalse);
      expect(session.current!.word, 'one');
      await session.submit('one');
      session.next();
      expect(session.finished, isTrue);
      expect(session.completed, 3);
      expect(session.mistakes, 1);
      expect(saved.last.lapses, 1);
      expect(saved.last.reps, 2);
      expect(saved.last.stability, isNotNull);
      expect(saved.last.due.isAfter(now), isTrue);
      final restored = CapturedWord.fromJson(saved.last.toJson());
      expect(restored.stability, saved.last.stability);
      expect(restored.difficulty, saved.last.difficulty);
      expect(restored.due, saved.last.due);
    },
  );

  test(
    'empty answers, repeated submissions and premature next do nothing',
    () async {
      final pending = Completer<void>();
      var writes = 0;
      final session = TypingSession(
        [word('one')],
        save: (_) {
          writes++;
          return pending.future;
        },
      );
      session.next();
      await session.submit('   ');
      expect(writes, 0);
      final submission = session.submit('one');
      await session.submit('one');
      session.next();
      expect(writes, 1);
      expect(session.completed, 0);
      pending.complete();
      await submission;
      await session.submit('one');
      expect(writes, 1);
      session.next();
      expect(session.finished, isTrue);
    },
  );

  test(
    'failed persistence is retryable and does not consume a word or grade',
    () async {
      var fail = true;
      final session = TypingSession(
        [word('one')],
        save: (_) async {
          if (fail) throw StateError('disk full');
        },
      );
      await expectLater(session.submit('wrong'), throwsStateError);
      expect(session.correct, isNull);
      expect(session.mistakes, 0);
      expect(session.current!.reps, 0);
      expect(session.saving, isFalse);
      session.next();
      expect(session.current!.word, 'one');
      fail = false;
      await session.submit('wrong');
      session.next();
      expect(session.current!.reps, 1);
      expect(session.mistakes, 1);
    },
  );

  test(
    'deduplicates words, excludes missing translations and preserves accents',
    () async {
      final session = TypingSession([
        word('café'),
        word('café'),
        word('missing', translation: null),
      ], save: (_) async {});
      expect(session.total, 1);
      await session.submit('cafe');
      expect(session.correct, isFalse);
      session.next();
      await session.submit(' CAFÉ ');
      expect(session.correct, isTrue);
      session.next();
      expect(session.finished, isTrue);
    },
  );

  test(
    'a typed answer matches regardless of case and surrounding punctuation',
    () async {
      final session = TypingSession([word('apple')], save: (_) async {});
      await session.submit(' Apple! ');
      expect(session.correct, isTrue);
    },
  );

  test('a translation is kept lowercase without surrounding punctuation', () {
    expect(word('dog', translation: '„Hund!”').translation, 'hund');
    expect(word('dog', translation: '...').translation, isNull);
  });
}
