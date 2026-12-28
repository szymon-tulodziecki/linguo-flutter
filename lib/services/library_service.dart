import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'package:epubx/epubx.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

import '../data/library_book.dart';
import 'book_content.dart';
import 'cover_palette.dart';
import 'epub_file.dart';
import 'study_account.dart';
import 'study_outbox.dart';

class ImportResult {
  const ImportResult({this.book, this.cancelled = false, this.error});

  final LibraryBook? book;
  final bool cancelled;
  final String? error;
}

class LibraryUnavailable implements Exception {
  const LibraryUnavailable(this.cause);
  final Object cause;

  @override
  String toString() => 'The library index could not be read: $cause';
}

class LibraryService {
  static const maxKeyLength = 512;

  static final revision = ValueNotifier<int>(0);

  static Directory? _root;

  static Future<Directory> _dir() async {
    if (_root != null) return _root!;
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}/library');
    if (!dir.existsSync()) dir.createSync(recursive: true);
    return _root = dir;
  }

  static Future<File> _index() async =>
      File('${(await _dir()).path}/index.json');

  static Future<List<LibraryBook>> load(StudyAccount account) async {
    final books = await _loadDevice();
    return [
      for (final book in books) book.withProgress(account.progressFor(book.id)),
    ];
  }

  static Future<List<LibraryBook>> _loadDevice() async {
    final dir = await _dir();
    final file = File('${dir.path}/index.json');
    if (!file.existsSync()) return [];
    final List<LibraryBook> stored;
    try {
      final raw = jsonDecode(await file.readAsString()) as List<dynamic>;
      stored = raw
          .map((e) => LibraryBook.fromJson(e as Map<String, dynamic>, dir.path))
          .where((b) => File(b.filePath).existsSync())
          .toList();
    } on Object catch (error) {
      throw LibraryUnavailable(error);
    }
    final books = await _withStableKeys(stored);
    final coloured = await _backfillColours(books);
    if (!identical(coloured, stored)) await _save(coloured);
    return coloured;
  }

  static bool _needsKey(String id) =>
      RegExp(r'^\d+$').hasMatch(id) || id.runes.length > maxKeyLength;

  static String stableKey(EpubBook epub, String title, String author) {
    final identifier = epub.Schema?.Package?.Metadata?.Identifiers
        ?.map((entry) => entry.Identifier?.trim() ?? '')
        .firstWhere((value) => value.isNotEmpty, orElse: () => '');
    final key = identifier != null && identifier.isNotEmpty
        ? 'epub:$identifier'
        : 'title:${title.toLowerCase()}/${author.toLowerCase()}';
    return String.fromCharCodes(
      key.replaceAll('|', '/').runes.take(maxKeyLength),
    );
  }

  static Future<List<LibraryBook>> _withStableKeys(
    List<LibraryBook> books,
  ) async {
    if (!books.any((book) => _needsKey(book.id))) return books;
    final used = books.map((book) => book.id).toSet();
    final result = <LibraryBook>[];
    for (final book in books) {
      if (!_needsKey(book.id)) {
        result.add(book);
        continue;
      }
      final epub = await EpubFile.open(await File(book.filePath).readAsBytes());
      final key = stableKey(epub.book, book.title, book.author);
      if (used.add(key)) {
        result.add(book.withId(key));
      } else {
        result.add(book);
      }
    }
    return result;
  }

  static Future<void> adoptDeviceLibrary(StudyAccount account) async {
    if (!account.isSynced) return;
    final books = await _loadDevice();
    final refused = <String>{};
    for (final book in books) {
      for (final legacyId in book.legacyIds) {
        if (account.words.any((word) => word.bookId == legacyId)) {
          await account.renameBook(legacyId, book.id);
        }
      }
      if (book.hasProgress && account.progressFor(book.id) == null) {
        try {
          await account.saveProgress(book.progress);
        } catch (error) {
          if (!refusedForGood(error)) rethrow;
          refused.add(book.id);
        }
      }
    }
    if (books.any((book) => book.hasProgress)) {
      await _save([
        for (final book in books)
          refused.contains(book.id) ? book : book.withoutProgress(),
      ]);
    }
  }

  static Future<List<LibraryBook>> _backfillColours(
    List<LibraryBook> original,
  ) async {
    final books = [...original];
    var changed = false;

    for (var i = 0; i < books.length; i++) {
      final book = books[i];
      final cover = book.coverPath;
      if (book.coverColor != null || cover == null) continue;

      final file = File(cover);
      if (!file.existsSync()) continue;

      final decoded = img.decodeImage(await file.readAsBytes());
      if (decoded == null) continue;

      final colour = CoverPalette.dominant(decoded);
      if (colour == null) continue;

      books[i] = book.withCoverColor(colour);
      changed = true;
    }

    return changed ? books : original;
  }

  static Future<void> _save(List<LibraryBook> books) async {
    final file = await _index();
    await file.writeAsString(jsonEncode(books.map((b) => b.toJson()).toList()));
    revision.value++;
  }

  static Future<ImportResult> importEpub() async {
    final picked = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['epub'],
    );
    final path = picked?.path;
    if (path == null) return const ImportResult(cancelled: true);

    final Uint8List bytes;
    final EpubFile file;
    final int chapterCount;
    try {
      bytes = await File(path).readAsBytes();
      file = await EpubFile.open(bytes);
      chapterCount = BookContent.chaptersOf(file.book).length;
    } on BookTooLarge {
      return const ImportResult(error: 'This book is too large to open.');
    } catch (_) {
      return const ImportResult(
        error: 'Could not open the file. It is damaged or not an EPUB.',
      );
    }

    try {
      final epub = file.book;
      final dir = await _dir();
      final title = epub.Title?.trim().isNotEmpty == true
          ? epub.Title!.trim()
          : 'Untitled';
      final author = epub.Author?.trim().isNotEmpty == true
          ? epub.Author!.trim()
          : 'Unknown author';
      final id = stableKey(epub, title, author);
      final existing = await _loadDevice();
      if (existing.any((book) => book.id == id)) {
        return ImportResult(error: '“$title” is already in your library.');
      }
      final token = DateTime.now().microsecondsSinceEpoch.toString();

      final fileName = '$token.epub';
      await File('${dir.path}/$fileName').writeAsBytes(bytes);

      String? coverName;
      int? coverColor;
      final cover = await file.cover();
      if (cover != null) {
        coverName = '$token.png';
        await File('${dir.path}/$coverName').writeAsBytes(img.encodePng(cover));
        coverColor = CoverPalette.dominant(cover);
      }

      final book = LibraryBook(
        id: id,
        title: title,
        author: author,
        fileName: fileName,
        coverName: coverName,
        directory: dir.path,
        chapterCount: chapterCount,
        coverColor: coverColor,
        language: epub.Schema?.Package?.Metadata?.Languages?.firstOrNull,
      );

      await _save([...existing, book]);

      return ImportResult(book: book);
    } catch (_) {
      return const ImportResult(
        error: 'Could not add the book to your library. Try again.',
      );
    }
  }

  static Future<void> remove(LibraryBook book) async {
    final books = await _loadDevice();
    books.removeWhere((b) => b.id == book.id);
    await _save(books);
    for (final path in [book.filePath, book.coverPath]) {
      if (path == null) continue;
      final file = File(path);
      if (file.existsSync()) file.deleteSync();
    }
  }

  static Future<void> updateProgress(
    StudyAccount account,
    LibraryBook book,
    int chapter, {
    int? chapterCount,
    int? lastOffset,
    double? readProgress,
  }) async {
    await account.saveProgress(
      book
          .copyWith(
            lastChapter: chapter,
            chapterCount: chapterCount,
            lastOffset: lastOffset,
            readProgress: readProgress,
            lastOpenedAt: DateTime.now(),
          )
          .progress,
    );
    revision.value++;
  }

  static Future<void> markOpened(StudyAccount account, LibraryBook book) async {
    await account.saveProgress(
      book.copyWith(lastOpenedAt: DateTime.now()).progress,
    );
    revision.value++;
  }

  static List<LibraryBook> byRecentlyRead(List<LibraryBook> books) {
    final sorted = [...books]
      ..sort((a, b) {
        final at = a.lastOpenedAt;
        final bt = b.lastOpenedAt;
        if (at == null && bt == null) return b.id.compareTo(a.id);
        if (at == null) return 1;
        if (bt == null) return -1;
        return bt.compareTo(at);
      });
    return sorted;
  }
}
