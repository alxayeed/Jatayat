import '../../../../core/geo/geo_point.dart';
import '../../../../core/routing/route_geometry.dart';
import 'fair_result_entity/fare_result_entity.dart';
import 'stop_entity/stop_entity.dart';

/// Ordered stop along the matched route segment for an estimated fare.
class EstimatedSegmentStop {
  final String stopId;
  final String nameBn;
  final String? nameEn;
  final double? lat;
  final double? lng;
  final double cumulativeDistanceKm;
  final bool isOfficial;
  final bool hasOfficialFare;
  final String? coordConfidence;

  const EstimatedSegmentStop({
    required this.stopId,
    required this.nameBn,
    required this.cumulativeDistanceKm,
    this.nameEn,
    this.lat,
    this.lng,
    this.isOfficial = true,
    this.hasOfficialFare = true,
    this.coordConfidence,
  });

  bool get hasCoordinates =>
      lat != null && lng != null && GeoPoint(lat!, lng!).isValid;
  bool get isCoordVerified =>
      coordConfidence == 'verified' || coordConfidence == 'auto_matched';
}

/// Calculated fare estimate produced when no exact BRTA gazette row exists
/// for the requested origin/destination pair.
class EstimatedFareResult {
  final StopEntity origin;
  final StopEntity destination;
  final double distanceKm;
  final double baseRatePerKm;
  final int minimumFare;

  /// Exact unrounded statutory calculation (`distanceKm * baseRatePerKm`).
  final double rawFare;

  /// Rounded fare clamped to at least [minimumFare] (and bounded by
  /// [bracketingInnerFare]..[bracketingOuterFare] when matched on a route).
  final int estimatedFare;

  /// Conservative lower/upper bounds shown when distance comes from an offline
  /// straight-line estimate instead of a road-network route or route segment.
  final int minEstimate;
  final int maxEstimate;

  final RouteSource source;
  final RouteGeometry? routeGeometry;
  final List<FareResultEntity> nearbyGazetteFares;

  /// Optional route-matched context when both stops sit on the same bus route.
  final String? matchedRouteId;
  final String? matchedRouteCode;
  final String? matchedRouteNameBn;
  final String? matchedRouteNameEn;
  final List<EstimatedSegmentStop> segmentStops;
  final bool swapSegmentEndpoints;

  /// Smallest official BRTA fare covering the entire requested segment (e.g.
  /// `Tongi -> Konabari ৳44` for `Maleker Bari -> Konabari`).
  final FareResultEntity? bracketingOuterFare;

  /// Largest official BRTA fare strictly inside the requested segment when one
  /// exists (e.g. `Joydevpur Chowrasta -> Konabari ৳17`).
  final FareResultEntity? bracketingInnerFare;

  const EstimatedFareResult({
    required this.origin,
    required this.destination,
    required this.distanceKm,
    required this.baseRatePerKm,
    required this.minimumFare,
    required this.rawFare,
    required this.estimatedFare,
    required this.minEstimate,
    required this.maxEstimate,
    required this.source,
    this.routeGeometry,
    this.nearbyGazetteFares = const [],
    this.matchedRouteId,
    this.matchedRouteCode,
    this.matchedRouteNameBn,
    this.matchedRouteNameEn,
    this.segmentStops = const [],
    this.swapSegmentEndpoints = false,
    this.bracketingOuterFare,
    this.bracketingInnerFare,
  });

  bool get isOfflineEstimate => source == RouteSource.offlineHaversine;
  bool get hasRouteContext => matchedRouteCode != null;
  String get bookmarkId =>
      'est:${matchedRouteId ?? 'any'}:${origin.id}:${destination.id}';
}
