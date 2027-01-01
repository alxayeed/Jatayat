/// Immutable latitude/longitude coordinate pair in WGS84 degrees.
class GeoPoint {
  final double lat;
  final double lng;

  const GeoPoint(this.lat, this.lng);

  /// True for finite WGS84 coordinates excluding Null Island `(0.0, 0.0)`.
  bool get isValid =>
      lat.isFinite &&
      lng.isFinite &&
      lat >= -90.0 &&
      lat <= 90.0 &&
      lng >= -180.0 &&
      lng <= 180.0 &&
      (lat.abs() > 1e-6 || lng.abs() > 1e-6);

  /// Rounded coordinate string used to normalize route cache keys.
  /// Four decimal places (~11 m) avoids cache misses from minor GPS jitter.
  String toCacheKey({int precision = 4}) =>
      '${lat.toStringAsFixed(precision)},${lng.toStringAsFixed(precision)}';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GeoPoint && lat == other.lat && lng == other.lng;

  @override
  int get hashCode => Object.hash(lat, lng);

  @override
  String toString() => 'GeoPoint(${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)})';
}

/// Axis-aligned latitude/longitude window used to pre-filter SQLite stop queries
/// via the B-Tree index on `(lat, lng)` before running exact Haversine sorting.
class GeoBoundingBox {
  final double minLat;
  final double maxLat;
  final double minLng;
  final double maxLng;

  const GeoBoundingBox({
    required this.minLat,
    required this.maxLat,
    required this.minLng,
    required this.maxLng,
  });

  bool contains(GeoPoint p) =>
      p.lat >= minLat && p.lat <= maxLat && p.lng >= minLng && p.lng <= maxLng;
}

/// Result of projecting a live GPS coordinate onto a route polyline.
class PolylineSnapResult {
  final GeoPoint snappedPoint;
  final int segmentIndex;
  final double progressFraction;
  final double distanceFromRouteKm;
  final double remainingDistanceKm;

  const PolylineSnapResult({
    required this.snappedPoint,
    required this.segmentIndex,
    required this.progressFraction,
    required this.distanceFromRouteKm,
    required this.remainingDistanceKm,
  });
}
