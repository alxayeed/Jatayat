import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jatayat/core/geo/geo_point.dart';
import 'package:jatayat/core/geo/map_camera_bounds.dart';

void main() {
  group('computeBoundsCamera', () {
    test('returns null when no valid points exist', () {
      expect(computeBoundsCamera(const []), isNull);
    });

    test('frames A-102 Dhaka corridor cleanly in wide web viewport', () {
      const a102Stops = [
        GeoPoint(23.827134, 90.363592), // Pallabi (Mirpur-12)
        GeoPoint(23.757310, 90.390070), // Farmgate
        GeoPoint(23.725113, 90.428603), // T&T
        GeoPoint(23.706027, 90.409375), // Sadarghat
      ];
      final target = computeBoundsCamera(
        a102Stops,
        viewportSize: const Size(1080, 461),
      );
      expect(target, isNotNull);
      expect(target!.center.lat, closeTo(23.7666, 0.005));
      expect(target.center.lng, closeTo(90.3961, 0.005));
      // Must stay tightly zoomed over Dhaka — never Bay of Bengal (zoom 2..5).
      expect(target.zoom, greaterThanOrEqualTo(10.0));
      expect(target.zoom, lessThanOrEqualTo(13.0));
    });

    test('never zooms out over ocean when viewport size is missing or zero', () {
      const pts = [
        GeoPoint(23.827134, 90.363592),
        GeoPoint(23.706027, 90.409375),
      ];
      final zeroTarget = computeBoundsCamera(pts, viewportSize: Size.zero);
      final nullTarget = computeBoundsCamera(pts, viewportSize: null);
      expect(zeroTarget!.zoom, greaterThanOrEqualTo(9.5));
      expect(nullTarget!.zoom, greaterThanOrEqualTo(9.5));
    });

    test('uses singlePointZoom for single or near-identical points', () {
      final single = computeBoundsCamera(
        const [GeoPoint(23.7573, 90.3901)],
        singlePointZoom: 14.5,
      );
      expect(single!.zoom, 14.5);

      final tight = computeBoundsCamera(
        const [
          GeoPoint(23.75730, 90.39010),
          GeoPoint(23.75735, 90.39015),
        ],
        singlePointZoom: 14.5,
      );
      expect(tight!.zoom, 14.5);
    });

    test('initialCameraPositionForPoints falls back cleanly when empty', () {
      final fallback = initialCameraPositionForPoints(
        const [],
        fallbackCenter: const GeoPoint(23.7574, 90.3899),
        fallbackZoom: 12.0,
      );
      expect(fallback.target.latitude, closeTo(23.7574, 0.0001));
      expect(fallback.target.longitude, closeTo(90.3899, 0.0001));
      expect(fallback.zoom, 12.0);
    });

    test('initialCameraPositionForPoints frames route before style load', () {
      final pos = initialCameraPositionForPoints(
        const [
          GeoPoint(23.827134, 90.363592),
          GeoPoint(23.706027, 90.409375),
        ],
        viewportSize: const Size(1280, 720),
      );
      expect(pos.target.latitude, closeTo(23.7666, 0.005));
      expect(pos.target.longitude, closeTo(90.3865, 0.005));
      expect(pos.zoom, greaterThanOrEqualTo(10.5));
    });
  });
}
