const cho = ['ㄱ', 'ㄲ', 'ㄴ', 'ㄷ', 'ㄸ', 'ㄹ', 'ㅁ', 'ㅂ', 'ㅃ', 'ㅅ', 'ㅆ', 'ㅇ', 'ㅈ', 'ㅉ', 'ㅊ', 'ㅋ', 'ㅌ', 'ㅍ', 'ㅎ'];
const jung = ['ㅏ', 'ㅐ', 'ㅑ', 'ㅒ', 'ㅓ', 'ㅔ', 'ㅕ', 'ㅖ', 'ㅗ', 'ㅘ', 'ㅙ', 'ㅚ', 'ㅛ', 'ㅜ', 'ㅝ', 'ㅞ', 'ㅟ', 'ㅠ', 'ㅡ', 'ㅢ', 'ㅣ'];
const jong = ['', 'ㄱ', 'ㄲ', 'ㄳ', 'ㄴ', 'ㄵ', 'ㄶ', 'ㄷ', 'ㄹ', 'ㄺ', 'ㄻ', 'ㄼ', 'ㄽ', 'ㄾ', 'ㄿ', 'ㅀ', 'ㅁ', 'ㅂ', 'ㅄ', 'ㅅ', 'ㅆ', 'ㅇ', 'ㅈ', 'ㅊ', 'ㅋ', 'ㅌ', 'ㅍ', 'ㅎ'];

List<String> splitJamo(String word) {
  final result = <String>[];
  for (final c in word.runes) {
    if (c < 0xAC00 || c > 0xD7A3) {
      result.add(String.fromCharCode(c));
      continue;
    }
    final n = c - 0xAC00;
    result.add(cho[n ~/ 588]);
    result.add(jung[(n % 588) ~/ 28]);
    if (n % 28 != 0) result.add(jong[n % 28]);
  }
  return result;
}

List<String> shuffledJamo(String word, String seedText) {
  var seed = 0;
  for (final c in seedText.codeUnits) {
    seed = (seed * 31 + c) % 1000000007;
  }
  final list = splitJamo(word);
  for (var i = list.length - 1; i > 0; i--) {
    seed = (seed * 48271 + 12345) % 2147483647;
    final j = seed % (i + 1);
    final tmp = list[i];
    list[i] = list[j];
    list[j] = tmp;
  }
  return list;
}
