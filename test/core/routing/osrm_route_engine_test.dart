import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jatayat/core/geo/geo_math.dart';
import 'package:jatayat/core/geo/geo_point.dart';
import 'package:jatayat/core/routing/osrm_route_engine.dart';
import 'package:jatayat/core/routing/route_geometry.dart';

Map<String, dynamic> _osrmPayload({
  required List<GeoPoint> points,
  required List<Map<String, dynamic>> legs,
  double? distanceMeters,
  double durationSeconds = 600,
  String code = 'Ok',
}) {
  final dist = distanceMeters ??
      legs.fold<double>(0.0, (sum, l) => sum + ((l['distance'] as num).toDouble()));
  return {
    'code': code,
    'routes': [
      {
        'geometry': encodePolyline(points),
        'distance': dist,
        'duration': durationSeconds,
        'legs': legs,
      },
    ],
  };
}

Map<String, dynamic> _leg({
  required double distanceMeters,
  String modifier = 'straight',
  GeoPoint location = const GeoPoint(23.80, 90.37),
}) {
  return {
    'distance': distanceMeters,
    'duration': 60.0,
    'steps': [
      {
        'name': 'Begum Rokeya Sharani',
        'distance': distanceMeters,
        'duration': 60.0,
        'maneuver': {
          'type': 'continue',
          'modifier': modifier,
          'location': [location.lng, location.lat],
        },
      },
    ],
  };
}

