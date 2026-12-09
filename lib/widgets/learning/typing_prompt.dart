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
    this.onEdit,
  });
  final CapturedWord word;
  final TextEditingController input;
  final FocusNode focus;
  final bool? correct;
  final bool busy;
  final VoidCallback onSubmit;
  final ValueChanged<String>? onEdit;
  final String lastAttempt;
  final bool copying, correctionError;

  @override
  Widget build(BuildContext context) {
    final paper = isEink(context);
    final compact = paper || MediaQuery.viewInsetsOf(context).bottom > 0;
    final accent = paper
        ? Colors.black
        : correct == false
        ? Theme.of(context).colorScheme.error
        : coral;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LanguagePair(
          source: word.targetLanguage,
          target: word.sourceLanguage,
          alignment: WrapAlignment.center,
        ),
        SizedBox(height: compact ? 8 : 16),
        Text(
          word.translation!.trim(),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: bookFont,
            fontSize: compact ? 28 : 38,
            height: 1.2,
          ),
        ),
        SizedBox(height: compact ? 12 : 22),
        DecoratedBox(
          decoration: BoxDecoration(
            color: paper ? Colors.white : glassFill,
            border: Border.all(
              color: paper || correct == false ? accent : rule,
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: EdgeInsets.all(compact ? 14 : 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (correct != null)
                  TypingFeedback(
                    correct: correct!,
                    answer: word.word,
                    attempt: lastAttempt,
                    copying: copying,
                  ),
                if (copying) const Divider(height: 20),
                Offstage(
                  key: const ValueKey('typing-answer'),
                  offstage: correct != null && !copying,
                  child: TextField(
                    controller: input,
                    focusNode: focus,
                    autofocus: true,
                    inputFormatters: [
                      if ((correct != null && !copying) || busy)
                        TextInputFormatter.withFunction(
                          (oldValue, _) => oldValue,
                        ),
                    ],
                    autocorrect: false,
                    enableSuggestions: false,
                    textInputAction: TextInputAction.done,
                    onEditingComplete: () {},
                    onSubmitted: (_) => onSubmit(),
                    onChanged: onEdit,
                    cursorColor: paperInk(context, coral),
                    style: TextStyle(
                      fontFamily: bookFont,
                      fontSize: paper ? 20 : 24,
                      color: paperInk(context, ink),
                    ),
                    decoration: InputDecoration(
                      labelText: copying
                          ? 'Retype the correct word'
                          : 'Write in ${languageLabel(word.sourceLanguage)}',
                      floatingLabelBehavior: FloatingLabelBehavior.always,
                      floatingLabelStyle: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: paperInk(context, coral),
                      ),
                      errorText: correctionError
                          ? 'Copy the spelling shown above.'
                          : null,
                      errorMaxLines: 2,
                      filled: false,
                      contentPadding: const EdgeInsets.symmetric(vertical: 8),
                      enabledBorder: UnderlineInputBorder(
                        borderSide: BorderSide(color: paperInk(context, rule)),
                      ),
                      focusedBorder: UnderlineInputBorder(
                        borderSide: BorderSide(
                          color: paperInk(context, coral),
                          width: 2,
                        ),
                      ),
                      errorBorder: UnderlineInputBorder(
                        borderSide: BorderSide(color: accent),
                      ),
                      focusedErrorBorder: UnderlineInputBorder(
                        borderSide: BorderSide(color: accent, width: 2),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
