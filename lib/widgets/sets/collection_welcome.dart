import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../../theme/eink_theme.dart';

class CollectionWelcome extends StatelessWidget {
  const CollectionWelcome({
    super.key,
    required this.title,
    required this.onOpenLibrary,
    this.message = 'Open a book and save a word.',
  });
  final String title;
  final String message;
  final VoidCallback? onOpenLibrary;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(28),
    decoration: BoxDecoration(
      color: isEink(context) ? Colors.white : glassFill,
      border: Border.all(color: paperInk(context, rule)),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontFamily: bookFont,
            fontSize: 25,
            color: paperInk(context, ink),
          ),
        ),
        const SizedBox(height: 10),
        Text(message, style: TextStyle(color: paperInk(context, slate))),
        if (onOpenLibrary != null) ...[
          const SizedBox(height: 28),
          FilledButton(
            onPressed: onOpenLibrary,
            child: const Text('Open library'),
          ),
        ],
      ],
    ),
  );
}
