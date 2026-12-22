const batchPrefix = 'batch-';

class SetCopy {
  const SetCopy({
    required this.id,
    required this.title,
    required this.words,
    this.automatic = false,
    this.learned = false,
    this.removedAt,
  });

  factory SetCopy.batch(int number, List<String> words) => SetCopy(
    id: '$batchPrefix$number',
    title: 'Set $number',
    words: words,
    automatic: true,
  );

  int? get batchNumber => id.startsWith(batchPrefix)
      ? int.tryParse(id.substring(batchPrefix.length))
      : null;

  final String id;
  final String title;
  final List<String> words;
  final bool automatic;
  final bool learned;
  final DateTime? removedAt;

  bool get fills => automatic && !learned;

  SetCopy copyWith({
    String? title,
    List<String>? words,
    bool? automatic,
    bool? learned,
    DateTime? Function()? removedAt,
  }) => SetCopy(
    id: id,
    title: title ?? this.title,
    words: words ?? this.words,
    automatic: automatic ?? this.automatic,
    learned: learned ?? this.learned,
    removedAt: removedAt == null ? this.removedAt : removedAt(),
  );

  SetCopy duplicate() =>
      SetCopy(id: newSetId(), title: copyTitle(title), words: [...words]);

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'words': words,
    'automatic': automatic,
    if (learned) 'learned': true,
    if (removedAt case final at?) 'removedAt': at.toUtc().toIso8601String(),
  };

  factory SetCopy.fromJson(Map<String, dynamic> json) {
    final id = json['id'] as String;
    final title = json['title'] as String;
    final number = id.startsWith(batchPrefix)
        ? int.tryParse(id.substring(batchPrefix.length))
        : null;
    return SetCopy(
      id: id,
      title: title,
      words: List<String>.from(json['words'] as List),
      automatic:
          json['automatic'] as bool? ??
          (number != null && title == 'Set $number'),
      learned: json['learned'] as bool? ?? false,
      removedAt: switch (json['removedAt']) {
        final String at => DateTime.parse(at).toLocal(),
        _ => null,
      },
    );
  }
}

String newSetId() => DateTime.now().microsecondsSinceEpoch.toString();

String copyTitle(String title) => '$title · copy';
