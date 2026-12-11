import 'package:material_ui/material_ui.dart';

import '../../services/typing_session.dart';

class TypingSubmitButton extends StatelessWidget {
  const TypingSubmitButton({
    super.key,
    required this.session,
    required this.input,
    required this.onSubmit,
  });
  final TypingSession session;
  final TextEditingController input;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<TextEditingValue>(
        valueListenable: input,
        builder: (context, input, _) => FilledButton(
          onPressed: session.saving ? null : onSubmit,
          child: Text(_label(input.text.trim())),
        ),
      );

  String _label(String typed) {
    if (session.saving) return 'Saving…';
    return switch (session.correct) {
      null => typed.isEmpty ? "I don't know" : 'Check',
      true => 'Next',
      false => session.requireCorrection ? 'Confirm correction' : 'Continue',
    };
  }
}
