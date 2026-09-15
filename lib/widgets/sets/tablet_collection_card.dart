import 'package:flutter/material.dart';

import '../../data/library_book.dart';
import '../../data/word_collection.dart';
import '../../theme/app_theme.dart';
import '../library/book_cover.dart';

class TabletCollectionCard extends StatelessWidget {
  const TabletCollectionCard({
    super.key,
    required this.collection,
    required this.sets,
    required this.onOpen,
    this.book,
  });
  final WordCollection collection;
  final int sets;
  final LibraryBook? book;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final cover =
        book ??
        LibraryBook(
          id: collection.id,
          title: collection.title,
          author: '',
          fileName: '',
          directory: '',
          chapterCount: 0,
        );
    final word = collection.words.first;
    return Material(
      color: glassFill,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: rule),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  BookCover(book: cover, width: 66, height: 98),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${word.sourceLanguage.toUpperCase()} → ${word.targetLanguage.toUpperCase()}',
                          style: const TextStyle(
                            fontFamily: 'IBMPlexMono',
                            fontSize: 10,
                            color: slate,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          collection.title,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: bookFont,
                            fontSize: 20,
                            height: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                '${collection.words.length} words · $sets ${sets == 1 ? 'set' : 'sets'}',
                style: const TextStyle(color: slate, fontSize: 12),
              ),
              const Spacer(),
              const Divider(height: 22),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      collection.due == 0
                          ? 'Explore collection'
                          : '${collection.due} words to revisit',
                      style: const TextStyle(
                        color: coral,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const Icon(Icons.arrow_forward, size: 18, color: coral),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
