import 'package:flutter/widgets.dart';

import '../services/study.dart';

class StudyScope extends InheritedWidget {
  const StudyScope({super.key, required this.study, required super.child});

  final Study study;

  static Study of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<StudyScope>()?.study ??
      Study.detached;

  @override
  bool updateShouldNotify(StudyScope oldWidget) =>
      !identical(study, oldWidget.study);
}
