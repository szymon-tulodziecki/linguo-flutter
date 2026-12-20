import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../data/captured_word.dart';
import '../data/review_mode.dart';
import '../data/session_summary.dart';
import '../data/study_mode.dart';
import '../theme/app_theme.dart';
import '../widgets/learning/card_design.dart';
import '../widgets/learning/flashcard_controls.dart';
import '../widgets/learning/session_message.dart';
import '../widgets/learning/session_summary_view.dart';
import '../widgets/learning/study_card.dart';
import '../app/study_scope.dart';
import '../services/review_scheduler.dart';
import '../services/study.dart';

class ReviewSessionScreen extends StatefulWidget {
  const ReviewSessionScreen({
    super.key,
    this.loadWords,
    this.title,
    this.fromSets = false,
    this.saveReview,
  });
  final Future<List<CapturedWord>> Function()? loadWords;
  final Future<void> Function(CapturedWord)? saveReview;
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
  final _knew = <int, bool>{};
  final _saved = <(String, bool)>{};
  bool _saving = false;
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

  void _flip() => setState(() => _flipped = !_flipped);

  Future<void> _grade(bool knew) async {
    if (_saving) return;
    final index = _index;
    final counts = !knew || knewItCounts(_words![index], _study.account.words);
    if (counts && !await _saveAnswer(index, knew)) return;
    if (!mounted) return;
    _knew[index] = knew;
    if (_index == index) _next();
  }

  Future<bool> _saveAnswer(int index, bool knew) async {
    final words = _words!;
    final word = words[index];
    if (!_saved.add((word.identity, knew))) return true;
    setState(() => _saving = true);
    try {
      final graded = ReviewScheduler.grade(word, knew);
      await (widget.saveReview ?? _saveFlashcardReview)(graded);
      words[index] = graded;
      return true;
    } catch (_) {
      _saved.remove((word.identity, knew));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not save. Try again.')),
        );
      }
      return false;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _saveFlashcardReview(CapturedWord graded) =>
      _study.words.saveReview(graded, ReviewMode.flashcards);

  void _next() {
    if (_saving) return;
    final words = _words!;
    if (_index < words.length - 1) return _move(1);
    setState(() => _summary = SessionSummary.flashcards(words, _knew));
  }

  void _practiseAgain(List<CapturedWord> words) {
    if (_pages.hasClients) _pages.jumpToPage(0);
    setState(() {
      _words = [...words];
      _knew.clear();
      _saved.clear();
      _summary = null;
      _index = 0;
      _flipped = false;
    });
  }

  void _move(int delta) {
    if (_saving) return;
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
      return SessionSummaryView(
        summary: summary,
        fromSets: widget.fromSets,
        onPractiseAgain: () => _practiseAgain(summary.practiseAgain),
      );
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
        const SingleActivator(LogicalKeyboardKey.keyY): () {
          if (_flipped) _grade(true);
        },
        const SingleActivator(LogicalKeyboardKey.keyN): () {
          if (_flipped) _grade(false);
        },
        const SingleActivator(LogicalKeyboardKey.space): _flip,
      },
      child: Focus(autofocus: true, child: SafeArea(child: _deck(words))),
    );
  }

  Widget _deck(List<CapturedWord> words) => Column(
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
          physics: _saving ? const NeverScrollableScrollPhysics() : null,
          onPageChanged: (index) => setState(() {
            _index = index;
            _flipped = false;
          }),
          itemBuilder: (context, index) => _card(words, index),
        ),
      ),
      const Text(
        'Tap to flip · swipe to browse without grading',
        style: TextStyle(color: slate, fontSize: 13),
      ),
      FlashcardControls(
        flipped: _flipped,
        last: _index == words.length - 1,
        onFlip: _flip,
        onGrade: _grade,
        onPrevious: _index == 0 ? null : () => _move(-1),
        onNext: _next,
      ),
      const SizedBox(height: 16),
    ],
  );

  Widget _card(List<CapturedWord> words, int index) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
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
  );
}
