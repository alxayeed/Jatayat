import 'dart:convert';
import '../../../../core/geo/geo_point.dart';
import '../../../../core/routing/route_geometry.dart';
import '../../../fare_finder/data/models/fare_result_model/fare_result_model.dart';
import '../../../fare_finder/domain/entities/estimated_fare_result.dart';
import '../../../fare_finder/domain/entities/fair_result_entity/fare_result_entity.dart';
import '../../../fare_finder/domain/entities/stop_entity/stop_entity.dart';
import '../../../route_explorer/domain/entities/bus_route/bus_route.dart';
import '../../domain/entities/bookmark_item.dart';
import '../../domain/repositories/bookmarks_repository.dart';
import '../datasources/bookmarks_local_data_source.dart';

class BookmarksRepositoryImpl implements BookmarksRepository {
  final BookmarksLocalDataSource _localDataSource;

  BookmarksRepositoryImpl(this._localDataSource);

  @override
  Future<List<BookmarkItem>> getBookmarks() async {
    final rawList = await _localDataSource.getAllBookmarks();
    final List<BookmarkItem> items = [];

    for (final row in rawList) {
      final String id = row['id'] as String;
      final String type = row['type'] as String;
      final String dataJson = row['data'] as String;
      final int createdAt = row['created_at'] as int;

      // Skip route_cache type in general bookmarks list (used only for offline cache lookup)
      if (type == 'route_cache') {
        continue;
      }

      try {
        final Map<String, dynamic> decodedData = jsonDecode(dataJson);
        if (type == 'route') {
          final route = BusRoute.fromJson(decodedData);
          items.add(BookmarkItem(id: id, type: type, entity: route, createdAt: createdAt));
        } else if (type == 'fare') {
          final fare = FareResultModel.fromJson(decodedData).toEntity();
          items.add(BookmarkItem(id: id, type: type, entity: fare, createdAt: createdAt));
        } else if (type == 'estimated_fare') {
          final estimate = _estimateFromJson(decodedData);
          items.add(BookmarkItem(id: id, type: type, entity: estimate, createdAt: createdAt));
        }
      } catch (e) {
        continue;
      }
    }
    return items;
  }

  @override
  Future<void> addRouteBookmark(BusRoute route) async {
    await _localDataSource.insertBookmark(
      id: route.id,
      type: 'route',
      data: route.toJson(),
    );
  }

  @override
  Future<void> addFareBookmark(FareResultEntity fare, BusRoute? route) async {
    // 1. Save the fare result bookmark
    await _localDataSource.insertBookmark(
      id: fare.fareId,
      type: 'fare',
      data: _fareToJson(fare),
    );

    // 2. If route details are provided, save it as an offline route cache
    if (route != null) {
      await _localDataSource.insertBookmark(
        id: route.id,
        type: 'route_cache',
        data: route.toJson(),
      );
    }
  }

  @override
  Future<void> addEstimatedFareBookmark(
    EstimatedFareResult estimate,
    BusRoute? route,
  ) async {
    await _localDataSource.insertBookmark(
      id: estimate.bookmarkId,
      type: 'estimated_fare',
      data: _estimateToJson(estimate),
    );

    if (route != null) {
      await _localDataSource.insertBookmark(
        id: route.id,
        type: 'route_cache',
        data: route.toJson(),
      );
    }
  }

  @override
  Future<void> removeBookmark(String id) async {
    await _localDataSource.deleteBookmark(id);
  }

  @override
  Future<bool> isBookmarked(String id) async {
    return await _localDataSource.isBookmarked(id);
  }

