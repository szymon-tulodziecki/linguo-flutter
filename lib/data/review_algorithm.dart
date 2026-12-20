enum ReviewAlgorithm {
  fsrs('FSRS'),
  sm2('SM-2');

  const ReviewAlgorithm(this.label);
  final String label;
}

ReviewAlgorithm reviewAlgorithmNamed(Object? name) =>
    name == ReviewAlgorithm.sm2.name
    ? ReviewAlgorithm.sm2
    : ReviewAlgorithm.fsrs;
