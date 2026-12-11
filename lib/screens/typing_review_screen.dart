import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../data/captured_word.dart';
import '../data/typing_hint.dart';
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
    this.title,
    this.requireCorrection,
    this.fromSets = false,
  });
  final Future<List<CapturedWord>> Function()? loadDue;
  final Future<void> Function(CapturedWord)? saveReview;
  final String? title;
  final bool? requireCorrection;
  final bool fromSets;

  @override
  State<TypingReviewScreen> createState() => _TypingReviewScreenState();
}

class _TypingReviewScreenState extends State<TypingReviewScreen> {
  late final Study _study = StudyScope.of(context);
  final _input = TextEditingController();
  final _focus = FocusNode();
  TypingSession? _session;
  late final _inContext = _study.preferences.typingInContext;
  bool _loadFailed = false;
  bool _correctionError = false;

  @override
  void initState() {
    super.initState();
    if (widget.loadDue == null) _study.translateWaiting();
    _load();
  }

  Future<void> _load() async {
    try {
      final words = await (widget.loadDue ?? _study.words.due)();
      if (mounted) {
        _start(words);
      }
    } catch (_) {
      if (mounted) setState(() => _loadFailed = true);
    }
  }

  void _start(List<CapturedWord> words) => setState(
    () => _session = TypingSession(
      words,
      save: widget.saveReview ?? _study.words.saveReview,
      requireCorrection:
          widget.requireCorrection ?? _study.preferences.retypeMistakes,
      acceptsLemma: (word) => !_inContext || typingSentence(word) == null,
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
        Scrollable.ensureVisible(field, alignment: 1);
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
      if (retype) _showAnswerField();
      HapticFeedback.lightImpact();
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
        title: Text(widget.title ?? 'Type it out'),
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
                child: LayoutBuilder(
                  builder: (context, area) => SingleChildScrollView(
                    padding: tight
                        ? const EdgeInsets.fromLTRB(24, 8, 24, 8)
                        : const EdgeInsets.all(24),
                    child: _prompt(context, session, area, tight),
                  ),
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

  Widget _prompt(
    BuildContext context,
    TypingSession session,
    BoxConstraints area,
    bool tight,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (area.maxHeight >= _counterHeight) ...[
        Text('${session.completed} / ${session.total} words learned'),
        SizedBox(height: tight ? 8 : 20),
      ],
      TypingPrompt(
        word: session.current!,
        inContext: _inContext,
        short:
            area.maxHeight <
            MediaQuery.textScalerOf(context).scale(_roomyHeight),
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
      ),
    ],
  );
}
