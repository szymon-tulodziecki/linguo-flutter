import 'package:epubx/epubx.dart';
import 'package:image/image.dart' as img;

class CoverReader {
  static img.Image? find(EpubBook epub) {
    if (epub.CoverImage != null) return epub.CoverImage;

    final images = epub.Content?.Images;
    if (images == null || images.isEmpty) return null;

    final byProperties = _fromManifestProperties(epub, images);
    if (byProperties != null) return byProperties;

    final byName = _fromFileName(images);
    if (byName != null) return byName;

    return _decode(images.values.first);
  }

  static img.Image? _fromManifestProperties(
    EpubBook epub,
    Map<String, EpubByteContentFile> images,
  ) {
    final items = epub.Schema?.Package?.Manifest?.Items;
    if (items == null) return null;

    for (final item in items) {
      final properties = item.Properties?.toLowerCase() ?? '';
      if (!properties.contains('cover-image')) continue;

      final href = item.Href;
      if (href == null) continue;

      final file = images[href] ?? _byBaseName(images, href);
      final decoded = _decode(file);
      if (decoded != null) return decoded;
    }
    return null;
  }

  static img.Image? _fromFileName(Map<String, EpubByteContentFile> images) {
    for (final entry in images.entries) {
      if (!entry.key.toLowerCase().contains('cover')) continue;
      final decoded = _decode(entry.value);
      if (decoded != null) return decoded;
    }
    return null;
  }

  static EpubByteContentFile? _byBaseName(
    Map<String, EpubByteContentFile> images,
    String href,
  ) {
    final base = href.split('/').last.toLowerCase();
    for (final entry in images.entries) {
      if (entry.key.split('/').last.toLowerCase() == base) return entry.value;
    }
    return null;
  }

  static img.Image? _decode(EpubByteContentFile? file) {
    final bytes = file?.Content;
    if (bytes == null || bytes.isEmpty) return null;
    try {
      return img.decodeImage(bytes);
    } catch (_) {
      return null;
    }
  }
}
