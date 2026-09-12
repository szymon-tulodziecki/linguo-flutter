class SetCopy {
  const SetCopy({required this.id, required this.title, required this.words});
  final String id;
  final String title;
  final List<String> words;
  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'words': words};
  factory SetCopy.fromJson(Map<String, dynamic> json) => SetCopy(
    id: json['id'] as String,
    title: json['title'] as String,
    words: List<String>.from(json['words'] as List),
  );
}

class CollectionOptions {
  const CollectionOptions({this.size = 20, this.copies = const []});
  final int size;
  final List<SetCopy> copies;
  static const sizes = [5, 10, 15, 20, 30, 50];
  Map<String, dynamic> toJson() => {
    'size': size,
    'copies': copies.map((c) => c.toJson()).toList(),
  };
  factory CollectionOptions.fromJson(Map<String, dynamic> json) =>
      CollectionOptions(
        size: sizes.contains(json['size']) ? json['size'] as int : 20,
        copies: (json['copies'] as List? ?? [])
            .map((c) => SetCopy.fromJson(Map<String, dynamic>.from(c as Map)))
            .toList(),
      );
}
