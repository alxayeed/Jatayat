import 'package:flutter_test/flutter_test.dart';
import 'package:jatayat/core/geo/geo_point.dart';
import 'package:jatayat/core/routing/polyline_codec.dart';

void main() {
  group('polyline_codec', () {
    test('hashPolylineKey returns deterministic 16-char hex', () {
      final a = hashPolylineKey('23.7500,90.3900|23.8000,90.4100');
      final b = hashPolylineKey('23.7500,90.3900|23.8000,90.4100');
      final c = hashPolylineKey('23.7500,90.3900|23.8001,90.4100');

      expect(a, equals(b));
      expect(a, isNot(equals(c)));
      expect(a.length, equals(16));
      expect(RegExp(r'^[0-9a-f]{16}$').hasMatch(a), isTrue);
    });

    test('encodePolyline and decodePolyline round-trip positive and negative deltas', () {
      const input = [
        GeoPoint(23.7266, 90.4094),
        GeoPoint(23.7525, 90.3777), // +lat, -lng
        GeoPoint(23.8191, 90.3658), // +lat, -lng
        GeoPoint(23.7104, 90.4074), // -lat, +lng
        GeoPoint(23.6980, 90.3510), // -lat, -lng
      ];
      final decoded = decodePolyline(encodePolyline(input));
      expect(decoded.length, equals(input.length));
      for (var i = 0; i < input.length; i++) {
        expect(decoded[i].lat, closeTo(input[i].lat, 1e-5));
        expect(decoded[i].lng, closeTo(input[i].lng, 1e-5));
      }
    });

    test('simplifyPolyline collapses collinear points and keeps turns', () {
      const input = [
        GeoPoint(23.7500, 90.3800),
        GeoPoint(23.7550, 90.3800), // collinear
        GeoPoint(23.7600, 90.3800), // collinear
        GeoPoint(23.7600, 90.3900), // real ~1km right turn
        GeoPoint(23.7600, 90.4000),
      ];
      final simplified = simplifyPolyline(input, toleranceMeters: 12.0);
      expect(simplified.length, equals(3));
      expect(simplified.first, equals(input.first));
      expect(simplified[1], equals(input[2]));
      expect(simplified.last, equals(input.last));
    });
  });
}
