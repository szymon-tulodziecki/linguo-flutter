import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../theme/eink_theme.dart';
import '../theme/compact_theme.dart';

class SectionBanner extends StatelessWidget {
  const SectionBanner({
    super.key,
    required this.title,
    required this.subtitle,
    this.brief = false,
  });
  final String title;
  final String subtitle;
  final bool brief;

  @override
  Widget build(BuildContext context) {
    final small = brief || isEink(context) || isCompact(context);
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(cardRadius),
        border: isEink(context) ? Border.all(color: Colors.black) : null,
      ),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: isEink(context) ? Colors.white : glassFill,
          borderRadius: BorderRadius.circular(cardRadius),
        ),
        padding: EdgeInsets.all(small ? 12 : 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: TextStyle(
                fontFamily: bookFont,
                color: isEink(context) ? Colors.black : ink,
                fontSize: small ? 19 : 27,
              ),
            ),
            if (subtitle.isNotEmpty) ...[
              SizedBox(height: small ? 6 : 10),
              Text(
                subtitle,
                style: TextStyle(
                  color: isEink(context) ? Colors.black : slate,
                  fontSize: small ? 13 : null,
                  height: 1.4,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
