import 'dart:developer' as developer;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/transit_region.dart';
import '../../../../core/di/routing_providers.dart';
import '../../../../core/di/usecase_providers.dart';
import '../../../../core/providers/settings_provider.dart';
import '../../../../core/routing/route_engine.dart';
import '../../../../core/routing/route_geometry.dart';
import '../../data/data_sources/spatial_fare_local_data_source.dart';
import '../../domain/entities/stop_entity/stop_entity.dart';
import '../../domain/entities/stop_entity/stop_location.dart';
import '../../domain/usecases/calculate_estimated_fare_usecase.dart';
import '../../domain/usecases/get_connected_stops_usecase.dart';
import '../../domain/usecases/get_fares_usecase.dart';
import '../../domain/usecases/search_stops_usecase.dart';
import '../states/fare_search_state.dart';

final fareSearchProvider = StateNotifierProvider<FareSearchNotifier, FareSearchState>((ref) {
  final settingsState = ref.read(settingsProvider);
  final notifier = FareSearchNotifier(
    searchStops: ref.watch(searchStopsUseCaseProvider),
    getConnectedStops: ref.watch(getConnectedStopsUseCaseProvider),
    getFares: ref.watch(getFaresUseCaseProvider),
    routeEngine: ref.watch(routeEngineProvider),
    spatialDataSource: ref.watch(spatialFareLocalDataSourceProvider),
    calculateEstimatedFare: ref.watch(calculateEstimatedFareUseCaseProvider),
    initialRegion: settingsState.selectedRegion,
    initialShowUnofficialStops: settingsState.showUnofficialStops,
    settingsNotifier: ref.read(settingsProvider.notifier),
  );
  ref.listen<bool>(
    settingsProvider.select((s) => s.showUnofficialStops),
    (_, show) => notifier.setShowUnofficialStops(show),
  );
  notifier.init();
  return notifier;
});

class FareSearchNotifier extends StateNotifier<FareSearchState> {
  final SearchStopsUseCase _searchStops;
  final GetConnectedStopsUseCase _getConnectedStops;
  final GetFaresUseCase _getFares;
  final RouteEngine _routeEngine;
  final SpatialFareLocalDataSource _spatialDataSource;
  final CalculateEstimatedFareUseCase _calculateEstimatedFare;
  final SettingsNotifier _settingsNotifier;

  List<StopEntity> _allStopsCache = [];
  List<StopEntity> _connectedStopsCache = [];
  bool _showUnofficialStops;

  List<StopEntity> get _visibleAllStops => filterVisibleStops(
        _allStopsCache,
        showUnofficial: _showUnofficialStops,
      );

  List<StopEntity> get _visibleConnectedStops => filterVisibleStops(
        _connectedStopsCache,
        showUnofficial: _showUnofficialStops,
      );

  FareSearchNotifier({
    required SearchStopsUseCase searchStops,
    required GetConnectedStopsUseCase getConnectedStops,
    required GetFaresUseCase getFares,
    required RouteEngine routeEngine,
    required SpatialFareLocalDataSource spatialDataSource,
    required CalculateEstimatedFareUseCase calculateEstimatedFare,
    required TransitRegion initialRegion,
    bool initialShowUnofficialStops = true,
    required SettingsNotifier settingsNotifier,
  })  : _searchStops = searchStops,
        _getConnectedStops = getConnectedStops,
        _getFares = getFares,
        _routeEngine = routeEngine,
        _spatialDataSource = spatialDataSource,
        _calculateEstimatedFare = calculateEstimatedFare,
        _showUnofficialStops = initialShowUnofficialStops,
        _settingsNotifier = settingsNotifier,
        super(FareSearchState(selectedRegion: initialRegion));

  void setShowUnofficialStops(bool show) {
    if (_showUnofficialStops == show) return;
    _showUnofficialStops = show;
    if (!mounted) return;
    final clearOrigin = !show && state.selectedOrigin?.isOfficial == false;
    final clearDest = !show && state.selectedDestination?.isOfficial == false;
    if (clearOrigin) {
      _connectedStopsCache = [];
    }
    state = state.copyWith(
      selectedOrigin: clearOrigin ? null : state.selectedOrigin,
      selectedDestination: (clearOrigin || clearDest) ? null : state.selectedDestination,
      originSuggestions: _visibleAllStops,
      destinationSuggestions: clearOrigin ? [] : _visibleConnectedStops,
      fareResults: (clearOrigin || clearDest) ? [] : state.fareResults,
      estimatedFare: (clearOrigin || clearDest) ? null : state.estimatedFare,
    );
  }

