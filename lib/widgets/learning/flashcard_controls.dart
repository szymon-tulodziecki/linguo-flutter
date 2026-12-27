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
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          tooltip: 'Previous card',
          onPressed: onPrevious,
          icon: const Icon(Icons.arrow_back),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: FilledButton(
            onPressed: onFlip,
            child: const Text('Flip card'),
          ),
        ),
        const SizedBox(width: 12),
        IconButton(
          tooltip: last ? 'Finish' : 'Next card',
          onPressed: onNext,
          icon: Icon(last ? Icons.flag_outlined : Icons.arrow_forward),
        ),
      ],
    ),
  );
}
