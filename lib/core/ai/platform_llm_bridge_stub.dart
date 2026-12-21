import "offline_rag_engine.dart";

/// Web/unsupported stub.
class PlatformLlmBridge {
  PlatformLlmBridge._();
  static final PlatformLlmBridge instance = PlatformLlmBridge._();

  bool get isSupported => false;

  Future<String> ask({
    required String question,
    required List<RagDocument> corpus,
    required String systemHint,
    String? disclaimer,
  }) async =>
      "";
}
