// Generates assets/data/route_polylines.json using the exact same
// OsrmRouteEngine + polyline key hash as the Flutter app.
//
// Usage:
//   /home/al/dev/flutter/bin/dart run tools/generate_route_polylines.dart
//
// Optional env var:
//   DATABASE_URL (defaults to local Supabase Postgres on 127.0.0.1:54322)
import 'dart:convert';
import 'dart:io';

import 'package:jatayat/core/geo/geo_point.dart';
import 'package:jatayat/core/routing/osrm_route_engine.dart';
import 'package:jatayat/core/routing/polyline_codec.dart';

const _defaultDbUrl = 'postgresql://postgres:postgres@127.0.0.1:54322/postgres';
const _outputPath = 'assets/data/route_polylines.json';
const _simplifyToleranceMeters = 12.0;

Future<void> main() async {
  final dbUrl = Platform.environment['DATABASE_URL'] ?? _defaultDbUrl;

  final sql = '''
SELECT COALESCE(json_agg(row_to_json(t)), '[]'::json)
FROM (
  SELECT
    r.id AS route_id,
    r.route_code,
    r.region,
    (
      SELECT json_agg(
        json_build_object('lat', s.lat, 'lng', s.lng)
        ORDER BY rs.sequence_order
      )
      FROM public.route_stops rs
      JOIN public.stops s ON s.id = rs.stop_id
      WHERE rs.route_id = r.id
        AND rs.is_active = true
        AND s.lat IS NOT NULL
        AND s.lng IS NOT NULL
    ) AS stops
  FROM public.routes r
  JOIN public.revisions rev ON rev.id = r.revision_id AND rev.is_active = true
  WHERE r.is_active = true
  ORDER BY r.region, r.route_code
) t;
''';

  final res = await Process.run('psql', [dbUrl, '-t', '-A', '-c', sql]);
  if (res.exitCode != 0) {
    stderr.writeln('psql failed: ${res.stderr}');
    exit(1);
  }

  final routes = (jsonDecode((res.stdout as String).trim()) as List)
      .cast<Map<String, dynamic>>();
  stdout.writeln('Loaded ${routes.length} active routes from DB.');

  final engine = OsrmRouteEngine(timeout: const Duration(seconds: 12));
  final output = <String, String>{};
  var rawTotalPts = 0;
  var simplifiedTotalPts = 0;
  var fallbackCount = 0;
  var fetchedCount = 0;

  // Reuse any existing valid entries keyed by identical stop-sequence hash so
  // re-running after fixing 1–2 routes is near-instant.
  final outFile = File(_outputPath);
  final existing = <String, String>{};
  if (await outFile.exists()) {
    try {
      final decoded = jsonDecode(await outFile.readAsString());
      if (decoded is Map<String, dynamic>) {
        decoded.forEach((k, v) {
          if (v is String && v.isNotEmpty) existing[k] = v;
        });
      }
      stdout.writeln('Reusing ${existing.length} existing hashed entries where unchanged.');
    } catch (_) {}
  }

  for (var i = 0; i < routes.length; i++) {
    final r = routes[i];
    final code = (r['route_code'] as String?) ?? '?';
    final region = (r['region'] as String?) ?? '?';
    final rawStops = (r['stops'] as List?) ?? const [];
    final stopPoints = <GeoPoint>[];
    for (final s in rawStops) {
      final m = s as Map<String, dynamic>;
      final lat = (m['lat'] as num?)?.toDouble();
      final lng = (m['lng'] as num?)?.toDouble();
      if (lat != null && lng != null && GeoPoint(lat, lng).isValid) {
        stopPoints.add(GeoPoint(lat, lng));
      }
    }
    if (stopPoints.length < 2) continue;

    final rawKey = stopPoints.map((p) => p.toCacheKey(precision: 4)).join('|');
    final hashed = hashPolylineKey(rawKey);

    if (existing.containsKey(hashed)) {
      output[hashed] = existing[hashed]!;
      continue;
    }

    final sampled = _samplePoints(stopPoints, maxCount: 80);
    List<GeoPoint>? snapped;
    for (var attempt = 1; attempt <= 3; attempt++) {
      try {
        final geometry = await engine.calculateRoute(
          sampled.first,
          sampled.last,
          waypoints: sampled.length > 2
              ? sampled.sublist(1, sampled.length - 1)
              : const [],
        );
        if (geometry.points.length >= 2) {
          snapped = geometry.points;
          break;
        }
      } catch (e) {
        if (attempt == 3) {
          stderr.writeln('  [WARN] $region $code failed after 3 tries: $e');
        } else {
          await Future<void>.delayed(Duration(milliseconds: 600 * attempt));
        }
      }
    }

    if (snapped == null || snapped.length < 2) {
      fallbackCount++;
      stderr.writeln('  [SKIP] $region $code (will retry/fallback live)');
      continue;
    }

    final simplified = simplifyPolyline(
      snapped,
      toleranceMeters: _simplifyToleranceMeters,
    );
    rawTotalPts += snapped.length;
    simplifiedTotalPts += simplified.length;
    output[hashed] = encodePolyline(simplified);
    fetchedCount++;

    if ((i + 1) % 10 == 0 || i == routes.length - 1) {
      stdout.writeln(
        '  [${i + 1}/${routes.length}] $region $code: '
        '${snapped.length} -> ${simplified.length} pts',
      );
    }

    await Future<void>.delayed(const Duration(milliseconds: 180));
  }

  final sorted = Map.fromEntries(
    output.entries.toList()..sort((a, b) => a.key.compareTo(b.key)),
  );

  await outFile.parent.create(recursive: true);
  final jsonStr = jsonEncode(sorted);
  await outFile.writeAsString(jsonStr);

  final kb = (jsonStr.length / 1024).toStringAsFixed(1);
  stdout.writeln(
    'Done! Wrote ${sorted.length} polylines ($kb KB) to $_outputPath '
    '(fetched=$fetchedCount, reused=${sorted.length - fetchedCount}, '
    'skipped=$fallbackCount, pts $rawTotalPts -> $simplifiedTotalPts).',
  );
  exit(0);
}

List<GeoPoint> _samplePoints(List<GeoPoint> pts, {required int maxCount}) {
  if (pts.length <= maxCount) return pts;
  final out = <GeoPoint>[pts.first];
  final innerSlots = maxCount - 2;
  for (var i = 1; i <= innerSlots; i++) {
    final idx = (i * (pts.length - 1) / (innerSlots + 1)).round();
    out.add(pts[idx]);
  }
  out.add(pts.last);
  return out;
}
