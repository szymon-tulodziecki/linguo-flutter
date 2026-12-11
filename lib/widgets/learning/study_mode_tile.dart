import 'package:material_ui/material_ui.dart';

import '../../screens/study_launcher.dart';
import '../../theme/app_theme.dart';
import '../../theme/eink_theme.dart';
import '../../theme/compact_theme.dart';
import 'learning_mode_art.dart';

class StudyModeTile extends StatelessWidget {
  const StudyModeTile({
    super.key,
    required this.mode,
    required this.onTap,
    this.landscape = false,
  });
  final StudyMode mode;
  final VoidCallback onTap;
  final bool landscape;

  @override
  Widget build(BuildContext context) {
    final paper = isEink(context);
    final compact = isCompact(context);
    final art = Container(
      alignment: Alignment.center,
      height: compact
          ? (landscape ? 54 : 76)
          : paper
          ? 112
          : landscape
          ? 68
          : MediaQuery.sizeOf(context).height < 680
          ? 108
          : 156,
      width: landscape ? (paper ? 124 : 88) : double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isEink(context) ? Colors.black : rule),
        color: isEink(context)
            ? Colors.white
            : switch (mode) {
                StudyMode.typing => const Color(0xFFE3EBDF),
                StudyMode.flashcards => const Color(0xFFF2E8D5),
                StudyMode.quiz => const Color(0xFFE3EBEF),
              },
      ),
      padding: EdgeInsets.all(
        paper
            ? 5
            : landscape
            ? 12
            : 18,
      ),
      child: FittedBox(child: LearningModeArt(mode: mode)),
    );
    final copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          mode.label,
          style: TextStyle(
            fontFamily: bookFont,
            fontSize: landscape ? 22 : 25,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 4),
        Text(switch (mode) {
          StudyMode.typing => 'Type the original word from memory.',
          StudyMode.flashcards => 'Flip each card to check its meaning.',
          StudyMode.quiz => 'Choose the matching translation.',
        }, style: TextStyle(color: paperInk(context, slate), height: 1.3)),
      ],
    );
    return Semantics(
      button: true,
      child: Material(
        color: isEink(context) ? Colors.white : glassFill,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: isEink(context) ? Colors.black : rule),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.all(
              compact
                  ? 8
                  : paper
                  ? 10
                  : 16,
            ),
            child: landscape
                ? Row(
                    children: [
                      Expanded(child: copy),
                      const SizedBox(width: 12),
                      art,
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      copy,
                      Padding(
                        padding: EdgeInsets.only(top: compact ? 6 : 14),
                        child: art,
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
