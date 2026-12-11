part of 'typing_review_screen.dart';

const _roomyHeight = 380.0;
const _counterHeight = 240.0;

bool _tight(BuildContext context) =>
    isEink(context) ||
    MediaQuery.viewInsetsOf(context).bottom > 0 ||
    MediaQuery.sizeOf(context).height < shortScreenHeight;

PreferredSizeWidget? _progressBar(TypingSession? session) {
  if (session == null || session.total == 0) return null;
  return PreferredSize(
    preferredSize: const Size.fromHeight(4),
    child: LinearProgressIndicator(
      value: session.completed / session.total,
      minHeight: 4,
    ),
  );
}
