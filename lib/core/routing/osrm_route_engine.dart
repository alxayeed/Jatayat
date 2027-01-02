import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../geo/geo_math.dart';
import '../geo/geo_point.dart';
import 'route_engine.dart';
import 'route_geometry.dart';

/// Online road-network routing client speaking the standard OSRM Route API.
///
/// For multi-stop transit routes (`waypoints.isNotEmpty`), applies heading-aware
/// snapping (`continue_straight=true` + travel-direction `bearings`, skipping
/// sharp turns) and prunes interior wrong-side/alley waypoints that cause
/// U-turns or excessive detours while remaining within [corridorToleranceMeters]
/// of the clean road skeleton. This prevents divided-highway "double lines" and
/// spurious circles without skipping genuine route detours or turnarounds.
///
/// The default host is intended for prototyping and local testing. Pass a
/// self-hosted OSRM or compatible proxy endpoint via [baseUrl] for production.
class OsrmRouteEngine implements RouteEngine {
  final http.Client _client;
  final String baseUrl;
  final Duration timeout;

  /// Heading tolerance (degrees) applied on straight/gentle multi-stop segments.
  final int bearingToleranceDegrees;

  /// Turns sharper than this angle (degrees) are left unconstrained so real
  /// terminal turnarounds (e.g., Kalshi -> Mirpur-12 -> Purobi) route freely.
  final double sharpTurnDegrees;

  /// Maximum distance (meters) a suspect waypoint may lie from the clean road
  /// skeleton to be treated as a wrong-side/alley snap rather than a real detour.
  final double corridorToleranceMeters;

  /// Leg road-to-straight distance ratio above which an interior waypoint is
  /// evaluated against the clean corridor skeleton.
  final double detourRatioThreshold;

  OsrmRouteEngine({
    http.Client? client,
    this.baseUrl = 'https://router.project-osrm.org',
    this.timeout = const Duration(seconds: 5),
    this.bearingToleranceDegrees = 60,
    this.sharpTurnDegrees = 70.0,
    this.corridorToleranceMeters = 120.0,
    this.detourRatioThreshold = 1.55,
  }) : _client = client ?? http.Client();

  @override
  Future<RouteGeometry> calculateRoute(
    GeoPoint start,
    GeoPoint end, {
    List<GeoPoint> waypoints = const [],
  }) async {
    final ordered = _dedupAdjacent(<GeoPoint>[start, ...waypoints, end]);
    if (ordered.length < 2) {
      return RouteGeometry(
        points: ordered,
        distanceKm: 0.0,
        durationSeconds: 0,
        source: RouteSource.onlineOsrm,
      );
    }

    // 2-point point-to-point requests (e.g., fare estimation fallback) keep
    // unconstrained bearings to avoid NoSegment failures on cross streets.
    if (ordered.length == 2) {
      return _requestRoute(ordered, useBearings: false).then((r) => r.geometry);
    }

    _OsrmResponse firstPass;
    var usedBearings = true;
    try {
      firstPass = await _requestRoute(ordered, useBearings: true);
    } catch (_) {
      // Some OSRM segments fail strict bearing snaps; fall back cleanly.
      usedBearings = false;
      firstPass = await _requestRoute(ordered, useBearings: false);
    }

    final suspectIndices = _findSuspectInteriorWaypoints(ordered, firstPass.legs);
    if (suspectIndices.isEmpty) {
      return firstPass.geometry;
    }

    final skeletonIndices = <int>[
      for (var i = 0; i < ordered.length; i++)
        if (!suspectIndices.contains(i)) i,
    ];
    if (skeletonIndices.length < 2) {
      return firstPass.geometry;
    }

    try {
      final skeletonPoints = [for (final idx in skeletonIndices) ordered[idx]];
      final skeleton = await _requestRoute(
        skeletonPoints,
        useBearings: usedBearings,
      );
      if (skeleton.geometry.points.length < 2) {
        return firstPass.geometry;
      }

      final keptIndices = <int>[];
      final droppedIndices = <int>[];
      for (var i = 0; i < ordered.length; i++) {
        if (suspectIndices.contains(i)) {
          final snap = snapToPolyline(ordered[i], skeleton.geometry.points);
          if (snap.distanceFromRouteKm * 1000.0 <= corridorToleranceMeters) {
            droppedIndices.add(i);
            continue;
          }
        }
        keptIndices.add(i);
      }

      if (droppedIndices.isEmpty || keptIndices.length < 2) {
        return firstPass.geometry;
      }

      // Reuse the skeleton response directly when no suspect waypoints survived.
      if (keptIndices.length == skeletonIndices.length) {
        return skeleton.geometry;
      }

      // Re-verify every dropped stop against the actual refined geometry:
      // keeping a surviving suspect stop can pull the route onto a parallel
      // road or bypass that skips dropped corridor stops by hundreds of meters.
      const maxValidationPasses = 3;
      var activeKept = keptIndices;
      var activeDropped = droppedIndices;
      for (var pass = 0; pass < maxValidationPasses; pass++) {
        final refinedPoints = [for (final idx in activeKept) ordered[idx]];
        final refined = await _requestRoute(
          refinedPoints,
          useBearings: usedBearings,
        );
        if (refined.geometry.points.length < 2) {
          return firstPass.geometry;
        }

        final violators = <int>[
          for (final idx in activeDropped)
            if (snapToPolyline(ordered[idx], refined.geometry.points)
                    .distanceFromRouteKm *
                1000.0 >
                corridorToleranceMeters)
              idx,
        ];
        if (violators.isEmpty) {
          return refined.geometry;
        }

        final violatorSet = violators.toSet();
        activeKept = [...activeKept, ...violators]..sort();
        activeDropped = [
          for (final idx in activeDropped)
            if (!violatorSet.contains(idx)) idx,
        ];
        if (activeDropped.isEmpty) {
          return firstPass.geometry;
        }
      }

      return firstPass.geometry;
    } catch (_) {
      return firstPass.geometry;
    }
  }

