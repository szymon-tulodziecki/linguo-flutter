import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/captured_word.dart';
import '../../services/language_settings.dart';
import '../../theme/app_theme.dart';
import '../language_pair.dart';
import 'typing_feedback.dart';

class TypingPrompt extends StatelessWidget {
  const TypingPrompt({
    super.key,
    required this.word,
    required this.input,
    required this.focus,
    required this.correct,
    required this.busy,
    required this.onSubmit,
    this.lastAttempt = '',
    this.copying = false,
    this.correctionError = false,
  });
  final CapturedWord word;
  final TextEditingController input;
  final FocusNode focus;
  final bool? correct;
  final bool busy;
  final VoidCallback onSubmit;
  final String lastAttempt;
  final bool copying, correctionError;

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
      if (correct != null) ...[
        TypingFeedback(
          correct: correct!,
          answer: word.word,
          attempt: lastAttempt,
          copying: copying,
        ),
        const SizedBox(height: 20),
      ],
      TextField(
        key: const ValueKey('typing-answer'),
        controller: input,
        focusNode: focus,
        autofocus: true,
        // Keep the keyboard connected while feedback is shown, so Enter can
        // advance without hiding and reopening the keyboard on every answer.
        inputFormatters: [
          if ((correct != null && !copying) || busy)
            TextInputFormatter.withFunction((oldValue, _) => oldValue),
        ],
        autocorrect: false,
        enableSuggestions: false,
        textInputAction: TextInputAction.done,
        onEditingComplete: () {},
        onSubmitted: (_) => onSubmit(),
        style: TextStyle(
          fontSize: 22,
          color: correct == false ? Theme.of(context).colorScheme.error : null,
        ),
        decoration: InputDecoration(
          labelText: copying
              ? 'Retype the correct word'
              : 'Write in ${languageLabel(word.sourceLanguage)}',
          errorText: correctionError
              ? 'Copy the spelling shown above.'
              : correct == false && !copying
              ? 'Incorrect answer'
              : null,
          filled: true,
          fillColor: correct == false
              ? Theme.of(context).colorScheme.errorContainer
                    .withValues(alpha: .25)
              : null,
          focusedBorder: correct == false
              ? OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: Theme.of(context).colorScheme.error,
                    width: 2,
                  ),
                )
              : null,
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
      if (correct == null)
        const Text(
          'Just the word. No hints, no sentences.',
          style: TextStyle(color: slate),
        ),
    ],
  );
}
