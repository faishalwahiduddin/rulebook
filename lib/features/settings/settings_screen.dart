import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/providers/app_providers.dart';
import '../../core/providers/locale_provider.dart';
import '../../core/providers/theme_provider.dart';
import '../../core/providers/timezone_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/app_timezone.dart';
import '../../core/utils/backup_file_io.dart';
import '../../core/utils/l10n_helpers.dart';
import '../../core/ui/app_scroll.dart';
import '../../core/ui/press_scale.dart';
import '../../core/widgets/app_ui.dart';
import '../../l10n/app_localizations.dart';
import 'commercial_contact_cards.dart';
import '../../../core/ui/spring_sheet.dart';
import '../../core/constants/contact_constants.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  static const List<String> _supportedLocales = [
    'id',
    'en',
    'ar',
    'jv',
    'su',
    'zh',
    'ja',
    'es',
    'de',
    'fr',
    'pl',
  ];

  Future<void> _importBackup(BuildContext context, WidgetRef ref) async {
    void notify(String message, {required bool ok}) {
      final cc = AppColors.of(context);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: ok ? cc.success : cc.danger,
          ),
        );
    }

    final l = AppLocalizations.of(context)!;
    final String? raw;
    try {
      raw = await BackupFileIo.pickBackupContents();
    } catch (_) {
      if (context.mounted) notify(l.importBackupFailed, ok: false);
      return;
    }
    if (raw == null) return;
    final ok = await ref
        .read(localStorageServiceProvider)
        .restoreFromBackup(raw.trim());
    if (!context.mounted) return;
    if (ok) {
      ref.invalidate(bookmarksProvider);
      ref.invalidate(ruleNotesProvider);
    }
    notify(ok ? l.importBackupSuccess : l.importBackupFailed, ok: ok);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final c = AppColors.of(context);
    final theme = Theme.of(context);
    final currentLocale = ref.watch(localeProvider);
    final themeMode = ref.watch(themeModeProvider);
    final langCode = currentLocale.languageCode;

    return Scaffold(
      appBar: appBar(context, title: l10n.settingsAndPrivacy),
      body: ListView(
        padding: AppScroll.pagePadding(context, underShellNav: false),
        children: [
          // What this app does with your data: nothing, because it never
          // leaves the phone.
          AppCard(
            color: c.brandSoft.withValues(alpha: 0.4),
            borderColor: c.border,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppIcon(AppIconData.shield, size: 20, color: c.brand),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.offlineAndPrivate,
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l10n.offlineNoticeDetail,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: c.textSecondary,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xxl),

          SectionHeader(title: l10n.appearance, icon: AppIconData.sun),
          AppCard(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              children: [
                Row(
                  children: [
                    AppIcon(AppIconData.moon, size: 18, color: c.textMuted),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        l10n.theme,
                        style: theme.textTheme.titleSmall,
                      ),
                    ),
                    SegmentedButton<ThemeMode>(
                      showSelectedIcon: false,
                      style: const ButtonStyle(
                        visualDensity: VisualDensity.compact,
                      ),
                      segments: [
                        ButtonSegment(
                          value: ThemeMode.system,
                          tooltip: l10n.themeSystem,
                          icon: AppIcon(
                            AppIconData.auto,
                            size: 15,
                            // onBrand keeps the selected glyph readable on
                            // the brand fill in both themes.
                            color: themeMode == ThemeMode.system
                                ? c.onBrand
                                : c.textMuted,
                          ),
                        ),
                        ButtonSegment(
                          value: ThemeMode.light,
                          tooltip: l10n.themeLight,
                          icon: AppIcon(
                            AppIconData.sun,
                            size: 15,
                            // onBrand keeps the selected glyph readable on
                            // the brand fill in both themes.
                            color: themeMode == ThemeMode.light
                                ? c.onBrand
                                : c.textMuted,
                          ),
                        ),
                        ButtonSegment(
                          value: ThemeMode.dark,
                          tooltip: l10n.themeDark,
                          icon: AppIcon(
                            AppIconData.moon,
                            size: 15,
                            // onBrand keeps the selected glyph readable on
                            // the brand fill in both themes.
                            color: themeMode == ThemeMode.dark
                                ? c.onBrand
                                : c.textMuted,
                          ),
                        ),
                      ],
                      selected: {themeMode},
                      onSelectionChanged: (selected) => ref
                          .read(themeModeProvider.notifier)
                          .setThemeMode(selected.first),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xxl),

          SectionHeader(title: l10n.language, icon: AppIconData.globe),
          AppCard(
            onTap: () => _showLanguageSheet(context, ref, currentLocale),
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              children: [
                AppIcon(AppIconData.globe, size: 18, color: c.textMuted),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        localeName(l10n, langCode),
                        style: theme.textTheme.titleSmall,
                      ),
                    ],
                  ),
                ),
                AppIcon(AppIconData.chevronRight, size: 16, color: c.textFaint),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xxl),

          SectionHeader(title: l10n.timezone, icon: AppIconData.clock),
          Semantics(
            button: true,
            label: l10n.timezone,
            child: AppCard(
              key: const Key('btn-timezone-picker'),
              onTap: () => _showTimezoneSheet(context, ref),
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Row(
                children: [
                  AppIcon(AppIconData.clock, size: 18, color: c.textMuted),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      _currentTimezoneLabel(ref, l10n),
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                  AppIcon(
                    AppIconData.chevronRight,
                    size: 16,
                    color: c.textFaint,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xxl),

          SectionHeader(title: l10n.dataManagement, icon: AppIconData.layers),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                PressScale(
                  onTap: () async {
                    final payload = await ref
                        .read(localStorageServiceProvider)
                        .exportBackupJson();
                    await BackupFileIo.exportToShareSheet(
                      payload,
                      subject: l10n.appTitle,
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Row(
                      children: [
                        AppIcon(AppIconData.download, size: 18, color: c.brand),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.exportBackupJson,
                                style: theme.textTheme.titleSmall,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                l10n.copyBookmarkNotesClipboard,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: c.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Divider(height: 1, color: c.divider),
                PressScale(
                  onTap: () => _importBackup(context, ref),
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Row(
                      children: [
                        AppIcon(AppIconData.refresh, size: 18, color: c.brand),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.importBackupTitle,
                                style: theme.textTheme.titleSmall,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                l10n.importBackupSubtitle,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: c.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Divider(height: 1, color: c.divider),
                PressScale(
                  onTap: () => _confirmClearAll(context, ref),
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Row(
                      children: [
                        AppIcon(AppIconData.trash, size: 18, color: c.danger),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.clearBookmarks,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  color: c.danger,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                l10n.deleteNotesBookmarksDesc,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: c.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xxl),

          SectionHeader(title: l10n.disclaimerTitle, icon: AppIconData.gavel),
          Text(
            l10n.disclaimerText,
            style: theme.textTheme.bodySmall?.copyWith(
              color: c.textSecondary,
              height: 1.6,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          AppCard(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final source in const [
                  ('JDIH BPK RI', 'https://peraturan.bpk.go.id'),
                  ('JDIH Kemenkum RI', 'https://jdih.kemenkum.go.id'),
                  ('JDIH Nasional RI', 'https://jdihn.go.id'),
                ])
                  InkWell(
                    onTap: () => launchUrl(
                      Uri.parse(source.$2),
                      mode: LaunchMode.externalApplication,
                    ),
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.xs,
                        horizontal: AppSpacing.xs,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.open_in_new_rounded,
                            size: 16,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              '${source.$1} — ${source.$2}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.primary,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xxl),

          SectionHeader(title: l10n.aboutApplication, icon: AppIconData.info),
          AppCard(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              children: [
                _aboutRow(l10n.application, l10n.appTitle),
                _divider(c),
                FutureBuilder<PackageInfo>(
                  future: PackageInfo.fromPlatform(),
                  builder: (context, snapshot) {
                    final version = snapshot.hasData
                        ? '${snapshot.data!.version}+${snapshot.data!.buildNumber}'
                        : '...';
                    return _aboutRow(l10n.version, version);
                  },
                ),
                _divider(c),
                _aboutRow(l10n.subdomain, 'rulebook.faishal.id'),
                _divider(c),
                _aboutRow(l10n.applicationId, 'id.faishal.rulebook'),
                _divider(c),
                _aboutRow(l10n.licenseLabel, l10n.licenseValue),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const UsageLicenseCard(),
          const SizedBox(height: AppSpacing.md),
          CommercialContactCards(appName: kAppBrandName),
        ],
      ),
    );
  }

  Widget _divider(AppColors c) => Divider(height: 1, color: c.divider);

  Widget _aboutRow(String label, String value) {
    return Builder(
      builder: (context) {
        final theme = Theme.of(context);
        final c = AppColors.of(context);
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: c.textMuted,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Text(
                value,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: c.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _confirmClearAll(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.deleteAllDataConfirm),
        content: Text(l10n.deleteAllDataDesc),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(localStorageServiceProvider).clearAllData();
      ref.invalidate(bookmarksProvider);
      ref.invalidate(ruleNotesProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(l10n.allBookmarksCleared)));
      }
    }
  }

  /// Current zone as one line: `Asia/Jakarta (WIB, GMT+7)` when manual,
  /// `Otomatis · Asia/Jakarta (GMT+7)` on Auto. Offsets are live per
  /// instant, so DST zones show the right value today.
  String _currentTimezoneLabel(WidgetRef ref, AppLocalizations l10n) {
    final now = AppTimeZone.nowUtc();
    final manual = ref.watch(timezoneProvider);
    if (manual != null) {
      return _zoneOptionLabel(manual, now);
    }
    final device = ref.watch(timezoneNameProvider);
    return '${l10n.timezoneAuto} · $device '
        '(${AppTimeZone.offsetLabel(device, now)})';
  }

  /// `Asia/Jakarta (WIB, GMT+7)` for short-labeled zones, else
  /// `America/New_York (GMT-4)` — same shape as the shalat pilot.
  String _zoneOptionLabel(String ianaName, DateTime now) {
    final offset = AppTimeZone.offsetLabel(ianaName, now);
    for (final z in kCuratedZones) {
      if (z.iana == ianaName && z.shortLabel != null) {
        return '$ianaName (${z.shortLabel}, $offset)';
      }
    }
    return '$ianaName ($offset)';
  }

  /// Time-zone picker mirroring the language sheet above: Auto (follow
  /// device) + the curated zones, each with its live GMT offset. Curated
  /// options only — no free-text IANA input (§VAL: nothing unvalidated
  /// ever reaches storage).
  void _showTimezoneSheet(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final c = AppColors.of(context);
    final now = AppTimeZone.nowUtc();
    final current = ref.read(timezoneProvider);
    final device = ref.read(timezoneNameProvider);
    showSpringSheet<void>(
      context: context,
      builder: (ctx) {
        // showSpringSheet renders inside a Cupertino popup, which has no
        // Material ancestor. Host it in a themed Material surface so ListTile
        // gets its Material (and the sheet gets a real background).
        return Material(
          color: AppColors.of(ctx).surface,
          clipBehavior: Clip.antiAlias,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppRadius.xl),
          ),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SpringSheetHandle(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    AppSpacing.lg,
                    AppSpacing.xl,
                    AppSpacing.sm,
                  ),
                  child: Text(
                    l10n.timezone,
                    style: Theme.of(ctx).textTheme.titleMedium,
                  ),
                ),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    physics: AppScroll.physics,
                    children: [
                      ListTile(
                        dense: true,
                        title: Text(
                          '${l10n.timezoneAuto} · $device '
                          '(${AppTimeZone.offsetLabel(device, now)})',
                        ),
                        trailing: current == null
                            ? AppIcon(
                                AppIconData.checkCircle,
                                size: 20,
                                color: c.brand,
                              )
                            : null,
                        onTap: () {
                          ref.read(timezoneProvider.notifier).resetToAuto();
                          Navigator.pop(ctx);
                        },
                      ),
                      for (final zone in kCuratedZones)
                        ListTile(
                          dense: true,
                          title: Text(_zoneOptionLabel(zone.iana, now)),
                          trailing: zone.iana == current
                              ? AppIcon(
                                  AppIconData.checkCircle,
                                  size: 20,
                                  color: c.brand,
                                )
                              : null,
                          onTap: () {
                            ref
                                .read(timezoneProvider.notifier)
                                .setZone(zone.iana);
                            Navigator.pop(ctx);
                          },
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showLanguageSheet(
    BuildContext context,
    WidgetRef ref,
    Locale currentLocale,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final c = AppColors.of(context);
    showSpringSheet<void>(
      context: context,
      builder: (ctx) {
        // showSpringSheet renders inside a Cupertino popup, which has no
        // Material ancestor. Host it in a themed Material surface so ListTile
        // gets its Material (and the sheet gets a real background).
        return Material(
          color: AppColors.of(ctx).surface,
          clipBehavior: Clip.antiAlias,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppRadius.xl),
          ),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SpringSheetHandle(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    AppSpacing.lg,
                    AppSpacing.xl,
                    AppSpacing.sm,
                  ),
                  child: Text(
                    l10n.selectLanguage,
                    style: Theme.of(ctx).textTheme.titleMedium,
                  ),
                ),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    physics: AppScroll.physics,
                    children: _supportedLocales.map((code) {
                      final isSelected = code == currentLocale.languageCode;
                      return ListTile(
                        dense: true,
                        title: Text(localeName(l10n, code)),
                        trailing: isSelected
                            ? AppIcon(
                                AppIconData.checkCircle,
                                size: 20,
                                color: c.brand,
                              )
                            : null,
                        onTap: () {
                          ref
                              .read(localeProvider.notifier)
                              .setLocale(Locale(code));
                          Navigator.pop(ctx);
                        },
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
