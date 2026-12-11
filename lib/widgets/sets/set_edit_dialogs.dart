import 'package:material_ui/material_ui.dart';

import '../../data/collection_options.dart';
import '../../data/captured_word.dart';
import '../../utils/word_text.dart';

Future<(String, String)?> showAddWordDialog(
  BuildContext context, {
  CapturedWord? template,
  Set<String> existing = const {},
}) {
  var word = template?.word ?? '';
  var translation = template?.translation ?? '';
  return showDialog<(String, String)>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, refresh) => AlertDialog(
        title: Text(template == null ? 'Add word' : 'Duplicate word'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                initialValue: word,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: 'Word',
                  errorText:
                      template != null &&
                          existing.contains(WordText.normalize(word))
                      ? 'Choose a word that is not already in this collection.'
                      : null,
                ),
                onChanged: (v) => refresh(() => word = v),
              ),
              TextFormField(
                initialValue: translation,
                decoration: const InputDecoration(labelText: 'Translation'),
                onChanged: (v) => refresh(() => translation = v),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed:
                (template == null ||
                        !existing.contains(WordText.normalize(word))) &&
                    WordText.normalize(word) != template?.word &&
                    WordText.isValid(word) &&
                    translation.trim().isNotEmpty
                ? () => Navigator.pop(context, (word, translation.trim()))
                : null,
            child: const Text('Save'),
          ),
        ],
      ),
    ),
  );
}

Future<Set<String>?> chooseSetsToMerge(
  BuildContext context,
  List<SetCopy> sets,
  String base,
  Set<String> currentIds,
) {
  final selected = {base};
  return showDialog<Set<String>>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, refresh) {
        final words = {
          for (final set in sets)
            if (selected.contains(set.id))
              ...set.words.where(currentIds.contains),
        };
        return AlertDialog(
          title: const Text('Merge sets'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final set in sets)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(set.title),
                    value: selected.contains(set.id),
                    onChanged: set.id == base
                        ? null
                        : (v) => refresh(() {
                            if (v == true) {
                              selected.add(set.id);
                            } else {
                              selected.remove(set.id);
                            }
                          }),
                  ),
                Text('${words.length} unique words'),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: selected.length > 1
                  ? () => Navigator.pop(context, selected)
                  : null,
              child: const Text('Merge'),
            ),
          ],
        );
      },
    ),
  );
}
