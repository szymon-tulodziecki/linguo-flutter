import 'package:material_ui/material_ui.dart';

class FlashcardControls extends StatelessWidget {
  const FlashcardControls({
    super.key,
    required this.flipped,
    required this.last,
    required this.onFlip,
    required this.onGrade,
    this.onPrevious,
    this.onNext,
  });

  final bool flipped;
  final bool last;
  final VoidCallback onFlip;
  final ValueChanged<bool> onGrade;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Visibility(
        visible: flipped,
        maintainSize: true,
        maintainAnimation: true,
        maintainState: true,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 0),
          child: Row(
            spacing: 12,
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => onGrade(false),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
                  child: const Text("Didn't know"),
                ),
              ),
              Expanded(
                child: FilledButton(
                  onPressed: () => onGrade(true),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
                  child: const Text('Knew it'),
                ),
              ),
            ],
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              tooltip: 'Previous card',
              onPressed: onPrevious,
              icon: const Icon(Icons.arrow_back),
            ),
            const SizedBox(width: 16),
            Flexible(
              child: OutlinedButton.icon(
                onPressed: onFlip,
                icon: const Icon(Icons.flip_to_front),
                label: const Text('Flip card'),
              ),
            ),
            const SizedBox(width: 16),
            IconButton(
              tooltip: last ? 'Finish' : 'Next card',
              onPressed: onNext,
              icon: Icon(last ? Icons.flag_outlined : Icons.arrow_forward),
            ),
          ],
        ),
      ),
    ],
  );
}
