import 'package:material_ui/material_ui.dart';

import '../services/language_settings.dart';
import '../theme/app_theme.dart';
import '../theme/eink_theme.dart';

class LanguagePair extends StatelessWidget {
  const LanguagePair({
    super.key,
    required this.source,
    required this.target,
    this.compact = false,
    this.alignment = WrapAlignment.start,
  });
  final String source;
  final String target;
  final bool compact;
  final WrapAlignment alignment;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '${languageLabel(source)} to ${languageLabel(target)}',
    excludeSemantics: true,
    child: Wrap(
      spacing: 6,
      alignment: alignment,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          compact ? source.toUpperCase() : languageLabel(source),
          style: TextStyle(color: paperInk(context, slate)),
        ),
        Icon(Icons.arrow_forward, size: 14, color: paperInk(context, slate)),
        Text(
          compact ? target.toUpperCase() : languageLabel(target),
          style: TextStyle(color: paperInk(context, slate)),
        ),
      ],
    ),
  );
}
