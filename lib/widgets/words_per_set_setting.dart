import 'package:material_ui/material_ui.dart';

import '../app/study_scope.dart';
import '../data/collection_options.dart';
import '../services/study_preferences.dart';
import 'save_setting.dart';

class WordsPerSetSetting extends StatelessWidget {
  const WordsPerSetSetting({super.key, required this.preferences});

  final StudyPreferences preferences;

  Future<void> _choose(BuildContext context) async {
    final current = preferences.wordsPerSet;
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
    final words = StudyScope.of(context).account.words;
    await saveSetting(context, () => preferences.setWordsPerSet(size, words));
  }

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: const Icon(Icons.view_list_outlined),
    title: const Text('Words per set'),
    subtitle: Text(
      '${preferences.wordsPerSet}, in every book. A practice day is as large '
      'as one set.',
    ),
    onTap: () => _choose(context),
  );
}
