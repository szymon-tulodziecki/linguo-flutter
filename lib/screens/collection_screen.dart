import 'package:flutter/material.dart';

import '../data/captured_word.dart';
import '../data/word_collection.dart';
import '../services/word_service.dart';
import '../theme/app_theme.dart';
import '../widgets/sets/batch_card.dart';

class CollectionScreen extends StatefulWidget {
  const CollectionScreen({
    super.key,
    required this.id,
    required this.title,
    this.loadWords,
  });
  final String id;
  final String title;
  final Future<List<CapturedWord>> Function()? loadWords;
  @override
  State<CollectionScreen> createState() => _CollectionScreenState();
}

class _CollectionScreenState extends State<CollectionScreen> {
  WordCollection? _collection;
  bool _loaded = false;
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
    if (mounted) {
      setState(() {
        _collection = WordCollection.group(words)
            .where((c) => c.id == widget.id)
            .firstOrNull;
        _loaded = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final batches = _collection?.batches ?? <List<CapturedWord>>[];
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const Text(
                  'One small set at a time',
                  style: TextStyle(fontFamily: bookFont, fontSize: 25),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Start with typing, then switch to flashcards or a quick quiz.',
                  style: TextStyle(color: slate),
                ),
                const SizedBox(height: 24),
                if (batches.isEmpty) const Text('This collection is empty.'),
                for (var i = 0; i < batches.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: BatchCard(index: i, words: batches[i]),
                  ),
              ],
            ),
    );
  }
}
