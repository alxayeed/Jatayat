import 'dart:convert';
import 'dart:math' as math;

import '../geo/geo_math.dart';
import '../geo/geo_point.dart';

/// Deterministic cross-platform (VM & Web/JS) 64-bit hash encoded as 16 hex
/// characters. Uses two independent 32-bit FNV-1a lanes so results match
/// identically under 53-bit JavaScript numbers.
String hashPolylineKey(String rawKey) {
  final bytes = utf8.encode(rawKey);
  var h1 = 0x811c9dc5;
  var h2 = 0x9e3779b1;
  for (final b in bytes) {
    h1 ^= b;
    h1 = _imul32(h1, 0x01000193);
    h2 ^= b;
    h2 = _imul32(h2, 0x85ebca6b);
  }
  final s1 = (h1 >>> 0).toRadixString(16).padLeft(8, '0');
  final s2 = (h2 >>> 0).toRadixString(16).padLeft(8, '0');
  return '$s1$s2';
}

int _imul32(int a, int b) {
  final aLo = a & 0xffff;
  final aHi = (a >>> 16) & 0xffff;
  final bLo = b & 0xffff;
  final bHi = (b >>> 16) & 0xffff;
  final lo = aLo * bLo;
  final mid = ((aHi * bLo) + (aLo * bHi)) & 0xffff;
  return (lo + (mid << 16)) & 0xffffffff;
}

/// Encodes [points] as a standard Google Encoded Polyline (`1e5` precision,
/// ~1.1 m resolution).
String encodePolyline(List<GeoPoint> points) {
  if (points.isEmpty) return '';
  final buf = StringBuffer();
  var prevLat = 0;
  var prevLng = 0;
  for (final p in points) {
    final lat = (p.lat * 1e5).round();
    final lng = (p.lng * 1e5).round();
    _writeSignedValue(buf, lat - prevLat);
    _writeSignedValue(buf, lng - prevLng);
    prevLat = lat;
    prevLng = lng;
  }
  return buf.toString();
}

void _writeSignedValue(StringBuffer buf, int value) {
  // Pure arithmetic (no bitwise `~`) so encoding behaves identically on VM and
  // dart2js Web (where `~x` produces an unsigned 32-bit integer).
  var v = value < 0 ? ((-value) * 2 - 1) : (value * 2);
  while (v >= 0x20) {
    buf.writeCharCode((0x20 | (v & 0x1f)) + 63);
    v ~/= 32;
  }
  buf.writeCharCode(v + 63);
}

/// Decodes a standard Google Encoded Polyline (`1e5` precision) into points.
List<GeoPoint> decodePolyline(String encoded) {
  final points = <GeoPoint>[];
  var index = 0;
  var lat = 0;
  var lng = 0;
  final len = encoded.length;

  while (index < len) {
    var shift = 0;
    var result = 0;
    int b;
    do {
      b = encoded.codeUnitAt(index++) - 63;
      result |= (b & 0x1f) << shift;
      shift += 5;
    } while (b >= 0x20 && index < len);
    // Avoid bitwise `~` because dart2js treats `~x` as unsigned 32-bit.
    lat += (result & 1) != 0 ? -((result >> 1) + 1) : (result >> 1);

    if (index >= len) break;

    shift = 0;
    result = 0;
    do {
      b = encoded.codeUnitAt(index++) - 63;
      result |= (b & 0x1f) << shift;
      shift += 5;
    } while (b >= 0x20 && index < len);
    lng += (result & 1) != 0 ? -((result >> 1) + 1) : (result >> 1);

    points.add(GeoPoint(lat / 1e5, lng / 1e5));
  }
  return points;
}

/// Simplifies a polyline using iterative Ramer-Douglas-Peucker with a metric
/// perpendicular tolerance so highway curves stay crisp at compact asset size.
List<GeoPoint> simplifyPolyline(
  List<GeoPoint> points, {
  double toleranceMeters = 12.0,
}) {
  if (points.length <= 2 || toleranceMeters <= 0) return points;

  final keep = List<bool>.filled(points.length, false);
  keep[0] = true;
  keep[points.length - 1] = true;

  final stack = <(int, int)>[(0, points.length - 1)];
  while (stack.isNotEmpty) {
    final (start, end) = stack.removeLast();
    if (end - start <= 1) continue;

    final a = points[start];
    final b = points[end];
    var maxDist = -1.0;
    var maxIdx = -1;

    for (var i = start + 1; i < end; i++) {
      final d = _perpendicularDistanceMeters(points[i], a, b);
      if (d > maxDist) {
        maxDist = d;
        maxIdx = i;
      }
    }

    if (maxDist > toleranceMeters && maxIdx != -1) {
      keep[maxIdx] = true;
      stack.add((start, maxIdx));
      stack.add((maxIdx, end));
    }
  }

  return [
    for (var i = 0; i < points.length; i++)
      if (keep[i]) points[i],
  ];
}

double _perpendicularDistanceMeters(GeoPoint p, GeoPoint a, GeoPoint b) {
  final midLatRad = ((a.lat + b.lat) / 2.0) * math.pi / 180.0;
  const metersPerDegLat = 111320.0;
  final metersPerDegLng = metersPerDegLat * math.cos(midLatRad);

  final px = (p.lng - a.lng) * metersPerDegLng;
  final py = (p.lat - a.lat) * metersPerDegLat;
  final bx = (b.lng - a.lng) * metersPerDegLng;
  final by = (b.lat - a.lat) * metersPerDegLat;

  final segLenSq = bx * bx + by * by;
  if (segLenSq <= 1e-6) {
    return haversineDistanceKm(p, a) * 1000.0;
  }
  final t = ((px * bx + py * by) / segLenSq).clamp(0.0, 1.0);
  final dx = px - t * bx;
  final dy = py - t * by;
  return math.sqrt(dx * dx + dy * dy);
}
