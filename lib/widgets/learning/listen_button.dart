import 'package:material_ui/material_ui.dart';

import '../../data/captured_word.dart';
import '../../services/language_settings.dart';
import '../../services/word_speaker.dart';
import '../../theme/app_theme.dart';
import '../../theme/eink_theme.dart';

class ListenButton extends StatelessWidget {
  const ListenButton({super.key, required this.word});

  final CapturedWord word;

  Future<void> _listen(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final spoken = await WordSpeaker.instance.speak(
      word.word,
      word.sourceLanguage,
    );
    if (spoken || !messenger.mounted) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'No ${languageLabel(word.sourceLanguage)} voice on this device. '
            'Add one in the Android text-to-speech settings.',
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) => WordSpeaker.supported
      ? IconButton(
          tooltip: 'Listen',
          onPressed: () => _listen(context),
          color: paperInk(context, ink),
          icon: const Icon(Icons.volume_up_outlined),
        )
      : const SizedBox.shrink();
}
