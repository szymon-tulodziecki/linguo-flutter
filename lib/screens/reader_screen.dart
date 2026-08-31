import 'package:flutter/material.dart';

import '../data/placeholder_content.dart';
import '../theme/linguo_theme.dart';
import '../widgets/furniture.dart';
import '../widgets/marked_word.dart';

class ReaderScreen extends StatelessWidget {
  const ReaderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: LinguoSpace.gutter),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: LinguoSpace.sm),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back),
                iconSize: 20,
                color: LinguoColors.ink,
                tooltip: 'Wstecz',
                padding: EdgeInsets.zero,
                alignment: Alignment.centerLeft,
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              ),
              const SizedBox(height: LinguoSpace.sm),
              const Text('Moje książki', style: LinguoType.title),
              const SizedBox(height: 6),
              const Text('Nic tu jeszcze nie ma', style: LinguoType.meta),
              const Expanded(child: Center(child: _EmptyShelf())),
              const SizedBox(height: LinguoSpace.section),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyShelf extends StatelessWidget {
  const _EmptyShelf();

  @override
  Widget build(BuildContext context) {
    final example = LinguoType.passage.copyWith(fontSize: 15, height: 1.55);

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 320),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text.rich(
            TextSpan(
              children: [
                const TextSpan(text: '„…alone in a '),
                wordMarkSpan(lastCapture.word, style: example),
                const TextSpan(text: ' in the Gulf Stream.”'),
              ],
            ),
            style: example,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: LinguoSpace.section),
          const Text(
            'Półka jest pusta',
            style: LinguoType.heading,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: LinguoSpace.sm),
          Text(
            'Wgraj EPUB i zaznaczaj słowa podczas czytania. Linguo zapisze '
            'każde razem ze zdaniem, w którym je spotkałeś.',
            style: LinguoType.body.copyWith(color: LinguoColors.graphite),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: LinguoSpace.xxl),
          PrimaryAction(
            label: 'Wybierz plik EPUB',
            onPressed: () {
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  const SnackBar(
                    content: Text('Wgrywanie plików jeszcze nie działa.'),
                  ),
                );
            },
          ),
          const SizedBox(height: LinguoSpace.md),
          const Center(child: Eyebrow('Obsługiwany format: EPUB')),
        ],
      ),
    );
  }
}
