import 'package:flutter_test/flutter_test.dart';
import 'package:jatayat/core/geo/geo_point.dart';
import 'package:jatayat/features/fare_finder/presentation/screens/route_map_screen.dart';

void main() {
  final stops = [
    const MapStopMarker(
      stopId: 'gabtoli',
      name: 'Gabtoli',
      point: GeoPoint(23.7845, 90.3368),
      cumulativeKm: 0.0,
    ),
    const MapStopMarker(
      stopId: 'mirpur11',
      name: 'Mirpur-11',
      point: GeoPoint(23.8157, 90.3661),
      cumulativeKm: 6.17,
    ),
    const MapStopMarker(
      stopId: 'purobi',
      name: 'Purobi',
      point: GeoPoint(23.8191, 90.3652),
      cumulativeKm: 6.82,
    ),
    const MapStopMarker(
      stopId: 'joydevpur',
      name: 'Joydevpur Chowrasta',
      point: GeoPoint(23.9891, 90.3817),
      cumulativeKm: 34.75,
    ),
    const MapStopMarker(
      stopId: 'gazipur',
      name: 'Gazipur',
      point: GeoPoint(23.9999, 90.4203),
      cumulativeKm: 36.7,
    ),
  ];

  final polyline = stops.map((s) => s.point).toList(growable: false);

  test('slices inner segment from full official route', () {
    final seg = resolveTravelledSegment(
      fullPolyline: polyline,
      stops: stops,
      startStopId: 'mirpur11',
      endStopId: 'joydevpur',
    );

    expect(seg, isNotNull);
    expect(seg!.stopStartIndex, 1);
    expect(seg.stopEndIndex, 3);
    expect(seg.stopCount, 3);
    expect(seg.swapEndpoints, isFalse);
    expect(seg.containsStopIndex(0), isFalse);
    expect(seg.containsStopIndex(1), isTrue);
    expect(seg.containsStopIndex(2), isTrue);
    expect(seg.containsStopIndex(3), isTrue);
    expect(seg.containsStopIndex(4), isFalse);
    expect(seg.polyline.first.lat, closeTo(23.8157, 1e-4));
    expect(seg.polyline.last.lat, closeTo(23.9891, 1e-4));
  });

  test('handles reverse direction with swapEndpoints true', () {
    final seg = resolveTravelledSegment(
      fullPolyline: polyline,
      stops: stops,
      startStopId: 'joydevpur',
      endStopId: 'mirpur11',
    );

    expect(seg, isNotNull);
    expect(seg!.stopStartIndex, 1);
    expect(seg.stopEndIndex, 3);
    expect(seg.swapEndpoints, isTrue);
  });

  test('returns null when segment already spans the full route', () {
    final seg = resolveTravelledSegment(
      fullPolyline: polyline,
      stops: stops,
      startStopId: 'gabtoli',
      endStopId: 'gazipur',
    );

    expect(seg, isNull);
  });

  test('returns null when stop IDs are missing or unknown', () {
    expect(
      resolveTravelledSegment(
        fullPolyline: polyline,
        stops: stops,
        startStopId: null,
        endStopId: 'joydevpur',
      ),
      isNull,
    );
    expect(
      resolveTravelledSegment(
        fullPolyline: polyline,
        stops: stops,
        startStopId: 'unknown',
        endStopId: 'joydevpur',
      ),
      isNull,
    );
  });
}
