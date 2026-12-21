import "dart:io";

import "package:flutter/services.dart";
import "package:mediapipe_genai/mediapipe_genai.dart";
import "package:path_provider/path_provider.dart";

import "offline_rag_engine.dart";

/// Platform-separated on-device LLM + RAG bridge:
/// - iOS 26+: Apple FoundationModels
/// - Android: MediaPipe GenAI (Gemma INT4 if downloaded)
/// - Universal fallback: OfflineRagEngine
class PlatformLlmBridge {
  PlatformLlmBridge._();
  static final PlatformLlmBridge instance = PlatformLlmBridge._();

  static const MethodChannel _iosChannel =
      MethodChannel("id.faishal.rulebook/llm");

  bool get isSupported => Platform.isIOS || Platform.isAndroid;

  Future<String> ask({
    required String question,
    required List<RagDocument> corpus,
    required String systemHint,
    String? disclaimer,
  }) async {
    final hits = OfflineRagEngine.search(question, corpus);
    final prompt = OfflineRagEngine.buildPrompt(
      question: question,
      hits: hits,
      systemHint: systemHint,
    );

    if (Platform.isIOS) {
      try {
        final avail = await _iosChannel.invokeMethod<bool>("isAvailable") ?? false;
        if (avail) {
          final reply = await _iosChannel.invokeMethod<String>(
            "generate",
            {"prompt": prompt},
          );
          if (reply != null && reply.trim().isNotEmpty) {
            return disclaimer == null ? reply.trim() : "${reply.trim()}\n\nCatatan: $disclaimer";
          }
        }
      } catch (_) {}
    }

    if (Platform.isAndroid) {
      try {
        final docsDir = await getApplicationDocumentsDirectory();
        final modelFile = File("${docsDir.path}/gemma_models/gemma-2b-it-cpu-int4.bin");
        if (await modelFile.exists() && await modelFile.length() > 100 * 1024 * 1024) {
          final engine = LlmInferenceEngine(
            LlmInferenceOptions.cpu(
              modelPath: modelFile.path,
              cacheDir: modelFile.parent.path,
              maxTokens: 384,
              temperature: 0.3,
              topK: 40,
            ),
          );
          final chunks = <String>[];
          await for (final chunk in engine.generateResponse(prompt)) {
            chunks.add(chunk);
          }
          final text = chunks.join().trim();
          if (text.isNotEmpty) {
            return disclaimer == null ? text : "$text\n\nCatatan: $disclaimer";
          }
        }
      } catch (_) {}
    }

    return OfflineRagEngine.formatFallbackAnswer(
      question,
      hits,
      disclaimer: disclaimer,
    );
  }
}
