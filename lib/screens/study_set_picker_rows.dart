part of 'flashcards_tab.dart';

Widget _setRow(
  BuildContext context,
  StudyMode mode,
  String title,
  List<CapturedWord> words,
) {
  final ready = words.where((word) => word.hasTranslation).toList();
  final needsChoices =
      mode == StudyMode.quiz &&
      ready.map((word) => word.translation!.trim()).toSet().length < 2;
  final enabled = ready.isNotEmpty && !needsChoices;
  return SetTile(
    title: title,
    subtitle: ready.isEmpty
        ? 'Needs a translation'
        : needsChoices
        ? 'Needs two different translations'
        : counted(ready.length, 'word'),
    icon: Icons.play_arrow_outlined,
    onTap: enabled
        ? () => launchStudy(context, ready, mode, title: title, fromSets: true)
        : null,
  );
}
