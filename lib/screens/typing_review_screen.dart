import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/captured_word.dart';
import '../services/typing_session.dart';
import '../services/word_service.dart';
import '../services/study_account.dart';
import '../widgets/learning/session_message.dart';
import '../widgets/learning/typing_prompt.dart';

class TypingReviewScreen extends StatefulWidget {
  const TypingReviewScreen({
    super.key,
    this.loadDue,
    this.saveReview,
    this.title,
    this.requireCorrection,
  });
  final Future<List<CapturedWord>> Function()? loadDue;
  final Future<void> Function(CapturedWord)? saveReview;
  final String? title;
  final bool? requireCorrection;

  @override
  State<TypingReviewScreen> createState() => _TypingReviewScreenState();
}

class _TypingReviewScreenState extends State<TypingReviewScreen> {
  final _input = TextEditingController();
  final _focus = FocusNode();
  TypingSession? _session;
  bool _loadFailed = false;
  bool _correctionError = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final words = await (widget.loadDue ?? WordService.due)();
      if (mounted) {
        setState(
          () => _session = TypingSession(
            words,
            save: widget.saveReview ?? WordService.saveReview,
            requireCorrection:
                widget.requireCorrection ?? studyPreferences.retypeMistakes,
          ),
        );
      }
    } catch (_) {
      if (mounted) setState(() => _loadFailed = true);
    }
  }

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

  Future<void> _submit() async {
    final session = _session!;
    if (session.saving) return;
    if (session.correct != null) {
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
      return;
    }
    final saving = session.submit(
      _input.text,
      unknown: _input.text.trim().isEmpty,
    );
    setState(() {});
    try {
      await saving;
      if (mounted) {
        final retype = session.correct == false && session.requireCorrection;
        setState(() {
          if (retype) _input.clear();
        });
        if (retype) _showAnswerField();
        HapticFeedback.lightImpact();
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save. Try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = _session;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title ?? 'Type it out'),
        bottom: session == null || session.total == 0
            ? null
            : PreferredSize(
                preferredSize: const Size.fromHeight(4),
                child: LinearProgressIndicator(
                  value: session.completed / session.total,
                  minHeight: 4,
                ),
              ),
      ),
      body: _loadFailed
          ? const SessionMessage(
              title: 'Could not load words',
              message: 'Go back and try opening this set again.',
            )
          : session == null
          ? const Center(child: CircularProgressIndicator())
          : session.current == null
          ? SessionMessage(
              title: session.finished ? 'Set complete' : 'Nothing due',
              message: session.finished
                  ? 'All ${session.total} words correct.'
                  : 'No words to practise.',
              completed: session.finished,
            )
          : SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                '${session.completed} / ${session.total} words learned',
                              ),
                              SizedBox(
                                height:
                                    MediaQuery.viewInsetsOf(context).bottom > 0
                                    ? 8
                                    : 20,
                              ),
                              TypingPrompt(
                                word: session.current!,
                                input: _input,
                                focus: _focus,
                                correct: session.correct,
                                busy: session.saving,
                                onSubmit: _submit,
                                lastAttempt: session.lastAttempt,
                                copying:
                                    session.correct == false &&
                                    session.requireCorrection,
                                correctionError: _correctionError,
                                onEdit: _correctionError
                                    ? (_) => setState(
                                        () => _correctionError = false,
                                      )
                                    : null,
                              ),
                            ],
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
                        child: ValueListenableBuilder<TextEditingValue>(
                          valueListenable: _input,
                          builder: (context, input, _) => FilledButton(
                            onPressed: session.saving ? null : _submit,
                            child: Text(
                              session.saving
                                  ? 'Saving…'
                                  : session.correct == null
                                  ? (input.text.trim().isEmpty
                                        ? "I don't know"
                                        : 'Check')
                                  : session.correct == false
                                  ? session.requireCorrection
                                        ? 'Confirm correction'
                                        : 'Continue'
                                  : 'Next',
                            ),
                          ),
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
