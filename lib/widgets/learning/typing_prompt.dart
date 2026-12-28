import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../data/captured_word.dart';
import '../../services/language_settings.dart';
import '../../services/word_speaker.dart';
import '../../theme/app_theme.dart';
import '../../theme/eink_theme.dart';
import '../../utils/word_text.dart';
import 'answer_verdict.dart';
import 'listen_button.dart';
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
    required this.compact,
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
  final bool compact;
  final VoidCallback onSubmit;
  final ValueChanged<String>? onEdit;
  final String lastAttempt;
  final bool copying, correctionError;

  bool get _heard =>
      (correct ?? false) &&
      WordSpeaker.supported &&
      WordText.normalize(lastAttempt) == word.word;

  bool get _locked => correct != null && !copying;

  @override
  Widget build(BuildContext context) {
    final paper = isEink(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
              color: correct == false
                  ? answerAccent(context, false)
                  : paperInk(context, rule),
            ),
            borderRadius: BorderRadius.circular(cardRadius),
          ),
          child: Padding(
            padding: compact
                ? const EdgeInsets.symmetric(horizontal: 14, vertical: 8)
                : const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            child: Row(
              children: [
                SizedBox(width: _heard ? 48 : 0),
                Expanded(child: _answerField(context, paper)),
                if (_heard) ListenButton(word: word),
              ],
            ),
          ),
        ),
        if (correct != null) ...[
          SizedBox(height: compact ? 12 : 20),
          TypingFeedback(
            correct: correct!,
            word: word,
            attempt: lastAttempt,
            copying: copying,
          ),
        ],
      ],
    );
  }

  Widget _answerField(BuildContext context, bool paper) => TextField(
    controller: input,
    focusNode: focus,
    autofocus: true,
    inputFormatters: [
      if (_locked || busy)
        TextInputFormatter.withFunction((oldValue, _) => oldValue),
    ],
    autocorrect: false,
    enableSuggestions: false,
    textInputAction: TextInputAction.done,
    onEditingComplete: () {},
    onSubmitted: (_) => onSubmit(),
    onChanged: onEdit,
    textAlign: TextAlign.center,
    cursorColor: paperInk(context, coral),
    style: TextStyle(
      fontFamily: bookFont,
      fontSize: paper ? 20 : 24,
      color: paperInk(context, ink),
    ),
    decoration: InputDecoration(
      label: Text(
        copying
            ? 'Retype the correct word'
            : 'Write in ${languageLabel(word.sourceLanguage)}',
      ),
      floatingLabelBehavior: FloatingLabelBehavior.always,
      floatingLabelAlignment: FloatingLabelAlignment.center,
      floatingLabelStyle: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: paperInk(context, coral),
      ),
      errorText: correctionError ? 'Copy the spelling shown below.' : null,
      errorMaxLines: 2,
      filled: false,
      contentPadding: const EdgeInsets.symmetric(vertical: 4),
      isDense: true,
      border: InputBorder.none,
      enabledBorder: InputBorder.none,
      focusedBorder: InputBorder.none,
      errorBorder: InputBorder.none,
      focusedErrorBorder: InputBorder.none,
    ),
  );
}
