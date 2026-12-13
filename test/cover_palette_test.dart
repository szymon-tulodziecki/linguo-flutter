import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:linguo/services/cover_palette.dart';

img.Image solid(int r, int g, int b, {int width = 96, int height = 96}) =>
    img.fill(img.Image(width, height), img.getColor(r, g, b));

void main() {
  test('a saturated cover gives its colour', () {
    final colour = CoverPalette.dominant(solid(200, 40, 40))!;
    expect(colour >> 24 & 0xFF, 0xFF);
    expect(colour >> 16 & 0xFF, closeTo(200, 2));
    expect(colour >> 8 & 0xFF, closeTo(40, 2));
    expect(colour & 0xFF, closeTo(40, 2));
  });

  test('grey, dark and pale covers give no colour', () {
    expect(CoverPalette.dominant(solid(128, 128, 128)), isNull);
    expect(CoverPalette.dominant(solid(10, 0, 0)), isNull);
    expect(CoverPalette.dominant(solid(250, 240, 240)), isNull);
    expect(CoverPalette.dominant(solid(0, 0, 0)), isNull);
  });

  test('the most common colour wins', () {
    final cover = solid(30, 60, 200);
    img.fillRect(cover, 0, 0, 95, 30, img.getColor(200, 40, 40));
    final colour = CoverPalette.dominant(cover)!;
    expect(colour & 0xFF, greaterThan(colour >> 16 & 0xFF));
  });
}
