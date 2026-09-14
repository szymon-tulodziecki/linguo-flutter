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
import 'cover_reader.dart';

class ImportResult {
  const ImportResult({this.book, this.cancelled = false, this.error});

  final LibraryBook? book;
  final bool cancelled;
  final String? error;
}

class LibraryService {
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

  static Future<List<LibraryBook>> load() async {
    try {
      final dir = await _dir();
      final file = File('${dir.path}/index.json');
      if (!file.existsSync()) return [];
      final raw = jsonDecode(await file.readAsString()) as List<dynamic>;
      final books = raw
          .map((e) => LibraryBook.fromJson(e as Map<String, dynamic>, dir.path))
          .where((b) => File(b.filePath).existsSync())
          .toList();

      return await _backfillColours(books);
    } catch (_) {
      return [];
    }
  }

  static Future<List<LibraryBook>> _backfillColours(
    List<LibraryBook> books,
  ) async {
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

    if (changed) await _save(books);
    return books;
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

    try {
      final bytes = await File(path).readAsBytes();
      final epub = await EpubReader.readBook(bytes);

      final dir = await _dir();
      final id = DateTime.now().microsecondsSinceEpoch.toString();

      final fileName = '$id.epub';
      await File('${dir.path}/$fileName').writeAsBytes(bytes);

      String? coverName;
      int? coverColor;
      final cover = CoverReader.find(epub);
      if (cover != null) {
        coverName = '$id.png';
        await File('${dir.path}/$coverName').writeAsBytes(img.encodePng(cover));
        coverColor = CoverPalette.dominant(cover);
      }

      final book = LibraryBook(
        id: id,
        title: epub.Title?.trim().isNotEmpty == true
            ? epub.Title!.trim()
            : 'Untitled',
        author: epub.Author?.trim().isNotEmpty == true
            ? epub.Author!.trim()
            : 'Unknown author',
        fileName: fileName,
        coverName: coverName,
        directory: dir.path,
        chapterCount: BookContent.chaptersOf(epub).length,
        coverColor: coverColor,
        language: epub.Schema?.Package?.Metadata?.Languages?.firstOrNull,
      );

      final books = await load()
        ..add(book);
      await _save(books);

      return ImportResult(book: book);
    } catch (e) {
      return ImportResult(error: 'Could not open the file: $e');
    }
  }

  static Future<void> remove(LibraryBook book) async {
    final books = await load();
    books.removeWhere((b) => b.id == book.id);
    await _save(books);
    for (final path in [book.filePath, book.coverPath]) {
      if (path == null) continue;
      final file = File(path);
      if (file.existsSync()) file.deleteSync();
    }
  }

  static Future<void> updateProgress(
    LibraryBook book,
    int chapter, {
    int? chapterCount,
    int? lastOffset,
    double? readProgress,
  }) async {
    final books = await load();
    final i = books.indexWhere((b) => b.id == book.id);
    if (i == -1) return;
    books[i] = books[i].copyWith(
      lastChapter: chapter,
      chapterCount: chapterCount,
      lastOffset: lastOffset,
      readProgress: readProgress,
      lastOpenedAt: DateTime.now(),
    );
    await _save(books);
  }

  static Future<void> markOpened(LibraryBook book) async {
    final books = await load();
    final i = books.indexWhere((b) => b.id == book.id);
    if (i == -1) return;
    books[i] = books[i].copyWith(lastOpenedAt: DateTime.now());
    await _save(books);
  }

  static List<LibraryBook> byRecentlyRead(List<LibraryBook> books) {
    final sorted = [...books];
    sorted.sort((a, b) {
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