  Future<void> init() async {
    await loadAllStops();
  }

  Future<void> loadAllStops() async {
    if (!mounted) return;
    state = state.copyWith(isLoading: true, errorMessage: null);
    final result = await _searchStops('', region: state.selectedRegion.value);
    if (!mounted) return;
    result.fold(
      (failure) => state = state.copyWith(isLoading: false, errorMessage: failure.message),
      (stops) {
        final sorted = List<StopEntity>.from(stops)
          ..sort((a, b) => a.nameBn.compareTo(b.nameBn));
        _allStopsCache = sorted;
        state = state.copyWith(
          isLoading: false,
          originSuggestions: _visibleAllStops,
          errorMessage: null,
        );
      },
    );
  }

  Future<void> selectRegion(TransitRegion region) async {
    state = state.copyWith(
      selectedRegion: region,
      selectedOrigin: null,
      selectedDestination: null,
      originSuggestions: [],
      destinationSuggestions: [],
      fareResults: [],
      estimatedFare: null,
      errorMessage: null,
    );
    _settingsNotifier.setRegion(region);
    if (!mounted) return;
    await loadAllStops();
  }

  void searchOrigin(String query) {
    if (state.selectedOrigin != null) {
      _connectedStopsCache = [];
      state = state.copyWith(
        selectedOrigin: null,
        selectedDestination: null,
        destinationSuggestions: [],
        fareResults: [],
        estimatedFare: null,
        errorMessage: null,
      );
    }

    final cleanQuery = query.trim().toLowerCase();

    if (cleanQuery.isEmpty) {
      state = state.copyWith(originSuggestions: _visibleAllStops);
      return;
    }

    final filtered = rankStopsForQuery(_visibleAllStops, cleanQuery);

    state = state.copyWith(
      originSuggestions: filtered,
      isOriginDropdownOpen: true,
      isDestinationDropdownOpen: false,
    );
  }

  void openOriginDropdown() {
    state = state.copyWith(
      isOriginDropdownOpen: true,
      isDestinationDropdownOpen: false,
      originSuggestions: state.originSuggestions.isEmpty ? _visibleAllStops : state.originSuggestions,
    );
  }

  void closeOriginDropdown() {
    state = state.copyWith(isOriginDropdownOpen: false);
  }

  void openDestinationDropdown() {
    if (state.selectedOrigin == null) return;
    state = state.copyWith(
      isOriginDropdownOpen: false,
      isDestinationDropdownOpen: true,
      destinationSuggestions: state.destinationSuggestions.isEmpty ? _visibleConnectedStops : state.destinationSuggestions,
    );
  }

  void closeDestinationDropdown() {
    state = state.copyWith(isDestinationDropdownOpen: false);
  }

  Future<void> selectOrigin(StopEntity stop, {required String noRoutesError}) async {
    state = state.copyWith(
      selectedOrigin: stop,
      selectedDestination: null,
      originSuggestions: [],
      destinationSuggestions: [],
      fareResults: [],
      estimatedFare: null,
      errorMessage: null,
      isOriginDropdownOpen: false,
      isDestinationDropdownOpen: false,
      isDestinationsLoading: true,
    );

    final result = await _getConnectedStops(stop.id);
    if (!mounted) return;

    result.fold(
      (failure) => state = state.copyWith(
        errorMessage: failure.message,
        isDestinationsLoading: false,
      ),
      (destinations) {
        if (destinations.isEmpty) {
          if (stop.hasCoordinates) {
            final fallbackStops = _allStopsCache
                .where((s) => s.id != stop.id && s.hasCoordinates)
                .toList();
            _connectedStopsCache = fallbackStops;
            state = state.copyWith(
              destinationSuggestions: _visibleConnectedStops,
              isDestinationsLoading: false,
              errorMessage: null,
            );
          } else {
            state = state.copyWith(
              errorMessage: noRoutesError,
              isDestinationsLoading: false,
            );
          }
        } else {
          final sortedDestinations = List<StopEntity>.from(destinations)
            ..sort((a, b) => a.nameBn.compareTo(b.nameBn));
          _connectedStopsCache = sortedDestinations;
          state = state.copyWith(
            destinationSuggestions: _visibleConnectedStops,
            isDestinationsLoading: false,
            errorMessage: null,
          );
        }
      },
    );
  }

