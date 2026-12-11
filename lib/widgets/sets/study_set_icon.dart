import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../../theme/eink_theme.dart';

class StudySetIcon extends StatelessWidget {
  const StudySetIcon({super.key});
  @override
  Widget build(BuildContext context) => Container(
    width: 36,
    height: 36,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: isEink(context) ? Colors.white : const Color(0xFFE7EDE4),
      border: Border.all(color: paperInk(context, rule)),
      borderRadius: BorderRadius.circular(9),
    ),
    child: Icon(
      Icons.library_books_outlined,
      size: 22,
      color: paperInk(context, coral),
    ),
  );
}
