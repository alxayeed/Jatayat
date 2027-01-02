import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/error_handler.dart';
import '../../../../core/providers/settings_provider.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/styles/app_colors.dart';
import '../../../../core/ui/widgets/responsive_content.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../feedback/domain/entities/feedback_submission.dart';
import '../../../feedback/presentation/providers/feedback_providers.dart';
import '../../domain/entities/bus_route/bus_route.dart';
import '../providers/route_explorer_provider.dart';
import '../providers/route_network_provider.dart';
import '../widgets/route_card.dart';
import '../widgets/route_card_shimmer.dart';
import '../widgets/route_network_map_panel.dart';

class RouteListScreen extends ConsumerStatefulWidget {
  const RouteListScreen({super.key});

  @override
  ConsumerState<RouteListScreen> createState() => _RouteListScreenState();
}

class _RouteListScreenState extends ConsumerState<RouteListScreen> {
  final ScrollController _listController = ScrollController();
  final ScrollController _landscapeListController = ScrollController();
  final DraggableScrollableController _sheetController =
      DraggableScrollableController();
  final TextEditingController _searchController = TextEditingController();

  int _fitNonce = 0;
  bool _hideUnselected = false;
  List<BusRoute> _lastRoutes = const [];

  static const double _desktopListWidth = 360.0;
  static const double _mobileLandscapeListWidth = 268.0;
  static const double _estimatedCardExtent = 178.0;
  static const double _compactRowExtent = 54.0;

