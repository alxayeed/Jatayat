import 'package:flutter_test/flutter_test.dart';
import 'package:jatayat/core/providers/settings_provider.dart';
import 'package:jatayat/features/fare_finder/domain/entities/stop_entity/stop_entity.dart';
import 'package:jatayat/features/route_explorer/data/models/bus_route_model/bus_route_model.dart';
import 'package:jatayat/features/route_explorer/domain/entities/bus_route/bus_route.dart';

void main() {
  group('BusRoute dynamic stop counts & official/unofficial semantics', () {
    test('BusRouteModel maps official_stop_count and unofficial_stop_count', () {
      final model = BusRouteModel.fromJson({
        'id': 'r1',
        'route_code': 'A-221',
        'name_bn': 'ফুলবাড়িয়া থেকে কালিয়াকৈর',
        'name_en': 'Fulbaria to Kaliakoir',
        'total_distance_km': 57.8,
        'total_stops': 57,
        'official_stop_count': 26,
        'unofficial_stop_count': 31,
        'region': 'DHAKA METRO',
      });

      final entity = model.toEntity();
      expect(entity.totalStops, 57);
      expect(entity.officialStopCount, 26);
      expect(entity.unofficialStopCount, 31);
      expect(entity.stopCountFor(showUnofficial: true), 57);
      expect(entity.stopCountFor(showUnofficial: false), 26);
    });

    test('BusRoute.stopCountFor falls back to totalStops when officialStopCount is null', () {
      const route = BusRoute(
        id: 'r2',
        routeCode: 'Route 01',
        nameBn: 'রুট ০১',
        totalDistanceKm: 10.0,
        totalStops: 17,
        region: 'CTG METRO',
      );

      expect(route.stopCountFor(showUnofficial: true), 17);
      expect(route.stopCountFor(showUnofficial: false), 17);
    });

    test('RouteStop preserves independent isOfficial and hasOfficialFare flags (Case A)', () {
      final model = RouteStopModel.fromJson({
        'stop_id': 's-rajlakshmi',
        'name_bn': 'রাজলক্ষ্মী',
        'name_en': 'Rajlakshmi',
        'sequence_order': 24,
        'cumulative_distance_km': 19.2,
        'is_official': true,
        'has_official_fare': false,
      });

      final stop = model.toEntity();
      expect(stop.isOfficial, isTrue);
      expect(stop.hasOfficialFare, isFalse);
    });

    test('SettingsState defaults showUnofficialStops to true and copies cleanly', () {
      const defaults = SettingsState();
      expect(defaults.showUnofficialStops, isTrue);

      final hidden = defaults.copyWith(showUnofficialStops: false);
      expect(hidden.showUnofficialStops, isFalse);
      expect(hidden.copyWith(showUnofficialStops: true).showUnofficialStops, isTrue);
    });

    test('filterVisibleStops hides unofficial stops only when showUnofficial is false', () {
      const official = StopEntity(id: '1', nameBn: 'ফার্মগেট', nameEn: 'Farmgate', isOfficial: true);
      const unofficial = StopEntity(id: '2', nameBn: 'বিলামালিয়া', nameEn: 'Bilamalia', isOfficial: false);

      expect(
        filterVisibleStops([official, unofficial], showUnofficial: true),
        [official, unofficial],
      );
      expect(
        filterVisibleStops([official, unofficial], showUnofficial: false),
        [official],
      );
    });

    test('filterVisibleRouteStops hides only isOfficial == false stops (keeps official Est. stops)', () {
      const officialInPdf = RouteStop(
        stopId: '1',
        nameBn: 'ফার্মগেট',
        sequenceOrder: 1,
        cumulativeDistanceKm: 0,
        isOfficial: true,
        hasOfficialFare: true,
      );
      const officialMissingInPdf = RouteStop(
        stopId: '2',
        nameBn: 'রাজলক্ষ্মী',
        sequenceOrder: 2,
        cumulativeDistanceKm: 10,
        isOfficial: true,
        hasOfficialFare: false,
      );
      const unofficial = RouteStop(
        stopId: '3',
        nameBn: 'বিলামালিয়া',
        sequenceOrder: 3,
        cumulativeDistanceKm: 15,
        isOfficial: false,
        hasOfficialFare: false,
      );

      expect(
        filterVisibleRouteStops(
          [officialInPdf, officialMissingInPdf, unofficial],
          showUnofficial: false,
        ),
        [officialInPdf, officialMissingInPdf],
      );
      expect(
        filterVisibleRouteStops(
          [officialInPdf, officialMissingInPdf, unofficial],
          showUnofficial: true,
        ),
        [officialInPdf, officialMissingInPdf, unofficial],
      );
    });
  });
}
