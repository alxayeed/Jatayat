import 'dart:collection';

import '../geo/geo_point.dart';
import 'osrm_route_engine.dart';
import 'route_engine.dart';

/// Fetches and caches road-snapped polylines for ordered stop sequences so
/// `RouteMapPreviewCard` and `RouteMapScreen` trace actual highways (e.g. N4
/// through Naojor & Bypass Chowrasta) instead of straight stop-to-stop lines.
///
/// Always falls back to the input stop coordinates on timeout or offline mode
/// and never modifies official gazette distances or fares.
class RoutePolylineLoader {
  final RouteEngine _engine;
  final Map<String, List<GeoPoint>> _cache = HashMap();

  RoutePolylineLoader({RouteEngine? engine})
      : _engine = engine ?? OsrmRouteEngine(timeout: const Duration(seconds: 6));

  static final RoutePolylineLoader shared = RoutePolylineLoader();

  String _cacheKey(List<GeoPoint> points) =>
      points.map((p) => p.toCacheKey(precision: 4)).join('|');

  /// Returns a cached snapped polyline synchronously if already fetched.
  List<GeoPoint>? getCached(List<GeoPoint> stopPoints) {
    if (stopPoints.length < 2) return null;
    return _cache[_cacheKey(stopPoints)];
  }

  /// Resolves a road-snapped polyline for [stopPoints]. Keeps all waypoints up
  /// to 80 stops so turning stops (e.g. `Purobi` before Mirpur-11.5 U-turn) are
  /// never skipped; samples evenly only for extreme sequences beyond 80 points.
  Future<List<GeoPoint>> loadRoadPolyline(List<GeoPoint> stopPoints) async {
    if (stopPoints.length < 2) return stopPoints;

    final key = _cacheKey(stopPoints);
    final cached = _cache[key];
    if (cached != null) return cached;

    final sampled = _samplePoints(stopPoints, maxCount: 80);
    try {
      final geometry = await _engine.calculateRoute(
        sampled.first,
        sampled.last,
        waypoints: sampled.length > 2
            ? sampled.sublist(1, sampled.length - 1)
            : const [],
      );
      if (geometry.points.length >= 2) {
        _cache[key] = geometry.points;
        return geometry.points;
      }
    } catch (_) {
      // Offline or routing timeout: gracefully keep straight stop segments.
    }
    return stopPoints;
  }

  List<GeoPoint> _samplePoints(List<GeoPoint> pts, {required int maxCount}) {
    if (pts.length <= maxCount) return pts;
    final out = <GeoPoint>[pts.first];
    final innerSlots = maxCount - 2;
    for (var i = 1; i <= innerSlots; i++) {
      final idx = (i * (pts.length - 1) / (innerSlots + 1)).round();
      out.add(pts[idx]);
    }
    out.add(pts.last);
    return out;
  }
}