  @override
  void dispose() {
    _listController.dispose();
    _landscapeListController.dispose();
    _sheetController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _toggleOrientation({required bool currentlyLandscape}) {
    if (kIsWeb) return;
    if (currentlyLandscape) {
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
      ]);
      // Release lock after rotation settles only if Route Explorer map mode
      // is still the active top route; all other screens stay portrait-only.
      Future<void>.delayed(const Duration(milliseconds: 600), () {
        if (!mounted) return;
        final router = GoRouter.of(context);
        final path = router.routerDelegate.currentConfiguration.uri.path;
        final isStillAllowed = path == AppRoutes.routeExplorer &&
            ref.read(routeExplorerShowMapProvider) != false;
        if (isStillAllowed) {
          SystemChrome.setPreferredOrientations(DeviceOrientation.values);
        }
      });
    } else {
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    }
  }

  void _scrollToRoute(
    String routeId, {
    bool compactSheet = false,
    bool landscapeCompact = false,
  }) {
    if (compactSheet) {
      if (_sheetController.isAttached &&
          (_sheetController.size < 0.35 || _sheetController.size > 0.72)) {
        _sheetController.animateTo(
          0.45,
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
        );
      }
      return;
    }

    final controller = landscapeCompact
        ? _landscapeListController
        : _listController;
    final extent = landscapeCompact ? _compactRowExtent : _estimatedCardExtent;
    if (!controller.hasClients) return;
    final idx = _lastRoutes.indexWhere((r) => r.id == routeId);
    if (idx < 0) return;
    final target = (idx * extent).clamp(
      0.0,
      controller.position.maxScrollExtent,
    );
    controller.animateTo(
      target,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  void _handleSelectRoute(
    String? routeId, {
    required bool fromMap,
    bool compactSheet = false,
    bool landscapeCompact = false,
  }) {
    ref.read(selectedNetworkRouteIdProvider.notifier).state = routeId;
    if (fromMap) {
      if (routeId != null) {
        _scrollToRoute(
          routeId,
          compactSheet: compactSheet,
          landscapeCompact: landscapeCompact,
        );
      }
    } else {
      setState(() => _fitNonce++);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final routeState = ref.watch(routeExplorerProvider);
    final region = ref.watch(
      settingsProvider.select((s) => s.selectedRegion.value),
    );
    final showUnofficial = ref.watch(
      settingsProvider.select((s) => s.showUnofficialStops),
    );
    final showMapOverride = ref.watch(routeExplorerShowMapProvider);
    final selectedRouteId = ref.watch(selectedNetworkRouteIdProvider);
    final theme = Theme.of(context);
    final isBn = Localizations.localeOf(context).languageCode == 'bn';
    final mediaSize = MediaQuery.sizeOf(context);
    final isLandscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    final isDesktopWide =
        mediaSize.width >= kDesktopBreakpoint &&
        (kIsWeb || mediaSize.height >= 520);
    final isMobileLandscape = !kIsWeb && isLandscape && !isDesktopWide;
    final isWideOrLandscape = isDesktopWide || isMobileLandscape;

    // Default: show map immediately on desktop/landscape screens; start with
    // the fast card list on portrait mobile so tiles only load when requested.
    final showMap = showMapOverride ?? isWideOrLandscape;

    final networkAsync = showMap
        ? ref.watch(routeNetworkProvider(region))
        : null;
    final allNetworkItems =
        networkAsync?.valueOrNull ?? const <RouteNetworkItem>[];
    final colorByRouteId = <String, Color>{
      for (final item in allNetworkItems) item.id: item.color,
    };
    final selectedNetworkItem = selectedRouteId == null
        ? null
        : allNetworkItems.where((r) => r.id == selectedRouteId).firstOrNull;
    final feedbackContext = FeedbackContext(
      sourceScreen: 'route_explorer',
      region: region,
      routeId: selectedNetworkItem?.id,
      routeCode: selectedNetworkItem?.routeCode,
      routeNameBn: selectedNetworkItem?.nameBn,
      routeNameEn: selectedNetworkItem?.nameEn,
      routeStops: selectedNetworkItem == null
          ? const []
          : selectedNetworkItem.stops
                .map(
                  (s) => FeedbackStopOption(
                    stopId: s.stopId,
                    nameBn: s.nameBn,
                    nameEn: s.nameEn,
                    lat: s.lat,
                    lng: s.lng,
                    isOfficial: s.isOfficial,
                  ),
                )
                .toList(growable: false),
      polylinePoints: selectedNetworkItem?.points ?? const [],
    );

    Widget buildSearchField({
      EdgeInsetsGeometry padding = const EdgeInsets.fromLTRB(12, 0, 12, 10),
      bool dense = true,
      double? height,
    }) {
      Widget field = TextField(
        controller: _searchController,
        onChanged: (value) =>
            ref.read(routeExplorerProvider.notifier).search(value),
        textAlignVertical: dense ? TextAlignVertical.center : null,
        style: dense ? theme.textTheme.bodySmall : theme.textTheme.bodyMedium,
        decoration: InputDecoration(
          hintText: l10n.searchRoute,
          hintStyle: (dense
                  ? theme.textTheme.bodySmall
                  : theme.textTheme.bodyMedium)
              ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          prefixIcon: Icon(
            Icons.search,
            size: dense ? 18 : 22,
            color: theme.colorScheme.primary,
          ),
          prefixIconConstraints: dense
              ? const BoxConstraints(minWidth: 34, minHeight: 34)
              : null,
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  padding: EdgeInsets.zero,
                  constraints: dense
                      ? const BoxConstraints(minWidth: 32, minHeight: 32)
                      : null,
                  icon: const Icon(Icons.close_rounded, size: 16),
                  onPressed: () {
                    _searchController.clear();
                    ref.read(routeExplorerProvider.notifier).search('');
                  },
                )
              : null,
          suffixIconConstraints: dense
              ? const BoxConstraints(minWidth: 32, minHeight: 32)
              : null,
          isDense: dense,
          contentPadding: dense
              ? const EdgeInsets.symmetric(horizontal: 10, vertical: 0)
              : null,
          filled: true,
          fillColor: theme.colorScheme.surfaceContainerLowest,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: theme.colorScheme.primary.withValues(alpha: 0.12),
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: theme.colorScheme.primary.withValues(alpha: 0.12),
            ),
          ),
        ),
      );
      if (height != null) {
        field = SizedBox(height: height, child: field);
      }
      return Padding(padding: padding, child: field);
    }

    Widget buildCompactRouteRow(BusRoute route) {
      final isSelected = selectedRouteId == route.id;
      final accent = colorByRouteId[route.id] ?? theme.colorScheme.primary;
      final stopCount = route.stopCountFor(showUnofficial: showUnofficial);
      final canSelect = allNetworkItems.any((r) => r.id == route.id);

      return Padding(
        padding: const EdgeInsets.only(bottom: 5),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: canSelect
              ? () {
                  final nextId = route.id == selectedRouteId ? null : route.id;
                  _handleSelectRoute(nextId, fromMap: false);
                }
              : () => context.push(
                  '${AppRoutes.routeDetails}/${route.id}?code=${route.routeCode}',
                ),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: isSelected
                  ? accent.withValues(alpha: 0.12)
                  : theme.colorScheme.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isSelected ? accent : theme.colorScheme.outlineVariant,
                width: isSelected ? 1.5 : 0.9,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 4,
                  height: 26,
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(width: 7),
                SizedBox(
                  width: 58,
                  child: Text(
                    route.routeCode,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: isSelected ? accent : theme.colorScheme.onSurface,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isBn
                            ? route.nameBn
                            : (route.nameEn ?? route.nameBn),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontWeight: isSelected
                              ? FontWeight.w700
                              : FontWeight.w600,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      Text(
                        '${stopCount}s • ${route.totalDistanceKm.toStringAsFixed(1)} km',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontSize: 10,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: isBn ? 'বিস্তারিত' : 'Details',
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 26,
                    minHeight: 26,
                  ),
                  icon: Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: isSelected
                        ? accent
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                  onPressed: () => context.push(
                    '${AppRoutes.routeDetails}/${route.id}?code=${route.routeCode}',
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    Widget buildRouteList({required EdgeInsetsGeometry padding}) {
      return routeState.when(
        data: (routes) {
          _lastRoutes = routes;
          if (routes.isEmpty) {
            return _buildEmptyState(l10n, theme);
          }
          return RefreshIndicator(
            onRefresh: () async {
              if (showMap) {
                ref.invalidate(routeNetworkProvider(region));
              }
              await ref.read(routeExplorerProvider.notifier).refresh();
            },
            child: ListView.builder(
              controller: _listController,
              padding: padding,
              itemCount: routes.length,
              itemBuilder: (context, index) {
                final route = routes[index];
                final isSelected = showMap && selectedRouteId == route.id;
                final accent = showMap ? colorByRouteId[route.id] : null;
                final canSelectOnMap =
                    showMap && allNetworkItems.any((r) => r.id == route.id);

                return RouteCard(
                  route: route,
                  accentColor: accent,
                  isSelected: isSelected,
                  onTap: canSelectOnMap
                      ? () {
                          final nextId = route.id == selectedRouteId
                              ? null
                              : route.id;
                          _handleSelectRoute(nextId, fromMap: false);
                        }
                      : null,
                  onViewDetails: showMap
                      ? () => context.push(
                          '${AppRoutes.routeDetails}/${route.id}?code=${route.routeCode}',
                        )
                      : null,
                );
              },
            ),
          );
        },
        loading: () => ListView.builder(
          padding: padding,
          itemCount: 5,
          itemBuilder: (context, index) => const RouteCardShimmer(),
        ),
        error: (error, stack) => _buildErrorState(error, ref, l10n, theme),
      );
    }

    Widget buildMapPanel({
      required EdgeInsetsGeometry margin,
      bool showToolbar = true,
      bool framed = true,
      double bottomMapPadding = 36,
      bool compactSheet = false,
      bool landscapeCompact = false,
      VoidCallback? onRotateTap,
    }) {
      return Padding(
        padding: margin,
        child: networkAsync!.when(
          data: (items) {
            if (items.isEmpty) return const SizedBox.shrink();
            final validSelected =
                selectedRouteId != null &&
                    items.any((r) => r.id == selectedRouteId)
                ? selectedRouteId
                : null;
            return RouteNetworkMapPanel(
              routes: items,
              selectedRouteId: validSelected,
              fitNonce: _fitNonce,
              hideUnselected: _hideUnselected,
              onHideUnselectedChanged: (v) =>
                  setState(() => _hideUnselected = v),
              showToolbar: showToolbar,
              framed: framed,
              bottomMapPadding: bottomMapPadding,
              isLandscape: isLandscape,
              onRotateTap: onRotateTap,
              onSelectRoute: (id, {required fromMap}) => _handleSelectRoute(
                id,
                fromMap: fromMap,
                compactSheet: compactSheet,
                landscapeCompact: landscapeCompact,
              ),
            );
          },
          loading: () => Container(
            decoration: framed
                ? BoxDecoration(
                    color: theme.colorScheme.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: theme.colorScheme.outlineVariant),
                  )
                : null,
            child: const Center(child: CircularProgressIndicator()),
          ),
          error: (err, _) => Container(
            padding: const EdgeInsets.all(16),
            decoration: framed
                ? BoxDecoration(
                    color: theme.colorScheme.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: theme.colorScheme.outlineVariant),
                  )
                : null,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.error_outline,
                  color: theme.colorScheme.error,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    isBn
                        ? 'নেটওয়ার্ক ম্যাপ লোড করা যায়নি'
                        : 'Could not load network map',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
                TextButton(
                  onPressed: () =>
                      ref.invalidate(routeNetworkProvider(region)),
                  child: Text(l10n.retry),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // Ultra-clean mobile landscape mode: NO bottom nav, NO AppBar, NO Dim/Hide
    // toolbar strip under the map — edge-to-edge map under the status bar /
    // camera cutout with a floating back button to return to normal mode, and
    // a compact right rail with a slim icon row above the 1-line route list.
    if (isMobileLandscape && showMap) {
      void exitToNormalMode() {
        ref.read(routeExplorerShowMapProvider.notifier).state = false;
      }

      return FeedbackContextScope(
        resolver: () => feedbackContext,
        child: PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) exitToNormalMode();
          },
          child: Scaffold(
          body: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: buildMapPanel(
                        margin: EdgeInsets.zero,
                        showToolbar: false,
                        framed: false,
                        bottomMapPadding: 28,
                        landscapeCompact: true,
                      ),
                    ),
                    Positioned(
                      top: 0,
                      left: 0,
                      child: SafeArea(
                        right: false,
                        bottom: false,
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: Material(
                            color: theme.colorScheme.surface
                                .withValues(alpha: 0.92),
                            shape: const CircleBorder(),
                            elevation: 3,
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: exitToNormalMode,
                              child: Tooltip(
                                message: isBn
                                    ? 'স্বাভাবিক মোডে ফিরুন'
                                    : 'Back to normal view',
                                child: SizedBox(
                                  width: 40,
                                  height: 40,
                                  child: Icon(
                                    Icons.arrow_back_rounded,
                                    size: 20,
                                    color: theme.colorScheme.onSurface,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: _mobileLandscapeListWidth,
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  border: Border(
                    left: BorderSide(color: theme.colorScheme.outlineVariant),
                  ),
                ),
                child: SafeArea(
                  left: false,
                  child: Column(
                    children: [
                      // Slim icon row above the route list (replaces Dim/Hide bar + AppBar).
                      Padding(
                        padding: const EdgeInsets.fromLTRB(4, 4, 4, 2),
                        child: Row(
                          children: [
                            IconButton(
                              tooltip: _hideUnselected
                                  ? (isBn
                                        ? 'অন্যান্য হালকা দেখান'
                                        : 'Dim others')
                                  : (isBn ? 'অন্যান্য লুকান' : 'Hide others'),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 36,
                                minHeight: 36,
                              ),
                              visualDensity: VisualDensity.compact,
                              icon: Icon(
                                _hideUnselected
                                    ? Icons.visibility_off_rounded
                                    : Icons.visibility_rounded,
                                size: 20,
                                color: _hideUnselected
                                    ? AppColors.primary
                                    : theme.colorScheme.onSurfaceVariant,
                              ),
                              onPressed: () => setState(
                                () => _hideUnselected = !_hideUnselected,
                              ),
                            ),
                            IconButton(
                              tooltip: isBn ? 'ফিট করুন' : 'Fit bounds',
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 36,
                                minHeight: 36,
                              ),
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(
                                Icons.fit_screen_rounded,
                                size: 20,
                              ),
                              onPressed: () => setState(() => _fitNonce++),
                            ),
                            if (selectedRouteId != null)
                              IconButton(
                                tooltip: isBn ? 'সব দেখান' : 'Show all',
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(
                                  minWidth: 36,
                                  minHeight: 36,
                                ),
                                visualDensity: VisualDensity.compact,
                                icon: const Icon(
                                  Icons.layers_clear_rounded,
                                  size: 19,
                                ),
                                onPressed: () =>
                                    _handleSelectRoute(null, fromMap: false),
                              ),
                            const Spacer(),
                            IconButton(
                              tooltip: isBn ? 'পোর্ট্রেট ভিউ' : 'Portrait view',
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 36,
                                minHeight: 36,
                              ),
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(
                                Icons.stay_current_portrait_rounded,
                                size: 20,
                              ),
                              onPressed: () =>
                                  _toggleOrientation(currentlyLandscape: true),
                            ),
                            IconButton(
                              tooltip: isBn ? 'তালিকা ভিউ' : 'List view',
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 36,
                                minHeight: 36,
                              ),
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(
                                Icons.view_list_rounded,
                                size: 20,
                              ),
                              onPressed: exitToNormalMode,
                            ),
                          ],
                        ),
                      ),
                      buildSearchField(
                        padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
                        dense: true,
                        height: 36,
                      ),
                      Expanded(
                        child: routeState.when(
                          data: (routes) {
                            _lastRoutes = routes;
                            if (routes.isEmpty) {
                              return _buildEmptyState(l10n, theme);
                            }
                            return ListView.builder(
                              controller: _landscapeListController,
                              itemExtent: _compactRowExtent,
                              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                              itemCount: routes.length,
                              itemBuilder: (context, index) =>
                                  buildCompactRouteRow(routes[index]),
                            );
                          },
                          loading: () =>
                              const Center(child: CircularProgressIndicator()),
                          error: (error, _) =>
                              _buildErrorState(error, ref, l10n, theme),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    }

    Widget buildMobileSheetMapView(BoxConstraints constraints) {
      final selectedItem = selectedRouteId == null
          ? null
          : allNetworkItems.where((r) => r.id == selectedRouteId).firstOrNull;
      final routes = routeState.valueOrNull ?? const <BusRoute>[];
      _lastRoutes = routes;

      return Stack(
        children: [
          Positioned.fill(
            child: buildMapPanel(
              margin: EdgeInsets.zero,
              showToolbar: false,
              framed: false,
              compactSheet: true,
              bottomMapPadding: constraints.maxHeight * 0.44,
            ),
          ),
          DraggableScrollableSheet(
            controller: _sheetController,
            initialChildSize: 0.45,
            minChildSize: 0.20,
            maxChildSize: 0.88,
            snap: true,
            snapSizes: const [0.20, 0.45, 0.88],
            builder: (context, scrollController) {
              return Material(
                elevation: 10,
                color: theme.colorScheme.surface,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(22),
                ),
                clipBehavior: Clip.antiAlias,
                child: CustomScrollView(
                  controller: scrollController,
                  slivers: [
                    SliverToBoxAdapter(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(height: 8),
                          Container(
                            width: 40,
                            height: 4,
                            decoration: BoxDecoration(
                              color: theme.colorScheme.outlineVariant,
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(12, 10, 8, 6),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(3),
                                  decoration: BoxDecoration(
                                    color: theme
                                        .colorScheme
                                        .surfaceContainerHighest,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      _SheetModeChip(
                                        label: isBn ? 'হালকা' : 'Dim others',
                                        selected: !_hideUnselected,
                                        onTap: () => setState(
                                          () => _hideUnselected = false,
                                        ),
                                      ),
                                      const SizedBox(width: 2),
                                      _SheetModeChip(
                                        label: isBn ? 'লুকান' : 'Hide others',
                                        selected: _hideUnselected,
                                        onTap: () => setState(
                                          () => _hideUnselected = true,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Spacer(),
                                IconButton(
                                  tooltip: isBn ? 'ফিট করুন' : 'Fit bounds',
                                  visualDensity: VisualDensity.compact,
                                  icon: const Icon(
                                    Icons.fit_screen_rounded,
                                    size: 20,
                                  ),
                                  onPressed: () =>
                                      setState(() => _fitNonce++),
                                ),
                                if (!kIsWeb)
                                  IconButton(
                                    tooltip: isBn
                                        ? 'ল্যান্ডস্কেপ ভিউ'
                                        : 'Landscape view',
                                    visualDensity: VisualDensity.compact,
                                    icon: const Icon(
                                      Icons.stay_current_landscape_rounded,
                                      size: 20,
                                    ),
                                    onPressed: () => _toggleOrientation(
                                      currentlyLandscape: false,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          if (selectedItem != null)
                            Container(
                              margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: selectedItem.color.withValues(
                                  alpha: 0.10,
                                ),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: selectedItem.color,
                                  width: 1.5,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: selectedItem.color,
                                      borderRadius: BorderRadius.circular(7),
                                    ),
                                    child: Text(
                                      selectedItem.routeCode,
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w800,
                                          ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      isBn
                                          ? selectedItem.nameBn
                                          : (selectedItem.nameEn ??
                                                selectedItem.nameBn),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                  ),
                                  TextButton(
                                    style: TextButton.styleFrom(
                                      visualDensity: VisualDensity.compact,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                      ),
                                      minimumSize: Size.zero,
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    onPressed: () => context.push(
                                      '${AppRoutes.routeDetails}/${selectedItem.id}'
                                      '?code=${Uri.encodeComponent(selectedItem.routeCode)}',
                                    ),
                                    child: Text(
                                      isBn ? 'বিস্তারিত →' : 'Details →',
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: isBn ? 'সব দেখান' : 'Show all',
                                    visualDensity: VisualDensity.compact,
                                    icon: const Icon(
                                      Icons.close_rounded,
                                      size: 18,
                                    ),
                                    onPressed: () => _handleSelectRoute(
                                      null,
                                      fromMap: false,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          buildSearchField(
                            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                            dense: true,
                          ),
                        ],
                      ),
                    ),
                    if (routeState.isLoading)
                      const SliverFillRemaining(
                        hasScrollBody: false,
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (routeState.hasError)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: _buildErrorState(
                          routeState.error!,
                          ref,
                          l10n,
                          theme,
                        ),
                      )
                    else if (routes.isEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: _buildEmptyState(l10n, theme),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                        sliver: SliverFixedExtentList.builder(
                          itemExtent: _compactRowExtent,
                          itemCount: routes.length,
                          itemBuilder: (context, index) =>
                              buildCompactRouteRow(routes[index]),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ],
      );
    }

    return FeedbackContextScope(
      resolver: () => feedbackContext,
      child: Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.routeExplorer,
          style: theme.textTheme.titleLarge?.copyWith(fontSize: 20),
        ),
        actions: [
          IconButton(
            tooltip: showMap
                ? (isBn ? 'তালিকা ভিউ' : 'List view')
                : (isBn ? 'ম্যাপ ভিউ' : 'Map view'),
            icon: Icon(
              showMap ? Icons.view_list_rounded : Icons.map_outlined,
              color: showMap
                  ? theme.colorScheme.primary
                  : theme.colorScheme.onSurface,
              size: 24,
            ),
            onPressed: () {
              ref.read(routeExplorerShowMapProvider.notifier).state = !showMap;
            },
          ),
          InkWell(
            onTap: () => context.push(AppRoutes.settings),
            child: Icon(
              Icons.settings,
              color: theme.colorScheme.onSurface,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          if (!showMap) {
            return ResponsiveContent(
              maxWidth: 960,
              child: Column(
                children: [
                  buildSearchField(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    dense: false,
                  ),
                  Expanded(
                    child: buildRouteList(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                    ),
                  ),
                ],
              ),
            );
          }

          // Wide desktop/web: full-height map in center with toolbar,
          // compact full-height route list on the right.
          if (isDesktopWide) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: buildMapPanel(
                    margin: const EdgeInsets.fromLTRB(16, 0, 4, 16),
                  ),
                ),
                SizedBox(
                  width: _desktopListWidth,
                  child: Column(
                    children: [
                      buildSearchField(
                        padding: const EdgeInsets.fromLTRB(8, 0, 16, 10),
                      ),
                      Expanded(
                        child: buildRouteList(
                          padding: const EdgeInsets.fromLTRB(8, 0, 16, 16),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          }

          // Native mobile portrait: full-screen map + DraggableScrollableSheet.
          if (!kIsWeb) {
            return buildMobileSheetMapView(constraints);
          }

          // Narrow web browser fallback (keeps controls outside WebGL canvas).
          return Column(
            children: [
              Expanded(
                flex: 5,
                child: buildMapPanel(
                  margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                ),
              ),
              buildSearchField(
                padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
              ),
              Expanded(
                flex: 5,
                child: buildRouteList(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                ),
              ),
            ],
          );
        },
      ),
    ),
    );
  }

  Widget _buildEmptyState(AppLocalizations l10n, ThemeData theme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.directions_bus_outlined,
            size: 64,
            color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 16),
          Text(l10n.noRoutesFound, style: theme.textTheme.titleMedium),
          Text(
            l10n.trySearching,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(
    Object error,
    WidgetRef ref,
    AppLocalizations l10n,
    ThemeData theme,
  ) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, color: theme.colorScheme.error, size: 48),
            const SizedBox(height: 16),
            Text(l10n.failedToLoadRoutes, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              AppErrorHandler.getFriendlyMessage(error, l10n),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () =>
                  ref.read(routeExplorerProvider.notifier).refresh(),
              child: Text(l10n.retry),
            ),
          ],
        ),
      ),
    );
  }
}

class _SheetModeChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SheetModeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: selected ? Colors.white : theme.colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
