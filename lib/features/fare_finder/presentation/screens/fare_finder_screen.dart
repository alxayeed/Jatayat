import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/transit_region.dart';
import '../../../../core/providers/settings_provider.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/ui/widgets/app_switch_button.dart';
import '../../../../core/ui/widgets/custom_app_bar.dart';
import '../../../../core/ui/widgets/responsive_content.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/entities/stop_entity/stop_entity.dart';
import '../providers/fare_search_provider.dart';
import '../states/fare_search_state.dart';
import '../widgets/app_searchable_dropdown.dart';
import '../widgets/estimated_fare_card.dart';
import '../widgets/fare_card.dart';

class FareFinderScreen extends ConsumerStatefulWidget {
  const FareFinderScreen({super.key});

  @override
  ConsumerState<FareFinderScreen> createState() => _FareFinderPageState();
}

class _FareFinderPageState extends ConsumerState<FareFinderScreen> {
  final originController = TextEditingController();
  final destinationController = TextEditingController();

  bool _isCollapsed = false;
  bool _manuallyExpanded = false;

  @override
  void deactivate() {
    final notifier = ref.read(fareSearchProvider.notifier);
    Future.microtask(() {
      notifier.clearSuggestions();
    });
    super.deactivate();
  }

  @override
  void dispose() {
    originController.dispose();
    destinationController.dispose();
    super.dispose();
  }

