import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:jatayat/core/geo/geo_point.dart';
import 'package:jatayat/core/routing/route_geometry.dart';
import 'package:jatayat/features/bookmarks/data/datasources/bookmarks_local_data_source.dart';
import 'package:jatayat/features/bookmarks/data/repositories/bookmarks_repository_impl.dart';
import 'package:jatayat/features/fare_finder/domain/entities/estimated_fare_result.dart';
import 'package:jatayat/features/fare_finder/domain/entities/fair_result_entity/fare_result_entity.dart';
import 'package:jatayat/features/fare_finder/domain/entities/stop_entity/stop_entity.dart';

class _InMemoryBookmarksLocalDataSource implements BookmarksLocalDataSource {
  final Map<String, Map<String, dynamic>> _rows = {};

  @override
  Future<int> deleteBookmark(String id) async {
    _rows.remove(id);
    return 1;
  }

  @override
  Future<List<Map<String, dynamic>>> getAllBookmarks() async {
    return _rows.values.toList(growable: false);
  }

  @override
  Future<Map<String, dynamic>?> getBookmark(String id) async => _rows[id];

  @override
  Future<int> insertBookmark({
    required String id,
    required String type,
    required Map<String, dynamic> data,
  }) async {
    _rows[id] = {
      'id': id,
      'type': type,
      'data': jsonEncode(data),
      'created_at': 1700000000,
    };
    return 1;
  }

  @override
  Future<bool> isBookmarked(String id) async => _rows.containsKey(id);
}

void main() {
  test('addEstimatedFareBookmark round-trips through getBookmarks', () async {
    final ds = _InMemoryBookmarksLocalDataSource();
    final repo = BookmarksRepositoryImpl(ds);

    const proofFare = FareResultEntity(
      fareId: 'f-1',
      fromStopId: 's-1',
      toStopId: 's-3',
      originNameBn: 'টঙ্গী',
      originNameEn: 'Tongi',
      destinationNameBn: 'কোনাবাড়ী',
      destinationNameEn: 'Konabari',
      fareAmount: 44,
      travelDistanceKm: 16.3,
      routeId: 'r-266',
      routeCode: 'A-266',
      routeNameBn: 'টঙ্গী - কোনাবাড়ী',
      routeNameEn: 'Tongi - Konabari',
      routeTotalDistance: 20.0,
      pdfPage: 12,
      pdfUrl: null,
      btrcUrl: null,
      baseRate: 2.7,
      minFare: 10,
    );

    const estimate = EstimatedFareResult(
      origin: StopEntity(
        id: 's-2',
        nameBn: 'মালেকের বাড়ি',
        nameEn: 'Maleker Bari',
        lat: 23.96,
        lng: 90.38,
        isOfficial: false,
      ),
      destination: StopEntity(
        id: 's-3',
        nameBn: 'কোনাবাড়ী',
        nameEn: 'Konabari',
        lat: 24.00,
        lng: 90.32,
      ),
      distanceKm: 11.2,
      baseRatePerKm: 2.7,
      minimumFare: 10,
      rawFare: 30.24,
      estimatedFare: 30,
      minEstimate: 28,
      maxEstimate: 34,
      source: RouteSource.gazetteCumulative,
      matchedRouteId: 'r-266',
      matchedRouteCode: 'A-266',
      matchedRouteNameBn: 'টঙ্গী - কোনাবাড়ী',
      matchedRouteNameEn: 'Tongi - Konabari',
      routeGeometry: RouteGeometry(
        points: [GeoPoint(23.96, 90.38), GeoPoint(24.00, 90.32)],
        distanceKm: 11.2,
        source: RouteSource.onlineOsrm,
      ),
      segmentStops: [
        EstimatedSegmentStop(
          stopId: 's-2',
          nameBn: 'মালেকের বাড়ি',
          nameEn: 'Maleker Bari',
          lat: 23.96,
          lng: 90.38,
          cumulativeDistanceKm: 0.0,
          isOfficial: false,
          hasOfficialFare: false,
        ),
        EstimatedSegmentStop(
          stopId: 's-3',
          nameBn: 'কোনাবাড়ী',
          nameEn: 'Konabari',
          lat: 24.00,
          lng: 90.32,
          cumulativeDistanceKm: 11.2,
        ),
      ],
      bracketingOuterFare: proofFare,
      nearbyGazetteFares: [proofFare],
    );

    await repo.addEstimatedFareBookmark(estimate, null);
    final items = await repo.getBookmarks();

    expect(items, hasLength(1));
    expect(items.first.id, equals(estimate.bookmarkId));
    expect(items.first.type, equals('estimated_fare'));

    final restored = items.first.entity as EstimatedFareResult;
    expect(restored.origin.id, equals('s-2'));
    expect(restored.origin.isOfficial, isFalse);
    expect(restored.destination.id, equals('s-3'));
    expect(restored.estimatedFare, equals(30));
    expect(restored.matchedRouteCode, equals('A-266'));
    expect(restored.segmentStops, hasLength(2));
    expect(restored.routeGeometry?.points, hasLength(2));
    expect(restored.bracketingOuterFare?.fareAmount, equals(44));
    expect(restored.nearbyGazetteFares, hasLength(1));
  });
}
