import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/ui/branded_bottom_nav.dart';
import '../../l10n/app_localizations.dart';

/// Five-tab bottom navigation with solid brand Indigo chrome matching Top Bar.
class NavigationShell extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const NavigationShell({super.key, required this.navigationShell});

  void _onTap(int index) {
    HapticFeedback.selectionClick();
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final c = AppColors.of(context);

    return Scaffold(
      backgroundColor: c.background,
      body: navigationShell,
      bottomNavigationBar: BrandedBottomNav(
        currentIndex: navigationShell.currentIndex,
        onTap: _onTap,
        style: NavSurfaceStyle.solidBrand,
        brandColor: AppPalette.indigo800,
        activePillColor: AppPalette.amber400,
        activeContentColor: AppPalette.slate950,
        items: [
          BrandedNavItem(
            icon: Icons.gavel_outlined,
            activeIcon: Icons.gavel_rounded,
            label: l10n.navCatalogShort,
          ),
          BrandedNavItem(
            icon: Icons.calculate_outlined,
            activeIcon: Icons.calculate_rounded,
            label: l10n.navSimulationShort,
          ),
          BrandedNavItem(
            icon: Icons.menu_book_outlined,
            activeIcon: Icons.menu_book_rounded,
            label: l10n.navSopShort,
          ),
          BrandedNavItem(
            icon: Icons.checklist_outlined,
            activeIcon: Icons.checklist_rounded,
            label: l10n.navComplianceShort,
          ),
          BrandedNavItem(
            icon: Icons.bookmark_outline_rounded,
            activeIcon: Icons.bookmark_rounded,
            label: l10n.navBookmarks,
          ),
        ],
      ),
    );
  }
}
