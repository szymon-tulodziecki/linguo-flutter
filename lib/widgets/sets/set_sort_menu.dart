import 'package:material_ui/material_ui.dart';

import '../../data/word_collection.dart';
import '../app_popup_menu.dart';

class SetSortMenu extends StatelessWidget {
  const SetSortMenu({super.key, required this.sort, required this.onChanged});

  final SetSort sort;
  final ValueChanged<SetSort> onChanged;

  @override
  Widget build(BuildContext context) => AppPopupMenu(
    tooltip: 'Sort collections',
    heading: 'SORT BY',
    icon: Icons.sort,
    actions: [
      for (final (choice, label) in const [
        (SetSort.recent, 'Recently added'),
        (SetSort.title, 'Book title · A–Z'),
        (SetSort.due, 'Most words due'),
      ])
        AppMenuAction(
          icon: choice == sort ? Icons.check : Icons.sort,
          label: label,
          onPressed: () => onChanged(choice),
        ),
    ],
  );
}
