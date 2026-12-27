import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/library_book.dart';
import '../../theme/app_artwork.dart';
import '../../theme/app_theme.dart';
import '../../theme/card_surface.dart';
import '../../theme/compact_theme.dart';
import '../../theme/eink_theme.dart';
import '../learning/today_card.dart';
import 'featured_reading_card.dart';

part 'eink_reading_room.dart';
part 'eink_practice_artwork.dart';
part 'quick_actions.dart';

class HomeDashboard extends StatelessWidget {
  const HomeDashboard({
    super.key,
    required this.loading,
    required this.book,
    required this.onRead,
    required this.onLibrary,
    required this.onLearn,
    required this.onTyping,
    required this.onSets,
    required this.onRefresh,
    required this.calendar,
    this.today,
  });

  static const twoColumns = 700.0;

  final bool loading;
  final LibraryBook? book;
  final VoidCallback onRead, onLibrary, onLearn, onTyping, onSets;
  final Future<void> Function() onRefresh;
  final Widget calendar;
  final Widget Function(EdgeInsets padding, {required bool stacked})? today;

  @override
  Widget build(BuildContext context) {
    if (isCompactEink(context)) return _onePage();
    if (isEink(context)) return _einkPage(context);
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final margin = constraints.maxWidth < 600 ? 16.0 : 20.0;
          final width = constraints.maxWidth - 2 * margin;
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(margin, 0, margin, 24),
            children: width >= twoColumns
                ? [_columns(context, width)]
                : _stack(context, width),
          );
        },
      ),
    );
  }

  Widget _today(BuildContext context, double width, EdgeInsets padding) =>
      today?.call(padding, stacked: TodayCard.stacksAt(context, width)) ??
      const SizedBox.shrink();

  Widget _reading({
    ReadingCardLayout layout = ReadingCardLayout.stacked,
    double loadingHeight = 262,
  }) => loading
      ? _LoadingReadingCard(minHeight: loadingHeight)
      : FeaturedReadingCard(
          book: book,
          onRead: onRead,
          onLibrary: onLibrary,
          layout: layout,
        );

  List<Widget> _stack(BuildContext context, double width) => [
    _reading(
      layout: width < MediaQuery.textScalerOf(context).scale(480)
          ? ReadingCardLayout.stacked
          : ReadingCardLayout.beside,
    ),
    _today(context, width, const EdgeInsets.only(top: 16)),
    const SizedBox(height: 16),
    calendar,
  ];

  Widget _columns(BuildContext context, double width) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _reading(layout: ReadingCardLayout.filling)),
              _today(context, (width - 16) / 2, const EdgeInsets.only(top: 16)),
            ],
          ),
        ),
        Expanded(child: calendar),
      ],
    ),
  );

  Widget _onePage() => LayoutBuilder(
    builder: (context, constraints) => CustomScrollView(
      physics: const ClampingScrollPhysics(),
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _reading(loadingHeight: 80),
                _today(
                  context,
                  constraints.maxWidth - 32,
                  const EdgeInsets.only(top: 6),
                ),
                const SizedBox(height: 6),
                Expanded(child: calendar),
                const SizedBox(height: 6),
                QuickActions(
                  onTyping: onTyping,
                  onFlashcards: onLearn,
                  onSets: onSets,
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  Widget _einkPage(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.maxWidth - 40;
      return ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 34),
        physics: const ClampingScrollPhysics(),
        children: [
          _einkReading(width),
          _today(context, width, const EdgeInsets.only(top: 16)),
          const SizedBox(height: 16),
          calendar,
          const SizedBox(height: 16),
          Text('From the page to memory', style: headingStyle(context)),
          const SizedBox(height: 14),
          _practice(context, width),
        ],
      );
    },
  );

  Widget _einkReading(double width) {
    if (width < 620) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          _EditorialReadingCard(artworkBeside: width >= 360),
          _reading(loadingHeight: 220),
        ],
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 18,
        children: [
          const Expanded(child: _EditorialReadingCard()),
          Expanded(
            child: _reading(
              layout: ReadingCardLayout.filling,
              loadingHeight: 300,
            ),
          ),
        ],
      ),
    );
  }

  Widget _practice(BuildContext context, double width) {
    final cards = [
      _PracticeLink(
        kind: _PracticeKind.typing,
        title: 'Typing',
        onTap: onTyping,
        featured: true,
      ),
      _PracticeLink(
        kind: _PracticeKind.flashcards,
        title: 'Flashcards',
        onTap: onLearn,
      ),
      _PracticeLink(
        kind: _PracticeKind.collections,
        title: 'Your collections',
        onTap: onSets,
      ),
    ];
    if (width < 620) return Column(spacing: 10, children: cards);
    final enlargedText = MediaQuery.textScalerOf(context).scale(14) > 16;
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
  }
}
