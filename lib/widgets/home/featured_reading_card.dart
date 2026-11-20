import 'package:flutter/material.dart';

import '../../data/library_book.dart';
import '../../theme/app_theme.dart';
import '../../theme/surface_layout.dart';
import '../library/book_cover.dart';

class FeaturedReadingCard extends StatelessWidget {
  const FeaturedReadingCard({
    super.key,
    this.book,
    required this.onRead,
    required this.onLibrary,
  });
  final LibraryBook? book;
  final VoidCallback onRead, onLibrary;

  @override
  Widget build(BuildContext context) {
    final current = book;
    return Container(
      constraints: const BoxConstraints(minHeight: 300),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: coral,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                current == null ? 'A PLACE TO BEGIN' : 'ON YOUR NIGHTSTAND',
                style: TextStyle(
                  fontFamily: 'IBMPlexMono',
                  fontSize: tabletTextSize(context, 10),
                  letterSpacing: 1.6,
                  color: Color(0xFFCFD9CB),
                ),
              ),
              const SizedBox(height: 18),
              if (current == null) ...[
                Text(
                  'Bring your first\nbook to the shelf.',
                  style: TextStyle(
                    fontFamily: bookFont,
                    fontSize: tabletTextSize(context, 27),
                    height: 1.2,
                    color: cream,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Import an EPUB, settle in, and keep every useful word you meet.',
                  style: TextStyle(
                    color: const Color(0xFFCFD9CB),
                    height: 1.5,
                    fontSize: tabletTextSize(context, 14),
                  ),
                ),
              ] else ...[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    BookCover(book: current, width: 96, height: 144),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            current.title,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: bookFont,
                              fontSize: tabletTextSize(context, 23),
                              height: 1.2,
                              color: cream,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            current.author,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Color(0xFFCFD9CB),
                              fontSize: tabletTextSize(context, 13),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Text(
                  '${current.percentRead}% read · Chapter ${current.lastChapter + 1}',
                  style: TextStyle(
                    fontSize: tabletTextSize(context, 12),
                    color: Color(0xFFCFD9CB),
                  ),
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: current.percentRead / 100,
                  minHeight: 3,
                  color: sun,
                  backgroundColor: Colors.white24,
                ),
              ],
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: cream,
                foregroundColor: ink,
              ),
              onPressed: current == null ? onLibrary : onRead,
              icon: Icon(
                current == null ? Icons.add : Icons.arrow_forward,
                size: 20,
              ),
              label: Text(current == null ? 'Add EPUB' : 'Resume'),
            ),
          ),
        ],
      ),
    );
  }
}
