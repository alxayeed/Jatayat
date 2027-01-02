import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/providers/settings_provider.dart';
import '../../../../l10n/app_localizations.dart';
import '../../di/core_providers.dart';
import '../../utils/version_label.dart';
import '../widgets/app_switch_button.dart';
import '../widgets/custom_app_bar.dart';
import '../widgets/responsive_content.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: cs.surface,
      body: ResponsiveContent(
        maxWidth: 820,
        child: CustomScrollView(
          slivers: [
          CustomAppBar(title: l10n.settings),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSettingsGroup(context, [
                    _buildOptionTile(
                      context,
                      icon: Icons.palette_outlined,
                      title: l10n.theme,
                      child: const _ThemeToggle(),
                    ),
                    _buildDivider(context),
                    _buildOptionTile(
                      context,
                      icon: Icons.language_outlined,
                      title: l10n.language,
                      child: const _LanguageToggle(),
                    ),
                  ], label: l10n.appearance),
                  const SizedBox(height: 24),
                  _buildSettingsGroup(context, [
                    const _UnofficialStopsToggle(),
                    _buildDivider(context),
                    _buildTappableTile(
                      context,
                      icon: Icons.privacy_tip_outlined,
                      title: l10n.privacyPolicy,
                      onTap: () => _openPrivacyPolicy(context),
                    ),
                    _buildDivider(context),
                    _buildTappableTile(
                      context,
                      icon: Icons.system_update_outlined,
                      title: l10n.checkForUpdates,
                      onTap: () {
                        ScaffoldMessenger.of(
                          context,
                        ).showSnackBar(SnackBar(content: Text(l10n.upToDate)));
                      },
                    ),
                    if (dotenv.env['ENABLE_LOCAL_DB_SYNC'] == 'true') ...[
                      _buildDivider(context),
                      _buildTappableTile(
                        context,
                        icon: Icons.sync_rounded,
                        title: 'Sync with DB',
                        onTap: () async {
                          // Show interactive loading modal indicator
                          showDialog(
                            context: context,
                            barrierDismissible: false,
                            builder: (context) => const Center(
                              child: CircularProgressIndicator(),
                            ),
                          );

                          try {
                            final syncService = ref.read(databaseSyncServiceProvider);
                            final synced = await syncService.checkAndSync();
                            if (context.mounted) {
                              Navigator.pop(context); // Dismiss loading dialog
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    synced
                                        ? 'Local database synced successfully!'
                                        : 'Database is already up to date.',
                                  ),
                                ),
                              );
                            }
                          } catch (e) {
                            if (context.mounted) {
                              Navigator.pop(context); // Dismiss loading dialog
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Database sync failed: $e'),
                                  backgroundColor: cs.error,
                                ),
                              );
                            }
                          }
                        },
                      ),
                    ],
                  ], label: l10n.general),
                  const SizedBox(height: 24),
                  _buildSettingsGroup(context, [
                    FutureBuilder<PackageInfo>(
                      future: PackageInfo.fromPlatform(),
                      builder: (context, snapshot) {
                        final patch = ref.watch(currentPatchNumberProvider).value;
                        final versionText = snapshot.hasData
                            ? versionLabel(
                                version: snapshot.data!.version,
                                build: snapshot.data!.buildNumber,
                                patch: patch,
                                patchWord: l10n.patch,
                              )
                            : '...';
                        return _buildInfoTile(
                          context,
                          icon: Icons.info_outline_rounded,
                          title: l10n.version,
                          value: versionText,
                        );
                      },
                    ),
                    _buildDivider(context),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          _buildIconContainer(
                            context,
                            Icons.directions_bus_outlined,
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Text(
                              l10n.appDescription,
                              style: tt.bodySmall?.copyWith(
                                height: 1.5,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ], label: l10n.about),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
      ),
    );
  }

  static const String _privacyPolicyUrl =
      'https://apps.alxayeed.com/jatayat/privacy-policy/';

  Future<void> _openPrivacyPolicy(BuildContext context) async {
    final uri = Uri.parse(_privacyPolicyUrl);
    final launched = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
      webOnlyWindowName: '_blank',
    );
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not open the privacy policy page.'),
        ),
      );
    }
  }

  Widget _buildSettingsGroup(
    BuildContext context,
    List<Widget> children, {
    required String label,
  }) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 10),
          child: Text(
            label.toUpperCase(),
            style: tt.labelSmall?.copyWith(
              letterSpacing: 1.2,
              color: cs.onSurface,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: cs.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: cs.primary.withValues(alpha: 0.1)),
          ),
          child: Column(children: children),
        ),
      ],
    );
  }

  Widget _buildOptionTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required Widget child,
  }) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          _buildIconContainer(context, icon),
          const SizedBox(width: 16),
          Text(title, style: tt.titleSmall?.copyWith(color: cs.onSurface)),
          const Spacer(),
          child,
        ],
      ),
    );
  }

  Widget _buildTappableTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Row(
          children: [
            _buildIconContainer(context, icon),
            const SizedBox(width: 16),
            Text(title, style: tt.titleSmall?.copyWith(color: cs.onSurface)),
            const Spacer(),
            Icon(
              Icons.chevron_right_rounded,
              color: cs.onSurfaceVariant,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String value,
  }) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Row(
        children: [
          _buildIconContainer(context, icon),
          const SizedBox(width: 16),
          Text(title, style: tt.titleSmall?.copyWith(color: cs.onSurface)),
          const Spacer(),
          Text(
            value,
            style: tt.labelMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: cs.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIconContainer(BuildContext context, IconData icon) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: isDark
            ? cs.surfaceContainerHigh
            : cs.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(
        icon,
        size: 20,
        color: isDark ? cs.onSurfaceVariant : cs.primary,
      ),
    );
  }

  Widget _buildDivider(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Divider(
      height: 1,
      indent: 56,
      endIndent: 16,
      color: cs.outlineVariant.withValues(alpha: 0.4),
    );
  }
}

class _ThemeToggle extends ConsumerWidget {
  const _ThemeToggle();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(settingsProvider).themeMode;
    final notifier = ref.read(settingsProvider.notifier);

    return AppSwitchButton<ThemeMode>(
      selectedValue: themeMode,
      options: const [
        AppSwitchOption(value: ThemeMode.light, icon: Icons.light_mode_outlined),
        AppSwitchOption(value: ThemeMode.dark, icon: Icons.dark_mode_outlined),
        AppSwitchOption(value: ThemeMode.system, icon: Icons.brightness_auto_outlined),
      ],
      onSelected: notifier.setTheme,
    );
  }
}