void main() {
  group('geo_math bearings', () {
    test('computes cardinal bearings accurately', () {
      const origin = GeoPoint(23.80, 90.37);
      expect(initialBearingDegrees(origin, const GeoPoint(23.81, 90.37)), closeTo(0.0, 0.5));
      expect(initialBearingDegrees(origin, const GeoPoint(23.80, 90.38)), closeTo(90.0, 0.5));
      expect(initialBearingDegrees(origin, const GeoPoint(23.79, 90.37)), closeTo(180.0, 0.5));
      expect(initialBearingDegrees(origin, const GeoPoint(23.80, 90.36)), closeTo(270.0, 0.5));
    });

    test('computes wrapped bearing delta', () {
      expect(bearingDeltaDegrees(350, 10), closeTo(20, 0.001));
      expect(bearingDeltaDegrees(10, 350), closeTo(20, 0.001));
      expect(bearingDeltaDegrees(0, 180), closeTo(180, 0.001));
    });
  });

  group('OsrmRouteEngine', () {
    test('2-point route sends continue_straight without bearings', () async {
      Uri? captured;
      final client = MockClient((req) async {
        captured = req.url;
        return http.Response(
          jsonEncode(
            _osrmPayload(
              points: const [GeoPoint(23.80, 90.37), GeoPoint(23.79, 90.37)],
              legs: [_leg(distanceMeters: 1110)],
            ),
          ),
          200,
        );
      });

      final engine = OsrmRouteEngine(client: client);
      final result = await engine.calculateRoute(
        const GeoPoint(23.80, 90.37),
        const GeoPoint(23.79, 90.37),
      );

      expect(captured?.queryParameters['continue_straight'], 'true');
      expect(captured?.queryParameters.containsKey('bearings'), isFalse);
      expect(result.distanceKm, closeTo(1.11, 0.001));
      expect(result.source, RouteSource.onlineOsrm);
      expect(result.steps, hasLength(1));
    });

    test('multi-stop route sends bearings and leaves sharp turns unconstrained', () async {
      Uri? captured;
      final client = MockClient((req) async {
        captured = req.url;
        return http.Response(
          jsonEncode(
            _osrmPayload(
              points: const [
                GeoPoint(23.823, 90.378),
                GeoPoint(23.828, 90.364),
                GeoPoint(23.819, 90.365),
              ],
              legs: [
                _leg(distanceMeters: 1600),
                _leg(distanceMeters: 1100),
              ],
            ),
          ),
          200,
        );
      });

      final engine = OsrmRouteEngine(client: client);
      await engine.calculateRoute(
        const GeoPoint(23.823, 90.378),
        const GeoPoint(23.819, 90.365),
        waypoints: const [GeoPoint(23.828, 90.364)],
      );

      final bearingsParam = captured?.queryParameters['bearings'];
      expect(bearingsParam, isNotNull);
      final parts = bearingsParam!.split(';');
      expect(parts, hasLength(3));
      // Middle waypoint reverses direction (> 70 deg) -> unconstrained empty slot
      expect(parts[1], isEmpty);
      expect(parts[0], endsWith(',60'));
      expect(parts[2], endsWith(',60'));
    });

    test('deduplicates adjacent identical waypoints before routing', () async {
      Uri? captured;
      final client = MockClient((req) async {
        captured = req.url;
        return http.Response(
          jsonEncode(
            _osrmPayload(
              points: const [
                GeoPoint(23.6949, 90.4669),
                GeoPoint(23.6930, 90.4740),
                GeoPoint(23.6936, 90.4804),
              ],
              legs: [
                _leg(distanceMeters: 760),
                _leg(distanceMeters: 670),
              ],
            ),
          ),
          200,
        );
      });

      final engine = OsrmRouteEngine(client: client);
      await engine.calculateRoute(
        const GeoPoint(23.6949, 90.4669),
        const GeoPoint(23.6936, 90.4804),
        waypoints: const [
          GeoPoint(23.6930, 90.4740),
          GeoPoint(23.6930, 90.4740), // duplicate
        ],
      );

      final coordSegment = captured!.path.split('/').last;
      expect(coordSegment.split(';'), hasLength(3));
    });

    test('drops suspect wrong-side waypoint within 120m of corridor in 2 requests', () async {
      final calls = <Uri>[];
      const start = GeoPoint(23.8200, 90.3650);
      const wrongSideStop = GeoPoint(23.8150, 90.3653); // ~30m east of straight line
      const end = GeoPoint(23.8100, 90.3650);

      final client = MockClient((req) async {
        calls.add(req.url);
        if (calls.length == 1) {
          // Pass 1: wrong-side waypoint triggers U-turn detour
          return http.Response(
            jsonEncode(
              _osrmPayload(
                points: const [start, wrongSideStop, end],
                legs: [
                  _leg(distanceMeters: 1800, modifier: 'uturn'),
                  _leg(distanceMeters: 1800, modifier: 'uturn'),
                ],
              ),
            ),
            200,
          );
        }
        // Pass 2: clean skeleton straight down the corridor
        return http.Response(
          jsonEncode(
            _osrmPayload(
              points: const [start, end],
              legs: [_leg(distanceMeters: 1120)],
            ),
          ),
          200,
        );
      });

      final engine = OsrmRouteEngine(client: client);
      final result = await engine.calculateRoute(
        start,
        end,
        waypoints: const [wrongSideStop],
      );

      expect(calls, hasLength(2));
      expect(result.distanceKm, closeTo(1.12, 0.001));
    });

    test('keeps genuine detour waypoint farther than 120m from corridor', () async {
      final calls = <Uri>[];
      const start = GeoPoint(23.8200, 90.3650);
      const detourStop = GeoPoint(23.8150, 90.3710); // ~600m east of direct line
      const end = GeoPoint(23.8100, 90.3650);

      final client = MockClient((req) async {
        calls.add(req.url);
        if (calls.length == 1) {
          return http.Response(
            jsonEncode(
              _osrmPayload(
                points: const [start, detourStop, end],
                legs: [
                  _leg(distanceMeters: 1600, modifier: 'uturn'),
                  _leg(distanceMeters: 900),
                ],
              ),
            ),
            200,
          );
        }
        return http.Response(
          jsonEncode(
            _osrmPayload(
              points: const [start, end],
              legs: [_leg(distanceMeters: 1120)],
            ),
          ),
          200,
        );
      });

      final engine = OsrmRouteEngine(client: client);
      final result = await engine.calculateRoute(
        start,
        end,
        waypoints: const [detourStop],
      );

      expect(calls, hasLength(2));
      expect(result.distanceKm, closeTo(2.5, 0.001));
    });

    test('reinstates dropped corridor stop when refined route bypasses it', () async {
      final calls = <Uri>[];
      const start = GeoPoint(23.8200, 90.3650);
      const corridorStop = GeoPoint(23.8160, 90.3653); // ~30m east of straight skeleton
      const detourStop = GeoPoint(23.8120, 90.3710); // ~600m east (survives skeleton check)
      const end = GeoPoint(23.8080, 90.3650);

      final client = MockClient((req) async {
        calls.add(req.url);
        if (calls.length == 1) {
          // Pass 1: both interior stops flagged as suspect due to U-turn
          return http.Response(
            jsonEncode(
              _osrmPayload(
                points: const [start, corridorStop, detourStop, end],
                legs: [
                  _leg(distanceMeters: 1200, modifier: 'uturn'),
                  _leg(distanceMeters: 1400, modifier: 'uturn'),
                  _leg(distanceMeters: 1200),
                ],
              ),
            ),
            200,
          );
        }
        if (calls.length == 2) {
          // Pass 2 (skeleton): runs along 90.3650 -> drops corridorStop, keeps detourStop
          return http.Response(
            jsonEncode(
              _osrmPayload(
                points: const [start, end],
                legs: [_leg(distanceMeters: 1350)],
              ),
            ),
            200,
          );
        }
        // Pass 3 (refined without corridorStop): jumps east via 90.3710, skipping corridorStop by ~600m
        return http.Response(
          jsonEncode(
            _osrmPayload(
              points: const [
                start,
                GeoPoint(23.8195, 90.3710),
                detourStop,
                end,
              ],
              legs: [
                _leg(distanceMeters: 1450),
                _leg(distanceMeters: 900),
              ],
            ),
          ),
          200,
        );
      });

      final engine = OsrmRouteEngine(client: client);
      final result = await engine.calculateRoute(
        start,
        end,
        waypoints: const [corridorStop, detourStop],
      );

      expect(calls, hasLength(3));
      // Fell back to firstPass instead of returning bypassing refined route
      expect(result.distanceKm, closeTo(3.8, 0.001));
    });

    test('retries refined route keeping only violator stops while keeping clean drops', () async {
      final calls = <Uri>[];
      const start = GeoPoint(23.8200, 90.3650);
      const violatedDrop = GeoPoint(23.8170, 90.3653); // ~30m east of skeleton, far from bypass
      const cleanDrop = GeoPoint(23.8140, 90.3652); // stays within 120m of both
      const detourStop = GeoPoint(23.8110, 90.3710); // ~600m east (survives skeleton check)
      const end = GeoPoint(23.8080, 90.3650);

      final client = MockClient((req) async {
        calls.add(req.url);
        if (calls.length == 1) {
          return http.Response(
            jsonEncode(
              _osrmPayload(
                points: const [start, violatedDrop, cleanDrop, detourStop, end],
                legs: [
                  _leg(distanceMeters: 900, modifier: 'uturn'),
                  _leg(distanceMeters: 900, modifier: 'uturn'),
                  _leg(distanceMeters: 1200, modifier: 'uturn'),
                  _leg(distanceMeters: 900),
                ],
              ),
            ),
            200,
          );
        }
        if (calls.length == 2) {
          // Skeleton along 90.3650: drops both violatedDrop and cleanDrop, keeps detourStop
          return http.Response(
            jsonEncode(
              _osrmPayload(
                points: const [start, end],
                legs: [_leg(distanceMeters: 1350)],
              ),
            ),
            200,
          );
        }
        if (calls.length == 3) {
          // First refined skips violatedDrop by ~600m, stays near cleanDrop
          return http.Response(
            jsonEncode(
              _osrmPayload(
                points: const [
                  start,
                  GeoPoint(23.8195, 90.3710),
                  GeoPoint(23.8150, 90.3710),
                  GeoPoint(23.8140, 90.3655),
                  detourStop,
                  end,
                ],
                legs: [_leg(distanceMeters: 2600)],
              ),
            ),
            200,
          );
        }
        // Second refined reinstates violatedDrop while still dropping cleanDrop
        return http.Response(
          jsonEncode(
            _osrmPayload(
              points: const [start, violatedDrop, cleanDrop, detourStop, end],
              legs: [_leg(distanceMeters: 2950)],
            ),
          ),
          200,
        );
      });

      final engine = OsrmRouteEngine(client: client);
      final result = await engine.calculateRoute(
        start,
        end,
        waypoints: const [violatedDrop, cleanDrop, detourStop],
      );

      expect(calls, hasLength(4));
      // 4th request has [start, violatedDrop, detourStop, end] (cleanDrop still pruned)
      final coordSegment = calls.last.path.split('/').last;
      expect(coordSegment.split(';'), hasLength(4));
      expect(result.distanceKm, closeTo(2.95, 0.001));
    });

    test('falls back to unconstrained request when bearings query fails', () async {
      final calls = <Uri>[];
      const start = GeoPoint(23.8200, 90.3650);
      const mid = GeoPoint(23.8150, 90.3650);
      const end = GeoPoint(23.8100, 90.3650);

      final client = MockClient((req) async {
        calls.add(req.url);
        if (req.url.queryParameters.containsKey('bearings')) {
          return http.Response('{"code":"NoSegment","message":"Could not find a matching segment"}', 400);
        }
        return http.Response(
          jsonEncode(
            _osrmPayload(
              points: const [start, mid, end],
              legs: [_leg(distanceMeters: 560), _leg(distanceMeters: 560)],
            ),
          ),
          200,
        );
      });

      final engine = OsrmRouteEngine(client: client);
      final result = await engine.calculateRoute(
        start,
        end,
        waypoints: const [mid],
      );

      expect(calls, hasLength(2));
      expect(calls.first.queryParameters.containsKey('bearings'), isTrue);
      expect(calls.last.queryParameters.containsKey('bearings'), isFalse);
      expect(result.distanceKm, closeTo(1.12, 0.001));
    });
  });
}
