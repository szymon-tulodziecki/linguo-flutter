import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:image/image.dart' as img;

class SampleBook {
  const SampleBook({
    required this.title,
    required this.author,
    required this.cover,
    required this.accent,
    required this.chapters,
  });

  final String title;
  final String author;
  final int cover;
  final int accent;
  final Map<String, List<String>> chapters;

  String get id => title.toLowerCase().replaceAll(RegExp('[^a-z]+'), '-');

  Uint8List epub() {
    final archive = Archive()
      ..addFile(_stored('mimetype', 'application/epub+zip'))
      ..addFile(_text('META-INF/container.xml', _container))
      ..addFile(_text('OEBPS/content.opf', _package()))
      ..addFile(_text('OEBPS/toc.ncx', _toc()))
      ..addFile(ArchiveFile('OEBPS/cover.png', 0, coverPng()));
    for (final (index, name) in chapters.keys.indexed) {
      archive.addFile(_text('OEBPS/chapter${index + 1}.xhtml', _chapter(name)));
    }
    return Uint8List.fromList(ZipEncoder().encode(archive)!);
  }

  Uint8List coverPng() {
    final image = img.Image(400, 600);
    img.fill(image, cover);
    img.fillRect(image, 24, 24, 375, 575, accent);
    img.fillRect(image, 32, 32, 367, 567, cover);
    img.fillRect(image, 60, 420, 340, 424, accent);
    for (final (line, words) in _titleLines.indexed) {
      img.drawString(image, img.arial_48, 60, 120 + line * 60, words);
    }
    img.drawString(image, img.arial_24, 60, 450, author.toUpperCase());
    return Uint8List.fromList(img.encodePng(image));
  }

  List<String> get _titleLines {
    final lines = <String>[];
    for (final word in title.split(' ')) {
      if (lines.isNotEmpty && (lines.last.length + word.length) < 12) {
        lines[lines.length - 1] = '${lines.last} $word';
      } else {
        lines.add(word);
      }
    }
    return lines;
  }

  String _package() {
    final names = [for (var i = 1; i <= chapters.length; i++) 'chapter$i'];
    return '''<?xml version="1.0" encoding="UTF-8"?>
<package xmlns="http://www.idpf.org/2007/opf" version="2.0" unique-identifier="id">
  <metadata xmlns:dc="http://purl.org/dc/elements/1.1/">
    <dc:identifier id="id">urn:linguo-sample:$id</dc:identifier>
    <dc:title>$title</dc:title>
    <dc:creator>$author</dc:creator>
    <dc:language>en</dc:language>
    <meta name="cover" content="cover"/>
  </metadata>
  <manifest>
    <item id="ncx" href="toc.ncx" media-type="application/x-dtbncx+xml"/>
    <item id="cover" href="cover.png" media-type="image/png"/>
${[for (final name in names) '    <item id="$name" href="$name.xhtml" media-type="application/xhtml+xml"/>'].join('\n')}
  </manifest>
  <spine toc="ncx">
${[for (final name in names) '    <itemref idref="$name"/>'].join('\n')}
  </spine>
</package>''';
  }

  String _toc() {
    final points = [
      for (final (index, name) in chapters.keys.indexed)
        '<navPoint id="p${index + 1}" playOrder="${index + 1}">'
            '<navLabel><text>$name</text></navLabel>'
            '<content src="chapter${index + 1}.xhtml"/></navPoint>',
    ];
    return '''<?xml version="1.0" encoding="UTF-8"?>
<ncx xmlns="http://www.daisy.org/z3986/2005/ncx/" version="2005-1">
  <head><meta name="dtb:uid" content="urn:linguo-sample:$id"/></head>
  <docTitle><text>$title</text></docTitle>
  <navMap>${points.join()}</navMap>
</ncx>''';
  }

  String _chapter(String name) =>
      '''<?xml version="1.0" encoding="UTF-8"?>
<html xmlns="http://www.w3.org/1999/xhtml">
<head><title>$name</title></head>
<body>
<h1>$name</h1>
${[for (final paragraph in chapters[name]!) '<p>$paragraph</p>'].join('\n')}
</body>
</html>''';
}

const _container = '''<?xml version="1.0" encoding="UTF-8"?>
<container version="1.0" xmlns="urn:oasis:names:tc:opendocument:xmlns:container">
  <rootfiles>
    <rootfile full-path="OEBPS/content.opf" media-type="application/oebps-package+xml"/>
  </rootfiles>
</container>''';

ArchiveFile _text(String name, String content) {
  final bytes = utf8.encode(content);
  return ArchiveFile(name, bytes.length, bytes);
}

ArchiveFile _stored(String name, String content) =>
    _text(name, content)..compress = false;
