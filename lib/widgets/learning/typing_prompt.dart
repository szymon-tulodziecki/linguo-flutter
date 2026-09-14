import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/captured_word.dart';
import '../../services/language_settings.dart';
import '../../theme/app_theme.dart';
import '../../theme/eink_theme.dart';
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
  Widget build(BuildContext context) {
    final paper = isEink(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LanguagePair(source: word.targetLanguage, target: word.sourceLanguage),
        SizedBox(height: paper ? 14 : 28),
        Text(
          word.translation!.trim(),
          style: TextStyle(
            fontFamily: bookFont,
            fontSize: paper ? 28 : 38,
            height: 1.2,
          ),
        ),
        SizedBox(height: paper ? 18 : 32),
        if (correct != null) ...[
          TypingFeedback(
            correct: correct!,
            answer: word.word,
            attempt: lastAttempt,
            copying: copying,
          ),
          SizedBox(height: paper ? 12 : 20),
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
            fontSize: paper ? 18 : 22,
            color: paper || correct != false
                ? null
                : Theme.of(context).colorScheme.error,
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
            filled: !paper,
            fillColor: paper ? null : Colors.white,
            focusedBorder: correct == false
                ? OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: paper
                          ? Colors.black
                          : Theme.of(context).colorScheme.error,
                      width: 2,
                    ),
                  )
                : null,
            border: const OutlineInputBorder(),
            suffixIcon: correct == null
                ? null
                : Icon(
                    correct! ? Icons.check_circle_outline : Icons.replay,
                    color: paper
                        ? Colors.black
                        : (correct!
                              ? teal
                              : Theme.of(context).colorScheme.error),
                  ),
          ),
        ),
        SizedBox(height: paper ? 10 : 16),
        if (correct == null)
          Text(
            'Just the word. No hints, no sentences.',
            style: TextStyle(color: slate, fontSize: paper ? 12 : null),
          ),
      ],
    );
  }
}
