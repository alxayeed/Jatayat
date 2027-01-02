import 'dart:math' as math;

import 'geo_point.dart';

const double _earthRadiusKm = 6371.0088;
const double _kmPerDegreeLat = 111.32;

double _degToRad(double degrees) => degrees * (math.pi / 180.0);

/// Great-circle distance between two coordinates in kilometers.
double haversineDistanceKm(GeoPoint a, GeoPoint b) {
  final dLat = _degToRad(b.lat - a.lat);
  final dLng = _degToRad(b.lng - a.lng);
  final lat1 = _degToRad(a.lat);
  final lat2 = _degToRad(b.lat);

  final sinDLat = math.sin(dLat / 2);
  final sinDLng = math.sin(dLng / 2);
  final h = sinDLat * sinDLat + math.cos(lat1) * math.cos(lat2) * sinDLng * sinDLng;
  final clamped = h.clamp(0.0, 1.0);
  return 2 * _earthRadiusKm * math.asin(math.sqrt(clamped));
}

/// Forward compass bearing in degrees `[0, 360)` from [from] to [to].
double initialBearingDegrees(GeoPoint from, GeoPoint to) {
  final lat1 = _degToRad(from.lat);
  final lat2 = _degToRad(to.lat);
  final dLng = _degToRad(to.lng - from.lng);

  final y = math.sin(dLng) * math.cos(lat2);
  final x = math.cos(lat1) * math.sin(lat2) -
      math.sin(lat1) * math.cos(lat2) * math.cos(dLng);
  return (math.atan2(y, x) * (180.0 / math.pi) + 360.0) % 360.0;
}

/// Smallest angular difference in degrees `[0, 180]` between two bearings.
double bearingDeltaDegrees(double a, double b) {
  final diff = (a - b).abs() % 360.0;
  return diff > 180.0 ? 360.0 - diff : diff;
}

/// Projects [origin] forward by [distanceKm] along [bearingDegrees] (`[0, 360)`).
GeoPoint offsetPointByBearing(
  GeoPoint origin,
  double bearingDegrees,
  double distanceKm,
) {
  final angularDist = distanceKm / _earthRadiusKm;
  final bearing = _degToRad(bearingDegrees);
  final lat1 = _degToRad(origin.lat);
  final lng1 = _degToRad(origin.lng);

  final sinLat1 = math.sin(lat1);
  final cosLat1 = math.cos(lat1);
  final sinAng = math.sin(angularDist);
  final cosAng = math.cos(angularDist);

  final lat2 = math.asin(
    (sinLat1 * cosAng + cosLat1 * sinAng * math.cos(bearing)).clamp(-1.0, 1.0),
  );
  final lng2 = lng1 +
      math.atan2(
        math.sin(bearing) * sinAng * cosLat1,
        cosAng - sinLat1 * math.sin(lat2),
      );
  return GeoPoint(
    lat2 * (180.0 / math.pi),
    ((lng2 * (180.0 / math.pi) + 540.0) % 360.0) - 180.0,
  );
}

/// Builds a bounding box enclosing all points within [radiusKm] of [center].
GeoBoundingBox computeBoundingBox(GeoPoint center, double radiusKm) {
  final deltaLat = radiusKm / _kmPerDegreeLat;
  final cosLat = math.cos(_degToRad(center.lat)).abs().clamp(0.01, 1.0);
  final deltaLng = radiusKm / (_kmPerDegreeLat * cosLat);

  return GeoBoundingBox(
    minLat: (center.lat - deltaLat).clamp(-90.0, 90.0),
    maxLat: (center.lat + deltaLat).clamp(-90.0, 90.0),
    minLng: (center.lng - deltaLng).clamp(-180.0, 180.0),
    maxLng: (center.lng + deltaLng).clamp(-180.0, 180.0),
  );
}

/// Sums segment distances along [polyline] in kilometers.
double polylineLengthKm(List<GeoPoint> polyline) {
  if (polyline.length < 2) return 0.0;
  var total = 0.0;
  for (var i = 1; i < polyline.length; i++) {
    total += haversineDistanceKm(polyline[i - 1], polyline[i]);
  }
  return total;
}

