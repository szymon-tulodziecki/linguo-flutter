part of 'home_dashboard.dart';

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
      for (final (icon, label, onTap) in [
        ('study/eink/typing', 'Typing', onTyping),
        ('study/eink/flashcards', 'Flashcards', onFlashcards),
        ('nav/sets_eink', 'Sets', onSets),
      ])
        Expanded(
          child: OutlinedButton(
            onPressed: onTap,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 48),
              padding: const EdgeInsets.symmetric(horizontal: 6),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                spacing: 8,
                children: [
                  SvgPicture.asset(
                    'assets/icons/$icon.svg',
                    width: 24,
                    height: 24,
                  ),
                  Text(label),
                ],
              ),
            ),
          ),
        ),
    ],
  );
}
