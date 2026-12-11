import 'package:material_ui/material_ui.dart';

import '../theme/app_artwork.dart';
import '../theme/app_theme.dart';
import '../theme/eink_theme.dart';

class _Layout {
  _Layout(BuildContext context, BoxConstraints constraints)
    : paper = isEink(context),
      shortLandscape =
          constraints.maxWidth >= 620 &&
          MediaQuery.sizeOf(context).height <= 650,
      wide = constraints.maxWidth >= 360 {
    medium = wide && (constraints.maxWidth < 620 || shortLandscape);
  }

  final bool paper, shortLandscape, wide;
  late final bool medium;

  bool get horizontal => wide || paper;

  T pick<T>(T onPaper, T onMedium, T onLarge) {
    if (paper) return onPaper;
    return medium ? onMedium : onLarge;
  }
}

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
      final layout = _Layout(context, constraints);
      final paper = layout.paper;
      return Container(
        padding: EdgeInsets.all(layout.pick(10, 14, 18)),
        decoration: BoxDecoration(
          color: paper ? Colors.white : const Color(0xFFEDEBDD),
          borderRadius: BorderRadius.circular(paper ? 14 : 22),
          border: Border.all(color: paper ? Colors.black : rule),
        ),
        child: layout.horizontal
            ? _row(context, layout)
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _art(context, layout),
                  const SizedBox(height: 18),
                  _copy(context, layout),
                ],
              ),
      );
    },
  );

  Widget _row(BuildContext context, _Layout layout) => Row(
    children: [
      Expanded(child: _copy(context, layout)),
      if (layout.shortLandscape && action != null) ...[
        const SizedBox(width: 12),
        action!,
      ],
      SizedBox(width: layout.pick(10, 14, 24)),
      _art(context, layout),
    ],
  );

  Widget _art(BuildContext context, _Layout layout) => ClipRRect(
    key: const Key('library-hero-art'),
    borderRadius: BorderRadius.circular(layout.paper ? 10 : 16),
    child: Image.asset(
      appArtwork(context, asset),
      width: layout.horizontal
          ? layout.pick<double>(120, 130, 210)
          : double.infinity,
      height: layout.horizontal ? layout.pick<double>(80, 96, 140) : 150,
      fit: BoxFit.cover,
      semanticLabel: 'A reader with a book',
    ),
  );

  Widget _copy(BuildContext context, _Layout layout) {
    final paper = layout.paper;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'LIBRARY',
          style: TextStyle(
            fontFamily: 'IBMPlexMono',
            fontSize: paper ? 9 : 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.7,
            color: paperInk(context, coral),
          ),
        ),
        SizedBox(height: paper ? 5 : 9),
        Text(
          title,
          style: TextStyle(
            fontFamily: bookFont,
            fontSize: layout.pick(20, 23, 28),
            height: 1.15,
            color: paperInk(context, ink),
          ),
        ),
        SizedBox(height: paper ? 4 : 8),
        Text(
          subtitle,
          style: TextStyle(
            color: paperInk(context, slate),
            fontSize: paper ? 12 : null,
            height: 1.35,
          ),
        ),
        if (action != null && !layout.shortLandscape) ...[
          SizedBox(height: paper ? 10 : 16),
          action!,
        ],
      ],
    );
  }
}