  List<GeoPoint> _dedupAdjacent(List<GeoPoint> points) {
    final out = <GeoPoint>[];
    for (final p in points) {
      if (out.isEmpty || haversineDistanceKm(out.last, p) * 1000.0 > 5.0) {
        out.add(p);
      }
    }
    return out;
  }

  Set<int> _findSuspectInteriorWaypoints(
    List<GeoPoint> ordered,
    List<dynamic>? legs,
  ) {
    final suspect = <int>{};
    if (legs == null) return suspect;

    final legCount = legs.length < ordered.length - 1
        ? legs.length
        : ordered.length - 1;
    for (var i = 0; i < legCount; i++) {
      final leg = legs[i] as Map<String, dynamic>;
      final legKm = ((leg['distance'] as num?)?.toDouble() ?? 0.0) / 1000.0;
      final straightKm = haversineDistanceKm(ordered[i], ordered[i + 1]);
      final hasUTurn = _legHasUTurn(leg);
      final isDetour = straightKm > 0.05 && (legKm / straightKm) > detourRatioThreshold;

      if (hasUTurn || isDetour) {
        if (i > 0 && i < ordered.length - 1) suspect.add(i);
        if (i + 1 > 0 && i + 1 < ordered.length - 1) suspect.add(i + 1);
      }
    }
    return suspect;
  }

  bool _legHasUTurn(Map<String, dynamic> leg) {
    final rawSteps = leg['steps'] as List<dynamic>?;
    if (rawSteps == null) return false;
    for (final raw in rawSteps) {
      final maneuver = (raw as Map<String, dynamic>)['maneuver'] as Map<String, dynamic>?;
      if (maneuver?['modifier'] == 'uturn') return true;
    }
    return false;
  }

  String _buildBearingsParam(List<GeoPoint> ordered) {
    final parts = <String>[];
    for (var i = 0; i < ordered.length; i++) {
      double heading;
      if (i == 0) {
        heading = initialBearingDegrees(ordered[0], ordered[1]);
      } else if (i == ordered.length - 1) {
        heading = initialBearingDegrees(ordered[i - 1], ordered[i]);
      } else {
        final inHeading = initialBearingDegrees(ordered[i - 1], ordered[i]);
        final outHeading = initialBearingDegrees(ordered[i], ordered[i + 1]);
        if (bearingDeltaDegrees(inHeading, outHeading) > sharpTurnDegrees) {
          parts.add('');
          continue;
        }
        heading = initialBearingDegrees(ordered[i - 1], ordered[i + 1]);
      }
      parts.add('${heading.round() % 360},$bearingToleranceDegrees');
    }
    return parts.join(';');
  }