/// Projects [user] onto the nearest segment of [polyline].
/// Uses a local equirectangular approximation around [user] for projection,
/// which is accurate within a few meters over city-scale bus routes.
PolylineSnapResult snapToPolyline(GeoPoint user, List<GeoPoint> polyline) {
  if (polyline.isEmpty) {
    return PolylineSnapResult(
      snappedPoint: user,
      segmentIndex: 0,
      progressFraction: 0.0,
      distanceFromRouteKm: 0.0,
      remainingDistanceKm: 0.0,
    );
  }
  if (polyline.length == 1) {
    return PolylineSnapResult(
      snappedPoint: polyline.first,
      segmentIndex: 0,
      progressFraction: 1.0,
      distanceFromRouteKm: haversineDistanceKm(user, polyline.first),
      remainingDistanceKm: 0.0,
    );
  }

  final cosLat = math.cos(_degToRad(user.lat));
  double toX(double lng) => (lng - user.lng) * _kmPerDegreeLat * cosLat;
  double toY(double lat) => (lat - user.lat) * _kmPerDegreeLat;

  var bestSegment = 0;
  var bestDistKm = double.infinity;
  var bestPoint = polyline.first;
  var bestCumulativeKm = 0.0;

  var cumulativeKm = 0.0;
  for (var i = 0; i < polyline.length - 1; i++) {
    final a = polyline[i];
    final b = polyline[i + 1];
    final segLenKm = haversineDistanceKm(a, b);

    final ax = toX(a.lng);
    final ay = toY(a.lat);
    final bx = toX(b.lng);
    final by = toY(b.lat);
    final dx = bx - ax;
    final dy = by - ay;
    final denom = dx * dx + dy * dy;

    final t = denom == 0.0 ? 0.0 : (-(ax * dx + ay * dy) / denom).clamp(0.0, 1.0);
    final proj = GeoPoint(a.lat + t * (b.lat - a.lat), a.lng + t * (b.lng - a.lng));
    final distKm = haversineDistanceKm(user, proj);

    if (distKm < bestDistKm) {
      bestDistKm = distKm;
      bestSegment = i;
      bestPoint = proj;
      bestCumulativeKm = cumulativeKm + segLenKm * t;
    }

    cumulativeKm += segLenKm;
  }

  final totalKm = cumulativeKm;
  final progress = totalKm == 0.0 ? 1.0 : (bestCumulativeKm / totalKm).clamp(0.0, 1.0);
  final remaining = math.max(0.0, totalKm - bestCumulativeKm);

  return PolylineSnapResult(
    snappedPoint: bestPoint,
    segmentIndex: bestSegment,
    progressFraction: progress,
    distanceFromRouteKm: bestDistKm,
    remainingDistanceKm: remaining,
  );
}

/// Encodes coordinates using the Google Encoded Polyline Algorithm (precision 1e5).
String encodePolyline(List<GeoPoint> points) {
  if (points.isEmpty) return '';
  final buffer = StringBuffer();
  var prevLat = 0;
  var prevLng = 0;

  for (final p in points) {
    final lat = (p.lat * 1e5).round();
    final lng = (p.lng * 1e5).round();
    _writeEncodedValue(lat - prevLat, buffer);
    _writeEncodedValue(lng - prevLng, buffer);
    prevLat = lat;
    prevLng = lng;
  }
  return buffer.toString();
}

void _writeEncodedValue(int value, StringBuffer buffer) {
  // Pure arithmetic avoids JS 32-bit unsigned bitwise semantics on Flutter Web.
  var v = value < 0 ? (-value * 2) - 1 : value * 2;
  while (v >= 0x20) {
    buffer.writeCharCode((0x20 | (v % 32)) + 63);
    v ~/= 32;
  }
  buffer.writeCharCode(v + 63);
}

/// Decodes a Google Encoded Polyline string (precision 1e5) back into [GeoPoint]s.
List<GeoPoint> decodePolyline(String encoded) {
  if (encoded.isEmpty) return const [];
  final points = <GeoPoint>[];
  var index = 0;
  var lat = 0;
  var lng = 0;

  while (index < encoded.length) {
    final latDelta = _readEncodedValue(encoded, index);
    index = latDelta.nextIndex;
    lat += latDelta.value;

    final lngDelta = _readEncodedValue(encoded, index);
    index = lngDelta.nextIndex;
    lng += lngDelta.value;

    points.add(GeoPoint(lat / 1e5, lng / 1e5));
  }
  return points;
}

({int value, int nextIndex}) _readEncodedValue(String encoded, int startIndex) {
  var index = startIndex;
  var result = 0;
  var multiplier = 1;

  while (index < encoded.length) {
    final b = encoded.codeUnitAt(index++) - 63;
    result += (b & 0x1f) * multiplier;
    multiplier *= 32;
    if (b < 0x20) break;
  }

  // Pure arithmetic avoids Dart Web's unsigned 32-bit `~` turning negative
  // deltas into +4,294,967,295 (which shifts polylines to lat=90°).
  final half = result ~/ 2;
  final value = result.isOdd ? -(half + 1) : half;
  return (value: value, nextIndex: index);
}
