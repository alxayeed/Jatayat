import 'package:flutter_test/flutter_test.dart';
import 'package:jatayat/core/geo/geo_math.dart';
import 'package:jatayat/core/geo/geo_point.dart';

void main() {
  // Real Dhaka reference coordinates
  const farmgate = GeoPoint(23.7574, 90.3899);
  const shahbagh = GeoPoint(23.7389, 90.3958);
  const mohakhali = GeoPoint(23.7782, 90.3982);
  const airport = GeoPoint(23.8513, 90.4086);

  group('GeoPoint', () {
    test('supports value equality and valid coordinate checks', () {
      const a = GeoPoint(23.7574, 90.3899);
      const b = GeoPoint(23.7574, 90.3899);
      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(a.isValid, isTrue);
      expect(const GeoPoint(95.0, 90.0).isValid, isFalse);
      expect(const GeoPoint(23.0, -190.0).isValid, isFalse);
      expect(const GeoPoint(0.0, 0.0).isValid, isFalse);
      expect(const GeoPoint(0.0000005, -0.0000005).isValid, isFalse);
    });

    test('cacheKey rounds coordinates consistently for stable cache hits', () {
      const p1 = GeoPoint(23.75741, 90.38992);
      const p2 = GeoPoint(23.75744, 90.38994);
      expect(p1.toCacheKey(), equals(p2.toCacheKey()));
    });
  });

  group('haversineDistanceKm', () {
    test('returns 0 for identical coordinates', () {
      expect(haversineDistanceKm(farmgate, farmgate), closeTo(0.0, 0.0001));
    });

    test('matches known Dhaka straight-line distances accurately', () {
      // Shahbagh -> Farmgate ~2.1 km straight-line
      expect(haversineDistanceKm(shahbagh, farmgate), inInclusiveRange(1.9, 2.4));
      // Farmgate -> Airport ~10.6 km straight-line
      expect(haversineDistanceKm(farmgate, airport), inInclusiveRange(10.0, 11.2));
    });

    test('is symmetric regardless of direction', () {
      final ab = haversineDistanceKm(farmgate, airport);
      final ba = haversineDistanceKm(airport, farmgate);
      expect(ab, closeTo(ba, 1e-9));
    });
  });

  group('computeBoundingBox', () {
    test('encloses points inside radius and excludes distant points', () {
      final box = computeBoundingBox(farmgate, 3.0);
      expect(box.contains(shahbagh), isTrue);
      expect(box.contains(mohakhali), isTrue);
      expect(box.contains(airport), isFalse);
    });
  });

  group('Polyline codec (Google Encoded Polyline Algorithm)', () {
    test('round-trips a sequence of points within 1e-5 degrees (~1.1 m)', () {
      final original = [shahbagh, farmgate, mohakhali, airport];
      final encoded = encodePolyline(original);
      final decoded = decodePolyline(encoded);

      expect(decoded.length, equals(original.length));
      for (var i = 0; i < original.length; i++) {
        expect(decoded[i].lat, closeTo(original[i].lat, 1e-5));
        expect(decoded[i].lng, closeTo(original[i].lng, 1e-5));
      }
    });

    test('round-trips negative lat and lng deltas accurately (web-safe codec)', () {
      // Kalshi -> Mirpur-12 (positive lat, negative lng) -> Kanchpur (negative lat, positive lng)
      final original = [
        const GeoPoint(23.82316, 90.37845),
        const GeoPoint(23.82832, 90.36410),
        const GeoPoint(23.81906, 90.36523),
        const GeoPoint(23.70586, 90.52174),
        const GeoPoint(23.70585, 90.52173), // -1e-5 step in both axes
      ];
      final decoded = decodePolyline(encodePolyline(original));

      expect(decoded.length, equals(original.length));
      for (var i = 0; i < original.length; i++) {
        expect(decoded[i].lat, closeTo(original[i].lat, 1e-5));
        expect(decoded[i].lng, closeTo(original[i].lng, 1e-5));
      }
    });

    test('handles empty input gracefully', () {
      expect(encodePolyline(const []), isEmpty);
      expect(decodePolyline(''), isEmpty);
    });
  });

  group('polylineLengthKm & snapToPolyline', () {
    final route = [shahbagh, farmgate, mohakhali, airport];

    test('computes cumulative route length accurately', () {
      final expected =
          haversineDistanceKm(shahbagh, farmgate) +
          haversineDistanceKm(farmgate, mohakhali) +
          haversineDistanceKm(mohakhali, airport);
      expect(polylineLengthKm(route), closeTo(expected, 1e-6));
    });

    test('snaps user near an intermediate stop and tracks remaining distance', () {
      // Slightly east of Farmgate (~100 m off route)
      const nearFarmgate = GeoPoint(23.7574, 90.3910);
      final snap = snapToPolyline(nearFarmgate, route);

      expect(snap.distanceFromRouteKm, lessThan(0.25));
      expect(snap.progressFraction, greaterThan(0.1));
      expect(snap.progressFraction, lessThan(0.35));
      expect(snap.remainingDistanceKm, greaterThan(8.0));
      expect(snap.remainingDistanceKm, lessThan(12.0));
    });

    test('returns 100% progress near destination', () {
      final snap = snapToPolyline(airport, route);
      expect(snap.progressFraction, closeTo(1.0, 0.01));
      expect(snap.remainingDistanceKm, closeTo(0.0, 0.05));
    });
  });

  group('offsetPointByBearing', () {
    test('projects origin accurately along initial bearing toward destination', () {
      final dist = haversineDistanceKm(farmgate, airport);
      final bearing = initialBearingDegrees(farmgate, airport);
      final projected = offsetPointByBearing(farmgate, bearing, dist);

      expect(projected.lat, closeTo(airport.lat, 1e-4));
      expect(projected.lng, closeTo(airport.lng, 1e-4));
    });

    test('places midpoint at half distance along the same heading', () {
      final dist = haversineDistanceKm(shahbagh, airport);
      final bearing = initialBearingDegrees(shahbagh, airport);
      final midpoint = offsetPointByBearing(shahbagh, bearing, dist * 0.5);

      expect(haversineDistanceKm(shahbagh, midpoint), closeTo(dist * 0.5, 0.01));
      expect(haversineDistanceKm(midpoint, airport), closeTo(dist * 0.5, 0.01));
      expect(bearingDeltaDegrees(initialBearingDegrees(shahbagh, midpoint), bearing), lessThan(0.1));
    });
  });
}
