import 'package:flutter/material.dart';

import '../../data/collection_options.dart';
import '../../data/word_collection.dart';
import '../../services/study_preferences.dart';
import '../../theme/app_theme.dart';

class CollectionSettings extends StatefulWidget {
  const CollectionSettings({super.key, required this.id, this.preferences});

  final String id;
  final StudyPreferences? preferences;
  @override
  State<CollectionSettings> createState() => _CollectionSettingsState();
}

class _CollectionSettingsState extends State<CollectionSettings> {
  StudyPreferences get _preferences => widget.preferences ?? studyPreferences;
  bool _saving = false;
  @override
  Widget build(BuildContext context) => ExpansionTile(
    tilePadding: EdgeInsets.zero,
    leading: const Icon(Icons.tune),
    title: const Text('Collection settings'),
    childrenPadding: const EdgeInsets.only(bottom: 20),
    children: [
      DropdownButtonFormField<int>(
        key: ValueKey(_preferences.collection(widget.id).size),
        initialValue: _preferences.collection(widget.id).size,
        decoration: const InputDecoration(labelText: 'Words per set'),
        items: [
          for (final size in CollectionOptions.sizes)
            DropdownMenuItem(value: size, child: Text('$size words')),
        ],
        onChanged: _saving
            ? null
            : (value) async {
                if (value == null) return;
                setState(() => _saving = true);
                try {
                  await _preferences.setSize(widget.id, value);
                } catch (_) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Could not save set size. Try again.'),
                      ),
                    );
                  }
                } finally {
                  if (mounted) setState(() => _saving = false);
                }
              },
      ),
      const SizedBox(height: 12),
      const Text(
        'Copies keep their words.',
        style: TextStyle(color: slate, height: 1.5),
      ),
    ],
  );
}

Future<void> chooseCollectionSize(
  BuildContext context,
  WordCollection collection,
) async {
  final current = studyPreferences.collection(collection.id).size;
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
    await studyPreferences.setSize(collection.id, size, collection: collection);
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save set size. Try again.')),
      );
    }
  }
}
