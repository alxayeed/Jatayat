import '../geo/geo_point.dart';

/// Describes where a route polyline and distance came from so the UI can
/// communicate accuracy honestly (verified cache vs online vs offline approx).
enum RouteSource {
  cached('cached'),
  onlineOsrm('online_osrm'),
  gazetteCumulative('gazette_cumulative'),
  offlineHaversine('offline_haversine');

  final String value;
  const RouteSource(this.value);

  static RouteSource fromValue(String? raw) {
    return RouteSource.values.firstWhere(
      (s) => s.value == raw,
      orElse: () => RouteSource.offlineHaversine,
    );
  }
}

/// Single maneuver instruction returned by an online routing provider (Layer B).
class RouteStep {
  final String instruction;
  final double distanceKm;
  final int? durationSeconds;
  final String? maneuver;
  final GeoPoint location;

  const RouteStep({
    required this.instruction,
    required this.distanceKm,
    required this.location,
    this.durationSeconds,
    this.maneuver,
  });

  Map<String, dynamic> toJson() => {
        'instruction': instruction,
        'distance_km': distanceKm,
        'duration_seconds': durationSeconds,
        'maneuver': maneuver,
        'lat': location.lat,
        'lng': location.lng,
      };

  factory RouteStep.fromJson(Map<String, dynamic> json) => RouteStep(
        instruction: (json['instruction'] as String?) ?? '',
        distanceKm: (json['distance_km'] as num?)?.toDouble() ?? 0.0,
        durationSeconds: (json['duration_seconds'] as num?)?.toInt(),
        maneuver: json['maneuver'] as String?,
        location: GeoPoint(
          (json['lat'] as num?)?.toDouble() ?? 0.0,
          (json['lng'] as num?)?.toDouble() ?? 0.0,
        ),
      );
}

/// Immutable route path, distance, duration, provenance, and optional turn steps.
class RouteGeometry {
  final List<GeoPoint> points;
  final double distanceKm;
  final RouteSource source;
  final int? durationSeconds;
  final List<RouteStep> steps;

  const RouteGeometry({
    required this.points,
    required this.distanceKm,
    required this.source,
    this.durationSeconds,
    this.steps = const [],
  });

  bool get isOfflineEstimate => source == RouteSource.offlineHaversine;
}
