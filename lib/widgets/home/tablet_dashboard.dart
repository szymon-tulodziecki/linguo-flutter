import 'package:flutter/material.dart';

import '../../data/library_book.dart';
import '../../theme/app_artwork.dart';
import '../../theme/app_theme.dart';
import '../../theme/eink_theme.dart';
import '../../theme/surface_layout.dart';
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
  Widget build(BuildContext context) {
    final eink = isEink(context);
    final dashboard = ListView(
      padding: const EdgeInsets.fromLTRB(28, 20, 28, 34),
      physics: eink
          ? const ClampingScrollPhysics()
          : const AlwaysScrollableScrollPhysics(),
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
        ActivityCalendar(days: activity),
        const SizedBox(height: 28),
        Text(
          'From the page to memory',
          style: TextStyle(
            fontFamily: bookFont,
            fontSize: tabletTextSize(context, 24),
          ),
        ),
        const SizedBox(height: 5),
        Text(
          'Fast actions for the words you want to keep.',
          style: TextStyle(
            color: paperInk(context, slate),
            height: 1.4,
            fontSize: tabletTextSize(context, 14),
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
                subtitle: 'Recall the word without a hint.',
                color: coral,
                onTap: onTyping,
                featured: true,
              ),
              _PracticeLink(
                kind: _PracticeKind.flashcards,
                title: 'Flashcards',
                subtitle: 'Browse both sides at your pace.',
                color: teal,
                onTap: onLearn,
              ),
              _PracticeLink(
                kind: _PracticeKind.collections,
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

class _EditorialReadingCard extends StatelessWidget {
  const _EditorialReadingCard();

  @override
  Widget build(BuildContext context) {
    final eink = isEink(context);
    return Material(
      color: eink ? Colors.white : const Color(0xFFF1EDE4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: eink ? Colors.black : rule),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(22, 20, 22, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'THE READING ROOM',
                  style: TextStyle(
                    fontFamily: 'IBMPlexMono',
                    fontSize: tabletTextSize(context, 9),
                    letterSpacing: 1.8,
                    color: paperInk(context, slate),
                  ),
                ),
                SizedBox(height: 10),
                Text(
                  'A quiet place\nfor another world.',
                  style: TextStyle(
                    fontFamily: bookFont,
                    fontSize: tabletTextSize(context, 27),
                    height: 1.15,
                    letterSpacing: -.5,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Read a little. Keep what matters.',
                  style: TextStyle(
                    color: paperInk(context, slate),
                    height: 1.4,
                    fontSize: tabletTextSize(context, 14),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: AspectRatio(
                aspectRatio: 3 / 2,
                child: Image.asset(
                  appArtwork(
                    context,
                    'assets/illustrations/home-reading-nook.png',
                  ),
                  fit: BoxFit.contain,
                  alignment: Alignment.bottomCenter,
                  semanticLabel: 'A quiet reading chair beside an open book',
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadingReadingCard extends StatelessWidget {
  const _LoadingReadingCard();

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 300),
    decoration: BoxDecoration(
      color: isEink(context) ? Colors.white : coral,
      borderRadius: BorderRadius.circular(22),
      border: isEink(context) ? Border.all(color: Colors.black) : null,
    ),
    alignment: Alignment.center,
    child: CircularProgressIndicator(
      color: isEink(context) ? Colors.black : Colors.white,
    ),
  );
}

enum _PracticeKind { typing, flashcards, collections }

class _PracticeLink extends StatelessWidget {
  const _PracticeLink({
    required this.kind,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
    this.featured = false,
  });

  final _PracticeKind kind;
  final String title, subtitle;
  final Color color;
  final VoidCallback onTap;
  final bool featured;

  @override
  Widget build(BuildContext context) {
    final eink = isEink(context);
    final actionColor = eink ? Colors.black : color;
    return Material(
      color: eink
          ? Colors.white
          : featured
          ? const Color(0xFFE7EDE4)
          : glassFill,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: eink ? Colors.black : rule),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(featured ? 22 : 15),
          child: Row(
            children: [
              SizedBox(
                width: featured ? 88 : 60,
                child: Center(
                  child: MediaQuery(
                    data: MediaQuery.of(context)
                        .copyWith(textScaler: TextScaler.noScaling),
                    child: _ActionArtwork(
                      kind: kind,
                      color: actionColor,
                      large: featured,
                    ),
                  ),
                ),
              ),
              SizedBox(width: featured ? 20 : 13),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: featured ? bookFont : null,
                        fontSize: tabletTextSize(context, featured ? 22 : 15),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: featured ? 8 : 3),
                    Text(
                      subtitle,
                      maxLines: featured ? 3 : 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: paperInk(context, slate),
                        fontSize: tabletTextSize(context, 11),
                        height: 1.35,
                      ),
                    ),
                    if (featured) ...[
                      const SizedBox(height: 18),
                      Text(
                        'START PRACTICE  →',
                        style: TextStyle(
                          fontFamily: 'IBMPlexMono',
                          fontSize: tabletTextSize(context, 9),
                          fontWeight: FontWeight.w700,
                          letterSpacing: .8,
                          color: actionColor,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (!featured)
                Text(
                  '→',
                  style: TextStyle(
                    color: actionColor,
                    fontSize: tabletTextSize(context, 18),
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionArtwork extends StatelessWidget {
  const _ActionArtwork({
    required this.kind,
    required this.color,
    required this.large,
  });

  final _PracticeKind kind;
  final Color color;
  final bool large;

  @override
  Widget build(BuildContext context) => switch (kind) {
    _PracticeKind.typing => _TypingArtwork(color: color, large: large),
    _PracticeKind.flashcards => _CardsArtwork(color: color),
    _PracticeKind.collections => _BooksArtwork(color: color),
  };
}

class _TypingArtwork extends StatelessWidget {
  const _TypingArtwork({required this.color, required this.large});

  final Color color;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final eink = isEink(context);
    return Container(
      width: large ? 82 : 58,
      height: large ? 64 : 46,
      padding: EdgeInsets.all(large ? 9 : 6),
      decoration: BoxDecoration(
        color: eink ? Colors.white : cream,
        border: Border.all(color: color, width: 2),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'word_',
            style: TextStyle(
              fontFamily: 'IBMPlexMono',
              color: color,
              fontSize: large ? 12 : 8,
              fontWeight: FontWeight.w700,
            ),
          ),
          const Spacer(),
          Row(
            children: List.generate(
              5,
              (index) => Expanded(
                child: Container(
                  height: large ? 7 : 5,
                  margin: const EdgeInsets.symmetric(horizontal: 1),
                  decoration: BoxDecoration(
                    color: eink
                        ? index == 2
                              ? Colors.black
                              : Colors.white
                        : color.withValues(alpha: index == 2 ? .3 : .13),
                    border: eink ? Border.all(color: Colors.black) : null,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CardsArtwork extends StatelessWidget {
  const _CardsArtwork({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 52,
    height: 48,
    child: Stack(
      children: [
        Positioned(
          left: 10,
          top: 2,
          child: _LetterCard(
            letter: 'B',
            color: isEink(context)
                ? Colors.black
                : color.withValues(alpha: .55),
          ),
        ),
        Positioned(
          left: 2,
          top: 10,
          child: _LetterCard(letter: 'A', color: color),
        ),
      ],
    ),
  );
}

class _LetterCard extends StatelessWidget {
  const _LetterCard({required this.letter, required this.color});

  final String letter;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 38,
    height: 34,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: isEink(context) ? Colors.white : cream,
      border: Border.all(color: color, width: 2),
      borderRadius: BorderRadius.circular(6),
    ),
    child: Text(
      letter,
      style: TextStyle(
        fontFamily: bookFont,
        fontSize: 17,
        fontWeight: FontWeight.w700,
        color: color,
      ),
    ),
  );
}

class _BooksArtwork extends StatelessWidget {
  const _BooksArtwork({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 52,
    height: 46,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _BookSpine(height: 35, color: color),
        const SizedBox(width: 3),
        _BookSpine(height: 43, color: coral),
        const SizedBox(width: 3),
        _BookSpine(height: 30, color: teal),
      ],
    ),
  );
}

class _BookSpine extends StatelessWidget {
  const _BookSpine({required this.height, required this.color});

  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 11,
    height: height,
    decoration: BoxDecoration(
      color: isEink(context)
          ? height == 43
                ? Colors.black
                : Colors.white
          : color.withValues(alpha: .15),
      border: Border.all(
        color: isEink(context) ? Colors.black : color,
        width: 1.5,
      ),
      borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
    ),
  );
}
