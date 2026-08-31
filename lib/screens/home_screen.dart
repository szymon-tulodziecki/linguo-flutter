import 'package:flutter/material.dart';

import '../data/placeholder_content.dart';
import '../theme/linguo_theme.dart';
import '../utils/plural.dart';
import '../widgets/furniture.dart';
import '../widgets/marked_word.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            LinguoSpace.gutter,
            LinguoSpace.md,
            LinguoSpace.gutter,
            LinguoSpace.section,
          ),
          children: const [
            _Masthead(),
            SizedBox(height: LinguoSpace.section),
            _CurrentBook(),
            SizedBox(height: LinguoSpace.section),
            Rule(),
            SizedBox(height: LinguoSpace.xl),
            _Ledger(),
            SizedBox(height: LinguoSpace.xl),
            Rule(),
            _LibraryLink(),
          ],
        ),
      ),
    );
  }
}

class _Masthead extends StatelessWidget {
  const _Masthead();

  @override
  Widget build(BuildContext context) {
    final total = ledger.total;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        const Text('Linguo', style: LinguoType.wordmark),
        const Spacer(),
        Text(
          '$total ${plural(total, 'słowo', 'słowa', 'słów')}',
          style: LinguoType.meta,
        ),
      ],
    );
  }
}

class _CurrentBook extends StatelessWidget {
  const _CurrentBook();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Eyebrow('Czytasz'),
        const SizedBox(height: LinguoSpace.md),
        Text(currentBook.title, style: LinguoType.title),
        const SizedBox(height: 6),
        Text(
          '${currentBook.author} · ${currentBook.percentRead}%',
          style: LinguoType.meta,
        ),
        const SizedBox(height: LinguoSpace.xl),
        const _LastCapture(),
        const SizedBox(height: LinguoSpace.lg),
        PrimaryAction(
          label: 'Czytaj dalej',
          onPressed: () => _notYet(context, 'Czytnik jeszcze nie działa.'),
        ),
      ],
    );
  }
}

class _LastCapture extends StatelessWidget {
  const _LastCapture();

  @override
  Widget build(BuildContext context) {
    return Sheet(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              children: [
                TextSpan(text: '„${lastCapture.sentenceBefore}'),
                wordMarkSpan(lastCapture.word, style: LinguoType.passage),
                TextSpan(text: '${lastCapture.sentenceAfter}”'),
              ],
            ),
            style: LinguoType.passage,
          ),
          const SizedBox(height: LinguoSpace.lg),
          const Rule(),
          const SizedBox(height: LinguoSpace.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(lastCapture.word, style: LinguoType.headword),
              const SizedBox(width: LinguoSpace.sm),
              Text(
                lastCapture.partOfSpeech.toUpperCase(),
                style: LinguoType.eyebrow,
              ),
            ],
          ),
          const SizedBox(height: LinguoSpace.xs),
          Text(
            lastCapture.translation,
            style: LinguoType.body.copyWith(color: LinguoColors.graphite),
          ),
        ],
      ),
    );
  }
}

class _Ledger extends StatelessWidget {
  const _Ledger();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Eyebrow('Słownik'),
        const SizedBox(height: LinguoSpace.lg),
        _LedgerRow(count: ledger.due, label: 'do powtórki', urgent: true),
        const SizedBox(height: LinguoSpace.md),
        _LedgerRow(count: ledger.learning, label: 'w nauce'),
        const SizedBox(height: LinguoSpace.md),
        _LedgerRow(count: ledger.known, label: 'opanowane'),
      ],
    );
  }
}

class _LedgerRow extends StatelessWidget {
  const _LedgerRow({
    required this.count,
    required this.label,
    this.urgent = false,
  });

  final int count;
  final String label;

  final bool urgent;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        SizedBox(
          width: 52,
          child: Text(
            '$count',
            style: urgent
                ? LinguoType.tally.copyWith(color: LinguoColors.rubric)
                : LinguoType.tally,
          ),
        ),
        Text(label, style: LinguoType.body),
      ],
    );
  }
}

class _LibraryLink extends StatelessWidget {
  const _LibraryLink();

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => Navigator.pushNamed(context, '/reader'),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: LinguoSpace.lg),
        child: Row(
          children: const [
            Text('Moje książki', style: LinguoType.heading),
            Spacer(),
            Icon(Icons.arrow_forward, size: 18, color: LinguoColors.ink),
          ],
        ),
      ),
    );
  }
}

void _notYet(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
