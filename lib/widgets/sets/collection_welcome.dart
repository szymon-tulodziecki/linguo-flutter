import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../../theme/compact_theme.dart';
import '../../theme/eink_theme.dart';
import '../../theme/paper_surface.dart';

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
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(dense ? 18 : 28),
      decoration: isEink(context)
          ? BoxDecoration(
              color: Colors.white,
              border: Border.all(color: paperInk(context, rule)),
              borderRadius: BorderRadius.circular(20),
            )
          : paperDecoration(
              glassFill,
              RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: const BorderSide(color: rule),
              ),
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontFamily: bookFont,
              fontSize: dense ? 21 : 25,
              color: paperInk(context, ink),
            ),
          ),
          SizedBox(height: dense ? 6 : 10),
          Text(message, style: TextStyle(color: paperInk(context, slate))),
          SizedBox(height: dense ? 16 : 28),
          FilledButton(
            onPressed: onOpenLibrary,
            child: const Text('Open library'),
          ),
        ],
      ),
    );
  }
}
