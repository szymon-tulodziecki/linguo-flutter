import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as image;
import 'package:linguo/widgets/brand_mark.dart';
import 'package:linguo/theme/app_theme.dart';

void main() {
  testWidgets(
    'e-ink logo is neutral black ink on white paper inside a frame',
    (tester) async {
      final boundaryKey = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(eink: true),
          home: Scaffold(
            body: Center(
              child: RepaintBoundary(
                key: boundaryKey,
                child: const BrandMark(size: 128),
              ),
            ),
          ),
        ),
      );
      final artwork = tester.widget<Image>(find.byType(Image));
      await tester.runAsync(
        () => precacheImage(
          artwork.image,
          tester.element(find.byType(BrandMark)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        final boundary =
            boundaryKey.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final rendered = await boundary.toImage();
        final data = (await rendered.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        ))!.buffer.asUint8List();
        int at(int x, int y, int channel) =>
            data[(y * rendered.width + x) * 4 + channel];
        expect(at(0, 0, 3), 0);
        expect(at(64, 10, 3), 255);
        expect(at(64, 10, 0), greaterThan(192));
        expect(at(64, 0, 3), greaterThan(0));
        var paper = 0;
        var ink = 0;
        for (var i = 0; i < data.length; i += 4) {
          if (data[i + 3] != 255) continue;
          expect(data[i + 1], data[i]);
          expect(data[i + 2], data[i]);
          if (data[i] < 64) ink++;
          if (data[i] > 192) paper++;
        }
        expect(paper, greaterThan(8000));
        expect(ink, greaterThan(2000));
        rendered.dispose();
      });
    },
  );
  test('Android launcher exports are valid square PNGs at every density', () {
    for (final entry in {
      'mdpi': 48,
      'hdpi': 72,
      'xhdpi': 96,
      'xxhdpi': 144,
      'xxxhdpi': 192,
    }.entries) {
      final icon = image.decodePng(
        File('android/app/src/main/res/mipmap-${entry.key}/ic_launcher.png')
            .readAsBytesSync(),
      )!;
      expect(icon.width, entry.value);
      expect(icon.height, entry.value);
      expect(image.getAlpha(icon.getPixel(0, 0)), 255);
    }
  });

  testWidgets('in-app logo uses the same generated master with no text', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: BrandMark(size: 64))),
    );
    final logo = tester.widget<Image>(find.byType(Image));
    expect(
      ((logo.image as ResizeImage).imageProvider as AssetImage).assetName,
      'assets/logo/philosopher-mark.png',
    );
    expect(tester.getSize(find.byType(BrandMark)), const Size.square(64));
    expect(find.byType(Text), findsNothing);
  });
}
