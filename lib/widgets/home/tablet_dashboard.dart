import 'package:flutter/material.dart';

import '../../data/library_book.dart';
import '../../theme/app_theme.dart';
import 'activity_calendar.dart';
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
    required this.activity,
  });

  final Widget header;
  final bool loading;
  final LibraryBook? book;
  final VoidCallback onRead, onLibrary, onLearn, onTyping, onSets;
  final Future<void> Function() onRefresh;
  final List<ActivityDay> activity;

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: onRefresh,
    child: ListView(
      padding: const EdgeInsets.fromLTRB(28, 20, 28, 34),
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        header,
        const SizedBox(height: 24),
        LayoutBuilder(
          builder: (context, constraints) {
            final reading = loading
                ? const _LoadingReadingCard()
                : FeaturedReadingCard(
                    book: book,
                    onRead: onRead,
                    onLibrary: onLibrary,
                  );
            if (constraints.maxWidth < 650) {
              return Column(
                children: [
                  const _EditorialReadingCard(),
                  const SizedBox(height: 16),
                  reading,
                ],
              );
            }
            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Expanded(child: _EditorialReadingCard()),
                  const SizedBox(width: 18),
                  Expanded(child: reading),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 28),
        const Text(
          'Learn your way',
          style: TextStyle(fontFamily: bookFont, fontSize: 24),
        ),
        const SizedBox(height: 5),
        const Text(
          'Choose a short session. Your review schedule stays shared.',
          style: TextStyle(color: slate, height: 1.4),
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            final cards = [
              _PracticeLink(
                number: '01',
                title: 'Type it out',
                subtitle: 'Recall the word without a hint.',
                color: coral,
                onTap: onTyping,
              ),
              _PracticeLink(
                number: '02',
                title: 'Flashcards',
                subtitle: 'Browse both sides at your pace.',
                color: teal,
                onTap: onLearn,
              ),
              _PracticeLink(
                number: '03',
                title: 'Your collections',
                subtitle: 'Return to words from each book.',
                color: const Color(0xFF9C7448),
                onTap: onSets,
              ),
            ];
            if (constraints.maxWidth < 620) {
              return Column(
                children: [
                  for (var i = 0; i < cards.length; i++) ...[
                    if (i > 0) const SizedBox(height: 10),
                    cards[i],
                  ],
                ],
              );
            }
            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < cards.length; i++) ...[
                    if (i > 0) const SizedBox(width: 12),
                    Expanded(child: cards[i]),
                  ],
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 24),
        ActivityCalendar(days: activity),
      ],
    ),
  );
}

class _EditorialReadingCard extends StatelessWidget {
  const _EditorialReadingCard();

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xFFF1EDE4),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(22),
      side: const BorderSide(color: rule),
    ),
    clipBehavior: Clip.antiAlias,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(22, 20, 22, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'THE READING ROOM',
                style: TextStyle(
                  fontFamily: 'IBMPlexMono',
                  fontSize: 9,
                  letterSpacing: 1.8,
                  color: slate,
                ),
              ),
              SizedBox(height: 10),
              Text(
                'A quiet place\nfor another world.',
                style: TextStyle(
                  fontFamily: bookFont,
                  fontSize: 27,
                  height: 1.15,
                  letterSpacing: -.5,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'Read a little. Keep what matters.',
                style: TextStyle(color: slate, height: 1.4),
              ),
            ],
          ),
        ),
        AspectRatio(
          aspectRatio: 16 / 8.4,
          child: Image.asset(
            'assets/illustrations/home-reading-nook.png',
            fit: BoxFit.cover,
            alignment: Alignment.centerRight,
            semanticLabel: 'A quiet reading chair beside an open book',
          ),
        ),
      ],
    ),
  );
}

class _LoadingReadingCard extends StatelessWidget {
  const _LoadingReadingCard();

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 300),
    decoration: BoxDecoration(
      color: coral,
      borderRadius: BorderRadius.circular(22),
    ),
    alignment: Alignment.center,
    child: const CircularProgressIndicator(color: cream),
  );
}

class _PracticeLink extends StatelessWidget {
  const _PracticeLink({
    required this.number,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  final String number, title, subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: glassFill,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: const BorderSide(color: rule),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(17),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: .10),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    number,
                    style: TextStyle(
                      fontFamily: 'IBMPlexMono',
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: color,
                    ),
                  ),
                ),
                const Spacer(),
                Icon(Icons.arrow_forward_rounded, color: color, size: 18),
              ],
            ),
            const SizedBox(height: 18),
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
