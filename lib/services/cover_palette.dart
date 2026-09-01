import 'dart:math' as math;

import 'package:image/image.dart' as img;

class CoverPalette {
  static int? dominant(img.Image cover) {
    final small = img.copyResize(cover, width: 48);
    final counts = <int, int>{};
    final sums = <int, List<int>>{};

    for (var y = 0; y < small.height; y++) {
      for (var x = 0; x < small.width; x++) {
        final pixel = small.getPixel(x, y);
        final r = img.getRed(pixel);
        final g = img.getGreen(pixel);
        final b = img.getBlue(pixel);

        final high = math.max(r, math.max(g, b));
        final low = math.min(r, math.min(g, b));
        final saturation = high == 0 ? 0.0 : (high - low) / high;
        final luminance = (r + g + b) / 3;

        if (luminance < 40 || luminance > 220 || saturation < 0.35) continue;

        final bucket = (r >> 5) << 10 | (g >> 5) << 5 | (b >> 5);
        counts[bucket] = (counts[bucket] ?? 0) + 1;
        final sum = sums.putIfAbsent(bucket, () => [0, 0, 0]);
        sum[0] += r;
        sum[1] += g;
        sum[2] += b;
      }
    }

    if (counts.isEmpty) return null;

    var best = counts.keys.first;
    for (final entry in counts.entries) {
      if (entry.value > counts[best]!) best = entry.key;
    }

    final n = counts[best]!;
    final sum = sums[best]!;
    return 0xFF000000 |
        ((sum[0] ~/ n) << 16) |
        ((sum[1] ~/ n) << 8) |
        (sum[2] ~/ n);
  }
}
