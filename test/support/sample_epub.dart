import 'dart:convert';

import 'package:archive/archive.dart';

const _container =
    '<container xmlns="urn:oasis:names:tc:opendocument:xmlns:container">'
    '<rootfiles><rootfile full-path="book.opf" '
    'media-type="application/oebps-package+xml"/></rootfiles></container>';

String tocPoint(int number, [String inner = '']) =>
    '<navPoint id="n$number"><navLabel><text>Chapter $number</text></navLabel>'
    '<content src="page.xhtml"/>$inner</navPoint>';

List<int> epub({
  Map<String, List<int>> images = const {},
  Map<String, List<int>> extra = const {},
  String? cover,
  String? points,
}) {
  final items = [
    for (final name in images.keys)
      '<item id="$name" href="$name" media-type="image/png"/>',
  ].join();
  final meta = cover == null ? '' : '<meta name="cover" content="$cover"/>';
  final files = {
    'META-INF/container.xml': utf8.encode(_container),
    'book.opf': utf8.encode(
      '<package xmlns="http://www.idpf.org/2007/opf" version="2.0">'
      '<metadata xmlns:dc="http://purl.org/dc/elements/1.1/">'
      '<dc:title>Lantern</dc:title>$meta</metadata><manifest>'
      '<item id="ncx" href="toc.ncx" media-type="application/x-dtbncx+xml"/>'
      '<item id="page" href="page.xhtml" media-type="application/xhtml+xml"/>'
      '$items</manifest>'
      '<spine toc="ncx"><itemref idref="page"/></spine></package>',
    ),
    'toc.ncx': utf8.encode(
      '<ncx xmlns="http://www.daisy.org/z3986/2005/ncx/" version="2005-1">'
      '<head/><docTitle><text>Lantern</text></docTitle>'
      '<navMap>${points ?? tocPoint(1)}</navMap></ncx>',
    ),
    'page.xhtml': utf8.encode('<html><body><p>A lantern.</p></body></html>'),
    ...images,
    ...extra,
  };
  final archive = Archive();
  for (final MapEntry(key: name, value: bytes) in files.entries) {
    archive.addFile(ArchiveFile(name, bytes.length, bytes));
  }
  return ZipEncoder().encode(archive)!;
}

List<int> corrupt(List<int> bytes, String name) {
  final damaged = [...bytes];
  final header = ZipDirectory.read(InputStream(bytes)).fileHeaders
      .singleWhere((entry) => entry.filename == name);
  final start =
      header.localHeaderOffset! + 30 + utf8.encode(header.filename).length;
  damaged.fillRange(start, start + header.compressedSize!, 0xff);
  return damaged;
}
