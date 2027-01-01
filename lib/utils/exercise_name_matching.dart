final RegExp _apostrophes = RegExp('[\'’ʼ`]');
final RegExp _notLetterOrDigit = RegExp(r'[^\p{L}\p{N}]+', unicode: true);

/// Key for matching a user exercise name to a catalog name: ignores case,
/// punctuation and plurals, nothing fuzzier.
///
/// `Push-Ups` and `push up` give the same key.
String exerciseMatchKey(String name) {
  final words = name
      .toLowerCase()
      .replaceAll(_apostrophes, '')
      .split(_notLetterOrDigit)
      .where((word) => word.isNotEmpty);
  return words.map(_singular).join(' ');
}

/// Key for searching: ignores case, spaces and punctuation.
///
/// `Pull up` and `pull-up` and `PULLUP` give the same key.
String exerciseSearchKey(String text) => text
    .toLowerCase()
    .replaceAll(_apostrophes, '')
    .replaceAll(_notLetterOrDigit, '');

String _singular(String word) {
  if (word.length <= 2) return word;
  if (word.endsWith('ies')) return '${word.substring(0, word.length - 3)}y';
  if (word.endsWith('sses') ||
      word.endsWith('ches') ||
      word.endsWith('shes') ||
      word.endsWith('xes')) {
    return word.substring(0, word.length - 2);
  }
  if (word.endsWith('s') &&
      !word.endsWith('ss') &&
      !word.endsWith('us') &&
      !word.endsWith('is')) {
    return word.substring(0, word.length - 1);
  }
  return word;
}
