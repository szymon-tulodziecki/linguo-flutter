import 'package:material_ui/material_ui.dart';

import '../theme/app_artwork.dart';
import '../theme/app_theme.dart';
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
      final paper = isEink(context);
      final shortLandscape =
          constraints.maxWidth >= 620 &&
          MediaQuery.sizeOf(context).height <= 650;
      final medium =
          constraints.maxWidth >= 360 &&
          (constraints.maxWidth < 620 || shortLandscape);
      final horizontal = constraints.maxWidth >= 360 || paper;
      final art = ClipRRect(
        key: const Key('library-hero-art'),
        borderRadius: BorderRadius.circular(paper ? 10 : 16),
        child: Image.asset(
          appArtwork(context, asset),
          width: horizontal
              ? paper
                    ? 120
                    : medium
                    ? 130
                    : 210
              : double.infinity,
          height: horizontal
              ? paper
                    ? 80
                    : medium
                    ? 96
                    : 140
              : 150,
          fit: BoxFit.cover,
          semanticLabel: 'A reader with a book',
        ),
      );
      final copy = Column(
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
              fontSize: paper
                  ? 20
                  : medium
                  ? 23
                  : 28,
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
          if (action != null && !shortLandscape) ...[
            SizedBox(height: paper ? 10 : 16),
            action!,
          ],
        ],
      );
      return Container(
        padding: EdgeInsets.all(
          paper
              ? 10
              : medium
              ? 14
              : 18,
        ),
        decoration: BoxDecoration(
          color: paper ? Colors.white : const Color(0xFFEDEBDD),
          borderRadius: BorderRadius.circular(paper ? 14 : 22),
          border: Border.all(color: paper ? Colors.black : rule),
        ),
        child: horizontal
            ? Row(
                children: [
                  Expanded(child: copy),
                  if (shortLandscape && action != null) ...[
                    const SizedBox(width: 12),
                    action!,
                  ],
                  SizedBox(
                    width: paper
                        ? 10
                        : medium
                        ? 14
                        : 24,
                  ),
                  art,
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [art, const SizedBox(height: 18), copy],
              ),
      );
    },
  );
}
