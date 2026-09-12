import 'package:flutter/material.dart';

import '../../data/word_collection.dart';
import '../../services/study_preferences.dart';
import '../../screens/collection_screen.dart';
import '../../screens/study_launcher.dart';
import '../../data/captured_word.dart';
import '../../theme/app_theme.dart';
import '../language_pair.dart';
import '../playful.dart';

class CollectionTile extends StatelessWidget {
  const CollectionTile({
    super.key,
    required this.collection,
    this.mode = StudyMode.typing,
    this.loadWords,
  });
  final WordCollection collection;
  final StudyMode mode;
  final Future<List<CapturedWord>> Function()? loadWords;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: studyPreferences,
    builder: (context, _) {
      final options = studyPreferences.collection(collection.id);
      final sets =
          collection.batchesOf(options.size).length + options.copies.length;
      return Glass(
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
              style: const TextStyle(color: coral, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      );
    },
  );
}
