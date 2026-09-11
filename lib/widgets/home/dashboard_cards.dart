import 'package:flutter/material.dart';

import '../../data/library_book.dart';
import '../../theme/app_theme.dart';
import '../../screens/library_screen.dart';
import '../playful.dart';

class Eyebrow extends StatelessWidget {
  const Eyebrow(this.text, {super.key, this.color = slate});
  final String text;
  final Color color;
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      fontFamily: 'IBMPlexMono',
      fontSize: 10,
      letterSpacing: 1.8,
      color: color,
    ),
  );
}

class StartCard extends StatelessWidget {
  const StartCard({super.key, required this.onAdd});
  final VoidCallback onAdd;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(26),
    decoration: BoxDecoration(
      color: ink,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.menu_book_outlined, color: sun, size: 32),
        const SizedBox(height: 22),
        const Text(
          'Your next chapter\nstarts here.',
          style: TextStyle(
            fontFamily: bookFont,
            fontSize: 26,
            height: 1.3,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Bring an EPUB you love. Tap unfamiliar words\nas you read, then revisit them in your own time.',
          style: TextStyle(color: Color(0xFFD0DCD2), height: 1.6, fontSize: 14),
        ),
        const SizedBox(height: 24),
        ChunkyButton(
          label: 'Add EPUB',
          icon: Icons.add,
          color: cream,
          expand: false,
          onPressed: onAdd,
        ),
      ],
    ),
  );
}

class ContinueCard extends StatelessWidget {
  const ContinueCard({super.key, required this.book, required this.onOpen});
  final LibraryBook book;
  final VoidCallback onOpen;
  @override
  Widget build(BuildContext context) => Glass(
    padding: const EdgeInsets.all(22),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Eyebrow('CONTINUE READING', color: coral),
        const SizedBox(height: 20),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BookCover(book: book, width: 80, height: 120),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    book.title,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: bookFont,
                      fontSize: 21,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    book.author,
                    style: const TextStyle(color: slate, fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '${book.percentRead}% read · Chapter ${book.lastChapter + 1}',
                    style: const TextStyle(color: slate, fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        LinearProgressIndicator(
          value: (book.percentRead / 100).clamp(0.0, 1.0),
          minHeight: 3,
          borderRadius: BorderRadius.circular(3),
        ),
        const SizedBox(height: 20),
        ChunkyButton(
          label: 'Resume',
          icon: Icons.arrow_forward_rounded,
          onPressed: onOpen,
        ),
      ],
    ),
  );
}

class PracticeCard extends StatelessWidget {
  const PracticeCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Glass(
    onTap: onTap,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: teal, size: 26),
        const SizedBox(height: 22),
        Text(
          title,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          style: const TextStyle(fontSize: 13, color: slate, height: 1.5),
        ),
        const SizedBox(height: 22),
        Row(
          children: [
            Flexible(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  color: coral,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 6),
            const Icon(Icons.arrow_forward_rounded, size: 15, color: coral),
          ],
        ),
      ],
    ),
  );
}
