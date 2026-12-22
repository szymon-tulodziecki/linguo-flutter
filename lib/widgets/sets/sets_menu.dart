import 'package:material_ui/material_ui.dart';

import '../../data/word_collection.dart';
import '../app_popup_menu.dart';

class SetsMenu extends StatelessWidget {
  const SetsMenu({
    super.key,
    required this.sort,
    required this.onSort,
    required this.onWords,
    required this.onTrash,
  });

  final SetSort sort;
  final ValueChanged<SetSort> onSort;
  final VoidCallback onWords, onTrash;

  @override
  Widget build(BuildContext context) => AppPopupMenu(
    tooltip: 'Sort, words and trash',
    heading: 'SORT BY',
    icon: Icons.more_horiz,
    actions: [
      for (final (choice, label) in const [
        (SetSort.recent, 'Recently added'),
        (SetSort.title, 'Book title · A–Z'),
        (SetSort.due, 'Most words due'),
      ])
        AppMenuAction(
          icon: choice == sort ? Icons.check : Icons.sort,
          label: label,
          onPressed: () => onSort(choice),
        ),
      AppMenuAction(
        icon: Icons.translate_outlined,
        label: 'Words',
        opensScreen: true,
        onPressed: onWords,
      ),
      AppMenuAction(
        icon: Icons.delete_outline,
        label: 'Trash',
        opensScreen: true,
        onPressed: onTrash,
      ),
    ],
  );
}
