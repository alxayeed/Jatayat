import '../geo/geo_point.dart';
import 'route_geometry.dart';

/// Strategy contract for computing route geometry and distance between stops.
abstract interface class RouteEngine {
  Future<RouteGeometry> calculateRoute(
    GeoPoint start,
    GeoPoint end, {
    List<GeoPoint> waypoints = const [],
  });
}

/// Abstraction over persistent route polyline caching (SQLite in production,
/// in-memory map in unit tests).
abstract interface class RouteCacheStore {
  Future<RouteGeometry?> get(String cacheKey);
  Future<void> put(String cacheKey, RouteGeometry geometry);
}

/// Builds a deterministic cache key across origin, waypoints, and destination.
String buildRouteCacheKey(
  GeoPoint start,
  GeoPoint end, {
  List<GeoPoint> waypoints = const [],
}) {
  final parts = <String>[
    start.toCacheKey(),
    for (final wp in waypoints) wp.toCacheKey(),
    end.toCacheKey(),
  ];
  return parts.join('->');
}
