import 'package:flutter/material.dart';

import '../../data/captured_word.dart';
import '../../theme/app_theme.dart';
import '../../screens/study_launcher.dart';
import '../playful.dart';
import '../word_editor.dart';

class BatchCard extends StatefulWidget {
  const BatchCard({
    super.key,
    required this.index,
    required this.words,
    this.title,
    this.size = 20,
    this.initialMode = StudyMode.typing,
    this.onDuplicate,
    this.onRemoveCopy,
  });
  final int index;
  final List<CapturedWord> words;
  final String? title;
  final int size;
  final StudyMode initialMode;
  final VoidCallback? onDuplicate;
  final VoidCallback? onRemoveCopy;
  @override
  State<BatchCard> createState() => BatchCardState();
}

class BatchCardState extends State<BatchCard> {
  late StudyMode _mode = widget.initialMode;
  bool _dueOnly = false;
  @override
  Widget build(BuildContext context) {
    final ready = widget.words
        .where(
          (w) =>
              w.hasTranslation &&
              (_mode == StudyMode.flashcards || !_dueOnly || w.isDue),
        )
        .toList();
    final missing = widget.words.where((w) => !w.hasTranslation).length;
    final quizReady = ready.map((w) => w.translation).toSet().length >= 2;
    return Glass(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.title ?? 'Set ${widget.index + 1}',
                  style: const TextStyle(fontFamily: bookFont, fontSize: 24),
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Set options',
                onSelected: (value) => value == 'copy'
                    ? widget.onDuplicate?.call()
                    : widget.onRemoveCopy?.call(),
                itemBuilder: (_) => [
                  if (widget.onDuplicate != null)
                    const PopupMenuItem(
                      value: 'copy',
                      child: Text('Duplicate set'),
                    ),
                  if (widget.onRemoveCopy != null)
                    const PopupMenuItem(
                      value: 'remove',
                      child: Text('Remove copy'),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${widget.words.length} / ${widget.size} words · ${widget.words.where((w) => w.isDue && w.hasTranslation).length} due',
            style: const TextStyle(color: slate),
          ),
          const SizedBox(height: 16),
          DropdownButton<StudyMode>(
            value: _mode,
            isExpanded: true,
            items: const [
              DropdownMenuItem(
                value: StudyMode.typing,
                child: Text('Typing · recommended'),
              ),
              DropdownMenuItem(
                value: StudyMode.flashcards,
                child: Text('Flashcards'),
              ),
              DropdownMenuItem(
                value: StudyMode.quiz,
                child: Text('Quick quiz'),
              ),
            ],
            onChanged: (mode) => setState(() => _mode = mode!),
          ),
          if (_mode != StudyMode.flashcards)
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Only words due'),
              value: _dueOnly,
              onChanged: (value) => setState(() => _dueOnly = value),
            ),
          if (missing > 0)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                '$missing words need a translation. Tap them below to add one.',
                style: const TextStyle(color: slate),
              ),
            ),
          if (_mode == StudyMode.quiz && !quizReady)
            const Text('Quiz needs two different translations.'),
          ChunkyButton(
            label: 'Learn this set',
            icon: Icons.play_arrow_rounded,
            onPressed: ready.isEmpty || (_mode == StudyMode.quiz && !quizReady)
                ? null
                : () => launchStudy(
                    context,
                    ready,
                    _mode,
                    title: widget.title ?? 'Set ${widget.index + 1}',
                  ),
          ),
          const SizedBox(height: 12),
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: const Text('Words in this set'),
            children: [
              for (final word in widget.words)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(word.word),
                  subtitle: Text(word.translation ?? 'Add translation'),
                  trailing: const Icon(Icons.edit_outlined, size: 18),
                  onTap: () => editWord(context, word),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