  Future<_OsrmResponse> _requestRoute(
    List<GeoPoint> ordered, {
    required bool useBearings,
  }) async {
    final coordPath = ordered.map((p) => '${p.lng},${p.lat}').join(';');
    final query = StringBuffer(
      'overview=full&geometries=polyline&steps=true&continue_straight=true',
    );
    if (useBearings && ordered.length >= 3) {
      query.write('&bearings=${_buildBearingsParam(ordered)}');
    }
    final uri = Uri.parse('$baseUrl/route/v1/driving/$coordPath?$query');

    final response = await _client.get(uri).timeout(timeout);
    if (response.statusCode != 200) {
      throw http.ClientException(
        'Routing server returned HTTP ${response.statusCode}',
        uri,
      );
    }

    final payload = jsonDecode(response.body) as Map<String, dynamic>;
    final code = payload['code'] as String?;
    if (code != null && code != 'Ok') {
      throw FormatException('Routing server returned code $code');
    }

    final routes = payload['routes'] as List<dynamic>?;
    if (routes == null || routes.isEmpty) {
      throw const FormatException('Routing response contained no routes');
    }

    final first = routes.first as Map<String, dynamic>;
    final encoded = first['geometry'] as String? ?? '';
    final distanceMeters = (first['distance'] as num?)?.toDouble() ?? 0.0;
    final durationSeconds = (first['duration'] as num?)?.round();
    final legs = first['legs'] as List<dynamic>?;

    return _OsrmResponse(
      geometry: RouteGeometry(
        points: decodePolyline(encoded),
        distanceKm: distanceMeters / 1000.0,
        durationSeconds: durationSeconds,
        source: RouteSource.onlineOsrm,
        steps: _parseSteps(legs),
      ),
      legs: legs,
    );
  }

  List<RouteStep> _parseSteps(List<dynamic>? legs) {
    if (legs == null) return const [];
    final out = <RouteStep>[];

    for (final leg in legs) {
      final rawSteps = (leg as Map<String, dynamic>)['steps'] as List<dynamic>?;
      if (rawSteps == null) continue;

      for (final raw in rawSteps) {
        final step = raw as Map<String, dynamic>;
        final maneuver = step['maneuver'] as Map<String, dynamic>?;
        final loc = maneuver?['location'] as List<dynamic>?;
        if (loc == null || loc.length < 2) continue;

        final type = (maneuver?['type'] as String?) ?? 'continue';
        final modifier = maneuver?['modifier'] as String?;
        final roadName = (step['name'] as String?)?.trim() ?? '';
        final distM = (step['distance'] as num?)?.toDouble() ?? 0.0;
        final durS = (step['duration'] as num?)?.round();

        out.add(
          RouteStep(
            instruction: _formatInstruction(type, modifier, roadName),
            distanceKm: distM / 1000.0,
            durationSeconds: durS,
            maneuver: modifier != null ? '$type-$modifier' : type,
            location: GeoPoint(
              (loc[1] as num).toDouble(),
              (loc[0] as num).toDouble(),
            ),
          ),
        );
      }
    }
    return out;
  }

  String _formatInstruction(String type, String? modifier, String roadName) {
    final verb = switch (type) {
      'depart' => 'Head',
      'arrive' => 'Arrive',
      'turn' => 'Turn',
      'roundabout' => 'Take roundabout',
      'merge' => 'Merge',
      _ => 'Continue',
    };
    final dir = modifier != null ? ' $modifier' : '';
    final onRoad = roadName.isNotEmpty ? ' on $roadName' : '';
    return '$verb$dir$onRoad'.trim();
  }
}

class _OsrmResponse {
  final RouteGeometry geometry;
  final List<dynamic>? legs;

  const _OsrmResponse({
    required this.geometry,
    required this.legs,
  });
}
