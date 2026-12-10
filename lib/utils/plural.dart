String plural(int n, String one, String few, String many) {
  if (n == 1) return one;
  final mod10 = n % 10;
  final mod100 = n % 100;
  if (mod10 >= 2 && mod10 <= 4 && !(mod100 >= 12 && mod100 <= 14)) return few;
  return many;
}

String counted(int count, String noun) =>
    '$count ${count == 1 ? noun : '${noun}s'}';
