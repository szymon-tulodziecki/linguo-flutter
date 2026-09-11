import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/captured_word.dart';
import '../services/word_service.dart';
import '../theme/app_theme.dart';
import '../widgets/learning/card_design.dart';
import '../widgets/learning/session_message.dart';
import '../widgets/learning/study_card.dart';

class ReviewSessionScreen extends StatefulWidget {
  const ReviewSessionScreen({super.key, this.loadWords, this.title});
  final Future<List<CapturedWord>> Function()? loadWords;
  final String? title;

  @override
  State<ReviewSessionScreen> createState() => _ReviewSessionScreenState();
}

class _ReviewSessionScreenState extends State<ReviewSessionScreen> {
  final _pages = PageController();
  List<CapturedWord>? _words;
  int _index = 0;
  bool _flipped = false;
  bool _loadFailed = false;
  CardDesign _design = CardDesign.botanical;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      // Browsing includes future-due cards and never grades a review.
      final words = await (widget.loadWords ?? WordService.load)();
      if (mounted) {
        setState(() => _words = words.where((w) => w.hasTranslation).toList());
      }
    } catch (_) {
      if (mounted) setState(() => _loadFailed = true);
    }
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _flip() => setState(() => _flipped = !_flipped);

  void _move(int delta) {
    final next = _index + delta;
    if (!_pages.hasClients || next < 0 || next >= (_words?.length ?? 0)) return;
    _pages.animateToPage(
      next,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final words = _words;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title ?? 'Flashcards')),
      body: _loadFailed
          ? const SessionMessage(
              title: 'Could not load cards',
              message: 'Go back and try opening this set again.',
            )
          : words == null
          ? const Center(child: CircularProgressIndicator())
          : words.isEmpty
          ? const SessionMessage(
              title: 'No cards yet',
              message: 'Save a word and its translation while reading to start your deck.',
            )
          : CallbackShortcuts(
              bindings: {
                const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
                    _move(-1),
                const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
                    _move(1),
                const SingleActivator(LogicalKeyboardKey.space): _flip,
              },
              child: Focus(
                autofocus: true,
                child: SafeArea(
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                        child: Text(
                          '${_index + 1} of ${words.length}',
                          style: const TextStyle(color: slate),
                        ),
                      ),
                      Expanded(
                        child: PageView.builder(
                          controller: _pages,
                          itemCount: words.length,
                          onPageChanged: (index) => setState(() {
                            _index = index;
                            _flipped = false;
                          }),
                          itemBuilder: (context, index) => Padding(
                            padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
                            child: Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 380,
                                ),
                                child: AspectRatio(
                                  aspectRatio: 2 / 3,
                                  child: StudyCard(
                                    word: words[index],
                                    number: index + 1,
                                    flipped: index == _index && _flipped,
                                    design: _design,
                                    onFlip: _flip,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const Text(
                        'Tap to flip · swipe to explore',
                        style: TextStyle(color: slate, fontSize: 13),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            IconButton(
                              tooltip: 'Previous card',
                              onPressed: _index == 0 ? null : () => _move(-1),
                              icon: const Icon(Icons.arrow_back),
                            ),
                            const SizedBox(width: 16),
                            Flexible(
                              child: OutlinedButton.icon(
                                onPressed: _flip,
                                icon: const Icon(Icons.flip_to_front),
                                label: const Text('Flip card'),
                              ),
                            ),
                            const SizedBox(width: 16),
                            IconButton(
                              tooltip: 'Next card',
                              onPressed: _index == words.length - 1
                                  ? null
                                  : () => _move(1),
                              icon: const Icon(Icons.arrow_forward),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        child: CardDesignPicker(
                          selected: _design,
                          onChanged: (design) =>
                              setState(() => _design = design),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
