import 'package:epubx/epubx.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:linguo/services/cover_reader.dart';

List<int> pngBytes(int width) => img.encodePng(img.Image(width, 4));

EpubByteContentFile imageFile(int width) => EpubByteContentFile()
  ..Content = pngBytes(width)
  ..ContentMimeType = 'image/png';

EpubBook bookWith({
  Map<String, EpubByteContentFile>? images,
  List<EpubManifestItem>? manifest,
  img.Image? cover,
}) => EpubBook()
  ..CoverImage = cover
  ..Content = (EpubContent()..Images = images ?? {})
  ..Schema = (EpubSchema()
    ..Package = (EpubPackage()
      ..Manifest = (EpubManifest()..Items = manifest ?? [])));

EpubManifestItem item(String href, {String? properties}) => EpubManifestItem()
  ..Id = 'x'
  ..Href = href
  ..MediaType = 'image/png'
  ..Properties = properties;

void main() {
  test('what epubx already found wins', () {
    final found = img.Image(9, 4);
    final epub = bookWith(cover: found, images: {'a.png': imageFile(1)});

    expect(CoverReader.find(epub)!.width, 9);
  });

  test('an EPUB 3 cover-image property is picked up', () {
    final epub = bookWith(
      images: {'other.png': imageFile(1), 'cv.png': imageFile(7)},
      manifest: [
        item('other.png'),
        item('cv.png', properties: 'cover-image'),
      ],
    );

    expect(CoverReader.find(epub)!.width, 7);
  });

  test('a manifest href with a folder still matches the image', () {
    final epub = bookWith(
      images: {'OEBPS/images/cv.png': imageFile(6)},
      manifest: [item('images/cv.png', properties: 'cover-image')],
    );

    expect(CoverReader.find(epub)!.width, 6);
  });

  test('a file named like a cover is the next best guess', () {
    final epub = bookWith(
      images: {'img1.png': imageFile(1), 'the-cover.png': imageFile(5)},
    );

    expect(CoverReader.find(epub)!.width, 5);
  });

  test('a book with no images at all has no cover', () {
    expect(CoverReader.find(bookWith()), isNull);
  });
}
