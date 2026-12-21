/// Pure-Dart offline BM25-lite / keyword retriever and structured fallback responder.
class RagDocument {
  const RagDocument({
    required this.id,
    required this.title,
    required this.body,
    this.tags = const [],
  });

  final String id;
  final String title;
  final String body;
  final List<String> tags;
}

class OfflineRagEngine {
  OfflineRagEngine._();

  static List<String> _tokenize(String text) {
    return text
        .toLowerCase()
        .replaceAll(RegExp(r"[^\w\s\u0600-\u06FF]"), " ")
        .split(RegExp(r"\s+"))
        .where((w) => w.length >= 2)
        .toList();
  }

  static List<RagDocument> search(
    String query,
    List<RagDocument> docs, {
    int topK = 3,
  }) {
    final tokens = _tokenize(query);
    if (tokens.isEmpty || docs.isEmpty) return const [];

    final scored = <({RagDocument doc, int score})>[];
    for (final doc in docs) {
      final titleLower = doc.title.toLowerCase();
      final bodyLower = doc.body.toLowerCase();
      final tagsLower = doc.tags.join(" ").toLowerCase();
      int score = 0;
      for (final tok in tokens) {
        if (titleLower.contains(tok)) score += 4;
        if (tagsLower.contains(tok)) score += 3;
        if (bodyLower.contains(tok)) score += 1;
      }
      if (score > 0) {
        scored.add((doc: doc, score: score));
      }
    }
    scored.sort((a, b) => b.score.compareTo(a.score));
    return scored.take(topK).map((e) => e.doc).toList();
  }

  static String buildPrompt({
    required String question,
    required List<RagDocument> hits,
    required String systemHint,
  }) {
    final ctx = hits.isEmpty
        ? "Tidak ada referensi lokal yang cocok."
        : hits.map((h) => "- ${h.title}: ${h.body}").join("\n");
    return "$systemHint\n\nReferensi lokal:\n$ctx\n\nPertanyaan: $question\nJawab singkat, jelas, bahasa Indonesia.";
  }

  static String formatFallbackAnswer(
    String question,
    List<RagDocument> hits, {
    String? disclaimer,
  }) {
    if (hits.isEmpty) {
      final base =
          "Belum ditemukan referensi lokal yang cocok untuk \"$question\". Coba gunakan kata kunci yang lebih spesifik.";
      return disclaimer == null ? base : "$base\n\nCatatan: $disclaimer";
    }
    final buf = StringBuffer();
    for (final h in hits) {
      buf.writeln("• ${h.title}");
      buf.writeln("  ${h.body}");
    }
    if (disclaimer != null && disclaimer.isNotEmpty) {
      buf.writeln();
      buf.write("Catatan: $disclaimer");
    }
    return buf.toString().trim();
  }
}
