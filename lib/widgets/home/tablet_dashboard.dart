import 'package:flutter/material.dart';

import '../../data/library_book.dart';
import '../../theme/app_theme.dart';
import 'featured_reading_card.dart';

class TabletDashboard extends StatelessWidget {
  const TabletDashboard({
    super.key,
    required this.header,
    required this.loading,
    required this.book,
    required this.onRead,
    required this.onLibrary,
    required this.onLearn,
    required this.onTyping,
    required this.onSets,
    required this.onRefresh,
  });
  final Widget header;
  final bool loading;
  final LibraryBook? book;
  final VoidCallback onRead, onLibrary, onLearn, onTyping, onSets;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: onRefresh,
    child: ListView(
      padding: const EdgeInsets.fromLTRB(28, 20, 28, 28),
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        header,
        const SizedBox(height: 24),
        LayoutBuilder(
          builder: (context, constraints) {
            final editorial = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'THE READING ROOM',
                  style: TextStyle(
                    fontFamily: 'IBMPlexMono',
                    fontSize: 10,
                    letterSpacing: 2,
                    color: slate,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'A little reading.\nA wider world.',
                  style: TextStyle(
                    fontFamily: bookFont,
                    fontSize: 34,
                    height: 1.15,
                    letterSpacing: -.7,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Discover a story. Make its words your own.',
                  style: TextStyle(color: slate, height: 1.4),
                ),
                const SizedBox(height: 12),
                AspectRatio(
                  aspectRatio: 3 / 2,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.asset(
                      'assets/illustrations/reading-world.png',
                      fit: BoxFit.contain,
                      semanticLabel:
                          'An open book unfolds into a sunlit landscape',
                    ),
                  ),
                ),
              ],
            );
            final reading = loading
                ? const Center(child: CircularProgressIndicator())
                : FeaturedReadingCard(
                    book: book,
                    onRead: onRead,
                    onLibrary: onLibrary,
                  );
            if (constraints.maxWidth < 650) {
              return Column(
                children: [editorial, const SizedBox(height: 20), reading],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(flex: 5, child: editorial),
                const SizedBox(width: 28),
                Expanded(flex: 5, child: reading),
              ],
            );
          },
        ),
        const SizedBox(height: 24),
        const Text(
          'From the page to memory',
          style: TextStyle(fontFamily: bookFont, fontSize: 23),
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            final cards = [
              _PracticeLink(
                icon: Icons.keyboard_alt_outlined,
                title: 'Type it out',
                subtitle: 'Find the word from memory.',
                onTap: onTyping,
                accented: true,
              ),
              _PracticeLink(
                icon: Icons.style_outlined,
                title: 'Flashcards',
                subtitle: 'A quiet moment of recall.',
                onTap: onLearn,
              ),
              _PracticeLink(
                icon: Icons.collections_bookmark_outlined,
                title: 'Your collections',
                subtitle: 'A little of every book, saved.',
                onTap: onSets,
              ),
            ];
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < cards.length; i++) ...[
                  if (i > 0) const SizedBox(width: 14),
                  Expanded(child: cards[i]),
                ],
              ],
            );
          },
        ),
      ],
    ),
  );
}

class _PracticeLink extends StatelessWidget {
  const _PracticeLink({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.accented = false,
  });
  final IconData icon;
  final String title, subtitle;
  final VoidCallback onTap;
  final bool accented;

  @override
  Widget build(BuildContext context) => Material(
    color: accented ? const Color(0xFFE5EADB) : glassFill,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: const BorderSide(color: rule),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: coral, size: 25),
                const Spacer(),
                const Icon(Icons.arrow_outward, color: slate, size: 17),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 5),
            Text(
              subtitle,
              style: const TextStyle(color: slate, fontSize: 12, height: 1.4),
            ),
          ],
        ),
      ),
    ),
  );
}
