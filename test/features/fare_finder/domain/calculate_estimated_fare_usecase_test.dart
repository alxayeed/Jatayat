import 'package:flutter_test/flutter_test.dart';
import 'package:jatayat/core/geo/geo_point.dart';
import 'package:jatayat/core/routing/route_geometry.dart';
import 'package:jatayat/features/fare_finder/data/data_sources/spatial_fare_local_data_source.dart';
import 'package:jatayat/features/fare_finder/domain/entities/fair_result_entity/fare_result_entity.dart';
import 'package:jatayat/features/fare_finder/domain/entities/stop_entity/stop_entity.dart';
import 'package:jatayat/features/fare_finder/domain/entities/stop_entity/stop_location.dart';
import 'package:jatayat/features/fare_finder/domain/usecases/calculate_estimated_fare_usecase.dart';

void main() {
  const useCase = CalculateEstimatedFareUseCase();

  const farmgate = StopEntity(
    id: 's1',
    nameBn: 'ফার্মগেট',
    nameEn: 'Farmgate',
    lat: 23.7574,
    lng: 90.3899,
    coordConfidence: 'verified',
    aliasesBn: ['খামারবাড়ি'],
    searchTerms: 'khamarbari tejgaon',
  );
  const houseBuilding = StopEntity(
    id: 's2',
    nameBn: 'উত্তরা হাউজ বিল্ডিং',
    nameEn: 'Uttara House Building',
    lat: 23.8759,
    lng: 90.3795,
    coordConfidence: 'auto_matched',
  );
  const missingCoords = StopEntity(id: 's3', nameBn: 'অজানা স্টপ');

  group('CalculateEstimatedFareUseCase', () {
    test('enforces minimum fare for short distances', () {
      final result = useCase(
        origin: farmgate,
        destination: houseBuilding,
        distanceKm: 1.5,
        baseRatePerKm: 2.53,
        minimumFare: 10,
        source: RouteSource.onlineOsrm,
      );

      expect(result.rawFare, closeTo(3.795, 0.001));
      expect(result.estimatedFare, equals(10));
      expect(result.minEstimate, equals(10));
      expect(result.maxEstimate, equals(10));
      expect(result.isOfflineEstimate, isFalse);
    });

    test('computes rounded fare for online road distance using April 2026 rate', () {
      final result = useCase(
        origin: farmgate,
        destination: houseBuilding,
        distanceKm: 13.8,
        baseRatePerKm: 2.53,
        minimumFare: 10,
        source: RouteSource.onlineOsrm,
      );

      expect(result.rawFare, closeTo(34.914, 0.001));
      expect(result.estimatedFare, equals(35));
      expect(result.minEstimate, equals(35));
      expect(result.maxEstimate, equals(35));
    });

    test('surfaces honest uncertainty range when using offline Haversine fallback', () {
      final result = useCase(
        origin: farmgate,
        destination: houseBuilding,
        distanceKm: 13.8,
        baseRatePerKm: 2.53,
        minimumFare: 10,
        source: RouteSource.offlineHaversine,
      );

      expect(result.isOfflineEstimate, isTrue);
      expect(result.minEstimate, lessThan(result.estimatedFare));
      expect(result.maxEstimate, greaterThan(result.estimatedFare));
      expect(result.minEstimate, greaterThanOrEqualTo(10));
    });

    test('clamps negative or NaN distance safely to minimum fare', () {
      final neg = useCase(
        origin: farmgate,
        destination: houseBuilding,
        distanceKm: -5.0,
        baseRatePerKm: 2.53,
        minimumFare: 10,
        source: RouteSource.onlineOsrm,
      );
      expect(neg.distanceKm, equals(0.0));
      expect(neg.estimatedFare, equals(10));
    });

    test('clamps route-bracketed estimate between inner and outer official fares', () {
      const inner = FareResultEntity(
        fareId: 'f-in',
        fromStopId: 'c',
        originNameBn: 'জয়দেবপুর চৌঃ',
        originNameEn: 'Joydevpur Chowrasta',
        toStopId: 'k',
        destinationNameBn: 'কোণাবাড়ী',
        destinationNameEn: 'Konabari',
        routeId: 'r1',
        routeCode: 'A-266',
        routeNameBn: 'জগন্নাথ বিশ্ববিদ্যালয় - চন্দ্রা',
        fareAmount: 17,
        travelDistanceKm: 7.0,
        routeTotalDistance: 55.3,
        baseRate: 2.45,
        minFare: 10,
        pdfPage: null,
        pdfUrl: null,
        btrcUrl: null,
      );
      const outer = FareResultEntity(
        fareId: 'f-out',
        fromStopId: 't',
        originNameBn: 'টঙ্গী',
        originNameEn: 'Tongi',
        toStopId: 'k',
        destinationNameBn: 'কোণাবাড়ী',
        destinationNameEn: 'Konabari',
        routeId: 'r1',
        routeCode: 'A-266',
        routeNameBn: 'জগন্নাথ বিশ্ববিদ্যালয় - চন্দ্রা',
        fareAmount: 44,
        travelDistanceKm: 18.0,
        routeTotalDistance: 55.3,
        baseRate: 2.45,
        minFare: 10,
        pdfPage: null,
        pdfUrl: null,
        btrcUrl: null,
      );

      final mid = useCase(
        origin: farmgate,
        destination: houseBuilding,
        distanceKm: 9.5,
        baseRatePerKm: 2.45,
        minimumFare: 10,
        source: RouteSource.gazetteCumulative,
        matchedRouteCode: 'A-266',
        bracketingInnerFare: inner,
        bracketingOuterFare: outer,
      );
      expect(mid.hasRouteContext, isTrue);
      expect(mid.estimatedFare, equals(23));

      // Even if a slightly inflated rate rounds above outer, never exceed outer BRTA fare.
      final capped = useCase(
        origin: farmgate,
        destination: houseBuilding,
        distanceKm: 17.9,
        baseRatePerKm: 2.60,
        minimumFare: 10,
        source: RouteSource.gazetteCumulative,
        bracketingInnerFare: inner,
        bracketingOuterFare: outer,
      );
      expect(capped.estimatedFare, equals(44));

      // Never drop below shorter official inner trip either.
      final floored = useCase(
        origin: farmgate,
        destination: houseBuilding,
        distanceKm: 6.0,
        baseRatePerKm: 2.45,
        minimumFare: 10,
        source: RouteSource.gazetteCumulative,
        bracketingInnerFare: inner,
        bracketingOuterFare: outer,
      );
      expect(floored.estimatedFare, equals(17));
    });
  });

  group('StopLocationX & rankStopsByDistance', () {
    test('matches English, Bangla, aliases_bn, and searchTerms', () {
      expect(farmgate.matchesQuery('farm'), isTrue);
      expect(farmgate.matchesQuery('ফার্ম'), isTrue);
      expect(farmgate.matchesQuery('খামারবাড়ি'), isTrue);
      expect(farmgate.matchesQuery('khamarbari'), isTrue);
      expect(farmgate.matchesQuery('motijheel'), isFalse);
    });

    test('ranks stops with valid coordinates and skips stops missing lat/lng', () {
      final ranked = rankStopsByDistance(
        target: const GeoPoint(23.7580, 90.3902),
        candidates: [houseBuilding, missingCoords, farmgate],
      );

      expect(ranked.length, equals(2));
      expect(ranked.first.stop.id, equals('s1'));
      expect(ranked.first.distanceKm, lessThan(0.15));
    });

    test('decodes stops.is_official from SQLite integer values', () {
      final localStop = stopEntityFromSqliteRow({
        'id': 'u1',
        'name_bn': 'মালেকের বাড়ি',
        'name_en': 'Maleker Bari',
        'lat': 23.966191,
        'lng': 90.379957,
        'is_official': 0,
      });
      final officialStop = stopEntityFromSqliteRow({
        'id': 'o1',
        'name_bn': 'টঙ্গী',
        'name_en': 'Tongi',
        'is_official': 1,
      });
      final defaultStop = stopEntityFromSqliteRow({
        'id': 'd1',
        'name_bn': 'পল্টন',
      });

      expect(localStop.isOfficial, isFalse);
      expect(officialStop.isOfficial, isTrue);
      expect(defaultStop.isOfficial, isTrue);
    });
  });
}
