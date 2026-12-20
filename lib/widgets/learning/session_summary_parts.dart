part of 'session_summary_view.dart';

const List<Color> _accents = [coral, sun, slate];

BoxDecoration _card(BuildContext context, {double radius = 16}) =>
    BoxDecoration(
      color: isEink(context) ? Colors.white : glassFill,
      border: Border.all(color: paperInk(context, rule)),
      borderRadius: BorderRadius.circular(radius),
    );

class _ScoreCard extends StatelessWidget {
  const _ScoreCard({required this.summary});

  final SessionSummary summary;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _card(context, radius: 22),
      child: Row(
        children: [
          SizedBox.square(
            dimension: 92,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ExcludeSemantics(
                  child: CircularProgressIndicator(
                    value: summary.score,
                    strokeWidth: 9,
                    strokeCap: StrokeCap.round,
                    color: paperInk(context, coral),
                    backgroundColor: isEink(context)
                        ? const Color(0xFFDDDDDD)
                        : const Color(0xFFE7EDE4),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '${(summary.score * 100).round()}%',
                      style: TextStyle(
                        fontFamily: bookFont,
                        fontSize: 24,
                        color: paperInk(context, ink),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Set complete',
                  style: TextStyle(
                    fontFamily: 'IBMPlexMono',
                    fontSize: 11,
                    letterSpacing: 1.6,
                    color: paperInk(context, slate),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  summary.headline,
                  style: TextStyle(
                    fontFamily: bookFont,
                    fontSize: 26,
                    height: 1.15,
                    color: paperInk(context, ink),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  summary.verdict,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: paperInk(context, slate),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, required this.accent});

  final String label;
  final int value;
  final Color accent;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
      decoration: _card(context, radius: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 18,
            height: 4,
            decoration: BoxDecoration(
              color: paperInk(context, accent),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$value',
            style: TextStyle(
              fontFamily: bookFont,
              fontSize: 26,
              color: paperInk(context, ink),
            ),
          ),
          Text(
            label,
            style: TextStyle(fontSize: 12, color: paperInk(context, slate)),
          ),
        ],
      ),
    ),
  );
}

class _MissedRow extends StatelessWidget {
  const _MissedRow({required this.word});

  final MissedWord word;

  List<Widget> _lines(BuildContext context, {required bool clip}) {
    Widget line(String text, TextStyle style) => Text(
      text,
      maxLines: clip ? 1 : null,
      overflow: clip ? TextOverflow.ellipsis : null,
      style: style,
    );
    final quiet = TextStyle(fontSize: 13, color: paperInk(context, slate));
    return [
      line(
        word.answer,
        TextStyle(
          fontFamily: bookFont,
          fontSize: 18,
          color: paperInk(context, ink),
        ),
      ),
      line(word.prompt, quiet),
      line(
        word.given.isEmpty
            ? 'Didn’t know'
            : 'Your answer: ${word.given.join(', ')}',
        quiet.copyWith(color: paperInk(context, const Color(0xFF986C2F))),
      ),
    ];
  }

  void _showAll(BuildContext context) => showDialog<void>(
    context: context,
    builder: (dialog) => AlertDialog(
      scrollable: true,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: _lines(context, clip: false),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialog),
          child: const Text('Close'),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final paged = isEink(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: paged ? () => _showAll(context) : null,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: _card(context, radius: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: _lines(context, clip: paged),
            ),
          ),
        ),
      ),
    );
  }
}
