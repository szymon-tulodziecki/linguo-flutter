import 'package:material_ui/material_ui.dart';

import '../../data/captured_word.dart';
import '../../services/language_settings.dart';

typedef LanguageChange = ({String target, bool newSet});

Future<LanguageChange?> chooseSetLanguage(
  BuildContext context,
  CapturedWord source,
) {
  var target = source.targetLanguage;
  return showDialog<LanguageChange>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, refresh) {
        final changed = target != source.targetLanguage;
        void choose(bool newSet) =>
            Navigator.pop(context, (target: target, newSet: newSet));
        return AlertDialog(
          title: const Text('Change language'),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              Text(
                '${languageLabel(source.sourceLanguage)} → '
                '${languageLabel(source.targetLanguage)}',
              ),
              DropdownButtonFormField<String>(
                initialValue: target,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Translate into'),
                items: [
                  for (final entry in languages.entries)
                    if (entry.key != source.sourceLanguage)
                      DropdownMenuItem(
                        value: entry.key,
                        child: Text(entry.value),
                      ),
                ],
                onChanged: (language) {
                  if (language != null) refresh(() => target = language);
                },
              ),
              if (changed) ...[
                Text(
                  'Create a new set keeps this one and gives the words '
                  '${languageLabel(target)} translations with their own '
                  'review history. Convert changes this set.',
                ),
                FilledButton(
                  onPressed: () => choose(true),
                  child: Text('Create a new set in ${languageLabel(target)}'),
                ),
                OutlinedButton(
                  onPressed: () => choose(false),
                  child: Text('Convert this set to ${languageLabel(target)}'),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ],
        );
      },
    ),
  );
}
