import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/captured_word.dart';
import '../../services/language_settings.dart';
import '../../theme/app_theme.dart';
import '../language_pair.dart';

class TypingPrompt extends StatelessWidget {
  const TypingPrompt({
    super.key,
    required this.word,
    required this.input,
    required this.focus,
    required this.correct,
    required this.busy,
    required this.onSubmit,
  });
  final CapturedWord word;
  final TextEditingController input;
  final FocusNode focus;
  final bool? correct;
  final bool busy;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      LanguagePair(source: word.targetLanguage, target: word.sourceLanguage),
      const SizedBox(height: 28),
      Text(
        word.translation!.trim(),
        style: const TextStyle(fontFamily: bookFont, fontSize: 38, height: 1.2),
      ),
      const SizedBox(height: 32),
      TextField(
        controller: input,
        focusNode: focus,
        autofocus: true,
        // Keep the keyboard connected while feedback is shown, so Enter can
        // advance without hiding and reopening the keyboard on every answer.
        inputFormatters: [
          if (correct != null || busy)
            TextInputFormatter.withFunction((oldValue, _) => oldValue),
        ],
        autocorrect: false,
        enableSuggestions: false,
        textInputAction: TextInputAction.done,
        onEditingComplete: () {},
        onSubmitted: (_) => onSubmit(),
        style: const TextStyle(fontSize: 22),
        decoration: InputDecoration(
          labelText: 'Write in ${languageLabel(word.sourceLanguage)}',
          border: const OutlineInputBorder(),
          suffixIcon: correct == null
              ? null
              : Icon(
                  correct! ? Icons.check_circle_outline : Icons.replay,
                  color: correct! ? coral : Theme.of(context).colorScheme.error,
                ),
        ),
      ),
      const SizedBox(height: 16),
      if (correct == false) ...[
        Text(
          'It was: ${word.word}',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: Theme.of(context).colorScheme.error,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'This word will return later in this session.',
          style: TextStyle(color: slate),
        ),
      ] else if (correct == true)
        const Text('Correct. One word closer.', style: TextStyle(color: coral))
      else
        const Text(
          'Just the word. No hints, no sentences.',
          style: TextStyle(color: slate),
        ),
    ],
  );
}
