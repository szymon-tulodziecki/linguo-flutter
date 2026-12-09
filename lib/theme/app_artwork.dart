import 'package:flutter/widgets.dart';

import 'eink_theme.dart';

const _einkArtwork = {
  'assets/illustrations/library-philosopher.png':
      'assets/illustrations/library-philosopher-eink.png',
  'assets/illustrations/card-botanical.png':
      'assets/illustrations/card-botanical-eink.png',
  'assets/illustrations/card-celestial.png':
      'assets/illustrations/card-celestial-eink.png',
};

String appArtwork(BuildContext context, String colourAsset) =>
    isEink(context) ? _einkArtwork[colourAsset] ?? colourAsset : colourAsset;

Widget einkFiltered(BuildContext context, Widget image) => isEink(context)
    ? ColorFiltered(colorFilter: einkGrayscale, child: image)
    : image;

Widget appArtworkImage(
  BuildContext context,
  String colourAsset, {
  BoxFit? fit,
  AlignmentGeometry alignment = Alignment.center,
  String? semanticLabel,
  bool excludeFromSemantics = false,
}) {
  final asset = appArtwork(context, colourAsset);
  final image = Image.asset(
    asset,
    fit: fit,
    alignment: alignment,
    semanticLabel: semanticLabel,
    excludeFromSemantics: excludeFromSemantics,
  );
  return asset == colourAsset ? einkFiltered(context, image) : image;
}
