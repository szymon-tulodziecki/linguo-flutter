import 'package:flutter/material.dart';

import '../../data/library_book.dart';
import '../../theme/app_artwork.dart';
import '../../theme/app_theme.dart';
import '../playful.dart';
import 'activity_calendar.dart';
import 'dashboard_cards.dart';

/// One quiet landing page: artwork yields space before reading actions do.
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
            if (!largeText) ...[
              SizedBox(
                height: (constraints.maxHeight * .16).clamp(96.0, 130.0),
                child: Glass(
                  padding: EdgeInsets.zero,
                  child: Image.asset(
                    appArtwork(
                      context,
                      'assets/illustrations/home-reading-nook.png',
                    ),
                    fit: BoxFit.contain,
                    alignment: Alignment.centerRight,
                    semanticLabel: 'A quiet reading chair beside an open book',
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
            ContinueCard(book: book!, onOpen: onRead),
          ],
          SizedBox(height: sectionGap),
          ActivityCalendar(days: activity, compact: true),
          SizedBox(height: sectionGap),
          Row(
            children: [
              Expanded(
                child: _EinkAction(
                  mark: 'Aa',
                  label: 'Type',
                  onPressed: onTyping,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _EinkAction(
                  mark: 'A/B',
                  label: 'Cards',
                  onPressed: onLearn,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _EinkAction(
                  mark: '|||',
                  label: 'Sets',
                  onPressed: onSets,
                ),
              ),
            ],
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

class _EinkAction extends StatelessWidget {
  const _EinkAction({
    required this.mark,
    required this.label,
    required this.onPressed,
  });

  final String mark;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: onPressed,
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          mark,
          style: const TextStyle(
            fontFamily: 'IBMPlexMono',
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(width: 7),
        Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
      ],
    ),
  );
}
