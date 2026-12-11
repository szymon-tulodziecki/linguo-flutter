import 'package:material_ui/material_ui.dart';

import '../data/captured_word.dart';
import 'language_pair.dart';
import '../theme/app_theme.dart';
import '../utils/word_text.dart';
import '../app/study_scope.dart';
import '../services/study.dart';

Future<void> editWord(BuildContext context, CapturedWord word) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _WordEditor(word: word),
    );

class _WordEditor extends StatefulWidget {
  const _WordEditor({required this.word});
  final CapturedWord word;
  @override
  State<_WordEditor> createState() => _WordEditorState();
}

class _WordEditorState extends State<_WordEditor> {
  late final Study _study = StudyScope.of(context);
  late final _text = TextEditingController(text: widget.word.translation);
  CapturedWord? _suggested;
  bool _busy = false;
  String? _error;
  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        24,
        24,
        24,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            widget.word.word,
            style: const TextStyle(fontFamily: bookFont, fontSize: 30),
          ),
          const SizedBox(height: 8),
          LanguagePair(
            source: widget.word.sourceLanguage,
            target: widget.word.targetLanguage,
          ),
          const SizedBox(height: 16),
          if (widget.word.sentence.isNotEmpty)
            Text(widget.word.sentence, style: const TextStyle(height: 1.5)),
          const SizedBox(height: 20),
          TextField(
            controller: _text,
            enabled: !_busy,
            decoration: const InputDecoration(labelText: 'Translation'),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(_error!),
            ),
          TextButton.icon(
            onPressed: _busy
                ? null
                : () async {
                    setState(() {
                      _busy = true;
                      _error = null;
                    });
                    try {
                      final value = await _study.translations.suggest(
                        widget.word,
                      );
                      if (mounted) {
                        _suggested = value;
                        _text.text = value.translation!;
                      }
                    } on FormatException catch (error) {
                      if (mounted) setState(() => _error = error.message);
                    } catch (_) {
                      if (mounted) {
                        setState(
                          () => _error = 'Translation unavailable. Try later or enter it yourself.',
                        );
                      }
                    } finally {
                      if (mounted) setState(() => _busy = false);
                    }
                  },
            icon: const Icon(Icons.translate),
            label: Text(_busy ? 'Please wait…' : 'Translate automatically'),
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: _busy
                ? null
                : () async {
                    if (_text.text.trim().isEmpty) {
                      setState(() => _error = 'Enter a translation.');
                      return;
                    }
                    setState(() => _busy = true);
                    try {
                      final suggested = _suggested;
                      if (suggested != null &&
                          suggested.translation ==
                              WordText.normalize(_text.text)) {
                        await _study.words.saveSuggestion(suggested);
                      } else {
                        await _study.words.setTranslation(
                          widget.word,
                          _text.text,
                        );
                      }
                      if (context.mounted) Navigator.pop(context);
                    } catch (_) {
                      if (mounted) {
                        setState(() {
                          _busy = false;
                          _error = 'Could not save. Try again.';
                        });
                      }
                    }
                  },
            child: const Text('Save translation'),
          ),
        ],
      ),
    ),
  );
}
