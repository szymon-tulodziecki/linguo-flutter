import 'package:flutter/material.dart';

import '../data/captured_word.dart';
import '../data/word_collection.dart';
import '../widgets/language_pair.dart';
import '../services/word_service.dart';
import '../theme/app_theme.dart';
import '../widgets/language_picker.dart';
import '../widgets/playful.dart';
import 'collection_screen.dart';

class SetsScreen extends StatefulWidget {
  const SetsScreen({super.key, this.loadWords});
  final Future<List<CapturedWord>> Function()? loadWords;
  @override
  State<SetsScreen> createState() => _SetsScreenState();
}

class _SetsScreenState extends State<SetsScreen> {
  List<CapturedWord>? _words;
  SetSort _sort = SetSort.recent;
  String _query = '';
  @override
  void initState() {
    super.initState();
    _reload();
    WordService.revision.addListener(_reload);
  }

  @override
  void dispose() {
    WordService.revision.removeListener(_reload);
    super.dispose();
  }

  Future<void> _reload() async {
    final words = await (widget.loadWords ?? WordService.load)();
    if (mounted) setState(() => _words = words);
  }

  @override
  Widget build(BuildContext context) {
    final collections = WordCollection.group(_words ?? [], sort: _sort)
        .where((c) => c.title.toLowerCase().contains(_query.toLowerCase()))
        .toList();
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Sets'),
        actions: const [LanguageButton()],
      ),
      body: _words == null
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _reload,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(24),
                children: [
                  const Text(
                    'Your books. Your vocabulary.',
                    style: TextStyle(fontFamily: bookFont, fontSize: 24),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Each book becomes a collection. Learn it in sets of up to 20 words.',
                    style: TextStyle(color: slate),
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    onChanged: (value) => setState(() => _query = value),
                    decoration: const InputDecoration(
                      hintText: 'Find a book',
                      prefixIcon: Icon(Icons.search),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButton<SetSort>(
                    value: _sort,
                    isExpanded: true,
                    items: const [
                      DropdownMenuItem(
                        value: SetSort.recent,
                        child: Text('Recently added'),
                      ),
                      DropdownMenuItem(
                        value: SetSort.title,
                        child: Text('Book title · A–Z'),
                      ),
                      DropdownMenuItem(
                        value: SetSort.due,
                        child: Text('Most words due'),
                      ),
                    ],
                    onChanged: (value) => setState(() => _sort = value!),
                  ),
                  const SizedBox(height: 16),
                  if (collections.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 40),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.collections_bookmark_outlined,
                            size: 44,
                            color: teal,
                          ),
                          const SizedBox(height: 20),
                          Text(
                            _words!.isEmpty
                                ? 'No sets yet'
                                : 'No matching books',
                            style: const TextStyle(fontSize: 20),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Save words while reading. We’ll organise them for you.',
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  for (final collection in collections)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Glass(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => CollectionScreen(
                              id: collection.id,
                              title: collection.title,
                              loadWords: widget.loadWords,
                            ),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            LanguagePair(
                              source: collection.words.first.sourceLanguage,
                              target: collection.words.first.targetLanguage,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              collection.title,
                              style: const TextStyle(
                                fontFamily: bookFont,
                                fontSize: 23,
                              ),
                            ),
                            const SizedBox(height: 16),
                            LinearProgressIndicator(
                              value: collection.known / collection.words.length,
                              minHeight: 3,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              '${collection.words.length} words · ${collection.batches.length} sets · ${collection.due} due',
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Open collection →',
                              style: TextStyle(
                                color: coral,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}
