import 'collection_options.dart';

int wordsPerSetIn(Map<String, dynamic> preferences) {
  const sizes = CollectionOptions.sizes;
  final chosen = preferences['wordsPerSet'];
  if (sizes.contains(chosen)) return chosen as int;
  final uses = <int, int>{};
  for (final options in (preferences['collections'] as Map? ?? {}).values) {
    if (options case {'size': final int size} when sizes.contains(size)) {
      uses.update(size, (count) => count + 1, ifAbsent: () => 1);
    }
  }
  if (uses.isEmpty) return CollectionOptions.defaultSize;
  final ordered = uses.keys.toList()
    ..sort((a, b) => uses[a] == uses[b] ? a - b : uses[b]! - uses[a]!);
  return ordered.first;
}
