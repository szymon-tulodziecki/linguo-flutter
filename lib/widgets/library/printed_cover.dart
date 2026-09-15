import 'package:flutter/material.dart';

import '../../data/library_book.dart';
import '../../theme/app_theme.dart';

/// A typeset cloth-cover fallback for EPUBs without embedded artwork.
class PrintedCover extends StatelessWidget {
  const PrintedCover({super.key, required this.book, required this.color});
  final LibraryBook book;
  final Color color;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final foreground = color.computeLuminance() > .35 ? ink : cream;
      return ExcludeSemantics(
        child: Container(
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(5),
            boxShadow: [
              BoxShadow(
                color: ink.withValues(alpha: .16),
                blurRadius: 12,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Container(
            margin: EdgeInsets.fromLTRB(box.maxWidth * .1, 10, 8, 10),
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              border: Border.all(color: foreground.withValues(alpha: .4)),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.auto_stories_outlined,
                  size: box.maxWidth * .17,
                  color: foreground,
                ),
                const SizedBox(height: 6),
                Expanded(
                  child: Center(
                    child: RichText(
                      textAlign: TextAlign.center,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      text: TextSpan(
                        text: book.title,
                        style: TextStyle(
                          fontFamily: bookFont,
                          fontSize: box.maxWidth * .12,
                          height: 1.25,
                          color: foreground,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                RichText(
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  text: TextSpan(
                    text: book.author,
                    style: TextStyle(
                      fontFamily: uiFont,
                      fontSize: box.maxWidth * .075,
                      color: foreground,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
