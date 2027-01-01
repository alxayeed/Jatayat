import 'dart:math' as math;

import '../../../../core/routing/route_geometry.dart';
import '../entities/estimated_fare_result.dart';
import '../entities/fair_result_entity/fare_result_entity.dart';
import '../entities/stop_entity/stop_entity.dart';

/// Pure statutory fare calculation rule derived from the active BRTA revision.
///
/// Always enforces `minimumFare` as the floor. When matched against official
/// bracketing fares on the same route, bounds the estimate between the inner
/// (shorter) and outer (longer) official BRTA fares so shorter trips never
/// display a higher estimate than a longer gazetted journey.
///
/// When the distance comes from an offline Haversine approximation, surfaces a
/// conservative ±10% range so commuters see honest uncertainty.
class CalculateEstimatedFareUseCase {
  static const double _offlineSpreadRatio = 0.10;

  const CalculateEstimatedFareUseCase();

  EstimatedFareResult call({
    required StopEntity origin,
    required StopEntity destination,
    required double distanceKm,
    required double baseRatePerKm,
    required int minimumFare,
    required RouteSource source,
    RouteGeometry? routeGeometry,
    List<FareResultEntity> nearbyGazetteFares = const [],
    String? matchedRouteId,
    String? matchedRouteCode,
    String? matchedRouteNameBn,
    String? matchedRouteNameEn,
    List<EstimatedSegmentStop> segmentStops = const [],
    bool swapSegmentEndpoints = false,
    FareResultEntity? bracketingOuterFare,
    FareResultEntity? bracketingInnerFare,
  }) {
    final safeDistance = distanceKm.isFinite && distanceKm > 0 ? distanceKm : 0.0;
    final rawFare = safeDistance * baseRatePerKm;
    var roundedFare = math.max(minimumFare, rawFare.round());

    if (bracketingInnerFare != null) {
      roundedFare = math.max(roundedFare, bracketingInnerFare.fareAmount.toInt());
    }
    if (bracketingOuterFare != null) {
      final outerCap = math.max(minimumFare, bracketingOuterFare.fareAmount.toInt());
      roundedFare = math.min(roundedFare, outerCap);
    }

    final isOffline = source == RouteSource.offlineHaversine;
    final minEst = isOffline
        ? math.max(minimumFare, (rawFare * (1 - _offlineSpreadRatio)).floor())
        : roundedFare;
    final maxEst = isOffline
        ? math.max(minimumFare, (rawFare * (1 + _offlineSpreadRatio)).ceil())
        : roundedFare;

    return EstimatedFareResult(
      origin: origin,
      destination: destination,
      distanceKm: safeDistance,
      baseRatePerKm: baseRatePerKm,
      minimumFare: minimumFare,
      rawFare: rawFare,
      estimatedFare: roundedFare,
      minEstimate: minEst,
      maxEstimate: maxEst,
      source: source,
      routeGeometry: routeGeometry,
      nearbyGazetteFares: nearbyGazetteFares,
      matchedRouteId: matchedRouteId,
      matchedRouteCode: matchedRouteCode,
      matchedRouteNameBn: matchedRouteNameBn,
      matchedRouteNameEn: matchedRouteNameEn,
      segmentStops: segmentStops,
      swapSegmentEndpoints: swapSegmentEndpoints,
      bracketingOuterFare: bracketingOuterFare,
      bracketingInnerFare: bracketingInnerFare,
    );
  }
}
