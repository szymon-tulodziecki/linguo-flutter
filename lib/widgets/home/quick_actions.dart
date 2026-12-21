part of 'tablet_dashboard.dart';

class QuickActions extends StatelessWidget {
  const QuickActions({
    super.key,
    required this.onTyping,
    required this.onFlashcards,
    required this.onSets,
  });

  final VoidCallback onTyping, onFlashcards, onSets;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 8,
    children: [
      Expanded(
        child: _QuickAction(
          label: 'Type it out',
          onTap: onTyping,
          art: const LearningModeArt(mode: StudyMode.typing),
        ),
      ),
      Expanded(
        child: _QuickAction(
          label: 'Flashcards',
          onTap: onFlashcards,
          art: const LearningModeArt(mode: StudyMode.flashcards),
        ),
      ),
      Expanded(
        child: _QuickAction(
          label: 'Sets',
          onTap: onSets,
          art: const _BooksArtwork(color: Colors.black),
        ),
      ),
    ],
  );
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.label,
    required this.onTap,
    required this.art,
  });

  final String label;
  final VoidCallback onTap;
  final Widget art;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: const BorderSide(),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(6, 7, 6, 5),
        child: Column(
          spacing: 3,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  const SizedBox(height: 32),
                  Positioned.fill(child: FittedBox(child: art)),
                ],
              ),
            ),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: bookFont,
                fontSize: tabletTextSize(context, 16),
                height: 1.2,
                color: Colors.black,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
