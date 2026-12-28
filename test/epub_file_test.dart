import 'dart:convert';
import 'dart:io' as io;
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:epubx/epubx.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:linguo/services/book_content.dart';
import 'package:linguo/services/epub_file.dart';
import 'package:linguo/services/library_service.dart';

const _container =
    '<container xmlns="urn:oasis:names:tc:opendocument:xmlns:container">'
    '<rootfiles><rootfile full-path="book.opf" '
    'media-type="application/oebps-package+xml"/></rootfiles></container>';

String _point(int number, [String inner = '']) =>
    '<navPoint id="n$number"><navLabel><text>Chapter $number</text></navLabel>'
    '<content src="page.xhtml"/>$inner</navPoint>';

List<int> epub({
  Map<String, List<int>> images = const {},
  Map<String, List<int>> extra = const {},
  String? cover,
  String? points,
}) {
  final items = [
    for (final name in images.keys)
      '<item id="$name" href="$name" media-type="image/png"/>',
  ].join();
  final meta = cover == null ? '' : '<meta name="cover" content="$cover"/>';
  final files = {
    'META-INF/container.xml': utf8.encode(_container),
    'book.opf': utf8.encode(
      '<package xmlns="http://www.idpf.org/2007/opf" version="2.0">'
      '<metadata xmlns:dc="http://purl.org/dc/elements/1.1/">'
      '<dc:title>Lantern</dc:title>$meta</metadata><manifest>'
      '<item id="ncx" href="toc.ncx" media-type="application/x-dtbncx+xml"/>'
      '<item id="page" href="page.xhtml" media-type="application/xhtml+xml"/>'
      '$items</manifest>'
      '<spine toc="ncx"><itemref idref="page"/></spine></package>',
    ),
    'toc.ncx': utf8.encode(
      '<ncx xmlns="http://www.daisy.org/z3986/2005/ncx/" version="2005-1">'
      '<head/><docTitle><text>Lantern</text></docTitle>'
      '<navMap>${points ?? _point(1)}</navMap></ncx>',
    ),
    'page.xhtml': utf8.encode('<html><body><p>A lantern.</p></body></html>'),
    ...images,
    ...extra,
  };
  final archive = Archive();
  for (final MapEntry(key: name, value: bytes) in files.entries) {
    archive.addFile(ArchiveFile(name, bytes.length, bytes));
  }
  return ZipEncoder().encode(archive)!;
}

List<int> _chunk(String type, List<int> data) {
  List<int> number(int value) =>
      (ByteData(4)..setUint32(0, value)).buffer.asUint8List();
  final body = [...ascii.encode(type), ...data];
  return [...number(data.length), ...body, ...number(getCrc32(body))];
}

List<int> hugePng(int side) => [
  ...[0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a],
  ..._chunk('IHDR', [
    ...(ByteData(8)
          ..setUint32(0, side)
          ..setUint32(4, side))
        .buffer
        .asUint8List(),
    ...[1, 0, 0, 0, 0],
  ]),
  ..._chunk('IDAT', io.zlib.encode([0])),
  ..._chunk('IEND', []),
];

void main() {
  final picture = img.encodePng(img.Image(6, 4));

  test('a book opens with its text and declared cover', () async {
    final file = await EpubFile.open(
      epub(
        images: {'a.png': img.encodePng(img.Image(3, 4)), 'b.png': picture},
        cover: 'b.png',
      ),
    );
    expect(file.book.Title, 'Lantern');
    expect(BookContent.chaptersOf(file.book).single.paragraphs, ['A lantern.']);
    expect((await file.cover())!.width, 6);
  });

  test('a file that unpacks to far more than its size is refused', () {
    final bytes = epub(extra: {'font.ttf': Uint8List(maxUnpackedBytes + 1)});
    expect(bytes.length, lessThan(maxUnpackedBytes ~/ 100));
    expect(EpubFile.open(bytes), throwsA(isA<BookTooLarge>()));
  });

  test('a damaged cover leaves the book without one', () async {
    final file = await EpubFile.open(
      epub(
        images: {'cover.png': picture.sublist(0, 20), 'b.png': picture},
        cover: 'cover.png',
      ),
    );
    expect(file.book.Chapters, hasLength(1));
    expect(await file.cover(), isNull);
  });

  test('a cover the manifest lacks does not stop the book', () async {
    final file = await EpubFile.open(epub(cover: 'missing'));
    expect(await file.cover(), isNull);
  });

  test('a cover with too many pixels is skipped', () async {
    final file = await EpubFile.open(
      epub(images: {'cover.png': hugePng(20000)}, cover: 'cover.png'),
    );
    expect(await file.cover(), isNull);
  });

  test('a deeply nested table of contents opens or fails cleanly', () async {
    var points = '';
    for (var number = 5000; number > 0; number--) {
      points = _point(number, points);
    }
    Object? failure;
    try {
      final file = await EpubFile.open(epub(points: points));
      expect(BookContent.chaptersOf(file.book), hasLength(1));
    } catch (error) {
      failure = error;
    }
    expect(failure, anyOf(isNull, isA<StackOverflowError>()));
  });

  test('a book key never exceeds what the server accepts', () {
    final book = EpubBook();
    final key = LibraryService.stableKey(book, '👻' * 600, 'author');
    expect(key.runes, hasLength(LibraryService.maxKeyLength));
    expect(key, endsWith('👻'));
  });
}
