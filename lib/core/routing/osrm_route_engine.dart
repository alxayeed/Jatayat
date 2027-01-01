import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../geo/geo_math.dart';
import '../geo/geo_point.dart';
import 'route_engine.dart';
import 'route_geometry.dart';

/// Online road-network routing client speaking the standard OSRM Route API.
///
/// The default host is intended for prototyping and local testing. Pass a
/// self-hosted OSRM or compatible proxy endpoint via [baseUrl] for production.
class OsrmRouteEngine implements RouteEngine {
  final http.Client _client;
  final String baseUrl;
  final Duration timeout;

  OsrmRouteEngine({
    http.Client? client,
    this.baseUrl = 'https://router.project-osrm.org',
    this.timeout = const Duration(seconds: 5),
  }) : _client = client ?? http.Client();

  @override
  Future<RouteGeometry> calculateRoute(
    GeoPoint start,
    GeoPoint end, {
    List<GeoPoint> waypoints = const [],
  }) async {
    final ordered = <GeoPoint>[start, ...waypoints, end];
    final coordPath = ordered.map((p) => '${p.lng},${p.lat}').join(';');
    final uri = Uri.parse(
      '$baseUrl/route/v1/driving/$coordPath?overview=full&geometries=polyline&steps=true',
    );

    final response = await _client.get(uri).timeout(timeout);
    if (response.statusCode != 200) {
      throw http.ClientException(
        'Routing server returned HTTP ${response.statusCode}',
        uri,
      );
    }

    final payload = jsonDecode(response.body) as Map<String, dynamic>;
    final routes = payload['routes'] as List<dynamic>?;
    if (routes == null || routes.isEmpty) {
      throw const FormatException('Routing response contained no routes');
    }

    final first = routes.first as Map<String, dynamic>;
    final encoded = first['geometry'] as String? ?? '';
    final distanceMeters = (first['distance'] as num?)?.toDouble() ?? 0.0;
    final durationSeconds = (first['duration'] as num?)?.round();
    final steps = _parseSteps(first['legs'] as List<dynamic>?);

    return RouteGeometry(
      points: decodePolyline(encoded),
      distanceKm: distanceMeters / 1000.0,
      durationSeconds: durationSeconds,
      source: RouteSource.onlineOsrm,
      steps: steps,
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
