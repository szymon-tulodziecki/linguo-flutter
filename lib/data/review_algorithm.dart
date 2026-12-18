enum ReviewAlgorithm { fsrs, sm2 }

ReviewAlgorithm reviewAlgorithmNamed(Object? name) =>
    name == ReviewAlgorithm.sm2.name
    ? ReviewAlgorithm.sm2
    : ReviewAlgorithm.fsrs;
