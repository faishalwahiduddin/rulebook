import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/ai/assistant_sheet.dart';
import '../../core/ai/offline_rag_engine.dart';
import '../../core/ai/platform_llm_bridge.dart';
import '../../core/ml/platform_ml_bridge.dart';
import '../../core/ml/rule_ocr_query_extractor.dart';
import '../../core/models/rule_category.dart';
import '../../core/providers/app_providers.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_numeric.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_scroll.dart';
import '../../core/ui/branded_chrome_header.dart';
import '../../core/ui/rounded_content_sheet.dart';
import '../../core/ui/single_filter_strip.dart';
import '../../core/ui/stagger_fade_in.dart';
import '../../core/widgets/app_ui.dart';
import '../../l10n/app_localizations.dart';
import 'widgets/read_badge.dart';
import 'widgets/rule_card.dart';

class CatalogScreen extends ConsumerStatefulWidget {
  const CatalogScreen({super.key});

  @override
  ConsumerState<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends ConsumerState<CatalogScreen> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: ref.read(searchQueryProvider));
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _setQuery(String value) {
    _searchController.text = value;
    _searchController.selection =
        TextSelection.collapsed(offset: value.length);
    ref.read(searchQueryProvider.notifier).setQuery(value);
    setState(() {});
  }

  void _clearAll() {
    _searchController.clear();
    ref.read(searchQueryProvider.notifier).clear();
    ref.read(selectedCategoryProvider.notifier).selectCategory(RuleCategory.all);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final c = AppColors.of(context);
    final theme = Theme.of(context);
    final rules = ref.watch(filteredRulesProvider);
    final activeCategory = ref.watch(selectedCategoryProvider);
    final query = ref.watch(searchQueryProvider);
    final hasFilter =
        query.trim().isNotEmpty || activeCategory != RuleCategory.all;

    final isId = Localizations.localeOf(context).languageCode == 'id';
    final categoryLabels = RuleCategory.values
        .map((cat) => cat.localizedShortLabel(l10n))
        .toList();
    final selectedCatIndex = RuleCategory.values.indexOf(activeCategory);

    return Scaffold(
      backgroundColor: c.background,
      body: Column(
        children: [
          BrandedChromeHeader(
            title: l10n.appName,
            subtitle: l10n.appDescription,
            brandColor: AppPalette.indigo800,
            tone: ChromeTone.solidBrand,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (PlatformLlmBridge.instance.isSupported) ...[
                  HeaderCircleButton(
                    icon: Icons.psychology_alt_outlined,
                    tooltip: isId
                        ? 'Tanya Asisten Pasal (Offline)'
                        : 'Ask Rules Assistant (Offline)',
                    iconColor: Colors.white,
                    backgroundColor: Colors.white.withValues(alpha: 0.16),
                    onTap: () {
                      final corpus = rules
                          .map(
                            (r) => RagDocument(
                              id: r.id,
                              title: r.title,
                              body: r.summary,
                              tags: [r.category.name],
                            ),
                          )
                          .toList();
                      OfflineAssistantSheet.show(
                        context,
                        title: isId
                            ? 'Asisten RuleBook (Offline)'
                            : 'RuleBook Assistant (Offline)',
                        systemHint: isId
                            ? 'Kamu asisten regulasi dan SOP offline RuleBook.'
                            : 'You are RuleBook offline regulations and SOP assistant.',
                        corpus: corpus,
                        suggestions: isId
                            ? const ['Batas kecepatan jalan tol', 'SOP darurat']
                            : const ['Highway speed limit', 'Emergency SOP'],
                      );
                    },
                  ),
                  const SizedBox(width: 8),
                ],
                if (PlatformMlBridge.instance.isSupported) ...[
                  HeaderCircleButton(
                    icon: Icons.document_scanner_outlined,
                    tooltip: isId ? 'Pindai & Cari (OCR)' : 'Snap & Search (OCR)',
                    iconColor: Colors.white,
                    backgroundColor: Colors.white.withValues(alpha: 0.16),
                    onTap: () async {
                      final rawText =
                          await PlatformMlBridge.instance.scanAndRecognizeText();
                      if (rawText == null || rawText.trim().isEmpty || !mounted) {
                        return;
                      }
                      final extracted = RuleOcrQueryExtractor.extractQuery(rawText);
                      if (extracted.isNotEmpty) _setQuery(extracted);
                    },
                  ),
                  const SizedBox(width: 8),
                ],
                HeaderCircleButton(
                  icon: Icons.settings_outlined,
                  tooltip: l10n.settingsAndPrivacy,
                  iconColor: Colors.white,
                  backgroundColor: Colors.white.withValues(alpha: 0.16),
                  onTap: () => context.push(AppRoutes.settings),
                ),
              ],
            ),
            searchBar: _SearchField(
              controller: _searchController,
              onChanged: (v) {
                ref.read(searchQueryProvider.notifier).setQuery(v);
                setState(() {});
              },
              onClear: () => _setQuery(''),
            ),
            filterBar: SingleFilterStrip(
              labels: categoryLabels,
              selectedIndex: selectedCatIndex < 0 ? 0 : selectedCatIndex,
              style: FilterStripStyle.chips,
              onDarkHeader: true,
              activeColor: AppPalette.amber400,
              activeTextColor: AppPalette.slate950,
              onSelected: (index) {
                final cat = RuleCategory.values[index];
                ref.read(selectedCategoryProvider.notifier).selectCategory(cat);
              },
            ),
          ),
          Expanded(
            child: RoundedContentSheet(
              headerBackgroundColor: BrandedChromeHeader.resolveChromeColor(
                AppPalette.indigo800,
                theme.brightness == Brightness.dark,
              ),
              backgroundColor: c.background,
              child: rules.isEmpty
                  ? Padding(
                      padding: EdgeInsets.only(
                        bottom: AppScroll.shellNavContentHeight +
                            MediaQuery.paddingOf(context).bottom,
                      ),
                      child: AppEmptyState(
                        icon: AppIconData.search,
                        title: l10n.noRulesMatch,
                        message: l10n.tryOtherKeywords,
                        actionLabel: hasFilter ? l10n.resetFilters : null,
                        onAction: hasFilter ? _clearAll : null,
                      ),
                    )
                  : ListView.separated(
                      padding: AppScroll.listPadding(context),
                      itemCount: rules.length + 1,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacing.md),
                      itemBuilder: (context, index) {
                        if (index == 0) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              ReadBadge(total: rules.length),
                              const SizedBox(height: AppSpacing.sm),
                              Row(
                                children: [
                                  Text(
                                    l10n.resultsCount(rules.length),
                                    style: theme.textTheme.labelMedium
                                        ?.copyWith(color: c.textMuted)
                                        .tabular,
                                  ),
                                  const Spacer(),
                                  if (hasFilter)
                                    TextButton.icon(
                                      onPressed: _clearAll,
                                      style: TextButton.styleFrom(
                                        minimumSize: const Size(0, 40),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: AppSpacing.sm,
                                        ),
                                        visualDensity: VisualDensity.compact,
                                      ),
                                      icon: AppIcon(
                                        AppIconData.close,
                                        size: 14,
                                        color: c.brand,
                                      ),
                                      label: Text(l10n.resetFilters),
                                    ),
                                ],
                              ),
                            ],
                          );
                        }
                        final item = rules[index - 1];
                        return StaggerFadeIn(
                          index: index - 1,
                          child: RuleCard(
                            rule: item,
                            onTap: () => context.push(AppRoutes.rule(item.id)),
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  const _SearchField({
    required this.controller,
    required this.onChanged,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l10n = AppLocalizations.of(context)!;
    return Semantics(
      textField: true,
      label: l10n.searchAriaLabel,
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: c.textPrimary,
              fontSize: 14.5,
            ),
        decoration: InputDecoration(
          hintText: l10n.searchRulesHint,
          prefixIcon: Padding(
            padding: const EdgeInsets.only(left: 4, right: 2),
            child: AppIcon(AppIconData.search, size: 19, color: c.textMuted),
          ),
          prefixIconConstraints:
              const BoxConstraints(minWidth: 44, minHeight: 44),
          suffixIcon: controller.text.isEmpty
              ? null
              : IconButton(
                  tooltip: l10n.clearSearch,
                  icon: AppIcon(AppIconData.close, size: 16, color: c.textMuted),
                  onPressed: onClear,
                ),
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }
}

