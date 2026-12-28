import 'dart:io';

import 'package:epubx/epubx.dart';
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;

import 'epub_file.dart';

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
    return chaptersOf((await EpubFile.open(bytes)).book);
  }

  static List<BookChapter> chaptersOf(EpubBook epub) {
    final flat = <EpubChapter>[];
    _flatten(epub.Chapters, flat);
    final result = <BookChapter>[];
    var i = 0;
    while (i < flat.length) {
      final file = flat[i].ContentFileName;
      var j = i;
      while (j < flat.length && flat[j].ContentFileName == file) {
        j++;
      }
      _addFileChapters(flat.sublist(i, j), result);
      i = j;
    }
    if (result.isEmpty) _addRawChapters(epub, result);
    return result;
  }

  static void _flatten(List<EpubChapter>? chapters, List<EpubChapter> into) {
    for (final chapter in chapters ?? const <EpubChapter>[]) {
      into.add(chapter);
      _flatten(chapter.SubChapters, into);
    }
  }

  static void _addFileChapters(
    List<EpubChapter> group,
    List<BookChapter> result,
  ) {
    final anchored = group.any((c) => c.Anchor != null);
    if (group.length == 1 || !anchored) {
      _addChapter(result, group.first, _paragraphs(group.first.HtmlContent));
      return;
    }
    final sections = _splitByAnchors(
      group.first.HtmlContent,
      group.map((c) => c.Anchor).toList(),
    );
    for (var k = 0; k < group.length; k++) {
      _addChapter(result, group[k], sections[k]);
    }
  }

  static void _addChapter(
    List<BookChapter> result,
    EpubChapter chapter,
    List<String> paragraphs,
  ) {
    if (paragraphs.isEmpty) return;
    result.add(
      BookChapter(
        title: _titleOf(chapter, result.length),
        paragraphs: paragraphs,
      ),
    );
  }

  static void _addRawChapters(EpubBook epub, List<BookChapter> result) {
    for (final entry
        in epub.Content?.Html?.values ?? const <EpubTextContentFile>[]) {
      final paragraphs = _paragraphs(entry.Content);
      if (paragraphs.isEmpty) continue;
      result.add(
        BookChapter(
          title: 'Chapter ${result.length + 1}',
          paragraphs: paragraphs,
        ),
      );
    }
  }

  static String _titleOf(EpubChapter chapter, int position) {
    final title = chapter.Title?.trim();
    return title == null || title.isEmpty ? 'Chapter ${position + 1}' : title;
  }

  static List<List<String>> _splitByAnchors(
    String? html,
    List<String?> anchors,
  ) {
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
      current = _sectionAt(element, indexOfAnchor) ?? current;
      if (current >= 0) _addBlock(element, sections[current]);
    }
    return sections;
  }

  static int? _sectionAt(dom.Element element, Map<String, int> indexOfAnchor) {
    final id = element.attributes['id'] ?? element.attributes['name'];
    return id == null ? null : indexOfAnchor[id];
  }

  static void _addBlock(dom.Element element, List<String> section) {
    if (!element.matches(_blockSelector)) return;
    final text = _clean(element);
    if (text.length > 1) section.add(text);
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
