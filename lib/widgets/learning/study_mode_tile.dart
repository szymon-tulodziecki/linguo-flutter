import 'package:material_ui/material_ui.dart';

import '../../data/study_mode.dart';
import '../../theme/app_theme.dart';
import '../../theme/card_surface.dart';
import '../../theme/compact_theme.dart';
import '../../theme/eink_theme.dart';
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

  Widget _art(BuildContext context) {
    final paper = isEink(context);
    final tall = MediaQuery.sizeOf(context).height >= 680;
    final double height;
    if (landscape) {
      height = isCompactEink(context) ? 48 : 64;
    } else if (isCompact(context)) {
      height = 76;
    } else {
      height = tall && !paper ? 156 : 112;
    }
    return Container(
      alignment: Alignment.center,
      height: height,
      width: landscape ? height : double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(controlRadius),
        border: paper ? Border.all() : null,
        color: paper ? Colors.white : _tint,
      ),
      padding: EdgeInsets.all(landscape ? 6 : 14),
      child: FittedBox(child: LearningModeArt(mode: mode)),
    );
  }

  Widget _copy(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        mode.label,
        style: headingStyle(context).copyWith(fontSize: landscape ? 18 : null),
      ),
      const SizedBox(height: 2),
      Text(
        _description,
        style: TextStyle(
          fontSize: 14,
          height: 1.3,
          color: paperInk(context, slate),
        ),
      ),
    ],
  );

  Widget _row(BuildContext context) => Material(
    type: MaterialType.transparency,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: isEink(context)
            ? const EdgeInsets.symmetric(horizontal: 10, vertical: 7)
            : const EdgeInsets.fromLTRB(16, 14, 12, 14),
        child: Row(
          spacing: 16,
          children: [
            _art(context),
            Expanded(child: _copy(context)),
            Icon(Icons.chevron_right, color: paperInk(context, slate)),
          ],
        ),
      ),
    ),
  );

  Widget _card(BuildContext context) => CardSurface(
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          spacing: 14,
          children: [_copy(context), _art(context)],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: landscape ? _row(context) : _card(context),
  );
}
