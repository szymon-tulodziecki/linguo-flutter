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

import 'support/sample_epub.dart';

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
    final file = await EpubFile.openUntrusted(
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
    final bytes = epub(
      extra: {'font.ttf': Uint8List(smallestArchiveBudget + 1)},
    );
    expect(bytes.length, lessThan(smallestArchiveBudget ~/ 100));
    expect(EpubFile.openUntrusted(bytes), throwsA(isA<BookTooLarge>()));
  });

  test('a damaged cover leaves the book without one', () async {
    final file = await EpubFile.openUntrusted(
      epub(
        images: {'cover.png': picture.sublist(0, 20), 'b.png': picture},
        cover: 'cover.png',
      ),
    );
    expect(file.book.Chapters, hasLength(1));
    expect(await file.cover(), isNull);
  });

  test('a cover the manifest lacks does not stop the book', () async {
    final file = await EpubFile.openUntrusted(epub(cover: 'missing'));
    expect(await file.cover(), isNull);
  });

  test('a cover with too many pixels is skipped', () async {
    final file = await EpubFile.openUntrusted(
      epub(images: {'cover.png': hugePng(20000)}, cover: 'cover.png'),
    );
    expect(await file.cover(), isNull);
  });

  test('a stored book opens without the import limits', () async {
    final bytes = epub(
      extra: {'font.ttf': Uint8List(smallestArchiveBudget + 1)},
    );
    final file = await EpubFile.open(bytes);
    expect(file.book.Chapters, hasLength(1));
  });

  test('a corrupt entry the book can do without is left out', () async {
    final bytes = epub(images: {'cover.png': picture}, cover: 'cover.png');
    final file = await EpubFile.openUntrusted(corrupt(bytes, 'cover.png'));
    expect(BookContent.chaptersOf(file.book).single.paragraphs, ['A lantern.']);
    expect(await file.cover(), isNull);
  });

  test('a corrupt page is still an error', () {
    final bytes = corrupt(epub(), 'page.xhtml');
    expect(EpubFile.openUntrusted(bytes), throwsA(isA<Exception>()));
  });

  test('a book key never exceeds what the server accepts', () {
    final book = EpubBook();
    final key = LibraryService.stableKey(book, '👻' * 600, 'author');
    expect(key.runes, hasLength(LibraryService.maxKeyLength));
    expect(key, endsWith('👻'));
  });
}
