import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

class CollectionWelcome extends StatelessWidget {
  const CollectionWelcome({
    super.key,
    required this.title,
    required this.onOpenLibrary,
  });
  final String title;
  final VoidCallback onOpenLibrary;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(28),
    decoration: BoxDecoration(
      color: glassFill,
      border: Border.all(color: rule),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontFamily: bookFont, fontSize: 25)),
        const SizedBox(height: 10),
        const Text(
          'Start with a story. Your vocabulary will follow.',
          style: TextStyle(color: slate),
        ),
        const SizedBox(height: 28),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final step in [
              (
                Icons.auto_stories_outlined,
                'Read a book',
                'Import an EPUB you want to explore.',
              ),
              (
                Icons.bookmark_add_outlined,
                'Keep a word',
                'Save unfamiliar words in the reader.',
              ),
              (
                Icons.school_outlined,
                'Make it yours',
                'Revisit them in your book’s collection.',
              ),
            ])
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(step.$1, color: coral, size: 26),
                      const SizedBox(height: 12),
                      Text(
                        step.$2,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        step.$3,
                        style: const TextStyle(
                          color: slate,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 28),
        FilledButton.icon(
          onPressed: onOpenLibrary,
          icon: const Icon(Icons.arrow_forward, size: 20),
          label: const Text('Open library'),
        ),
      ],
    ),
  );
}
