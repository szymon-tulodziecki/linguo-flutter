import 'dart:convert';
import 'dart:io' as io;
import 'dart:math';

import 'package:archive/archive.dart';
import 'package:epubx/epubx.dart';

import 'cover_reader.dart';

const int maxTextBytes = 32 << 20;
const int smallestArchiveBudget = 32 << 20;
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

  static Future<EpubFile> open(List<int> bytes) async =>
      _read(await EpubReader.openBook(bytes), const {});

  static Future<EpubFile> openUntrusted(List<int> bytes) async {
    final files = _filesWithin(
      max(smallestArchiveBudget, bytes.length * _usualCompression),
      ZipDirectory.read(InputStream(bytes)),
    );
    final source = await EpubReader.openBook(files.archive ?? bytes);
    final textBytes = (source.Content?.Html ?? {}).values.fold(
      0,
      (sum, page) => sum + (files.sizes[page.getContentFileEntry().name] ?? 0),
    );
    if (textBytes > maxTextBytes) throw const BookTooLarge();
    return _read(source, files.sizes);
  }

  static Future<EpubFile> _read(
    EpubBookRef source,
    Map<String, int> sizes,
  ) async {
    final pages = source.Content?.Html ?? {};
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

  static ({List<int>? archive, Map<String, int> sizes}) _filesWithin(
    int budget,
    ZipDirectory directory,
  ) {
    var left = budget;
    final sizes = <String, int>{};
    final readable = Archive();
    for (final header in directory.fileHeaders) {
      final file = header.file!;
      final size = _unpackedSize(file, left);
      if (size == null) continue;
      left -= size;
      final entry =
          ArchiveFile(file.filename, size, file, file.compressionMethod)
            ..crc32 = file.crc32
            ..compress = file.compressionMethod != ZipFile.zipCompressionStore;
      readable.addFile(entry);
      sizes[entry.name] = max(size, sizes[entry.name] ?? 0);
    }
    final complete = readable.length == directory.fileHeaders.length;
    return (
      archive: complete ? null : ZipEncoder().encode(readable),
      sizes: sizes,
    );
  }

  static int? _unpackedSize(ZipFile file, int limit) {
    final packed = file.rawContent!.toUint8List();
    final counter = _ByteCounter(limit);
    if (file.compressionMethod == ZipFile.zipCompressionStore) {
      counter.add(packed);
      return counter.count;
    }
    if (file.compressionMethod != ZipFile.zipCompressionDeflate) return null;
    try {
      io.ZLibDecoder(raw: true).startChunkedConversion(counter)
        ..add(packed)
        ..close();
      return counter.count;
    } on FormatException {
      return null;
    }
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
