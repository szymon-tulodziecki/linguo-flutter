import 'dart:io';

import 'package:image/image.dart' as image;

/// Export the generated brand master into Android's standard launcher sizes.
void main() {
  final source = image.decodePng(
    File('assets/logo/philosopher-mark.png').readAsBytesSync(),
  );
  if (source == null || source.width != source.height) {
    throw StateError('The brand master must be a square PNG.');
  }
  for (final entry in {
    'mdpi': 48,
    'hdpi': 72,
    'xhdpi': 96,
    'xxhdpi': 144,
    'xxxhdpi': 192,
  }.entries) {
    final icon = image.copyResize(
      source,
      width: entry.value,
      height: entry.value,
      interpolation: image.Interpolation.average,
    );
    File('android/app/src/main/res/mipmap-${entry.key}/ic_launcher.png')
        .writeAsBytesSync(image.encodePng(icon));
  }
}
