import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../data/captured_word.dart';
import '../data/review_mode.dart';
import '../data/study_mode.dart';
import '../services/typing_session.dart';
import '../theme/eink_theme.dart';
import '../theme/surface_layout.dart';
import '../widgets/learning/session_message.dart';
import '../widgets/learning/session_summary_view.dart';
import '../widgets/learning/typing_prompt.dart';
import '../widgets/learning/typing_submit_button.dart';
import '../app/study_scope.dart';
import '../services/study.dart';

part 'typing_review_layout.dart';

class TypingReviewScreen extends StatefulWidget {
  const TypingReviewScreen({
    super.key,
    this.loadDue,
    this.saveReview,
    this.requireCorrection,
    this.fromSets = false,
    this.scheduled = true,
  });
  final Future<List<CapturedWord>> Function()? loadDue;
  final Future<void> Function(CapturedWord)? saveReview;
  final bool? requireCorrection;
  final bool fromSets;
  final bool scheduled;

  @override
  State<TypingReviewScreen> createState() => _TypingReviewScreenState();
}

class _TypingReviewScreenState extends State<TypingReviewScreen> {
  late final Study _study = StudyScope.of(context);
  final _input = TextEditingController();
  final _focus = FocusNode();
  TypingSession? _session;
  bool _loadFailed = false;
  bool _needsOtherKeyboard = false;
  bool _correctionError = false;

  @override
  void initState() {
    super.initState();
    if (widget.loadDue == null) _study.translateWaiting();
    _load();
  }

  Future<void> _load() async {
    try {
      final words = await (widget.loadDue ?? _study.words.today)();
      if (!mounted) return;
      final typed = StudyMode.typing.asks(words);
      _needsOtherKeyboard =
          typed.isEmpty && words.any((word) => word.hasTranslation);
      _start(typed);
    } catch (_) {
      if (mounted) setState(() => _loadFailed = true);
    }
  }

  void _start(List<CapturedWord> words) => setState(
    () => _session = TypingSession(
      words,
      save:
          widget.saveReview ??
          (word) => _study.words.saveReview(word, ReviewMode.typing),
      practise: widget.scheduled
          ? null
          : (word, {required correct}) => _study.words.savePractice(
              word,
              ReviewMode.typing,
              correct: correct,
            ),
      requireCorrection:
          widget.requireCorrection ?? _study.preferences.retypeMistakes,
    ),
  );

  @override
  void dispose() {
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _showAnswerField() {
    _focus.requestFocus();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final field = _focus.context;
      if (mounted && field != null && field.mounted) {
        Scrollable.ensureVisible(field);
      }
    });
  }

  void _advance(TypingSession session) {
    if (session.correct == false &&
        session.requireCorrection &&
        !session.copyCorrection(_input.text)) {
      setState(() => _correctionError = true);
      _showAnswerField();
      return;
    }
    setState(() {
      session.next();
      _input.clear();
      _correctionError = false;
    });
    if (session.finished) {
      _focus.unfocus();
    } else {
      _focus.requestFocus();
    }
  }

  Future<void> _check(TypingSession session) async {
    final saving = session.submit(
      _input.text,
      unknown: _input.text.trim().isEmpty,
    );
    setState(() {});
    try {
      await saving;
      if (!mounted) return;
      final retype = session.correct == false && session.requireCorrection;
      setState(() {
        if (retype) _input.clear();
      });
      if (session.correct == false) _showAnswerField();
      unawaited(HapticFeedback.lightImpact());
    } catch (_) {
      if (!mounted) return;
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save. Try again.')),
      );
    }
  }

  Future<void> _submit() async {
    final session = _session!;
    if (session.saving) return;
    if (session.correct != null) return _advance(session);
    await _check(session);
  }

  @override
  Widget build(BuildContext context) {
    final session = _session;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Typing'),
        bottom: _progressBar(session),
      ),
      body: _body(context, session),
    );
  }

  Widget _body(BuildContext context, TypingSession? session) {
    if (_loadFailed) {
      return const SessionMessage(
        title: 'Could not load words',
        message: 'Go back and try opening this set again.',
      );
    }
    if (session == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (session.current != null) return _practice(context, session);
    if (_needsOtherKeyboard) {
      return const SessionMessage(
        title: 'Nothing to type',
        message:
            'These words need another keyboard. '
            'Practise them with Quiz or Flashcards.',
      );
    }
    if (!session.finished) {
      return const SessionMessage(
        title: 'Nothing due',
        message: 'No words to practise.',
      );
    }
    return SessionSummaryView(
      summary: session.summary,
      fromSets: widget.fromSets,
      onPractiseAgain: () => _start(session.summary.practiseAgain),
    );
  }

  Widget _practice(BuildContext context, TypingSession session) {
    final tight = _tight(context);
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: tight
                      ? const EdgeInsets.fromLTRB(24, 8, 24, 8)
                      : const EdgeInsets.all(24),
                  child: _prompt(session, tight),
                ),
              ),
              Padding(
                padding: tight
                    ? const EdgeInsets.fromLTRB(24, 4, 24, 8)
                    : const EdgeInsets.fromLTRB(24, 12, 24, 20),
                child: TypingSubmitButton(
                  session: session,
                  input: _input,
                  onSubmit: _submit,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _prompt(TypingSession session, bool tight) => TypingPrompt(
    word: session.current!,
    compact: tight,
    input: _input,
    focus: _focus,
    correct: session.correct,
    busy: session.saving,
    onSubmit: _submit,
    lastAttempt: session.lastAttempt,
    copying: session.correct == false && session.requireCorrection,
    correctionError: _correctionError,
    onEdit: _correctionError
        ? (_) => setState(() => _correctionError = false)
        : null,
  );
}
