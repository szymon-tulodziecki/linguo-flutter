import 'dart:io';

import 'package:epubx/epubx.dart';
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;

class BookChapter {
  const BookChapter({required this.title, required this.paragraphs});

  final String title;
  final List<String> paragraphs;

  bool get isEmpty => paragraphs.isEmpty;
}

const _blockSelector = 'p, h1, h2, h3, h4, h5, h6, blockquote, li';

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
    var i = 0;
    while (i < flat.length) {
      final file = flat[i].ContentFileName;
      var j = i;
      while (j < flat.length && flat[j].ContentFileName == file) {
        j++;
      }

      final group = flat.sublist(i, j);
      final anchored = group.where((c) => c.Anchor != null).length;

      if (group.length > 1 && anchored > 0) {
        final sections = _splitByAnchors(
          group.first.HtmlContent,
          group.map((c) => c.Anchor).toList(),
        );
        for (var k = 0; k < group.length; k++) {
          final paragraphs = sections[k];
          if (paragraphs.isEmpty) continue;
          result.add(
            BookChapter(
              title: _titleOf(group[k], result.length),
              paragraphs: paragraphs,
            ),
          );
        }
      } else {
        final paragraphs = _paragraphs(group.first.HtmlContent);
        if (paragraphs.isNotEmpty) {
          result.add(
            BookChapter(
              title: _titleOf(group.first, result.length),
              paragraphs: paragraphs,
            ),
          );
        }
      }

      i = j;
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

  static String _titleOf(EpubChapter chapter, int position) {
    final title = chapter.Title?.trim();
    return title == null || title.isEmpty
        ? 'Rozdział ${position + 1}'
        : title;
  }

  static List<List<String>> _splitByAnchors(String? html, List<String?> anchors) {
    final empty = List.generate(anchors.length, (_) => <String>[]);
    if (html == null || html.trim().isEmpty) return empty;

    final document = html_parser.parse(html);
    final indexOfAnchor = <String, int>{};
    for (var i = 0; i < anchors.length; i++) {
      final a = anchors[i];
      if (a != null) indexOfAnchor[a] = i;
    }

    final sections = empty;
    var current = anchors.first == null ? 0 : -1;

    for (final element in document.querySelectorAll('*')) {
      final id = element.attributes['id'] ?? element.attributes['name'];
      if (id != null && indexOfAnchor.containsKey(id)) {
        current = indexOfAnchor[id]!;
      }
      if (current < 0) continue;
      if (!element.matches(_blockSelector)) continue;

      final text = _clean(element);
      if (text.length > 1) sections[current].add(text);
    }

    return sections;
  }

  static List<String> _paragraphs(String? html) {
    if (html == null || html.trim().isEmpty) return [];

    final document = html_parser.parse(html);
    final out = <String>[];
    for (final block in document.querySelectorAll(_blockSelector)) {
      final text = _clean(block);
      if (text.length > 1) out.add(text);
    }

    if (out.isEmpty) {
      final body = document.body;
      if (body != null) {
        final text = _clean(body);
        if (text.length > 1) out.add(text);
      }
    }

    return out;
  }

  static String _clean(dom.Element element) =>
      element.text.replaceAll(RegExp(r'\s+'), ' ').trim();
}

extension on dom.Element {
  bool matches(String selector) {
    for (final part in selector.split(',')) {
      if (localName == part.trim()) return true;
    }
    return false;
  }
}
