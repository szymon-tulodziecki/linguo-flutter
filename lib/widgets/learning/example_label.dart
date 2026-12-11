import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../../theme/eink_theme.dart';

class ExampleLabel extends StatelessWidget {
  const ExampleLabel({super.key, this.textAlign});
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Text(
      'Example, not from the book',
      textAlign: textAlign,
      style: TextStyle(fontSize: 13, color: paperInk(context, ink)),
    ),
  );
}
