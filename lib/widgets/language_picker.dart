import 'package:material_ui/material_ui.dart';

import '../services/language_settings.dart';
import '../theme/app_theme.dart';
import '../app/study_scope.dart';
import '../services/study.dart';

const sameAsNative =
    'This is your native language. Choose the language the book is written '
    'in, or change your native language in Settings.';

const nativeLanguageHelp =
    'New words are translated into this language. To practise a set in '
    'another language, use Change language in the set options.';

Future<void> showLanguagePicker(
  BuildContext context, {
  String? bookId,
  String? bookLanguage,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  builder: (_) => _LanguagePicker(bookId: bookId, bookLanguage: bookLanguage),
);

class _LanguagePicker extends StatefulWidget {
  const _LanguagePicker({this.bookId, this.bookLanguage});
  final String? bookId;
  final String? bookLanguage;
  @override
  State<_LanguagePicker> createState() => _LanguagePickerState();
}

class _LanguagePickerState extends State<_LanguagePicker> {
  late final Study _study = StudyScope.of(context);
  late String _from = _study.preferences.selectionFor(widget.bookId);
  late String _to = _study.preferences.targetLanguage;
  bool _busy = false;
  String? _error;
  bool get _book => widget.bookId != null;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        24,
        28,
        24,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _book ? 'Book language' : 'Native language',
            style: const TextStyle(fontFamily: bookFont, fontSize: 26),
          ),
          const SizedBox(height: 24),
          if (_book)
            DropdownButtonFormField<String>(
              initialValue: _from,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: 'Reading in',
                helperText: _from == 'auto'
                    ? widget.bookLanguage == null
                          ? 'No EPUB language found. English is assumed; change it above if needed.'
                          : 'From this EPUB: ${languageLabel(LanguageSettings.resolveSource(_from, widget.bookLanguage))}'
                    : null,
                helperMaxLines: 3,
              ),
              items: [
                const DropdownMenuItem(
                  value: 'auto',
                  child: Text('From EPUB · English if unknown'),
                ),
                for (final l in languages.entries)
                  DropdownMenuItem(value: l.key, child: Text(l.value)),
              ],
              onChanged: _busy
                  ? null
                  : (value) => setState(() => _from = value!),
            )
          else
            DropdownButtonFormField<String>(
              initialValue: _to,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Translate new words into',
                helperText: nativeLanguageHelp,
                helperMaxLines: 4,
              ),
              items: [
                for (final l in languages.entries)
                  DropdownMenuItem(value: l.key, child: Text(l.value)),
              ],
              onChanged: _busy ? null : (value) => setState(() => _to = value!),
            ),
          const SizedBox(height: 16),
          if (_error != null)
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _busy
                ? null
                : () async {
                    final refusal = _book
                        ? LanguageSettings.refusal(
                            _from,
                            _to,
                            bookLanguage: widget.bookLanguage,
                          )
                        : null;
                    if (refusal != null) {
                      setState(
                        () => _error = refusal == sameLanguages
                            ? sameAsNative
                            : refusal,
                      );
                      return;
                    }
                    setState(() {
                      _busy = true;
                      _error = null;
                    });
                    try {
                      await (_book
                          ? _study.preferences.setLanguages(
                              from: _from,
                              to: _to,
                              bookId: widget.bookId,
                              bookLanguage: widget.bookLanguage,
                            )
                          : _study.preferences.setNativeLanguage(_to));
                      if (context.mounted) Navigator.pop(context);
                    } catch (_) {
                      if (mounted) {
                        setState(() {
                          _busy = false;
                          _error = 'Could not save. Please try again.';
                        });
                      }
                    }
                  },
            child: Text(_busy ? 'Saving…' : 'Save'),
          ),
        ],
      ),
    ),
  );
}
