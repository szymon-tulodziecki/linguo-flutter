import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../../theme/card_surface.dart';
import '../../theme/compact_theme.dart';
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
  final VoidCallback onOpenLibrary;

  @override
  Widget build(BuildContext context) {
    final dense = isCompactEink(context);
    return CardSurface(
      child: Padding(
        padding: EdgeInsets.all(dense ? 12 : 24),
        child: SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: headingStyle(context)),
              SizedBox(height: dense ? 6 : 10),
              Text(message, style: TextStyle(color: paperInk(context, slate))),
              SizedBox(height: dense ? 10 : 20),
              FilledButton(
                onPressed: onOpenLibrary,
                child: const Text('Open library'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
