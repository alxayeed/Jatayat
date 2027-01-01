import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:jatayat/core/geo/geo_point.dart';
import 'package:jatayat/core/routing/hybrid_route_engine.dart';
import 'package:jatayat/core/routing/offline_route_engine.dart';
import 'package:jatayat/core/routing/route_engine.dart';
import 'package:jatayat/core/routing/route_geometry.dart';

class _InMemoryRouteCache implements RouteCacheStore {
  final Map<String, RouteGeometry> store = {};
  int putCount = 0;

  @override
  Future<RouteGeometry?> get(String cacheKey) async => store[cacheKey];

  @override
  Future<void> put(String cacheKey, RouteGeometry geometry) async {
    putCount++;
    store[cacheKey] = RouteGeometry(
      points: geometry.points,
      distanceKm: geometry.distanceKm,
      durationSeconds: geometry.durationSeconds,
      source: RouteSource.cached,
      steps: geometry.steps,
    );
  }
}

class _FakeRouteEngine implements RouteEngine {
  int callCount = 0;
  final RouteGeometry? response;
  final Object? error;

  _FakeRouteEngine({this.response, this.error});

  @override
  Future<RouteGeometry> calculateRoute(
    GeoPoint start,
    GeoPoint end, {
    List<GeoPoint> waypoints = const [],
  }) async {
    callCount++;
    if (error != null) throw error!;
    return response!;
  }
}

void main() {
  const farmgate = GeoPoint(23.7574, 90.3899);
  const uttara = GeoPoint(23.8759, 90.3795);

  group('HybridRouteEngine', () {
    test('returns cached route immediately without calling online engine', () async {
      final cache = _InMemoryRouteCache();
      final online = _FakeRouteEngine(
        response: const RouteGeometry(
          points: [farmgate, uttara],
          distanceKm: 13.8,
          source: RouteSource.onlineOsrm,
        ),
      );
      final engine = HybridRouteEngine(
        cache: cache,
        onlineEngine: online,
        offlineEngine: const OfflineRouteEngine(),
      );

      final key = buildRouteCacheKey(farmgate, uttara);
      await cache.put(
        key,
        const RouteGeometry(
          points: [farmgate, uttara],
          distanceKm: 13.5,
          source: RouteSource.cached,
        ),
      );

      final result = await engine.calculateRoute(farmgate, uttara);

      expect(result.source, equals(RouteSource.cached));
      expect(result.distanceKm, equals(13.5));
      expect(online.callCount, equals(0));
    });

    test('calls online engine on cache miss and stores the result for reuse', () async {
      final cache = _InMemoryRouteCache();
      final online = _FakeRouteEngine(
        response: const RouteGeometry(
          points: [farmgate, uttara],
          distanceKm: 13.8,
          durationSeconds: 1800,
          source: RouteSource.onlineOsrm,
          steps: [
            RouteStep(
              instruction: 'Continue on Airport Rd',
              distanceKm: 8.2,
              location: farmgate,
            ),
          ],
        ),
      );
      final engine = HybridRouteEngine(
        cache: cache,
        onlineEngine: online,
        offlineEngine: const OfflineRouteEngine(),
      );

      final first = await engine.calculateRoute(farmgate, uttara);
      final second = await engine.calculateRoute(farmgate, uttara);

      expect(first.source, equals(RouteSource.onlineOsrm));
      expect(first.steps.length, equals(1));
      expect(second.source, equals(RouteSource.cached));
      expect(online.callCount, equals(1));
      expect(cache.putCount, equals(1));
    });

    test('falls back to offline estimate on timeout without polluting cache', () async {
      final cache = _InMemoryRouteCache();
      final online = _FakeRouteEngine(error: TimeoutException('Network dead'));
      final engine = HybridRouteEngine(
        cache: cache,
        onlineEngine: online,
        offlineEngine: const OfflineRouteEngine(detourFactor: 1.3),
      );

      final result = await engine.calculateRoute(farmgate, uttara);

      expect(result.source, equals(RouteSource.offlineHaversine));
      expect(result.isOfflineEstimate, isTrue);
      expect(result.distanceKm, greaterThan(15.0));
      expect(cache.putCount, equals(0));
    });
  });

  group('RouteStep JSON round-trip', () {
    test('serializes and deserializes cleanly', () {
      const original = RouteStep(
        instruction: 'Keep left at Banani',
        distanceKm: 0.8,
        durationSeconds: 95,
        maneuver: 'turn-slight left',
        location: farmgate,
      );
      final parsed = RouteStep.fromJson(original.toJson());
      expect(parsed.instruction, equals(original.instruction));
      expect(parsed.distanceKm, equals(original.distanceKm));
      expect(parsed.durationSeconds, equals(original.durationSeconds));
      expect(parsed.maneuver, equals(original.maneuver));
      expect(parsed.location, equals(original.location));
    });
  });
}
