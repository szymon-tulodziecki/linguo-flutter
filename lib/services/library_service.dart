import 'dart:convert';
import 'dart:io';

import 'package:epubx/epubx.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

import '../data/library_book.dart';

class ImportResult {
  const ImportResult({this.book, this.cancelled = false, this.error});

  final LibraryBook? book;
  final bool cancelled;
  final String? error;
}

class LibraryService {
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
      return raw
          .map((e) => LibraryBook.fromJson(e as Map<String, dynamic>, dir.path))
          .where((b) => File(b.filePath).existsSync())
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> _save(List<LibraryBook> books) async {
    final file = await _index();
    await file.writeAsString(jsonEncode(books.map((b) => b.toJson()).toList()));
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
      final cover = epub.CoverImage;
      if (cover != null) {
        coverName = '$id.png';
        await File('${dir.path}/$coverName').writeAsBytes(img.encodePng(cover));
      }

      final book = LibraryBook(
        id: id,
        title: epub.Title?.trim().isNotEmpty == true
            ? epub.Title!.trim()
            : 'Bez tytułu',
        author: epub.Author?.trim().isNotEmpty == true
            ? epub.Author!.trim()
            : 'Autor nieznany',
        fileName: fileName,
        coverName: coverName,
        directory: dir.path,
        chapterCount: _countChapters(epub.Chapters),
      );

      final books = await load()
        ..add(book);
      await _save(books);

      return ImportResult(book: book);
    } catch (e) {
      return ImportResult(error: 'Nie udało się otworzyć pliku: $e');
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

  static Future<void> updateProgress(LibraryBook book, int chapter) async {
    final books = await load();
    final i = books.indexWhere((b) => b.id == book.id);
    if (i == -1) return;
    books[i] = books[i].copyWith(lastChapter: chapter);
    await _save(books);
  }

  static int _countChapters(List<EpubChapter>? chapters) {
    if (chapters == null) return 0;
    var n = 0;
    for (final c in chapters) {
      n += 1 + _countChapters(c.SubChapters);
    }
    return n;
  }
}
