import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';

class CollectionWelcome extends StatelessWidget {
  const CollectionWelcome({
    super.key,
    required this.title,
    required this.onOpenLibrary,
  });
  final String title;
  final VoidCallback onOpenLibrary;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(28),
    decoration: BoxDecoration(
      color: glassFill,
      border: Border.all(color: rule),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontFamily: bookFont, fontSize: 25)),
        const SizedBox(height: 10),
        const Text(
          'Open a book and save a word.',
          style: TextStyle(color: slate),
        ),
        const SizedBox(height: 28),
        FilledButton.icon(
          onPressed: onOpenLibrary,
          icon: const Icon(Icons.arrow_forward, size: 20),
          label: const Text('Open library'),
        ),
      ],
    ),
  );
}
