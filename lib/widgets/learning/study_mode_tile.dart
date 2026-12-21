import 'package:material_ui/material_ui.dart';

import '../../data/study_mode.dart';
import '../../theme/app_theme.dart';
import '../../theme/eink_theme.dart';
import '../../theme/compact_theme.dart';
import 'learning_mode_art.dart';
import '../../theme/paper_surface.dart';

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

  double _artHeight(BuildContext context, bool compact, bool paper) {
    if (compact) return landscape ? 54 : 76;
    if (paper) return 112;
    if (landscape) return 68;
    return MediaQuery.sizeOf(context).height < 680 ? 108 : 156;
  }

  double _artPadding(bool paper) {
    if (paper) return 5;
    return landscape ? 12 : 18;
  }

  double _tilePadding(bool compact, bool paper) {
    if (compact) return 8;
    return paper ? 10 : 16;
  }

  Color get _tint => switch (mode) {
    StudyMode.typing => const Color(0xFFE3EBDF),
    StudyMode.flashcards => const Color(0xFFF2E8D5),
    StudyMode.quiz => const Color(0xFFE3EBEF),
  };

  String get _description => switch (mode) {
    StudyMode.typing => 'Type the original word from memory.',
    StudyMode.flashcards => 'Flip each card to check its meaning.',
    StudyMode.quiz => 'Choose the word that fits.',
  };

  Widget _art(BuildContext context, bool compact, bool paper) => Container(
    alignment: Alignment.center,
    height: _artHeight(context, compact, paper),
    width: landscape ? (paper ? 124 : 88) : double.infinity,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: paper ? Colors.black : rule),
      color: paper ? Colors.white : _tint,
    ),
    padding: EdgeInsets.all(_artPadding(paper)),
    child: FittedBox(child: LearningModeArt(mode: mode)),
  );

  Widget _copy(BuildContext context) => Column(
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
      Text(
        _description,
        style: TextStyle(color: paperInk(context, slate), height: 1.3),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final paper = isEink(context);
    final compact = isCompact(context);
    final art = _art(context, compact, paper);
    final copy = _copy(context);
    return Semantics(
      button: true,
      child: PaperMaterial(
        color: paper ? Colors.white : glassFill,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: paper ? Colors.black : rule),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.all(_tilePadding(compact, paper)),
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
