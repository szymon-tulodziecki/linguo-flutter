import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../../theme/eink_theme.dart';

class SessionMessage extends StatelessWidget {
  const SessionMessage({
    super.key,
    required this.title,
    required this.message,
    this.icon = Icons.auto_stories_outlined,
  });
  final String title;
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 56, color: paperInk(context, coral)),
          const SizedBox(height: 24),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontFamily: bookFont, fontSize: 30),
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: paperInk(context, slate), height: 1.5),
          ),
        ],
      ),
    ),
  );
}
