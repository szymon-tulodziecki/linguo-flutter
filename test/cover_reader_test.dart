import 'package:epubx/epubx.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:linguo/services/cover_reader.dart';

EpubPackage package(List<EpubManifestItem> items) =>
    EpubPackage()..Manifest = (EpubManifest()..Items = items);

EpubManifestItem item(String href, {String? properties}) => EpubManifestItem()
  ..Id = 'x'
  ..Href = href
  ..MediaType = 'image/png'
  ..Properties = properties;

void main() {
  test('an EPUB 3 cover-image property comes first', () {
    final found = CoverReader.candidates(
      package([item('other.png'), item('cv.png', properties: 'cover-image')]),
      ['other.png', 'cv.png'],
    );
    expect(found, ['cv.png', 'other.png']);
  });

  test('a manifest href with a folder still matches the image', () {
    final found = CoverReader.candidates(
      package([item('images/cv.png', properties: 'cover-image')]),
      ['a.png', 'OEBPS/images/cv.png'],
    );
    expect(found.first, 'OEBPS/images/cv.png');
  });

  test('a file named like a cover is the next best guess', () {
    final found = CoverReader.candidates(null, ['img1.png', 'the-cover.png']);
    expect(found, ['the-cover.png', 'img1.png']);
  });

  test('a book with no images at all has no cover', () {
    expect(CoverReader.candidates(null, []), isEmpty);
  });

  test('an ordinary image is decoded', () {
    expect(CoverReader.decode(img.encodePng(img.Image(9, 4)))!.width, 9);
  });
}
