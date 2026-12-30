import "package:flutter/material.dart";

import "offline_rag_engine.dart";
import "platform_llm_bridge.dart";

/// Reusable offline AI / RAG assistant bottom sheet (iOS & Android only).
class OfflineAssistantSheet extends StatefulWidget {
  const OfflineAssistantSheet({
    super.key,
    required this.title,
    required this.systemHint,
    required this.corpus,
    this.suggestions = const [],
    this.disclaimer,
  });

  final String title;
  final String systemHint;
  final List<RagDocument> corpus;
  final List<String> suggestions;
  final String? disclaimer;

  static Future<void> show(
    BuildContext context, {
    required String title,
    required String systemHint,
    required List<RagDocument> corpus,
    List<String> suggestions = const [],
    String? disclaimer,
  }) {
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: "Tutup",
      barrierColor: Colors.black54,
      pageBuilder: (ctx, _, _) => Localizations.override(
        context: ctx,
        delegates: const [
          DefaultMaterialLocalizations.delegate,
          DefaultWidgetsLocalizations.delegate,
        ],
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Material(
            color: Theme.of(ctx).colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            clipBehavior: Clip.antiAlias,
            child: SafeArea(
              top: false,
              child: OfflineAssistantSheet(
                title: title,
                systemHint: systemHint,
                corpus: corpus,
                suggestions: suggestions,
                disclaimer: disclaimer,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  State<OfflineAssistantSheet> createState() => _OfflineAssistantSheetState();
}

class _OfflineAssistantSheetState extends State<OfflineAssistantSheet> {
  final _ctrl = TextEditingController();
  final _messages = <({bool isUser, String text})>[];
  bool _loading = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _send(String text) async {
    final q = text.trim();
    if (q.isEmpty || _loading) return;
    _ctrl.clear();
    setState(() {
      _messages.add((isUser: true, text: q));
      _loading = true;
    });
    final ans = await PlatformLlmBridge.instance.ask(
      question: q,
      corpus: widget.corpus,
      systemHint: widget.systemHint,
      disclaimer: widget.disclaimer,
    );
    if (!mounted) return;
    setState(() {
      _messages.add((isUser: false, text: ans));
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 16,
      ),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.65,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.psychology_alt_outlined, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            if (widget.suggestions.isNotEmpty && _messages.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 8),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: widget.suggestions
                      .map(
                        (s) => ActionChip(
                          label: Text(s, style: const TextStyle(fontSize: 12)),
                          onPressed: () => _send(s),
                        ),
                      )
                      .toList(),
                ),
              ),
            Expanded(
              child: _messages.isEmpty
                  ? Center(
                      child: Text(
                        Localizations.localeOf(context).languageCode == 'id'
                            ? 'Tanyakan apa saja secara offline.'
                            : 'Ask anything offline.',
                        style: theme.textTheme.bodyMedium,
                      ),
                    )
                  : ListView.builder(
                      itemCount: _messages.length,
                      itemBuilder: (_, i) {
                        final m = _messages[i];
                        return Align(
                          alignment: m.isUser
                              ? Alignment.centerRight
                              : Alignment.centerLeft,
                          child: Container(
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: m.isUser
                                  ? theme.colorScheme.primaryContainer
                                  : theme.colorScheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(m.text),
                          ),
                        );
                      },
                    ),
            ),
            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 6),
                child: LinearProgressIndicator(minHeight: 2),
              ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _ctrl,
                    textInputAction: TextInputAction.send,
                    onSubmitted: _send,
                    decoration: const InputDecoration(
                      hintText: "Ketik pertanyaan...",
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: () => _send(_ctrl.text),
                  icon: const Icon(Icons.send),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
