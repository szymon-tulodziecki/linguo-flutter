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
) => showDialog<Set<String>>(
  context: context,
  builder: (context) =>
      _MergeDialog(sets: sets, base: base, currentIds: currentIds),
);

class _MergeDialog extends StatefulWidget {
  const _MergeDialog({
    required this.sets,
    required this.base,
    required this.currentIds,
  });

  final List<SetCopy> sets;
  final String base;
  final Set<String> currentIds;

  @override
  State<_MergeDialog> createState() => _MergeDialogState();
}

class _MergeDialogState extends State<_MergeDialog> {
  late final Set<String> _selected = {widget.base};

  int get _uniqueWords => {
    for (final set in widget.sets)
      if (_selected.contains(set.id))
        ...set.words.where(widget.currentIds.contains),
  }.length;

  void _toggle(String id, bool? on) => setState(() {
    if (on == true) {
      _selected.add(id);
    } else {
      _selected.remove(id);
    }
  });

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Merge sets'),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final set in widget.sets)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(set.title),
              value: _selected.contains(set.id),
              onChanged: set.id == widget.base
                  ? null
                  : (on) => _toggle(set.id, on),
            ),
          Text('$_uniqueWords unique words'),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: _selected.length > 1
            ? () => Navigator.pop(context, _selected)
            : null,
        child: const Text('Merge'),
      ),
    ],
  );
}
