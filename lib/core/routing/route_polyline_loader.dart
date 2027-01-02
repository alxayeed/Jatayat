import 'dart:collection';
import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../geo/geo_point.dart';
import 'osrm_route_engine.dart';
import 'polyline_codec.dart';
import 'route_engine.dart';

/// Fetches and caches road-snapped polylines for ordered stop sequences so
/// every map view (`RouteNetworkMapPanel`, `RouteMapPreviewCard`, and
/// `RouteMapScreen`) draws the exact same road-following geometry.
///
/// Lookup order:
/// 1. In-memory cache (keyed by exact stop sequence coordinates)
/// 2. Precomputed bundled asset `assets/data/route_polylines.json` (keyed by
///    the exact hash of those stop coordinates, so any DB stop edit invalidates
///    the stale entry automatically)
/// 3. Live `OsrmRouteEngine` fallback when a route is new or modified
///
/// Never modifies official gazette distances or fares.
class RoutePolylineLoader {
  static const String bundledAssetPath = 'assets/data/route_polylines.json';

  final RouteEngine _engine;
  final Map<String, List<GeoPoint>> _cache = HashMap();
  final Map<String, String> _bundledEncoded = HashMap();
  Future<void>? _bundledLoadFuture;
  bool _bundledLoaded = false;

  RoutePolylineLoader({RouteEngine? engine})
      : _engine = engine ?? OsrmRouteEngine(timeout: const Duration(seconds: 6));

  static final RoutePolylineLoader shared = RoutePolylineLoader();

  String _cacheKey(List<GeoPoint> points) =>
      points.map((p) => p.toCacheKey(precision: 4)).join('|');

  /// Loads precomputed road-snapped polylines from [bundledAssetPath] once.
  /// Gracefully becomes a no-op if the asset is absent (e.g., in unit tests).
  Future<void> ensureBundledLoaded() {
    if (_bundledLoaded) return Future.value();
    return _bundledLoadFuture ??= _loadBundledAsset();
  }

  Future<void> _loadBundledAsset() async {
    try {
      final raw = await rootBundle.loadString(bundledAssetPath);
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        decoded.forEach((key, value) {
          if (value is String && value.isNotEmpty) {
            _bundledEncoded[key] = value;
          }
        });
      }
    } catch (_) {
      // Missing/invalid asset is safe — routes fall back to live OSRM.
    } finally {
      _bundledLoaded = true;
    }
  }

  /// Returns a cached snapped polyline synchronously if already in memory or
  /// available in the precomputed bundled asset for this exact stop sequence.
  List<GeoPoint>? getCached(List<GeoPoint> stopPoints) {
    if (stopPoints.length < 2) return null;
    final key = _cacheKey(stopPoints);
    final mem = _cache[key];
    if (mem != null) return mem;

    if (_bundledEncoded.isNotEmpty) {
      final hashed = hashPolylineKey(key);
      final encoded = _bundledEncoded[hashed];
      if (encoded != null) {
        final decoded = decodePolyline(encoded);
        if (decoded.length >= 2) {
          _cache[key] = decoded;
          return decoded;
        }
      }
    }
    return null;
  }

  /// Resolves a road-snapped polyline for [stopPoints]. Keeps all waypoints up
  /// to 80 stops so turning stops (e.g. `Purobi` before Mirpur-11.5 U-turn) are
  /// never skipped; samples evenly only for extreme sequences beyond 80 points.
  Future<List<GeoPoint>> loadRoadPolyline(List<GeoPoint> stopPoints) async {
    if (stopPoints.length < 2) return stopPoints;

    await ensureBundledLoaded();
    final cached = getCached(stopPoints);
    if (cached != null) return cached;

    final key = _cacheKey(stopPoints);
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