  @override
  Future<BusRoute?> getCachedRoute(String routeId) async {
    final record = await _localDataSource.getBookmark(routeId);
    if (record == null) return null;

    final String type = record['type'] as String;
    final String dataJson = record['data'] as String;

    if (type == 'route' || type == 'route_cache') {
      try {
        final Map<String, dynamic> decodedData = jsonDecode(dataJson);
        return BusRoute.fromJson(decodedData);
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  Map<String, dynamic> _fareToJson(FareResultEntity fare) => {
        'fare_id': fare.fareId,
        'from_stop_id': fare.fromStopId,
        'to_stop_id': fare.toStopId,
        'origin_name_bn': fare.originNameBn,
        'origin_name_en': fare.originNameEn,
        'destination_name_bn': fare.destinationNameBn,
        'destination_name_en': fare.destinationNameEn,
        'fare_amount': fare.fareAmount,
        'travel_distance_km': fare.travelDistanceKm,
        'route_id': fare.routeId,
        'route_code': fare.routeCode,
        'route_name_bn': fare.routeNameBn,
        'route_name_en': fare.routeNameEn,
        'route_total_distance': fare.routeTotalDistance,
        'pdf_page_number': fare.pdfPage,
        'pdf_url': fare.pdfUrl,
        'btrc_url': fare.btrcUrl,
        'base_rate': fare.baseRate,
        'min_fare': fare.minFare,
      };

  Map<String, dynamic> _stopToJson(StopEntity stop) => {
        'id': stop.id,
        'name_bn': stop.nameBn,
        'name_en': stop.nameEn,
        'lat': stop.lat,
        'lng': stop.lng,
        'coord_confidence': stop.coordConfidence,
        'coord_source': stop.coordSource,
        'search_terms': stop.searchTerms,
        'aliases_bn': stop.aliasesBn,
        'is_official': stop.isOfficial,
      };

  StopEntity _stopFromJson(Map<String, dynamic> json) => StopEntity(
        id: json['id'] as String,
        nameBn: (json['name_bn'] as String?) ?? '',
        nameEn: json['name_en'] as String?,
        lat: (json['lat'] as num?)?.toDouble(),
        lng: (json['lng'] as num?)?.toDouble(),
        coordConfidence: json['coord_confidence'] as String?,
        coordSource: json['coord_source'] as String?,
        searchTerms: json['search_terms'] as String?,
        aliasesBn: (json['aliases_bn'] as List?)
                ?.map((e) => e.toString())
                .toList(growable: false) ??
            const [],
        isOfficial: (json['is_official'] as bool?) ?? true,
      );

  Map<String, dynamic> _segmentStopToJson(EstimatedSegmentStop stop) => {
        'stop_id': stop.stopId,
        'name_bn': stop.nameBn,
        'name_en': stop.nameEn,
        'lat': stop.lat,
        'lng': stop.lng,
        'cumulative_distance_km': stop.cumulativeDistanceKm,
        'is_official': stop.isOfficial,
        'has_official_fare': stop.hasOfficialFare,
        'coord_confidence': stop.coordConfidence,
      };

  EstimatedSegmentStop _segmentStopFromJson(Map<String, dynamic> json) =>
      EstimatedSegmentStop(
        stopId: json['stop_id'] as String,
        nameBn: (json['name_bn'] as String?) ?? '',
        nameEn: json['name_en'] as String?,
        lat: (json['lat'] as num?)?.toDouble(),
        lng: (json['lng'] as num?)?.toDouble(),
        cumulativeDistanceKm:
            (json['cumulative_distance_km'] as num?)?.toDouble() ?? 0.0,
        isOfficial: (json['is_official'] as bool?) ?? true,
        hasOfficialFare: (json['has_official_fare'] as bool?) ?? true,
        coordConfidence: json['coord_confidence'] as String?,
      );

  Map<String, dynamic> _estimateToJson(EstimatedFareResult estimate) => {
        'origin': _stopToJson(estimate.origin),
        'destination': _stopToJson(estimate.destination),
        'distance_km': estimate.distanceKm,
        'base_rate_per_km': estimate.baseRatePerKm,
        'minimum_fare': estimate.minimumFare,
        'raw_fare': estimate.rawFare,
        'estimated_fare': estimate.estimatedFare,
        'min_estimate': estimate.minEstimate,
        'max_estimate': estimate.maxEstimate,
        'source': estimate.source.value,
        'route_geometry': estimate.routeGeometry == null
            ? null
            : {
                'points': estimate.routeGeometry!.points
                    .map((p) => {'lat': p.lat, 'lng': p.lng})
                    .toList(growable: false),
                'distance_km': estimate.routeGeometry!.distanceKm,
                'source': estimate.routeGeometry!.source.value,
                'duration_seconds': estimate.routeGeometry!.durationSeconds,
                'steps': estimate.routeGeometry!.steps
                    .map((s) => s.toJson())
                    .toList(growable: false),
              },
        'nearby_gazette_fares': estimate.nearbyGazetteFares
            .map(_fareToJson)
            .toList(growable: false),
        'matched_route_id': estimate.matchedRouteId,
        'matched_route_code': estimate.matchedRouteCode,
        'matched_route_name_bn': estimate.matchedRouteNameBn,
        'matched_route_name_en': estimate.matchedRouteNameEn,
        'segment_stops': estimate.segmentStops
            .map(_segmentStopToJson)
            .toList(growable: false),
        'swap_segment_endpoints': estimate.swapSegmentEndpoints,
        'bracketing_outer_fare': estimate.bracketingOuterFare == null
            ? null
            : _fareToJson(estimate.bracketingOuterFare!),
        'bracketing_inner_fare': estimate.bracketingInnerFare == null
            ? null
            : _fareToJson(estimate.bracketingInnerFare!),
      };

  EstimatedFareResult _estimateFromJson(Map<String, dynamic> json) {
    final geoJson = json['route_geometry'] as Map<String, dynamic>?;
    final routeGeometry = geoJson == null
        ? null
        : RouteGeometry(
            points: (geoJson['points'] as List? ?? const [])
                .map((e) {
                  final p = e as Map<String, dynamic>;
                  return GeoPoint(
                    (p['lat'] as num).toDouble(),
                    (p['lng'] as num).toDouble(),
                  );
                })
                .toList(growable: false),
            distanceKm: (geoJson['distance_km'] as num?)?.toDouble() ?? 0.0,
            source: RouteSource.fromValue(geoJson['source'] as String?),
            durationSeconds: (geoJson['duration_seconds'] as num?)?.toInt(),
            steps: (geoJson['steps'] as List? ?? const [])
                .map((e) => RouteStep.fromJson(e as Map<String, dynamic>))
                .toList(growable: false),
          );

    final outerJson = json['bracketing_outer_fare'] as Map<String, dynamic>?;
    final innerJson = json['bracketing_inner_fare'] as Map<String, dynamic>?;

    return EstimatedFareResult(
      origin: _stopFromJson(json['origin'] as Map<String, dynamic>),
      destination: _stopFromJson(json['destination'] as Map<String, dynamic>),
      distanceKm: (json['distance_km'] as num?)?.toDouble() ?? 0.0,
      baseRatePerKm: (json['base_rate_per_km'] as num?)?.toDouble() ?? 0.0,
      minimumFare: (json['minimum_fare'] as num?)?.toInt() ?? 10,
      rawFare: (json['raw_fare'] as num?)?.toDouble() ?? 0.0,
      estimatedFare: (json['estimated_fare'] as num?)?.toInt() ?? 0,
      minEstimate: (json['min_estimate'] as num?)?.toInt() ?? 0,
      maxEstimate: (json['max_estimate'] as num?)?.toInt() ?? 0,
      source: RouteSource.fromValue(json['source'] as String?),
      routeGeometry: routeGeometry,
      nearbyGazetteFares: (json['nearby_gazette_fares'] as List? ?? const [])
          .map((e) => FareResultModel.fromJson(e as Map<String, dynamic>).toEntity())
          .toList(growable: false),
      matchedRouteId: json['matched_route_id'] as String?,
      matchedRouteCode: json['matched_route_code'] as String?,
      matchedRouteNameBn: json['matched_route_name_bn'] as String?,
      matchedRouteNameEn: json['matched_route_name_en'] as String?,
      segmentStops: (json['segment_stops'] as List? ?? const [])
          .map((e) => _segmentStopFromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      swapSegmentEndpoints: (json['swap_segment_endpoints'] as bool?) ?? false,
      bracketingOuterFare: outerJson == null
          ? null
          : FareResultModel.fromJson(outerJson).toEntity(),
      bracketingInnerFare: innerJson == null
          ? null
          : FareResultModel.fromJson(innerJson).toEntity(),
    );
  }
}