  void searchDestination(String query) {
    if (state.selectedOrigin == null) return;

    final cleanQuery = query.trim().toLowerCase();

    if (cleanQuery.isEmpty) {
      state = state.copyWith(
        destinationSuggestions: _visibleConnectedStops,
        isDestinationDropdownOpen: true,
        isOriginDropdownOpen: false,
      );
      return;
    }

    final connectedMatches = rankStopsForQuery(_visibleConnectedStops, cleanQuery);

    // Include stops with coordinates from other routes when the exact gazette
    // route omits them, unlocking the hybrid fare estimator.
    final connectedIds = connectedMatches.map((s) => s.id).toSet();
    final extraMatches = rankStopsForQuery(
      _visibleAllStops.where(
        (stop) =>
            stop.id != state.selectedOrigin?.id &&
            !connectedIds.contains(stop.id) &&
            stop.hasCoordinates,
      ),
      cleanQuery,
    );

    state = state.copyWith(
      destinationSuggestions: [...connectedMatches, ...extraMatches],
      isDestinationDropdownOpen: true,
      isOriginDropdownOpen: false,
    );
  }

  void selectDestination(StopEntity stop) {
    state = state.copyWith(
      selectedDestination: stop,
      destinationSuggestions: [],
      fareResults: [],
      estimatedFare: null,
      isDestinationDropdownOpen: false,
      errorMessage: null,
    );
  }

  void clearDestination() {
    state = state.copyWith(
      selectedDestination: null,
      destinationSuggestions: _connectedStopsCache,
      fareResults: [],
      estimatedFare: null,
      errorMessage: null,
    );
  }

  Future<void> swapStations() async {
    final oldOrigin = state.selectedOrigin;
    final oldDestination = state.selectedDestination;

    if (oldOrigin == null || oldDestination == null) return;

    state = state.copyWith(
      selectedOrigin: oldDestination,
      selectedDestination: oldOrigin,
      originSuggestions: [],
      destinationSuggestions: [],
      fareResults: [],
      estimatedFare: null,
      isDestinationsLoading: true,
    );

    final result = await _getConnectedStops(oldDestination.id);
    if (!mounted) return;

    result.fold(
      (failure) => state = state.copyWith(
        errorMessage: failure.message,
        isDestinationsLoading: false,
      ),
      (destinations) {
        final sortedDestinations = List<StopEntity>.from(destinations)
          ..sort((a, b) => a.nameBn.compareTo(b.nameBn));
        _connectedStopsCache = sortedDestinations;
        state = state.copyWith(
          destinationSuggestions: sortedDestinations,
          isDestinationsLoading: false,
          errorMessage: null,
        );
      },
    );
  }

  Future<void> calculateFare({
    required String noSelectionError,
    required String noResultsError,
    required String loadingStopsError,
  }) async {
    if (state.isDestinationsLoading) {
      state = state.copyWith(errorMessage: loadingStopsError);
      return;
    }
    final origin = state.selectedOrigin;
    final destination = state.selectedDestination;
    if (origin == null || destination == null || destination.id.isEmpty) {
      state = state.copyWith(errorMessage: noSelectionError);
      return;
    }

    state = state.copyWith(
      isCalculatingFare: true,
      fareResults: [],
      estimatedFare: null,
      errorMessage: null,
    );

    final isCustomPin = origin.id.startsWith('pin:') || destination.id.startsWith('pin:');
    if (!isCustomPin) {
      final result = await _getFares(
        originId: origin.id,
        destinationId: destination.id,
      );
      if (!mounted) return;

      final handled = result.fold(
        (failure) {
          developer.log(
            'getFares failed: ${failure.message}',
            name: 'FareSearch',
          );
          state = state.copyWith(isCalculatingFare: false, errorMessage: failure.message);
          return true;
        },
        (fares) {
          if (fares.isNotEmpty) {
            state = state.copyWith(isCalculatingFare: false, fareResults: fares);
            return true;
          }
          return false;
        },
      );
      if (handled) return;
    }

    await _calculateHybridEstimate(
      origin: origin,
      destination: destination,
      noResultsError: noResultsError,
    );
  }

