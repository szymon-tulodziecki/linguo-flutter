class StudyRhythm {
  const StudyRhythm({
    this.every = defaultEvery,
    this.newWords = defaultNewWords,
  });

  factory StudyRhythm.fromPreferences(Map<String, dynamic> data) => StudyRhythm(
    every: everyChoices.contains(data['sessionEvery'])
        ? data['sessionEvery'] as int
        : defaultEvery,
    newWords: newWordChoices.contains(data['newWords'])
        ? data['newWords'] as int
        : defaultNewWords,
  );

  static const everyChoices = [1, 2, 3];
  static const newWordChoices = [5, 10, 15, 20, 30];
  static const defaultEvery = 2;
  static const defaultNewWords = 10;

  final int every;
  final int newWords;
}
