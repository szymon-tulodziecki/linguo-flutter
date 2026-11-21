import 'dart:io';

import 'package:flutter/material.dart';

import '../../data/library_book.dart';
import '../../theme/app_theme.dart';
import '../../theme/eink_theme.dart';
import '../../theme/surface_layout.dart';
import 'printed_cover.dart';

const _coverPalette = [coral, teal, sun, sky];

Color coverColour(String title) =>
    _coverPalette[title.hashCode.abs() % _coverPalette.length];

class BookCover extends StatelessWidget {
  const BookCover({
    super.key,
    required this.book,
    required this.width,
    required this.height,
    this.fit = BoxFit.cover,
  });

  final LibraryBook book;
  final double width;
  final double height;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final path = book.coverPath;
    final eink = isEink(context);
    final radius = BorderRadius.circular(5);

    final shadow = eink
        ? const <BoxShadow>[]
        : [
            BoxShadow(
              color: ink.withValues(alpha: 0.18),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ];

    if (path != null && File(path).existsSync()) {
      Widget image = Image.file(
        File(path),
        width: width,
        height: height,
        fit: fit,
      );
      if (eink) {
        image = ColorFiltered(colorFilter: einkGrayscale, child: image);
      }
      return Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: shadow,
          border: eink ? Border.all(color: Colors.black) : null,
        ),
        child: ClipRRect(borderRadius: radius, child: image),
      );
    }

    final color = eink ? Colors.black : coverColour(book.title);
    if (isTabletSurface(context) && width >= 60) {
      return SizedBox(
        width: width,
        height: height,
        child: PrintedCover(book: book, color: color),
      );
    }
    final letter = book.title.trim().isEmpty
        ? '?'
        : book.title.trim().characters.first.toUpperCase();

    return Container(
      width: width,
      height: height,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        borderRadius: radius,
        boxShadow: shadow,
      ),
      child: Text(
        letter,
        style: TextStyle(
          fontFamily: bookFont,
          fontSize: width * 0.5,
          fontWeight: FontWeight.w700,
          color: page,
        ),
      ),
    );
  }
}
