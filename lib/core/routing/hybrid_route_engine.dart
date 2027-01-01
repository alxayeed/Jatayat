import '../geo/geo_point.dart';
import 'route_engine.dart';
import 'route_geometry.dart';

/// Multi-tier routing proxy matching Jatayat's offline-first architecture:
/// 1. Local cache ([RouteCacheStore]) — instant, zero network.
/// 2. Online routing ([onlineEngine]) — true road distance, cached on success.
/// 3. Offline fallback ([offlineEngine]) — Haversine estimate, never cached.
class HybridRouteEngine implements RouteEngine {
  final RouteCacheStore _cache;
  final RouteEngine _online;
  final RouteEngine _offline;

  const HybridRouteEngine({
    required RouteCacheStore cache,
    required RouteEngine onlineEngine,
    required RouteEngine offlineEngine,
  })  : _cache = cache,
        _online = onlineEngine,
        _offline = offlineEngine;

  @override
  Future<RouteGeometry> calculateRoute(
    GeoPoint start,
    GeoPoint end, {
    List<GeoPoint> waypoints = const [],
  }) async {
    final key = buildRouteCacheKey(start, end, waypoints: waypoints);

    final cached = await _cache.get(key);
    if (cached != null) {
      return cached;
    }

    try {
      final live = await _online.calculateRoute(
        start,
        end,
        waypoints: waypoints,
      );
      if (live.points.length >= 2) {
        await _cache.put(key, live);
      }
      return live;
    } catch (_) {
      return _offline.calculateRoute(
        start,
        end,
        waypoints: waypoints,
      );
    }
  }
}
