import 'package:material_ui/material_ui.dart';

class FlashcardControls extends StatelessWidget {
  const FlashcardControls({
    super.key,
    required this.last,
    required this.onFlip,
    this.onPrevious,
    this.onNext,
  });

  final bool last;
  final VoidCallback onFlip;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) => Padding(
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
  );
}
