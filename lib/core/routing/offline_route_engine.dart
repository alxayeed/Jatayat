import '../geo/geo_math.dart';
import '../geo/geo_point.dart';
import 'route_engine.dart';
import 'route_geometry.dart';

/// Zero-network fallback that approximates road distance from great-circle
/// distance multiplied by an urban detour factor.
///
/// The default `1.30` factor accounts for road curvature and intersections in
/// Dhaka/Chattogram; results are always tagged [RouteSource.offlineHaversine]
/// so callers clearly label them as approximate.
class OfflineRouteEngine implements RouteEngine {
  final double detourFactor;
  final double averageSpeedKmh;

  const OfflineRouteEngine({
    this.detourFactor = 1.30,
    this.averageSpeedKmh = 18.0,
  });

  @override
  Future<RouteGeometry> calculateRoute(
    GeoPoint start,
    GeoPoint end, {
    List<GeoPoint> waypoints = const [],
  }) async {
    final points = <GeoPoint>[start, ...waypoints, end];
    final straightKm = polylineLengthKm(points);
    final approxRoadKm = straightKm * detourFactor;
    final approxSeconds =
        averageSpeedKmh > 0 ? ((approxRoadKm / averageSpeedKmh) * 3600).round() : null;

    return RouteGeometry(
      points: points,
      distanceKm: approxRoadKm,
      durationSeconds: approxSeconds,
      source: RouteSource.offlineHaversine,
    );
  }
}
