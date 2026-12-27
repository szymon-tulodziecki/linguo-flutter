import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../data/captured_word.dart';
import '../data/review_mode.dart';
import '../data/session_summary.dart';
import '../theme/app_theme.dart';
import '../theme/eink_theme.dart';
import '../widgets/learning/card_design.dart';
import '../widgets/learning/flashcard_controls.dart';
import '../widgets/learning/session_message.dart';
import '../widgets/learning/session_summary_view.dart';
import '../widgets/learning/study_card.dart';
import '../app/study_scope.dart';
import '../services/study.dart';

class ReviewSessionScreen extends StatefulWidget {
  const ReviewSessionScreen({
    super.key,
    this.loadWords,
    this.title,
    this.fromSets = false,
  });
  final Future<List<CapturedWord>> Function()? loadWords;
  final String? title;
  final bool fromSets;

  @override
  State<ReviewSessionScreen> createState() => _ReviewSessionScreenState();
}

class _ReviewSessionScreenState extends State<ReviewSessionScreen> {
  late final Study _study = StudyScope.of(context);
  final _pages = PageController();
  List<CapturedWord>? _words;
  int _index = 0;
  bool _flipped = false;
  bool _loadFailed = false;
  final _seen = <String>{};
  SessionSummary? _summary;
  CardDesign get _design =>
      CardDesign.values.byName(_study.preferences.cardDesign);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final words = await (widget.loadWords ?? _study.words.load)();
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

  void _flip() {
    setState(() => _flipped = !_flipped);
    if (_flipped) unawaited(_saveSeen(_words![_index]));
  }

  Future<void> _saveSeen(CapturedWord word) async {
    if (!_seen.add(word.identity)) return;
    try {
      await _study.words.savePractice(word, ReviewMode.flashcards);
    } catch (_) {
      _seen.remove(word.identity);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save. Try again.')),
      );
    }
  }

  void _next() {
    final words = _words!;
    if (_index < words.length - 1) return _move(1);
    setState(() => _summary = SessionSummary.flashcards(words, _seen));
  }

  void _move(int delta) {
    final next = _index + delta;
    if (!_pages.hasClients || next < 0 || next >= (_words?.length ?? 0)) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _pages.jumpToPage(next);
      return;
    }
    _pages.animateToPage(
      next,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.title ?? 'Flashcards')),
    body: _body(),
  );

  Widget _body() {
    final summary = _summary;
    final words = _words;
    if (summary != null) {
      return SessionSummaryView(summary: summary, fromSets: widget.fromSets);
    }
    if (_loadFailed) {
      return const SessionMessage(
        title: 'Could not load cards',
        message: 'Go back and try opening this set again.',
      );
    }
    if (words == null) return const Center(child: CircularProgressIndicator());
    if (words.isEmpty) {
      return const SessionMessage(
        title: 'No cards yet',
        message: 'Save a translated word while reading.',
      );
    }
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () => _move(-1),
        const SingleActivator(LogicalKeyboardKey.arrowRight): () => _move(1),
        const SingleActivator(LogicalKeyboardKey.space): _flip,
      },
      child: Focus(autofocus: true, child: SafeArea(child: _deck(words))),
    );
  }

  Widget _deck(List<CapturedWord> words) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
        child: Row(
          spacing: 14,
          children: [
            Expanded(
              child: LinearProgressIndicator(
                value: (_index + 1) / words.length,
                minHeight: 6,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            Text(
              '${_index + 1} of ${words.length}',
              style: labelStyle.copyWith(
                fontSize: 14,
                color: paperInk(context, slate),
              ),
            ),
          ],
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
          itemBuilder: (context, index) => _card(words, index),
        ),
      ),
      FlashcardControls(
        last: _index == words.length - 1,
        onFlip: _flip,
        onPrevious: _index == 0 ? null : () => _move(-1),
        onNext: _next,
      ),
    ],
  );

  Widget _card(List<CapturedWord> words, int index) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: AspectRatio(
          aspectRatio: 2 / 3,
          child: StudyCard(
            word: words[index],
            flipped: index == _index && _flipped,
            design: _design,
            onFlip: _flip,
          ),
        ),
      ),
    ),
  );
}
