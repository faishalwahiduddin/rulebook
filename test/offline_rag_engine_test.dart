import "package:flutter_test/flutter_test.dart";
import "package:rulebook/core/ai/offline_rag_engine.dart";

void main() {
  test("OfflineRagEngine retrieves matching documents", () {
    const docs = [
      RagDocument(id: "1", title: "Panduan Utama", body: "Langkah pertama dan aturan dasar"),
      RagDocument(id: "2", title: "Catatan Lain", body: "Informasi tambahan umum"),
    ];
    final hits = OfflineRagEngine.search("aturan dasar", docs);
    expect(hits.length, 1);
    expect(hits.first.id, "1");
  });
}
