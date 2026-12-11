import 'package:material_ui/material_ui.dart';

import '../../data/captured_word.dart';
import '../../theme/app_theme.dart';
import '../../theme/eink_theme.dart';
import 'set_word_row.dart';

class SetWordTable extends StatelessWidget {
  const SetWordTable({super.key, required this.words, required this.row});

  final List<CapturedWord> words;
  final Widget Function(CapturedWord word) row;

  @override
  Widget build(BuildContext context) {
    final label = TextStyle(
      fontFamily: 'IBMPlexMono',
      fontSize: 10,
      fontWeight: FontWeight.w700,
      letterSpacing: 1.5,
      color: paperInk(context, coral),
    );
    return Material(
      color: isEink(context) ? Colors.white : glassFill,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: paperInk(context, rule)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: SetWordColumns(
              source: Text(
                'WORD · ${words.first.sourceLanguage.toUpperCase()}',
                style: label,
              ),
              translation: Text(
                'TRANSLATION · ${words.first.targetLanguage.toUpperCase()}',
                style: label,
              ),
            ),
          ),
          for (final word in words) row(word),
        ],
      ),
    );
  }
}