class _LanguageToggle extends ConsumerWidget {
  const _LanguageToggle();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final locale = ref.watch(settingsProvider).locale;
    final notifier = ref.read(settingsProvider.notifier);

    return AppSwitchButton<Locale>(
      selectedValue: locale,
      options: [
        AppSwitchOption(value: const Locale('en'), label: l10n.langEnglish),
        AppSwitchOption(value: const Locale('bn'), label: l10n.langBangla),
      ],
      onSelected: notifier.setLocale,
    );
  }
}

class _UnofficialStopsToggle extends ConsumerWidget {
  const _UnofficialStopsToggle();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final isBn = ref.watch(settingsProvider).locale.languageCode == 'bn';
    final showUnofficial = ref.watch(
      settingsProvider.select((s) => s.showUnofficialStops),
    );
    final notifier = ref.read(settingsProvider.notifier);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Theme.of(context).brightness == Brightness.dark
                  ? cs.surfaceContainerHigh
                  : cs.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Icons.pin_drop_outlined,
              size: 20,
              color: Theme.of(context).brightness == Brightness.dark
                  ? cs.onSurfaceVariant
                  : cs.primary,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isBn ? 'আনঅফিশিয়াল স্টপ দেখান' : 'Show unofficial stops',
                  style: tt.titleSmall?.copyWith(color: cs.onSurface),
                ),
                const SizedBox(height: 2),
                Text(
                  isBn
                      ? 'পিডিএফে নেই এমন জনপ্রিয় স্টপ অন্তর্ভুক্ত করুন'
                      : 'Include stops not listed in official BRTA PDFs',
                  style: tt.labelSmall?.copyWith(
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: showUnofficial,
            onChanged: notifier.setShowUnofficialStops,
          ),
        ],
      ),
    );
  }
}
