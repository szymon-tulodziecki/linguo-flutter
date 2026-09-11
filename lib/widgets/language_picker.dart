import 'package:flutter/material.dart';

import '../services/language_settings.dart';
import '../theme/app_theme.dart';

Future<void> showLanguagePicker(BuildContext context, {String? bookId}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _LanguagePicker(bookId: bookId),
    );

class _LanguagePicker extends StatefulWidget {
  const _LanguagePicker({this.bookId});
  final String? bookId;
  @override
  State<_LanguagePicker> createState() => _LanguagePickerState();
}

class _LanguagePickerState extends State<_LanguagePicker> {
  late String _from = LanguageSettings.selectionFor(widget.bookId);
  String _to = LanguageSettings.target;
  bool _busy = false;
  String? _error;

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
          const Text(
            'Your languages',
            style: TextStyle(fontFamily: bookFont, fontSize: 26),
          ),
          const SizedBox(height: 12),
          const Text(
            'Choose the language you read and the language you understand.',
            style: TextStyle(color: slate),
          ),
          const SizedBox(height: 24),
          DropdownButtonFormField<String>(
            initialValue: _from,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Reading in'),
            items: [
              const DropdownMenuItem(
                value: 'auto',
                child: Text('From EPUB · English if unknown'),
              ),
              for (final l in languages.entries)
                DropdownMenuItem(value: l.key, child: Text(l.value)),
            ],
            onChanged: _busy ? null : (value) => setState(() => _from = value!),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _to,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Translate into'),
            items: [
              for (final l in languages.entries)
                DropdownMenuItem(value: l.key, child: Text(l.value)),
            ],
            onChanged: _busy ? null : (value) => setState(() => _to = value!),
          ),
          const SizedBox(height: 16),
          const Text(
            'Applies to new words. Existing sets keep their language pair. '
            'Automatic translations use MyMemory and require internet; only the selected word is sent.',
            style: TextStyle(fontSize: 12, height: 1.5, color: slate),
          ),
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
                    if (_from == _to) {
                      setState(
                        () => _error = 'Choose two different languages.',
                      );
                      return;
                    }
                    setState(() {
                      _busy = true;
                      _error = null;
                    });
                    try {
                      await LanguageSettings.save(
                        from: _from,
                        to: _to,
                        bookId: widget.bookId,
                      );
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
            child: Text(_busy ? 'Saving…' : 'Save languages'),
          ),
        ],
      ),
    ),
  );
}

class LanguageButton extends StatelessWidget {
  const LanguageButton({super.key, this.bookId});
  final String? bookId;
  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: LanguageSettings.revision,
    builder: (context, _, _) => TextButton(
      onPressed: () => showLanguagePicker(context, bookId: bookId),
      child: Semantics(
        label: 'Translate into ${languageLabel(LanguageSettings.target)}',
        child: Text(LanguageSettings.target.toUpperCase()),
      ),
    ),
  );
}