  void _showErrorSnackBar(String message, {required bool isBn}) {
    if (!mounted) return;
    final theme = Theme.of(context);
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: TextStyle(
            fontFamily: isBn ? 'HindSiliguri' : null,
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: theme.colorScheme.errorContainer,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  Future<void> _openStartMapPicker({
    required FareSearchState state,
    required FareSearchNotifier notifier,
    required AppLocalizations l10n,
    required bool isBn,
  }) async {
    final picked = await context.push<StopEntity>(
      AppRoutes.mapStopPicker,
      extra: {
        'title': isBn ? 'শুরুর স্থান বাছুন' : 'Pick Start on Map',
        'region': state.selectedRegion.value,
      },
    );
    if (picked != null && mounted) {
      originController.text = isBn
          ? picked.nameBn
          : (picked.nameEn ?? picked.nameBn);
      destinationController.clear();
      notifier.setOriginFromPicker(
        picked,
        noRoutesError: l10n.stopsSearchErrorMessage,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(fareSearchProvider);
    final notifier = ref.read(fareSearchProvider.notifier);
    final theme = Theme.of(context);
    final isBn = l10n.localeName == 'bn';

    ref.listen<FareSearchState>(fareSearchProvider, (previous, next) {
      if (previous?.selectedDestination != null &&
          next.selectedDestination == null) {
        destinationController.clear();
      }
      if (previous?.errorMessage != next.errorMessage &&
          next.errorMessage != null &&
          !next.isDestinationDropdownOpen) {
        _showErrorSnackBar(next.errorMessage!, isBn: isBn);
      }
    });

    ref.listen(settingsProvider.select((s) => s.locale), (previous, next) {
      if (previous != next) {
        final isBn = next.languageCode == 'bn';
        final currentState = ref.read(fareSearchProvider);
        if (currentState.selectedOrigin != null) {
          originController.text = isBn
              ? currentState.selectedOrigin!.nameBn
              : (currentState.selectedOrigin!.nameEn ??
                    currentState.selectedOrigin!.nameBn);
        }
        if (currentState.selectedDestination != null) {
          destinationController.text = isBn
              ? currentState.selectedDestination!.nameBn
              : (currentState.selectedDestination!.nameEn ??
                    currentState.selectedDestination!.nameBn);
        }
      }
    });

    final hasAnyResult = state.fareResults.isNotEmpty || state.estimatedFare != null;

    if (hasAnyResult &&
        !_isCollapsed &&
        !state.isLoading &&
        !_manuallyExpanded) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _isCollapsed = true);
      });
    }

    if (state.isLoading || !hasAnyResult) {
      if (_manuallyExpanded) {
        _manuallyExpanded = false;
      }
      if (_isCollapsed) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) setState(() => _isCollapsed = false);
        });
      }
    }

    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
        notifier.closeOriginDropdown();
        notifier.closeDestinationDropdown();
      },
      child: Scaffold(
        body: ResponsiveContent(
          maxWidth: 920,
          child: CustomScrollView(
            slivers: [
            CustomAppBar(title: l10n.appName),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Text(
                            l10n.homeTitle,
                            style: theme.textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              fontSize: 26,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                        ),
                        _buildRegionSwitcher(state, notifier, l10n, theme),
                      ],
                    ),
                    Text(
                      l10n.homeSubtitle,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 350),
                      transitionBuilder:
                          (Widget child, Animation<double> animation) {
                            return FadeTransition(
                              opacity: animation,
                              child: SizeTransition(
                                sizeFactor: animation,
                                child: child,
                              ),
                            );
                          },
                      child: _isCollapsed
                          ? _buildCollapsedSummary(
                              state,
                              notifier,
                              l10n,
                              theme,
                              isBn,
                            )
                          : _buildSearchCard(
                              state,
                              notifier,
                              l10n,
                              theme,
                              isBn,
                            ),
                    ),
                    const SizedBox(height: 32),
                    if (hasAnyResult)
                      _buildResultHeader(state, l10n, theme),
                  ],
                ),
              ),
            ),
            if (!hasAnyResult)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: const EdgeInsets.only(
                    left: 20.0,
                    right: 20.0,
                    bottom: 24.0,
                    top: 12.0,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [_buildGovernmentDisclaimer(l10n, theme)],
                  ),
                ),
              )
            else
              _buildFareResults(state, l10n, theme),
          ],
        ),
        ),
      ),
    );
  }

  Widget _buildGovernmentDisclaimer(AppLocalizations l10n, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.gavel_outlined,
                size: 16,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 8),
              Text(
                l10n.disclaimerHeader,
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            l10n.governmentDisclaimer,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontSize: 11,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCollapsedSummary(
    FareSearchState state,
    FareSearchNotifier notifier,
    AppLocalizations l10n,
    ThemeData theme,
    bool isBn,
  ) {
    final originName = isBn
        ? state.selectedOrigin?.nameBn
        : (state.selectedOrigin?.nameEn ?? state.selectedOrigin?.nameBn);
    final destinationName = isBn
        ? state.selectedDestination?.nameBn
        : (state.selectedDestination?.nameEn ??
              state.selectedDestination?.nameBn);

    return Container(
      key: const ValueKey('summary_view'),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: theme.colorScheme.primary.withValues(alpha: 0.1),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(
            Icons.directions_bus_filled_outlined,
            color: theme.colorScheme.primary,
            size: 22,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              '$originName ➤ $destinationName',
              style: theme.textTheme.labelLarge?.copyWith(
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
              softWrap: true,
              maxLines: 2,
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            onPressed: () {
              setState(() {
                _isCollapsed = false;
                _manuallyExpanded = false;
              });
              originController.clear();
              destinationController.clear();
              notifier.resetSearch();
            },
            icon: const Icon(Icons.delete_outline_rounded),
            color: theme.colorScheme.error,
            visualDensity: VisualDensity.compact,
            tooltip: isBn ? 'সার্চ মুছুন' : 'Clear Search',
          ),
          IconButton(
            onPressed: () {
              setState(() {
                _isCollapsed = false;
                _manuallyExpanded = true;
              });
            },
            icon: const Icon(Icons.edit_note_rounded),
            color: theme.colorScheme.primary,
            visualDensity: VisualDensity.compact,
            tooltip: l10n.fareSearchChange,
          ),
        ],
      ),
    );
  }

  Widget _buildSearchCard(
    FareSearchState state,
    FareSearchNotifier notifier,
    AppLocalizations l10n,
    ThemeData theme,
    bool isBn,
  ) {
    return Container(
      key: const ValueKey('search_card_view'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(32),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: AppSearchableDropdown(
                  hintText: l10n.fromStop,
                  prefixIcon: Icons.my_location,
                  controller: originController,
                  isOpen: state.isOriginDropdownOpen,
                  isLoading: state.isLoading,
                  suggestions: state.originSuggestions,
                  onChanged: notifier.searchOrigin,
                  onTap: notifier.openOriginDropdown,
                  onSelected: (stop) {
                    originController.text = isBn
                        ? stop.nameBn
                        : (stop.nameEn ?? stop.nameBn);
                    notifier.selectOrigin(
                      stop,
                      noRoutesError: l10n.stopsSearchErrorMessage,
                    );
                  },
                  onClear: () {
                    originController.clear();
                    destinationController.clear();
                    notifier.resetSearch();
                  },
                ),
              ),
              const SizedBox(width: 8),
              _MapPickerIconButton(
                tooltip: isBn ? 'ম্যাপ থেকে শুরু বাছুন' : 'Select start from map',
                icon: Icons.map_outlined,
                onTap: () => _openStartMapPicker(
                  state: state,
                  notifier: notifier,
                  l10n: l10n,
                  isBn: isBn,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: AppSearchableDropdown(
                  hintText: l10n.toStop,
                  prefixIcon: Icons.location_on,
                  controller: destinationController,
                  readOnly: state.selectedOrigin == null,
                  isOpen: state.isDestinationDropdownOpen,
                  isLoading: state.isDestinationsLoading,
                  errorMessage: state.errorMessage,
                  suggestions: state.destinationSuggestions,
                  onChanged: notifier.searchDestination,
                  onTap: () {
                    if (state.selectedOrigin != null) {
                      notifier.openDestinationDropdown();
                    } else {
                      _showErrorSnackBar(
                        isBn
                            ? 'অনুগ্রহ করে প্রথমে যাত্রা শুরুর স্থান নির্বাচন করুন'
                            : 'Please select the starting point first',
                        isBn: isBn,
                      );
                    }
                  },
                  onSelected: (stop) {
                    destinationController.text = isBn
                        ? stop.nameBn
                        : (stop.nameEn ?? stop.nameBn);
                    notifier.selectDestination(stop);
                  },
                  onClear: () {
                    destinationController.clear();
                    notifier.clearDestination();
                  },
                ),
              ),
              const SizedBox(width: 8),
              _MapPickerIconButton(
                tooltip: isBn
                    ? 'ম্যাপ থেকে গন্তব্য বাছুন'
                    : 'Select destination from map',
                icon: Icons.add_location_alt_outlined,
                isMuted: state.selectedOrigin == null,
                onTap: () async {
                  if (state.selectedOrigin == null) {
                    _showErrorSnackBar(
                      isBn
                          ? 'অনুগ্রহ করে প্রথমে যাত্রা শুরুর স্থান নির্বাচন করুন'
                          : 'Please select the starting point first',
                      isBn: isBn,
                    );
                    return;
                  }
                  final picked = await context.push<StopEntity>(
                    AppRoutes.mapStopPicker,
                    extra: {
                      'title': isBn
                          ? 'গন্তব্য বাছুন'
                          : 'Pick Destination on Map',
                      'region': state.selectedRegion.value,
                    },
                  );
                  if (picked != null && mounted) {
                    destinationController.text = isBn
                        ? picked.nameBn
                        : (picked.nameEn ?? picked.nameBn);
                    notifier.selectDestination(picked);
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () {
              setState(() => _manuallyExpanded = false);
              notifier.calculateFare(
                noSelectionError: l10n.calculatedFareErrorMessage,
                noResultsError: l10n.fareSearchErrorMessage,
                loadingStopsError: l10n.loadingStopsError,
              );
            },
            child: state.isCalculatingFare
                ? SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: theme.colorScheme.onPrimary,
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.search, size: 20),
                      const SizedBox(width: 8),
                      Text(l10n.findBus),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildRegionSwitcher(
    FareSearchState state,
    FareSearchNotifier notifier,
    AppLocalizations l10n,
    ThemeData theme,
  ) {
    return AppSwitchButton<TransitRegion>(
      selectedValue: state.selectedRegion,
      options: [
        AppSwitchOption(
          value: TransitRegion.dhakaMetro,
          label: l10n.regionDhaka,
        ),
        AppSwitchOption(
          value: TransitRegion.ctgMetro,
          label: l10n.regionChittagong,
        ),
      ],
      onSelected: (region) {
        if (region != state.selectedRegion) {
          setState(() {
            _isCollapsed = false;
            _manuallyExpanded = false;
          });
          notifier.selectRegion(region);
          originController.clear();
          destinationController.clear();
        }
      },
    );
  }

  Widget _buildResultHeader(
    FareSearchState state,
    AppLocalizations l10n,
    ThemeData theme,
  ) {
    final resultCount = state.fareResults.isNotEmpty
        ? state.fareResults.length
        : (state.estimatedFare != null ? 1 : 0);
    final isBn = l10n.localeName == 'bn';
    final resultLabel = isBn
        ? '$resultCount ${l10n.results}'
        : '$resultCount ${resultCount == 1 ? 'Result' : 'Results'}';

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          l10n.allRoutes,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          resultLabel,
          style: TextStyle(
            color: theme.colorScheme.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildFareResults(
    FareSearchState state,
    AppLocalizations l10n,
    ThemeData theme,
  ) {
    final hasEstimate = state.fareResults.isEmpty && state.estimatedFare != null;
    final itemCount = hasEstimate ? 2 : state.fareResults.length + 1;

    return SliverPadding(
      padding: const EdgeInsets.all(20),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            if (hasEstimate) {
              if (index == 0) {
                return EstimatedFareCard(estimate: state.estimatedFare!);
              }
              return Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 24),
                child: _buildGovernmentDisclaimer(l10n, theme),
              );
            }
            if (index < state.fareResults.length) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: FareCard(
                  fare: state.fareResults[index],
                  preferredOriginId: state.selectedOrigin?.id,
                ),
              );
            }
            return Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 24),
              child: _buildGovernmentDisclaimer(l10n, theme),
            );
          },
          childCount: itemCount,
        ),
      ),
    );
  }
}

class _MapPickerIconButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final VoidCallback? onTap;
  final bool isMuted;

  const _MapPickerIconButton({
    required this.tooltip,
    required this.icon,
    required this.onTap,
    this.isMuted = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Tooltip(
      message: tooltip,
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.06),
              blurRadius: 24,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: Icon(
              icon,
              size: 22,
              color: isMuted
                  ? theme.colorScheme.outline.withValues(alpha: 0.45)
                  : theme.colorScheme.primary,
            ),
          ),
        ),
      ),
    );
  }
}
