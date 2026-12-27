import 'package:material_ui/material_ui.dart';

import '../theme/app_artwork.dart';
import '../theme/app_theme.dart';
import '../theme/card_surface.dart';
import '../theme/eink_theme.dart';

class EditorialMasthead extends StatelessWidget {
  const EditorialMasthead({
    super.key,
    required this.title,
    required this.subtitle,
    this.action,
    this.asset = 'assets/illustrations/library-philosopher.png',
  });

  final Widget? action;
  final String title, subtitle, asset;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.maxWidth;
      final scale = MediaQuery.textScalerOf(context).scale(1);
      final tight = width < 300 * scale;
      final Widget content;
      if (isEink(context)) {
        content = Padding(
          padding: const EdgeInsets.all(8),
          child: _row(context, art: width >= 420 * scale, stacked: tight),
        );
      } else if (width < 480) {
        content = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 176,
              child: _art(
                context,
                const BorderRadius.vertical(top: Radius.circular(cardRadius)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 14, 14),
              child: _row(context, stacked: tight),
            ),
          ],
        );
      } else {
        content = IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: _column(context),
                ),
              ),
              SizedBox(
                width: (width * .45).clamp(0, 330),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 180),
                  child: _art(
                    context,
                    const BorderRadius.horizontal(
                      right: Radius.circular(cardRadius),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      }
      return CardSurface(child: content);
    },
  );

  Widget _column(BuildContext context) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 16,
    children: [_copy(context), ?action],
  );

  Widget _row(
    BuildContext context, {
    required bool stacked,
    bool art = false,
  }) => stacked
      ? Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [_copy(context), ?action],
        )
      : Row(
          spacing: 14,
          children: [
            if (art)
              SizedBox(
                width: 93,
                height: 62,
                child: _art(context, BorderRadius.circular(cellRadius)),
              ),
            Expanded(child: _copy(context)),
            ?action,
          ],
        );

  Widget _art(BuildContext context, BorderRadius corners) => ClipRRect(
    key: const Key('library-hero-art'),
    borderRadius: corners,
    child: Stack(
      children: [
        Positioned.fill(
          child: Image.asset(
            appArtwork(context, asset),
            fit: BoxFit.cover,
            alignment: const Alignment(.3, .1),
            semanticLabel: 'A reader with a book',
          ),
        ),
      ],
    ),
  );

  Widget _copy(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: headingStyle(context)
            .copyWith(fontSize: isEink(context) ? 20 : null),
      ),
      Text(
        subtitle,
        style: TextStyle(
          color: paperInk(context, slate),
          fontSize: 14,
          height: 1.35,
        ),
      ),
    ],
  );
}