  Future<void> _calculateHybridEstimate({
    required StopEntity origin,
    required StopEntity destination,
    required String noResultsError,
  }) async {
    final isCustomPin = origin.id.startsWith('pin:') || destination.id.startsWith('pin:');
    try {
      // 1. Prefer an exact shared-route estimate with official BRTA bracketing
      //    proof whenever both stops sit on the same route (e.g. everyday stops
      //    like Maleker Bari -> Konabari on A-266).
      if (!isCustomPin) {
        final bracket = await _spatialDataSource.findBestSharedRouteEstimate(
          originId: origin.id,
          destinationId: destination.id,
        );
        if (!mounted) return;
        if (bracket != null) {
          final outerEntity = bracket.outerOfficialFare?.toEntity();
          final innerEntity = bracket.innerOfficialFare?.toEntity();
          final refs = [
            ?innerEntity,
            ?outerEntity,
          ];
          final estimate = _calculateEstimatedFare(
            origin: origin,
            destination: destination,
            distanceKm: bracket.distanceKm,
            baseRatePerKm: bracket.baseFarePerKm,
            minimumFare: bracket.minimumFare,
            source: RouteSource.gazetteCumulative,
            nearbyGazetteFares: refs,
            matchedRouteId: bracket.routeId,
            matchedRouteCode: bracket.routeCode,
            matchedRouteNameBn: bracket.routeNameBn,
            matchedRouteNameEn: bracket.routeNameEn,
            segmentStops: bracket.segmentStops,
            swapSegmentEndpoints: bracket.swapSegmentEndpoints,
            bracketingOuterFare: outerEntity,
            bracketingInnerFare: innerEntity,
          );
          state = state.copyWith(
            isCalculatingFare: false,
            fareResults: [],
            estimatedFare: estimate,
            errorMessage: null,
          );
          return;
        }
      }

      // 2. Fallback for arbitrary dropped pins or cross-route pairs without a
      //    shared bus route.
      final originPt = origin.geoPoint;
      final destPt = destination.geoPoint;
      if (originPt == null || destPt == null) {
        developer.log(
          'Hybrid estimate skipped: missing coordinates origin=${origin.id} dest=${destination.id}',
          name: 'FareSearch',
        );
        state = state.copyWith(isCalculatingFare: false, errorMessage: noResultsError);
        return;
      }

      final rate = await _spatialDataSource.getActiveFareRate(
        region: state.selectedRegion.value,
      );
      if (!mounted) return;
      if (rate == null) {
        developer.log(
          'No active fare revision found in SQLite for region=${state.selectedRegion.value}',
          name: 'FareSearch',
        );
        state = state.copyWith(isCalculatingFare: false, errorMessage: noResultsError);
        return;
      }

      final geometry = await _routeEngine.calculateRoute(originPt, destPt);
      final nearbyModels = await _spatialDataSource.findNearbyGazetteFares(
        origin: originPt,
        destination: destPt,
        region: state.selectedRegion.value,
      );
      if (!mounted) return;

      final estimate = _calculateEstimatedFare(
        origin: origin,
        destination: destination,
        distanceKm: geometry.distanceKm,
        baseRatePerKm: rate.baseFarePerKm,
        minimumFare: rate.minimumFare,
        source: geometry.source,
        routeGeometry: geometry,
        nearbyGazetteFares: nearbyModels.map((m) => m.toEntity()).toList(),
      );

      state = state.copyWith(
        isCalculatingFare: false,
        fareResults: [],
        estimatedFare: estimate,
        errorMessage: null,
      );
    } catch (e, stackTrace) {
      developer.log(
        'Hybrid estimate failed for ${origin.id} -> ${destination.id}',
        name: 'FareSearch',
        error: e,
        stackTrace: stackTrace,
      );
      if (!mounted) return;
      state = state.copyWith(isCalculatingFare: false, errorMessage: noResultsError);
    }
  }

  void setOriginFromPicker(StopEntity stop, {required String noRoutesError}) {
    if (stop.id.startsWith('pin:')) {
      _connectedStopsCache = _allStopsCache.where((s) => s.hasCoordinates).toList();
      state = state.copyWith(
        selectedOrigin: stop,
        selectedDestination: null,
        destinationSuggestions: _connectedStopsCache,
        fareResults: [],
        estimatedFare: null,
        errorMessage: null,
        isOriginDropdownOpen: false,
        isDestinationDropdownOpen: false,
        isDestinationsLoading: false,
      );
      return;
    }
    selectOrigin(stop, noRoutesError: noRoutesError);
  }

  void clearSuggestions() {
    if (!mounted) return;
    state = state.copyWith(
      originSuggestions: [],
      destinationSuggestions: [],
      isOriginDropdownOpen: false,
      isDestinationDropdownOpen: false,
    );
  }

  void resetSearch() {
    _connectedStopsCache = [];
    state = FareSearchState(selectedRegion: state.selectedRegion);
  }
}
