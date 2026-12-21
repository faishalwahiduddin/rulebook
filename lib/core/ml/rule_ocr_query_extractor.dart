/// Pure-Dart extractor turning scanned sign/regulation OCR text into a search query.
class RuleOcrQueryExtractor {
  static final RegExp _pasalRegex = RegExp(r'\b(PASAL\s+\d+)\b', caseSensitive: false);

  static String extractQuery(String rawText) {
    final pasal = _pasalRegex.firstMatch(rawText);
    if (pasal != null) return pasal.group(1)!;

    final words = rawText
        .replaceAll(RegExp(r'[^\w\s]'), ' ')
        .split(RegExp(r'\s+'))
        .where((w) => w.length >= 3)
        .take(3)
        .toList();
    return words.join(' ');
  }
}
