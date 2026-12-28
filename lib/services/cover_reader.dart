import 'package:epubx/epubx.dart';
import 'package:image/image.dart' as img;

class CoverReader {
  static const maxPixels = 25000000;

  static Set<String> candidates(EpubPackage? package, Iterable<String> images) {
    final items = package?.Manifest?.Items ?? const <EpubManifestItem>[];
    final coverId = package?.Metadata?.MetaItems
        ?.where((meta) => meta.Name?.toLowerCase() == 'cover')
        .firstOrNull
        ?.Content
        ?.toLowerCase();
    final declared = [
      if (coverId != null)
        ...items.where((item) => item.Id?.toLowerCase() == coverId),
      ...items.where(
        (item) =>
            item.Properties?.toLowerCase().contains('cover-image') ?? false,
      ),
    ];
    return {
      for (final item in declared) ?_imageAt(item.Href, images),
      ...images.where((name) => name.toLowerCase().contains('cover')),
      ...images.take(1),
    };
  }

  static String? _imageAt(String? href, Iterable<String> images) {
    if (href == null) return null;
    if (images.contains(href)) return href;
    final base = _baseName(href);
    return images.where((name) => _baseName(name) == base).firstOrNull;
  }

  static String _baseName(String path) => path.split('/').last.toLowerCase();

  static img.Image? decode(List<int> bytes) {
    final decoder = img.findDecoderForData(bytes);
    final info = decoder?.startDecode(bytes);
    if (info == null || info.width * info.height > maxPixels) return null;
    return decoder!.decodeImage(bytes);
  }
}
