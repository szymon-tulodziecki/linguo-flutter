import 'package:material_ui/material_ui.dart';

import '../app_popup_menu.dart';

class BookOptions extends StatelessWidget {
  const BookOptions({super.key, required this.title, required this.onRemove});

  final String title;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) => AppPopupMenu(
    tooltip: 'Options for $title',
    heading: 'BOOK',
    icon: Icons.more_horiz,
    framed: false,
    actions: [
      AppMenuAction(
        icon: Icons.delete_outline,
        label: 'Remove from library',
        onPressed: onRemove,
      ),
    ],
  );
}
