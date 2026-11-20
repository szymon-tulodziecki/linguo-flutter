import 'package:flutter/widgets.dart';

import 'eink_theme.dart';

const _einkArtwork = {
  'assets/illustrations/reading-world.png':
      'assets/illustrations/reading-world-eink.png',
  'assets/illustrations/library-philosopher.png':
      'assets/illustrations/library-philosopher-eink.png',
  'assets/illustrations/card-botanical.png':
      'assets/illustrations/card-botanical-eink.png',
  'assets/illustrations/card-celestial.png':
      'assets/illustrations/card-celestial-eink.png',
  'assets/illustrations/home-reading-nook.png':
      'assets/illustrations/home-reading-nook-eink.png',
  'assets/illustrations/activity-reading.png':
      'assets/illustrations/activity-reading-eink.png',
  'assets/illustrations/activity-learning.png':
      'assets/illustrations/activity-learning-eink.png',
};

/// Original ink drawings replace app illustrations only, never imported covers.
String appArtwork(BuildContext context, String colourAsset) =>
    isEink(context) ? _einkArtwork[colourAsset] ?? colourAsset : colourAsset;
