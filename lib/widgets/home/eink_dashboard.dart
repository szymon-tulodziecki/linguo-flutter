import 'package:flutter/material.dart';

import '../../data/library_book.dart';
import '../../theme/app_artwork.dart';
import '../../theme/app_theme.dart';
import '../playful.dart';
import 'activity_calendar.dart';
import 'dashboard_cards.dart';

/// A native black-and-white dashboard designed for low-refresh displays.
class EinkDashboard extends StatelessWidget {
  const EinkDashboard({
    super.key,
    required this.header,
    required this.book,
    required this.loading,
    required this.onRead,
    required this.onLibrary,
    required this.onLearn,
    required this.onTyping,
    required this.onSets,
    required this.activity,
  });

  final Widget header;
  final LibraryBook? book;
  final bool loading;
  final VoidCallback onRead, onLibrary, onLearn, onTyping, onSets;
  final List<ActivityDay> activity;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final largeText = MediaQuery.textScalerOf(context).scale(14) > 16;
      final roomyPage = constraints.maxHeight >= 620 && !largeText;
      final sectionGap = roomyPage ? 18.0 : 10.0;
      final content = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header,
          const SizedBox(height: 10),
          const Text(
            'A little reading. A wider world.',
            style: TextStyle(fontFamily: bookFont, fontSize: 23, height: 1.25),
          ),
          const SizedBox(height: 12),
          if (loading)
            const Text('Loading your books…')
          else if (book == null)
            SizedBox(
              height: roomyPage
                  ? (constraints.maxHeight * .22).clamp(140.0, 180.0)
                  : null,
              child: StartCard(onAdd: onLibrary),
            )
          else ...[
            if (roomyPage)
              SizedBox(
                height: 200,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(flex: 2, child: _EinkArtworkPanel()),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 3,
                      child: ContinueCard(book: book!, onOpen: onRead),
                    ),
                  ],
                ),
              )
            else ...[
              if (!largeText) ...[
                const SizedBox(height: 96, child: _EinkArtworkPanel()),
                const SizedBox(height: 10),
              ],
              ContinueCard(book: book!, onOpen: onRead),
            ],
          ],
          SizedBox(height: sectionGap),
          ActivityCalendar(days: activity, compact: true),
          SizedBox(height: sectionGap),
          _EinkPracticeStrip(
            compact: largeText,
            onTyping: onTyping,
            onLearn: onLearn,
            onSets: onSets,
          ),
        ],
      );
      // Keep controls accessible on landscape phones / enlarged system type.
      final minimum =
          440.0 * MediaQuery.textScalerOf(context).scale(14).clamp(14, 28) / 14;
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
        child: constraints.maxHeight < minimum
            ? SingleChildScrollView(
                child: SizedBox(height: minimum, child: content),
              )
            : content,
      );
    },
  );
}

class _EinkArtworkPanel extends StatelessWidget {
  const _EinkArtworkPanel();

  @override
  Widget build(BuildContext context) => Glass(
    padding: EdgeInsets.zero,
    child: Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          appArtwork(context, 'assets/illustrations/home-reading-nook.png'),
          fit: BoxFit.contain,
          alignment: Alignment.bottomCenter,
          semanticLabel: 'A quiet reading chair beside an open book',
        ),
        const Positioned(
          left: 10,
          top: 8,
          child: Text(
            'READING ROOM',
            style: TextStyle(
              fontFamily: 'IBMPlexMono',
              fontSize: 8,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
            ),
          ),
        ),
      ],
    ),
  );
}

class _EinkPracticeStrip extends StatelessWidget {
  const _EinkPracticeStrip({
    required this.compact,
    required this.onTyping,
    required this.onLearn,
    required this.onSets,
  });

  final bool compact;
  final VoidCallback onTyping, onLearn, onSets;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (!compact) ...[
        const Row(
          children: [
            Text(
              'Quick practice',
              style: TextStyle(
                fontFamily: bookFont,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(width: 10),
            Expanded(child: Divider()),
            SizedBox(width: 10),
            Text(
              'WORDS TO KEEP',
              style: TextStyle(
                fontFamily: 'IBMPlexMono',
                fontSize: 8,
                fontWeight: FontWeight.w700,
                letterSpacing: .8,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
      ],
      SizedBox(
        height: compact ? 58 : 78,
        child: Row(
          children: [
            Expanded(
              child: _EinkPracticeCard(
                kind: _EinkPracticeKind.typing,
                label: 'Type',
                filled: true,
                onPressed: onTyping,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _EinkPracticeCard(
                kind: _EinkPracticeKind.cards,
                label: 'Cards',
                onPressed: onLearn,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _EinkPracticeCard(
                kind: _EinkPracticeKind.sets,
                label: 'Sets',
                onPressed: onSets,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

enum _EinkPracticeKind { typing, cards, sets }

class _EinkPracticeCard extends StatelessWidget {
  const _EinkPracticeCard({
    required this.kind,
    required this.label,
    required this.onPressed,
    this.filled = false,
  });

  final _EinkPracticeKind kind;
  final String label;
  final VoidCallback onPressed;
  final bool filled;

  @override
  Widget build(BuildContext context) => Material(
    color: filled ? Colors.black : Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(10),
      side: const BorderSide(color: Colors.black, width: 1.5),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onPressed,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
        child: Row(
          children: [
            _EinkGlyph(kind: kind, inverted: filled),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: filled ? Colors.white : Colors.black,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _EinkGlyph extends StatelessWidget {
  const _EinkGlyph({required this.kind, required this.inverted});

  final _EinkPracticeKind kind;
  final bool inverted;

  @override
  Widget build(BuildContext context) {
    final foreground = inverted ? Colors.white : Colors.black;
    return SizedBox(
      width: 36,
      height: 36,
      child: switch (kind) {
        _EinkPracticeKind.typing => Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border.all(color: foreground, width: 1.5),
            borderRadius: BorderRadius.circular(5),
          ),
          child: Text(
            'Aa_',
            style: TextStyle(
              color: foreground,
              fontFamily: 'IBMPlexMono',
              fontSize: 9,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        _EinkPracticeKind.cards => Stack(
          children: [
            _EinkLetterCard(letter: 'B', left: 9, top: 1),
            _EinkLetterCard(letter: 'A', left: 1, top: 9),
          ],
        ),
        _EinkPracticeKind.sets => Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _EinkSpine(height: 25, filled: false),
            SizedBox(width: 2),
            _EinkSpine(height: 33, filled: true),
            SizedBox(width: 2),
            _EinkSpine(height: 28, filled: false),
          ],
        ),
      },
    );
  }
}

class _EinkLetterCard extends StatelessWidget {
  const _EinkLetterCard({
    required this.letter,
    required this.left,
    required this.top,
  });

  final String letter;
  final double left, top;

  @override
  Widget build(BuildContext context) => Positioned(
    left: left,
    top: top,
    child: Container(
      width: 26,
      height: 26,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.black, width: 1.5),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        letter,
        style: const TextStyle(
          fontFamily: bookFont,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
      ),
    ),
  );
}

class _EinkSpine extends StatelessWidget {
  const _EinkSpine({required this.height, required this.filled});

  final double height;
  final bool filled;

  @override
  Widget build(BuildContext context) => Container(
    width: 8,
    height: height,
    decoration: BoxDecoration(
      color: filled ? Colors.black : Colors.white,
      border: Border.all(color: Colors.black, width: 1.5),
      borderRadius: const BorderRadius.vertical(top: Radius.circular(2)),
    ),
  );
}
