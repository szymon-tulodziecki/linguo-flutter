import 'dart:math' as math;

import 'package:image/image.dart' as img;

class CoverPalette {
  static int? dominant(img.Image cover) {
    final small = img.copyResize(cover, width: 40);

    var r = 0;
    var g = 0;
    var b = 0;
    var n = 0;

    for (var y = 0; y < small.height; y++) {
      for (var x = 0; x < small.width; x++) {
        final pixel = small.getPixel(x, y);
        final pr = img.getRed(pixel);
        final pg = img.getGreen(pixel);
        final pb = img.getBlue(pixel);

        final high = math.max(pr, math.max(pg, pb));
        final low = math.min(pr, math.min(pg, pb));
        final saturation = high == 0 ? 0.0 : (high - low) / high;
        final luminance = (pr + pg + pb) / 3;

        if (luminance < 32 || luminance > 224 || saturation < 0.25) continue;

        r += pr;
        g += pg;
        b += pb;
        n++;
      }
    }

    if (n == 0) return null;
    return 0xFF000000 | ((r ~/ n) << 16) | ((g ~/ n) << 8) | (b ~/ n);
  }
}
