import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../features/feedback_admin/presentation/providers/feedback_admin_providers.dart';
import '../../../features/route_explorer/presentation/providers/route_network_provider.dart';
import '../../../l10n/app_localizations.dart';
import '../../constants/transit_region.dart';
import '../../providers/settings_provider.dart';
import '../../providers/upgrade_provider.dart';
import '../../router/app_router.dart';
import '../../styles/app_colors.dart';
import '../widgets/app_nav_item.dart';
import '../widgets/responsive_content.dart';
import '../widgets/update_bottom_sheet.dart';

class MainScreen extends ConsumerWidget {
  final Widget child;

  const MainScreen({super.key, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final String location = GoRouterState.of(context).uri.path;
    final theme = Theme.of(context);
    final isLandscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    final showRouteMapOverride = ref.watch(routeExplorerShowMapProvider);

    ref.listen<AsyncValue<bool>>(appUpgradeProvider, (previous, next) {
      next.whenOrNull(
        data: (needsUpdate) {
          if (needsUpdate) {
            showModalBottomSheet(
              context: context,
              isDismissible: false,
              enableDrag: false,
              backgroundColor: Colors.transparent,
              builder: (context) => const UpdateBottomSheet(),
            );
          }
        },
      );
    });

    return LayoutBuilder(
      builder: (context, constraints) {
        // Short landscape phones (e.g. Samsung S23 ~915×412) must not trigger
        // the wide desktop sidebar shell.
        final isDesktop = constraints.maxWidth >= kDesktopBreakpoint &&
            (kIsWeb || constraints.maxHeight >= 520);
        if (isDesktop) {
          return Scaffold(
            backgroundColor: theme.scaffoldBackgroundColor,
            body: Row(
              children: [
                _DesktopSidebar(location: location, l10n: l10n),
                VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: theme.colorScheme.outlineVariant.withValues(alpha: 0.35),
                ),
                Expanded(child: child),
              ],
            ),
          );
        }

        // Hide bottom nav on mobile landscape when viewing Route Explorer map
        // so both the map and the right route list get full vertical height.
        final hideBottomNav = !kIsWeb &&
            isLandscape &&
            location == AppRoutes.routeExplorer &&
            (showRouteMapOverride ?? true);

        return Scaffold(
          body: child,
          bottomNavigationBar: hideBottomNav
              ? null
              : Container(
            height: 85,
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              boxShadow: [
                BoxShadow(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.04),
                  blurRadius: 16,
                  offset: const Offset(0, -4),
                ),
              ],
              border: Border(
                top: BorderSide(
                  color: theme.colorScheme.outlineVariant,
                  width: 0.5,
                ),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                AppNavItem(
                  label: l10n.homeMenu,
                  icon: Icons.home_rounded,
                  isActive: location == AppRoutes.fareSearch,
                  onTap: () => context.go(AppRoutes.fareSearch),
                ),
                AppNavItem(
                  label: l10n.routesMenu,
                  icon: Icons.directions_bus_rounded,
                  isActive: location == AppRoutes.routeExplorer,
                  onTap: () => context.go(AppRoutes.routeExplorer),
                ),
                AppNavItem(
                  label: l10n.docsMenu,
                  icon: Icons.description_rounded,
                  isActive: location == AppRoutes.documents,
                  onTap: () => context.go(AppRoutes.documents),
                ),
                AppNavItem(
                  label: l10n.bookmarksMenu,
                  icon: Icons.bookmark_border_rounded,
                  isActive: location == AppRoutes.bookmarks,
                  onTap: () => context.go(AppRoutes.bookmarks),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _DesktopSidebar extends ConsumerWidget {
  final String location;
  final AppLocalizations l10n;

  const _DesktopSidebar({
    required this.location,
    required this.l10n,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final settings = ref.watch(settingsProvider);
    final settingsNotifier = ref.read(settingsProvider.notifier);
    final isDark = theme.brightness == Brightness.dark;
    final isBn = settings.locale.languageCode == 'bn';
    final openFeedbackCount =
        kIsWeb ? ref.watch(feedbackAdminOpenCountProvider) : 0;

    return Container(
      width: 248,
      color: cs.surface,
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Brand Wordmark
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                Text(
                  'Jatayat',
                  style: TextStyle(
                    fontFamily: 'WorkSans',
                    fontWeight: FontWeight.w900,
                    fontStyle: FontStyle.italic,
                    fontSize: 26,
                    letterSpacing: -0.5,
                    color: isDark ? cs.primary : AppColors.primary,
                  ),
                ),
                const SizedBox(width: 8),
                if (kIsWeb)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.tertiaryFixed,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      'WEB',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                        color: AppColors.onTertiaryFixed,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Quick Region Switcher Pill
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: cs.surfaceContainerLow,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: cs.outlineVariant.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              children: [
                for (final region in TransitRegion.values)
                  Expanded(
                    child: _RegionPill(
                      label: region == TransitRegion.dhakaMetro
                          ? (isBn ? 'ঢাকা' : 'Dhaka')
                          : (isBn ? 'চট্টগ্রাম' : 'CTG'),
                      selected: settings.selectedRegion == region,
                      onTap: () => settingsNotifier.setRegion(region),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 22),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            child: Text(
              isBn ? 'নেভিগেশন' : 'TRANSIT',
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w700,
                letterSpacing: 0.9,
                color: cs.onSurfaceVariant.withValues(alpha: 0.7),
              ),
            ),
          ),
          const SizedBox(height: 4),

          _SidebarItem(
            label: l10n.homeMenu,
            icon: Icons.home_rounded,
            isActive: location == AppRoutes.fareSearch,
            onTap: () => context.go(AppRoutes.fareSearch),
          ),
          _SidebarItem(
            label: l10n.routesMenu,
            icon: Icons.directions_bus_rounded,
            isActive: location == AppRoutes.routeExplorer,
            onTap: () => context.go(AppRoutes.routeExplorer),
          ),
          _SidebarItem(
            label: l10n.docsMenu,
            icon: Icons.description_rounded,
            isActive: location == AppRoutes.documents,
            onTap: () => context.go(AppRoutes.documents),
          ),
          _SidebarItem(
            label: l10n.bookmarksMenu,
            icon: Icons.bookmark_rounded,
            isActive: location == AppRoutes.bookmarks,
            onTap: () => context.go(AppRoutes.bookmarks),
          ),

          if (kIsWeb) ...[
            const SizedBox(height: 20),
            Divider(color: cs.outlineVariant.withValues(alpha: 0.35), height: 1),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              child: Text(
                'ADMIN',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.9,
                  color: cs.onSurfaceVariant.withValues(alpha: 0.7),
                ),
              ),
            ),
            const SizedBox(height: 4),
            _SidebarItem(
              label: 'Feedback Hub',
              icon: Icons.rate_review_rounded,
              isActive: location == AppRoutes.feedbackAdmin,
              badgeCount: openFeedbackCount > 0 ? openFeedbackCount : null,
              onTap: () => context.go(AppRoutes.feedbackAdmin),
            ),
          ],

          const Spacer(),

          Divider(color: cs.outlineVariant.withValues(alpha: 0.35), height: 1),
          const SizedBox(height: 10),
          _SidebarItem(
            label: l10n.settings,
            icon: Icons.settings_rounded,
            isActive: location == AppRoutes.settings,
            onTap: () => context.push(AppRoutes.settings),
          ),
          const SizedBox(height: 6),

          // Compact Theme + Language Footer Controls
          Row(
            children: [
              Expanded(
                child: _MiniControlChip(
                  icon: isDark
                      ? Icons.light_mode_rounded
                      : Icons.dark_mode_rounded,
                  label: isDark ? 'Light' : 'Dark',
                  onTap: () => settingsNotifier.setTheme(
                    isDark ? ThemeMode.light : ThemeMode.dark,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MiniControlChip(
                  icon: Icons.translate_rounded,
                  label: isBn ? 'EN' : 'বাংলা',
                  onTap: () => settingsNotifier.setLocale(
                    isBn ? const Locale('en') : const Locale('bn'),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RegionPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _RegionPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Material(
      color: selected
          ? (isDark ? AppColors.primary : AppColors.primary)
          : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected
                  ? Colors.white
                  : theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

class _SidebarItem extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isActive;
  final int? badgeCount;
  final VoidCallback onTap;

  const _SidebarItem({
    required this.label,
    required this.icon,
    required this.isActive,
    required this.onTap,
    this.badgeCount,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final activeBg = isDark
        ? AppColors.primary.withValues(alpha: 0.35)
        : AppColors.primary.withValues(alpha: 0.1);
    final activeFg = isDark ? cs.onSurface : AppColors.primary;

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: isActive ? activeBg : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: isActive ? activeFg : cs.onSurfaceVariant,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                      color: isActive ? activeFg : cs.onSurfaceVariant,
                    ),
                  ),
                ),
                if (badgeCount != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.tertiaryFixed,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '$badgeCount',
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: AppColors.onTertiaryFixed,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniControlChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _MiniControlChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Material(
      color: cs.surfaceContainerLow,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 15, color: cs.onSurfaceVariant),
              const SizedBox(width: 5),
              Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: cs.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
