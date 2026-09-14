import 'package:flutter/material.dart';

import '../../data/library_book.dart';
import '../../theme/app_artwork.dart';
import '../../theme/app_theme.dart';
import '../../theme/eink_theme.dart';
import '../../theme/compact_theme.dart';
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
  Widget build(BuildContext context) {
    final eink = isEink(context);
    final copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Your next chapter',
          style: TextStyle(
            fontFamily: bookFont,
            fontSize: roomy(context, 20.0, 27.0),
            color: eink ? Colors.black : ink,
          ),
        ),
        SizedBox(height: roomy(context, 4.0, 8.0)),
        Text(
          'Bring an EPUB you love.',
          style: TextStyle(
            fontSize: roomy(context, 13.0, 16.0),
            height: 1.4,
            color: eink ? Colors.black : slate,
          ),
        ),
        SizedBox(height: roomy(context, 12.0, 20.0)),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.icon(
            onPressed: onAdd,
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 42),
              padding: const EdgeInsets.symmetric(horizontal: 16),
            ),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Add EPUB'),
          ),
        ),
      ],
    );
    return Glass(
      padding: EdgeInsets.zero,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final padded = Padding(
            padding: EdgeInsets.all(roomy(context, 14.0, 24.0)),
            child: copy,
          );
          if (constraints.maxWidth < 320 ||
              !(eink || isCompact(context))) {
            return padded;
          }
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: padded),
                SizedBox(
                  width: (constraints.maxWidth * .34).clamp(0.0, 160.0),
                  child: Image.asset(
                    appArtwork(
                      context,
                      'assets/illustrations/reading-world.png',
                    ),
                    fit: BoxFit.cover,
                    excludeFromSemantics: true,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class ContinueCard extends StatelessWidget {
  const ContinueCard({super.key, required this.book, required this.onOpen});
  final LibraryBook book;
  final VoidCallback onOpen;
  @override
  Widget build(BuildContext context) => isEink(context) || isCompact(context)
      ? Glass(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  BookCover(book: book, width: 62, height: 93),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          book.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: bookFont,
                            fontSize: 19,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          book.author,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            color: paperInk(context, slate),
                          ),
                        ),
                        const SizedBox(height: 14),
                        LinearProgressIndicator(
                          value: (book.percentRead / 100).clamp(0.0, 1.0),
                          minHeight: 3,
                          borderRadius: BorderRadius.circular(3),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${book.percentRead}% read · Chapter ${book.lastChapter + 1}',
                          style: TextStyle(
                            fontSize: 12,
                            color: paperInk(context, slate),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: onOpen,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(double.infinity, 46),
                ),
                icon: const Icon(Icons.arrow_forward, size: 18),
                label: const Text('Resume'),
              ),
            ],
          ),
        )
      : Glass(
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
        Icon(icon, color: teal, size: roomy(context, 26.0, 34.0)),
        SizedBox(height: roomy(context, 22.0, 28.0)),
        Text(
          title,
          style: TextStyle(
            fontSize: roomy(context, 17.0, 21.0),
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          style: TextStyle(
            fontSize: roomy(context, 13.0, 15.0),
            color: slate,
            height: 1.5,
          ),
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
