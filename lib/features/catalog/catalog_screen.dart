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
import '../../core/ui/press_scale.dart';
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

    return Scaffold(
      appBar: AppBar(
        titleSpacing: AppSpacing.lg,
        title: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: c.brand,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              alignment: Alignment.center,
              child: AppIcon(AppIconData.scale, size: 19, color: c.onBrand),
            ),
            const SizedBox(width: AppSpacing.md),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.appName,
                  style: theme.textTheme.titleLarge?.copyWith(height: 1.1),
                ),
                Text(
                  l10n.appDescription,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: c.textMuted,
                    letterSpacing: 0.1,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          if (PlatformLlmBridge.instance.isSupported)
            IconButton(
              tooltip: 'Tanya Asisten Pasal (AI)',
              icon: const Icon(Icons.auto_awesome),
              onPressed: () {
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
                  title: 'Asisten RuleBook (Offline)',
                  systemHint: 'Kamu asisten regulasi dan SOP offline RuleBook.',
                  corpus: corpus,
                  suggestions: const ['Batas kecepatan jalan tol', 'SOP darurat'],
                );
              },
            ),
          if (PlatformMlBridge.instance.isSupported)
            IconButton(
              tooltip: 'Snap & Search (OCR)',
              icon: const Icon(Icons.document_scanner_outlined),
              onPressed: () async {
                final rawText =
                    await PlatformMlBridge.instance.scanAndRecognizeText();
                if (rawText == null || rawText.trim().isEmpty || !mounted) {
                  return;
                }
                final extracted = RuleOcrQueryExtractor.extractQuery(rawText);
                if (extracted.isNotEmpty) _setQuery(extracted);
              },
            ),
          IconButton(
            tooltip: l10n.settingsAndPrivacy,
            icon: AppIcon(AppIconData.settings, size: 22, color: c.textPrimary),
            onPressed: () => context.push(AppRoutes.settings),
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, 0),
            child: Column(
              children: [
                _SearchField(
                  controller: _searchController,
                  onChanged: (v) {
                    ref.read(searchQueryProvider.notifier).setQuery(v);
                    setState(() {});
                  },
                  onClear: () => _setQuery(''),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
            ),
          ),
          _QuickChips(
            activeQuery: query,
            onSelect: _setQuery,
          ),
          const SizedBox(height: AppSpacing.md),
          // Gamifikasi: badge aturan dibaca.
          Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: ReadBadge(total: rules.length),
          ),
          const SizedBox(height: AppSpacing.md),
          _CategoryRail(
            active: activeCategory,
            onSelect: (cat) {
              ref.read(selectedCategoryProvider.notifier).selectCategory(cat);
            },
          ),
          const SizedBox(height: AppSpacing.md),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Row(
              children: [
                Text(
                  l10n.resultsCount(rules.length),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: c.textMuted,
                  ).tabular,
                ),
                const Spacer(),
                if (hasFilter)
                  TextButton.icon(
                    onPressed: _clearAll,
                    style: TextButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: AppIcon(AppIconData.close, size: 14, color: c.brand),
                    label: Text(l10n.resetFilters),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Expanded(
            child: rules.isEmpty
                ? Padding(
      // The shell nav bar floats over the body; keep the empty
      // state clear of it (and of the keyboard).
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
                    itemCount: rules.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.md),
                    itemBuilder: (context, index) {
                      final item = rules[index];
                      return StaggerFadeIn(
                        index: index,
                        child: RuleCard(
                          rule: item,
                          onTap: () => context.push(AppRoutes.rule(item.id)),
                        ),
                      );
                    },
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

class _QuickChips extends StatelessWidget {
  final String activeQuery;
  final ValueChanged<String> onSelect;

  const _QuickChips({required this.activeQuery, required this.onSelect});

  static const _keywords = [
    'Tilang',
    'Lembur',
    'Pesangon',
    'UU PDP',
    'K3',
    'Garansi',
    'Busway',
    'Knalpot',
  ];

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return SizedBox(
      height: 44,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        scrollDirection: Axis.horizontal,
        itemCount: _keywords.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
        itemBuilder: (context, index) {
          final kw = _keywords[index];
          final selected = activeQuery.toLowerCase() == kw.toLowerCase();
          return _SoftChip(
            label: kw,
            selected: selected,
            onTap: () => onSelect(selected ? '' : kw),
            selectedColor: c.brand,
          );
        },
      ),
    );
  }
}

class _CategoryRail extends StatelessWidget {
  final RuleCategory active;
  final ValueChanged<RuleCategory> onSelect;

  const _CategoryRail({required this.active, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l10n = AppLocalizations.of(context)!;
    return SizedBox(
      height: 44,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        scrollDirection: Axis.horizontal,
        itemCount: RuleCategory.values.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
        itemBuilder: (context, index) {
          final cat = RuleCategory.values[index];
          final selected = active == cat;
          final accent = cat.accent(c);
          return _SoftChip(
            label: cat.localizedShortLabel(l10n),
            icon: cat.icon,
            iconColor: selected ? c.onBrand : accent,
            selected: selected,
            onTap: () => onSelect(cat),
            selectedColor: cat == RuleCategory.all ? c.brand : accent,
          );
        },
      ),
    );
  }
}

/// One chip primitive for both quick keywords and categories.
class _SoftChip extends StatelessWidget {
  final String label;
  final AppIconData? icon;
  final Color? iconColor;
  final bool selected;
  final VoidCallback onTap;
  final Color selectedColor;

  const _SoftChip({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.selectedColor,
    this.icon,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return SizedBox(
      height: 44,
      child: PressScale(
        onTap: onTap,
        child: Center(
          child: SizedBox(
            height: 34,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: selected ? selectedColor : c.surface,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                border: Border.all(
                  color: selected
                      ? selectedColor
                      : AppColors.hairlineBorder(context),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      AppIcon(
                        icon!,
                        size: 14,
                        color: iconColor ?? (selected ? c.onBrand : c.textMuted),
                        strokeWidth: 1.9,
                      ),
                      const SizedBox(width: 6),
                    ],
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                        color: selected ? c.onBrand : c.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
