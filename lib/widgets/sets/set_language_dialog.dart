import 'package:flutter/material.dart';

import '../../data/captured_word.dart';
import '../../services/language_settings.dart';

Future<String?> chooseSetLanguage(
  BuildContext context,
  CapturedWord source, {
  required bool duplicate,
}) {
  var target = source.targetLanguage;
  return showDialog<String>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, refresh) => AlertDialog(
        title: Text(duplicate ? 'Duplicate set' : 'Translation language'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Source: ${languageLabel(source.sourceLanguage)}'),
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
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: duplicate || target != source.targetLanguage
                ? () => Navigator.pop(context, target)
                : null,
            child: Text(duplicate ? 'Duplicate' : 'Translate'),
          ),
        ],
      ),
    ),
  );
}
