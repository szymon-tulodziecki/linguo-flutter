import 'package:flutter/material.dart';

import '../../data/library_book.dart';
import '../../theme/app_artwork.dart';
import '../../theme/app_theme.dart';
import '../../theme/eink_theme.dart';
import '../../theme/surface_layout.dart';
import 'activity_calendar.dart';
import 'featured_reading_card.dart';

part 'tablet_dashboard_cards.dart';
part 'tablet_dashboard_artwork.dart';

class TabletDashboard extends StatelessWidget {
  const TabletDashboard({
    super.key,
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

  final bool loading;
  final LibraryBook? book;
  final VoidCallback onRead, onLibrary, onLearn, onTyping, onSets;
  final Future<void> Function() onRefresh;
  final List<ActivityDay> activity;

  @override
  Widget build(BuildContext context) {
    final eink = isEink(context);
    final dashboard = ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 34),
      physics: eink
          ? const ClampingScrollPhysics()
          : const AlwaysScrollableScrollPhysics(),
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final stacked = constraints.maxWidth < 650;
            final reading = loading
                ? _LoadingReadingCard(minHeight: stacked ? 220 : 300)
                : FeaturedReadingCard(
                    book: book,
                    onRead: onRead,
                    onLibrary: onLibrary,
                    minHeight: stacked ? 0 : 300,
                  );
            if (stacked) {
              return Column(
                children: [
                  _EditorialReadingCard(
                    artworkBeside: constraints.maxWidth >= 480,
                  ),
                  const SizedBox(height: 14),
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
        SizedBox(height: eink ? 16 : 24),
        ActivityCalendar(days: activity),
        SizedBox(height: eink ? 16 : 24),
        Text(
          'From the page to memory',
          style: TextStyle(
            fontFamily: bookFont,
            fontSize: tabletTextSize(context, 24),
          ),
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            final enlargedText =
                MediaQuery.textScalerOf(context).scale(14) > 16;
            final cards = [
              _PracticeLink(
                kind: _PracticeKind.typing,
                title: 'Type it out',
                color: coral,
                onTap: onTyping,
                featured: true,
              ),
              _PracticeLink(
                kind: _PracticeKind.flashcards,
                title: 'Flashcards',
                color: teal,
                onTap: onLearn,
              ),
              _PracticeLink(
                kind: _PracticeKind.collections,
                title: 'Your collections',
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
            final actionHeight = enlargedText ? 280.0 : 210.0;
            final secondaryHeight = (actionHeight - 12) / 2;
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 6,
                  child: SizedBox(height: actionHeight, child: cards[0]),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 5,
                  child: Column(
                    children: [
                      SizedBox(height: secondaryHeight, child: cards[1]),
                      const SizedBox(height: 12),
                      SizedBox(height: secondaryHeight, child: cards[2]),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
    return eink
        ? dashboard
        : RefreshIndicator(onRefresh: onRefresh, child: dashboard);
  }
}
