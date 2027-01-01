import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/fare_finder/data/data_sources/spatial_fare_local_data_source.dart';
import '../../features/fare_finder/domain/usecases/calculate_estimated_fare_usecase.dart';
import '../routing/hybrid_route_engine.dart';
import '../routing/offline_route_engine.dart';
import '../routing/osrm_route_engine.dart';
import '../routing/route_engine.dart';
import '../routing/sqlite_route_cache_store.dart';
import 'core_providers.dart';

final routeCacheStoreProvider = Provider<RouteCacheStore>((ref) {
  final localDB = ref.watch(localDatabaseProvider);
  return SqliteRouteCacheStore(localDB);
});

final routeEngineProvider = Provider<RouteEngine>((ref) {
  final cache = ref.watch(routeCacheStoreProvider);
  final configuredBaseUrl = dotenv.env['ROUTING_BASE_URL']?.trim();
  final baseUrl = (configuredBaseUrl != null && configuredBaseUrl.isNotEmpty)
      ? configuredBaseUrl
      : 'https://router.project-osrm.org';

  return HybridRouteEngine(
    cache: cache,
    onlineEngine: OsrmRouteEngine(baseUrl: baseUrl),
    offlineEngine: const OfflineRouteEngine(),
  );
});

final spatialFareLocalDataSourceProvider =
    Provider<SpatialFareLocalDataSource>((ref) {
  final localDB = ref.watch(localDatabaseProvider);
  return SpatialFareLocalDataSource(localDB);
});

final calculateEstimatedFareUseCaseProvider =
    Provider<CalculateEstimatedFareUseCase>((ref) {
  return const CalculateEstimatedFareUseCase();
});
