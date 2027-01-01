import 'package:flutter_test/flutter_test.dart';
import 'package:jatayat/core/geo/geo_point.dart';
import 'package:jatayat/core/routing/route_engine.dart';
import 'package:jatayat/core/routing/route_geometry.dart';
import 'package:jatayat/core/routing/route_polyline_loader.dart';

class _FakeRouteEngine implements RouteEngine {
  int callCount = 0;
  List<GeoPoint>? lastOrdered;
  bool shouldThrow = false;

  @override
  Future<RouteGeometry> calculateRoute(
    GeoPoint start,
    GeoPoint end, {
    List<GeoPoint> waypoints = const [],
  }) async {
    callCount++;
    lastOrdered = [start, ...waypoints, end];
    if (shouldThrow) throw Exception('offline');
    return RouteGeometry(
      points: [
        start,
        const GeoPoint(23.95, 90.38),
        end,
      ],
      distanceKm: 12.0,
      source: RouteSource.onlineOsrm,
    );
  }
}

void main() {
  test('caches snapped polyline and avoids repeat requests', () async {
    final fake = _FakeRouteEngine();
    final loader = RoutePolylineLoader(engine: fake);
    const input = [
      GeoPoint(23.8511, 90.4079),
      GeoPoint(23.9891, 90.3817),
    ];

    final first = await loader.loadRoadPolyline(input);
    final second = await loader.loadRoadPolyline(input);

    expect(first.length, 3);
    expect(second, same(first));
    expect(fake.callCount, 1);
  });

  test('falls back to straight stop points on routing error', () async {
    final fake = _FakeRouteEngine()..shouldThrow = true;
    final loader = RoutePolylineLoader(engine: fake);
    const input = [
      GeoPoint(23.8511, 90.4079),
      GeoPoint(23.9891, 90.3817),
    ];

    final result = await loader.loadRoadPolyline(input);
    expect(result, input);
    expect(loader.getCached(input), isNull);
  });

  test('preserves all stops for 35-stop routes without dropping turns', () async {
    final fake = _FakeRouteEngine();
    final loader = RoutePolylineLoader(engine: fake);
    final input = List.generate(
      35,
      (i) => GeoPoint(23.7 + i * 0.01, 90.3 + i * 0.005),
    );

    await loader.loadRoadPolyline(input);
    expect(fake.lastOrdered, input);
  });

  test('samples extreme sequences over 80 points while keeping endpoints', () async {
    final fake = _FakeRouteEngine();
    final loader = RoutePolylineLoader(engine: fake);
    final input = List.generate(
      100,
      (i) => GeoPoint(23.7 + i * 0.01, 90.3 + i * 0.005),
    );

    await loader.loadRoadPolyline(input);
    expect(fake.lastOrdered?.length, 80);
    expect(fake.lastOrdered?.first, input.first);
    expect(fake.lastOrdered?.last, input.last);
  });
}
