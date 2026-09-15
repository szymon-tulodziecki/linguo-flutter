import 'package:flutter/material.dart';

import '../../data/library_book.dart';
import '../../data/word_collection.dart';
import '../../services/study_preferences.dart';
import '../../screens/collection_screen.dart';
import '../../screens/study_launcher.dart';
import '../../data/captured_word.dart';
import '../../theme/app_theme.dart';
import '../../theme/eink_theme.dart';
import '../../theme/surface_layout.dart';
import 'tablet_collection_card.dart';
import '../library/book_cover.dart';
import '../language_pair.dart';
import '../playful.dart';

class CollectionTile extends StatelessWidget {
  const CollectionTile({
    super.key,
    required this.collection,
    this.mode = StudyMode.typing,
    this.loadWords,
    this.book,
  });
  final WordCollection collection;
  final LibraryBook? book;
  final StudyMode mode;
  final Future<List<CapturedWord>> Function()? loadWords;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: studyPreferences,
    builder: (context, _) {
      final options = studyPreferences.collection(collection.id);
      final sets =
          collection.batchesOf(options.size).length + options.copies.length;
      void open() => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => CollectionScreen(
            id: collection.id,
            title: collection.title,
            loadWords: loadWords,
            initialMode: mode,
          ),
        ),
      );
      if (isTabletSurface(context)) {
        return TabletCollectionCard(
          collection: collection,
          sets: sets,
          book: book,
          onOpen: open,
        );
      }
      return Glass(
        padding: EdgeInsets.all(isEink(context) ? 12 : 20),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => CollectionScreen(
              id: collection.id,
              title: collection.title,
              loadWords: loadWords,
              initialMode: mode,
            ),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isEink(context)) ...[
              Row(
                children: [
                  _Cover(title: collection.title, book: book),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      collection.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: bookFont,
                        fontSize: 18,
                      ),
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '${collection.words.length} words · $sets sets · ${collection.due} due',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 4),
              Text(
                '${collection.words.first.sourceLanguage.toUpperCase()} → ${collection.words.first.targetLanguage.toUpperCase()}',
                style: const TextStyle(fontSize: 12),
              ),
            ] else ...[
              Row(
                children: [
                  const Icon(Icons.collections_bookmark_outlined, color: coral),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'BOOK COLLECTION',
                      style: TextStyle(
                        color: slate,
                        fontSize: 11,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: coral),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                collection.title,
                style: const TextStyle(fontFamily: bookFont, fontSize: 24),
              ),
              const SizedBox(height: 12),
              LanguagePair(
                source: collection.words.first.sourceLanguage,
                target: collection.words.first.targetLanguage,
              ),
              const SizedBox(height: 16),
              Text(
                '${collection.words.length} ${collection.words.length == 1 ? 'word' : 'words'} · $sets ${sets == 1 ? 'set' : 'sets'} · ${collection.due} due',
                style: const TextStyle(color: slate),
              ),
              const SizedBox(height: 8),
              Text(
                'Open collection · ${options.size} words per set',
                style: const TextStyle(
                  color: coral,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ],
        ),
      );
    },
  );
}

class _Cover extends StatelessWidget {
  const _Cover({required this.title, this.book});
  final String title;
  final LibraryBook? book;

  @override
  Widget build(BuildContext context) {
    final source = book;
    if (source != null) {
      return BookCover(book: source, width: 26, height: 38);
    }
    final letter = title.trim().isEmpty
        ? '?'
        : title.trim().characters.first.toUpperCase();
    return Container(
      width: 26,
      height: 38,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isEink(context) ? Colors.black : coverColour(title),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        letter,
        style: const TextStyle(
          fontFamily: bookFont,
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: page,
        ),
      ),
    );
  }
}
