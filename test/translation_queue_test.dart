import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/context_card.dart';
import 'package:linguo/services/context_translation.dart';
import 'package:linguo/services/study.dart';
import 'package:linguo/services/study_account.dart';
import 'package:linguo/services/translation_queue.dart';
import 'package:linguo/services/translated_study_set.dart' show Translate;
import 'package:linguo/services/translation_service.dart';

final at = DateTime(2026, 12, 10, 12);

CapturedWord word(String spelling, {String target = 'pl'}) => CapturedWord(
  word: spelling,
  sentence: 'Here the $spelling is used well.',
  targetLanguage: target,
  addedAt: at,
  due: at,
);

ContextCard card(String translation, {String? example}) => ContextCard(
  translation: translation,
  lemma: 'lemma',
  partOfSpeech: 'noun',
  useSentence: example == null,
  example: example,
);

Map<String, ContextCard> answer(List<CapturedWord> batch) => {
  for (final word in batch) word.captureKey: card('kontekst ${word.word}'),
};

Future<void> save(Iterable<CapturedWord> words) =>
    study.account.edit((store, _) async {
      for (final word in words) {
        await store.add(word);
      }
    });

late Study study;

String spelling(int index) => 'word${String.fromCharCode(97 + index)}';

void main() {
  late List<List<CapturedWord>> batches;
  late List<String> alone;
  late DateTime now;

  Future<String> translateAlone(String word, String _, String _) async {
    alone.add(word);
    return 'samo $word';
  }

  TranslationQueue queue({
    FutureOr<Map<String, ContextCard>> Function(List<CapturedWord>) reply =
        answer,
    Translate? translateWord,
  }) => TranslationQueue(
    study.words,
    inContext: (batch) async {
      batches.add(batch);
      return reply(batch);
    },
    translateWord: translateWord ?? translateAlone,
    now: () => now,
  );

  setUp(() {
    study = Study(StudyAccount.inMemory());
    batches = [];
    alone = [];
    now = at;
  });

  test('sends at most ten words of one language pair at a time', () async {
    await save([
      for (var i = 0; i < 12; i++) word(spelling(i)),
      word('other', target: 'de'),
    ]);
    await queue().flush();
    expect(batches.map((batch) => batch.length), [10, 2, 1]);
    expect(alone, isEmpty);
    final saved = study.account.words.first;
    expect(saved.translationSource, TranslationSource.context);
    expect(saved.studySentence, saved.sentence);
    expect(saved.lemma, 'lemma');
  });

  test('captures wait for a full batch', () async {
    final waiting = queue();
    await save([for (var i = 0; i < 9; i++) word(spelling(i))]);
    await waiting.flushFullBatches();
    expect(batches, isEmpty);
    await save([word('last')]);
    await waiting.flushFullBatches();
    expect(batches.single, hasLength(10));
  });

  test('a used quota falls back to words until it resets', () async {
    await save([word('queen')]);
    var exhausted = true;
    final limited = queue(
      reply: (batch) => exhausted
          ? throw ContextQuotaUsed(at.add(const Duration(hours: 5)))
          : answer(batch),
    );
    await limited.flush();
    expect(study.account.words.single.translation, 'samo queen');
    expect(
      study.account.words.single.translationSource,
      TranslationSource.word,
    );
    expect(study.account.words.single.studySentence, isNull);

    exhausted = false;
    await limited.flush();
    expect(batches, hasLength(1));

    now = at.add(const Duration(hours: 6));
    await limited.flush();
    expect(batches, hasLength(2));
    expect(study.account.words.single.translation, 'kontekst queen');
    expect(alone, ['queen']);
  });

  test('words the model skips are translated alone and not resent', () async {
    await save([word('queen'), word('hotel')]);
    final partial = queue(
      reply: (batch) => {
        for (final word in batch)
          if (word.word == 'hotel') word.captureKey: card('hotel'),
      },
    );
    await partial.flush();
    await partial.flush();
    expect(batches, hasLength(1));
    expect(alone, ['queen', 'hotel']);
  });

  test('a failure of both services leaves words for the next try', () async {
    await save([word('queen')]);
    var online = false;
    final offline = queue(
      reply: (batch) =>
          online ? answer(batch) : throw const SocketException('offline'),
      translateWord: (_, _, _) => throw const SocketException('offline'),
    );
    await offline.flush();
    expect(study.account.words.single.hasTranslation, isFalse);
    online = true;
    await offline.flush();
    expect(study.account.words.single.translation, 'kontekst queen');
  });

  test('words without any machine translation are asked once', () async {
    await save([word('queen')]);
    var asked = 0;
    final missing = queue(
      reply: (_) => throw const ContextUnavailable(),
      translateWord: (_, _, _) {
        asked++;
        throw const MissingTranslation('none');
      },
    );
    await missing.flush();
    await missing.flush();
    expect(asked, 1);
  });

  test('an edit or removal made meanwhile wins', () async {
    await save([word('queen'), word('river')]);
    final reply = Completer<void>();
    final slow = queue(
      reply: (batch) async {
        await reply.future;
        return answer(batch);
      },
    );
    final running = slow.flush();
    await study.words.setTranslation(word('queen'), 'królowa');
    await study.words.remove(word('river'));
    reply.complete();
    await running;
    expect(study.account.words.single.translation, 'królowa');
    expect(
      study.account.words.single.translationSource,
      TranslationSource.manual,
    );
  });

  test('an answer for a closed session is dropped', () async {
    await save([word('queen')]);
    late final TranslationQueue closing;
    closing = queue(
      reply: (batch) {
        closing.close();
        return answer(batch);
      },
    );
    await closing.flush();
    expect(study.account.words.single.hasTranslation, isFalse);
  });

  test('older translations of unknown origin stay untouched', () async {
    await save([word('queen').copyWith(translation: 'hetman')]);
    await queue().flush();
    expect(batches, isEmpty);
  });

  test('an answer never reaches a later capture of the same word', () async {
    await save([word('bank')]);
    final recaptured = CapturedWord(
      word: 'bank',
      sentence: 'She took her money to the bank.',
      addedAt: at.add(const Duration(minutes: 1)),
      due: at,
    );
    var first = true;
    final slow = queue(
      reply: (batch) async {
        if (first) {
          first = false;
          await study.words.remove(word('bank'));
          await save([recaptured]);
          return {batch.single.captureKey: card('brzeg')};
        }
        return {batch.single.captureKey: card('bank (instytucja) kasa')};
      },
    );
    await slow.flush();
    expect(batches, hasLength(2));
    expect(batches.last.single.sentence, recaptured.sentence);
    expect(study.account.words.single.translation, 'bank kasa');
  });

  test('a flush asked for during a run starts another one', () async {
    await save([word('queen')]);
    final reply = Completer<String>();
    final limited = queue(
      reply: (_) => throw const ContextUnavailable(),
      translateWord: (word, _, _) =>
          word == 'queen' ? reply.future : Future.value('samo $word'),
    );
    final running = limited.flush();
    await Future<void>.delayed(Duration.zero);
    await save([word('river')]);
    final joined = limited.flush();
    reply.complete('królowa');
    await Future.wait([running, joined]);
    expect(study.account.words.map((word) => word.translation), [
      'królowa',
      'samo river',
    ]);
  });

  test('retrying asks again for words nobody translated', () async {
    await save([word('queen')]);
    var known = false;
    final late = queue(
      reply: (batch) => known ? answer(batch) : {},
      translateWord: (_, _, _) => throw const MissingTranslation('none'),
    );
    await late.flush();
    known = true;
    await late.flush();
    expect(study.account.words.single.hasTranslation, isFalse);
    await late.retry();
    expect(study.account.words.single.hasTranslation, isTrue);
  });

  test('a batch the server cannot translate does not block the next', () async {
    await save([for (var i = 0; i < 12; i++) word(spelling(i))]);
    final broken = queue(
      reply: (batch) => batch.any((word) => word.word == spelling(0))
          ? throw const ContextFailed()
          : answer(batch),
    );
    await broken.flush();
    expect(batches.map((batch) => batch.length), [10, 2]);
    expect(
      study.account.words.last.translationSource,
      TranslationSource.context,
    );
    expect(study.account.words.first.translationSource, TranslationSource.word);
    await broken.flush();
    expect(batches, hasLength(2));
    now = now.add(const Duration(minutes: 11));
    await broken.flush();
    expect(batches, hasLength(3));
  });

  test('a word the model left out is asked for again later', () async {
    await save([word('queen')]);
    var known = false;
    final forgetful = queue(reply: (batch) => known ? answer(batch) : {});
    await forgetful.flush();
    expect(study.account.words.single.translation, 'samo queen');
    known = true;
    now = now.add(const Duration(minutes: 11));
    await forgetful.flush();
    expect(study.account.words.single.translation, 'kontekst queen');
  });

  test('junk is removed and unchanged answers are refused', () async {
    expect(TranslationService.usableTranslation('fields', 'pola nd1'), 'pola');
    expect(
      TranslationService.usableTranslation('apple', 'jabłko n453'),
      'jabłko',
    );
    expect(
      TranslationService.usableTranslation('queen', 'Królowa (szachy) [2]'),
      'królowa',
    );
    expect(
      TranslationService.usableTranslation('trademark', 'znak towarowy'),
      'znak towarowy',
    );
    for (final junk in [
      'nd1',
      'www.example.com',
      '(brak)',
      'hotel.',
      'to jest bardzo długie i błędne zdanie',
    ]) {
      expect(
        () => TranslationService.usableTranslation('hotel', junk),
        throwsA(isA<MissingTranslation>()),
        reason: junk,
      );
    }
  });

  test('a saved suggestion keeps its sentence and its origin', () async {
    await save([word('queen'), word('river')]);
    final inContext = await queue().suggest(word('queen'));
    await study.words.saveSuggestion(inContext);
    final fallback = await queue(reply: (_) => throw const ContextUnavailable())
        .suggest(word('river'));
    await study.words.saveSuggestion(fallback);
    final [queen, river] = study.account.words;
    expect(queen.translationSource, TranslationSource.context);
    expect(queen.studySentence, queen.sentence);
    expect(river.translationSource, TranslationSource.word);
    expect(river.awaitsContext, isTrue);
  });

  test('a new manual meaning drops the generated example', () {
    final generated = card(
      'brzeg',
      example: 'We sat on the bank.',
    ).applyTo(word('bank'));
    expect(generated.withManualTranslation('brzeg').studySentence, isNotNull);
    expect(generated.withManualTranslation('bank').studySentence, isNull);
    final quoted = card('brzeg').applyTo(word('bank'));
    expect(quoted.withManualTranslation('skarpa').studySentence, isNotNull);
  });
}
