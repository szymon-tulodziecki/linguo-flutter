import 'package:flutter/material.dart';

import '../data/captured_word.dart';
import '../data/word_collection.dart';
import '../services/word_service.dart';
import '../theme/app_theme.dart';
import '../widgets/language_picker.dart';
import '../widgets/section_banner.dart';
import '../widgets/sets/collection_tile.dart';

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
                padding: const EdgeInsets.all(20),
                children: [
                  const SectionBanner(
                    title: 'Your books. Your vocabulary.',
                    subtitle: 'Open a collection to study, resize or duplicate its sets.',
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
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.collections_bookmark_outlined,
                            size: 40,
                            color: teal,
                          ),
                          const SizedBox(height: 16),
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
                      child: CollectionTile(
                        collection: collection,
                        loadWords: widget.loadWords,
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}
