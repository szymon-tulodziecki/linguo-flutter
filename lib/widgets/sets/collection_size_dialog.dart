import 'package:material_ui/material_ui.dart';

import '../../data/collection_options.dart';
import '../../data/word_collection.dart';
import '../../services/study_preferences.dart';
import '../../app/study_scope.dart';

Future<void> chooseCollectionSize(
  BuildContext context,
  WordCollection collection,
) async {
  final current = StudyScope.of(context).preferences
      .collection(collection.id)
      .size;
  final size = await showDialog<int>(
    context: context,
    builder: (context) => SimpleDialog(
      title: const Text('Words per set'),
      children: [
        for (final size in CollectionOptions.sizes)
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, size),
            child: Row(
              children: [
                Expanded(child: Text('$size words')),
                if (size == current) const Icon(Icons.check),
              ],
            ),
          ),
      ],
    ),
  );
  if (size == null || size == current || !context.mounted) return;
  try {
    await StudyScope.of(context).preferences.setSize(collection, size);
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save set size. Try again.')),
      );
    }
  }
}
