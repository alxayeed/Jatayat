import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:jatayat/features/feedback/domain/entities/feedback_submission.dart';

void main() {
  group('ScreenshotMapProjection', () {
    const proj = ScreenshotMapProjection(
      normalizedMapRect: Rect.fromLTWH(0.2, 0.1, 0.5, 0.8),
      north: 23.90,
      south: 23.70,
      east: 90.45,
      west: 90.30,
    );

    test('maps corners accurately', () {
      final nw = proj.toGeoPoint(0.2, 0.1)!;
      final se = proj.toGeoPoint(0.7, 0.9)!;
      expect(nw.lat, closeTo(23.90, 1e-4));
      expect(nw.lng, closeTo(90.30, 1e-4));
      expect(se.lat, closeTo(23.70, 1e-4));
      expect(se.lng, closeTo(90.45, 1e-4));
    });

    test('maps center accurately using Web Mercator latitude', () {
      final center = proj.toGeoPoint(0.45, 0.5)!;
      expect(center.lng, closeTo(90.375, 1e-4));
      expect(center.lat, closeTo(23.80, 1e-3));
    });

    test('returns null outside the map rectangle', () {
      expect(proj.toGeoPoint(0.1, 0.5), isNull); // left sidebar
      expect(proj.toGeoPoint(0.8, 0.5), isNull); // right route list
      expect(proj.toGeoPoint(0.45, 0.95), isNull); // bottom toolbar
    });
  });
}
