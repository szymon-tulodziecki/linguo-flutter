import 'dart:convert';
import 'dart:io' as io;
import 'dart:math';

import 'package:archive/archive.dart';
import 'package:epubx/epubx.dart';

import 'cover_reader.dart';

const int maxUnpackedBytes = 32 << 20;
const _usualCompression = 10;
const int _maxCoverBytes = 16 << 20;

class BookTooLarge implements Exception {
  const BookTooLarge();
}

class EpubFile {
  EpubFile._(this.book, this._source, this._sizes);

  final EpubBook book;
  final EpubBookRef _source;
  final Map<String, int> _sizes;

  static Future<EpubFile> open(List<int> bytes) async {
    final sizes = _unpackedSizes(bytes);
    final source = await EpubReader.openBook(bytes);
    final pages = source.Content?.Html ?? {};
    final length = pages.values.fold(
      0,
      (sum, page) => sum + (sizes[page.getContentFileEntry().name] ?? 0),
    );
    if (length > maxUnpackedBytes) throw const BookTooLarge();
    final html = {
      for (final MapEntry(key: name, value: page) in pages.entries)
        name: EpubTextContentFile()
          ..FileName = page.FileName
          ..Content = await page.readContentAsText(),
    };
    final book = EpubBook()
      ..Schema = source.Schema
      ..Title = source.Title
      ..Author = source.Author
      ..Content = (EpubContent()..Html = html)
      ..Chapters = _chapters(await source.getChapters(), html);
    return EpubFile._(book, source, sizes);
  }

  Future<Image?> cover() async {
    final images = _source.Content?.Images ?? {};
    for (final name in CoverReader.candidates(
      _source.Schema?.Package,
      images.keys,
    )) {
      final file = images[name]!;
      try {
        final size = _sizes[file.getContentFileEntry().name] ?? 0;
        if (size > _maxCoverBytes) continue;
        final image = CoverReader.decode(await file.readContentAsBytes());
        if (image != null) return image;
      } catch (_) {
        continue;
      }
    }
    return null;
  }

  static List<EpubChapter> _chapters(
    List<EpubChapterRef> chapters,
    Map<String, EpubTextContentFile> html,
  ) => [
    for (final chapter in chapters)
      EpubChapter()
        ..Title = chapter.Title
        ..ContentFileName = chapter.ContentFileName
        ..Anchor = chapter.Anchor
        ..HtmlContent = html[chapter.ContentFileName]?.Content
        ..SubChapters = _chapters(chapter.SubChapters ?? [], html),
  ];

  static Map<String, int> _unpackedSizes(List<int> bytes) {
    var left = max(maxUnpackedBytes, bytes.length * _usualCompression);
    final sizes = <String, int>{};
    for (final header in ZipDirectory.read(InputStream(bytes)).fileHeaders) {
      final file = header.file!;
      final size = _unpackedSize(file, left);
      left -= size;
      final name = file.filename.replaceAll(r'\', '/');
      sizes[name] = max(size, sizes[name] ?? 0);
    }
    return sizes;
  }

  static int _unpackedSize(ZipFile file, int limit) {
    final packed = file.rawContent!.toUint8List();
    final counter = _ByteCounter(limit);
    switch (file.compressionMethod) {
      case ZipFile.zipCompressionStore:
        counter.add(packed);
      case ZipFile.zipCompressionDeflate:
        io.ZLibDecoder(raw: true).startChunkedConversion(counter)
          ..add(packed)
          ..close();
      default:
        throw const FormatException('Unsupported compression');
    }
    return counter.count;
  }
}

class _ByteCounter extends ByteConversionSink {
  _ByteCounter(this.limit);

  final int limit;
  int count = 0;

  @override
  void add(List<int> chunk) {
    count += chunk.length;
    if (count > limit) throw const BookTooLarge();
  }

  @override
  void close() {}
}
