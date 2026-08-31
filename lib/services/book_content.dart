import 'dart:io';

import 'package:epubx/epubx.dart';
import 'package:html/parser.dart' as html_parser;

class BookChapter {
  const BookChapter({required this.title, required this.paragraphs});

  final String title;
  final List<String> paragraphs;

  bool get isEmpty => paragraphs.isEmpty;
}

class BookContent {
  static Future<List<BookChapter>> read(String epubPath) async {
    final bytes = await File(epubPath).readAsBytes();
    return chaptersOf(await EpubReader.readBook(bytes));
  }

  static List<BookChapter> chaptersOf(EpubBook epub) {
    final flat = <EpubChapter>[];
    void walk(List<EpubChapter>? chapters) {
      if (chapters == null) return;
      for (final c in chapters) {
        flat.add(c);
        walk(c.SubChapters);
      }
    }

    walk(epub.Chapters);

    final result = <BookChapter>[];
    for (final chapter in flat) {
      final paragraphs = _paragraphs(chapter.HtmlContent);
      if (paragraphs.isEmpty) continue;
      result.add(
        BookChapter(
          title: chapter.Title?.trim() ?? 'Rozdział ${result.length + 1}',
          paragraphs: paragraphs,
        ),
      );
    }

    if (result.isEmpty && epub.Content?.Html != null) {
      for (final entry in epub.Content!.Html!.values) {
        final paragraphs = _paragraphs(entry.Content);
        if (paragraphs.isEmpty) continue;
        result.add(
          BookChapter(
            title: 'Rozdział ${result.length + 1}',
            paragraphs: paragraphs,
          ),
        );
      }
    }

    return result;
  }

  static List<String> _paragraphs(String? html) {
    if (html == null || html.trim().isEmpty) return [];

    final document = html_parser.parse(html);
    final blocks = document.querySelectorAll(
      'p, h1, h2, h3, h4, h5, h6, blockquote, li',
    );

    final out = <String>[];
    for (final block in blocks) {
      final text = block.text.replaceAll(RegExp(r'\s+'), ' ').trim();
      if (text.length > 1) out.add(text);
    }

    if (out.isEmpty) {
      final text = document.body?.text.replaceAll(RegExp(r'\s+'), ' ').trim();
      if (text != null && text.length > 1) out.add(text);
    }

    return out;
  }
}
