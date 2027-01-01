import 'package:flutter_test/flutter_test.dart';
import 'package:jatayat/features/fare_finder/domain/entities/stop_entity/stop_entity.dart';
import 'package:jatayat/features/fare_finder/domain/entities/stop_entity/stop_location.dart';

void main() {
  const mirpur10 = StopEntity(
    id: '1',
    nameBn: 'মিরপুর-১০',
    nameEn: 'Mirpur-10',
    lat: 23.8069,
    lng: 90.3687,
    searchTerms: 'mirpur 10, mirpur10, mirpur-10',
  );
  const banglaMotor = StopEntity(
    id: '2',
    nameBn: 'বাংলা মোটর',
    nameEn: 'Bangla Motor',
    lat: 23.7458,
    lng: 90.3941,
    searchTerms: 'banglamotor, bangla motor',
  );
  const mirpur10Local = StopEntity(
    id: '3',
    nameBn: 'মিরপুর-১০ গোলচত্বর',
    nameEn: 'Mirpur-10 Circle',
    lat: 23.8070,
    lng: 90.3690,
    isOfficial: false,
  );
  const mirpur10AliasOnly = StopEntity(
    id: '4',
    nameBn: 'কাজীপাড়া',
    nameEn: 'Kazipara',
    lat: 23.7975,
    lng: 90.3735,
    searchTerms: 'near mirpur 10',
  );
  const nullIslandStop = StopEntity(
    id: '5',
    nameBn: 'জিইসি মোড়',
    nameEn: 'GEC More',
    lat: 0.0,
    lng: 0.0,
  );
  const unmappedStop = StopEntity(
    id: '6',
    nameBn: 'মিরপুর-১০ (অম্যাপড)',
    nameEn: 'Mirpur-10',
    isOfficial: true,
  );

  group('normalizeStopSearchText', () {
    test('lowercases and removes spaces, hyphens, and punctuation', () {
      expect(normalizeStopSearchText('Mirpur-10'), 'mirpur10');
      expect(normalizeStopSearchText('  Mirpur 10 '), 'mirpur10');
      expect(normalizeStopSearchText('Bangla_Motor (West).'), 'banglamotorwest');
    });
  });

  group('StopLocationX', () {
    test('treats Null Island (0, 0) as unmapped coordinates', () {
      expect(nullIslandStop.hasCoordinates, isFalse);
      expect(nullIslandStop.geoPoint, isNull);
      expect(mirpur10.hasCoordinates, isTrue);
      expect(unmappedStop.hasCoordinates, isFalse);
    });

    test('matches queries ignoring spaces and hyphens', () {
      expect(mirpur10.matchesQuery('mirpur 10'), isTrue);
      expect(mirpur10.matchesQuery('mirpur10'), isTrue);
      expect(mirpur10.matchesQuery('MIRPUR-10'), isTrue);
      expect(banglaMotor.matchesQuery('banglamotor'), isTrue);
      expect(banglaMotor.matchesQuery('Bangla Motor'), isTrue);
      expect(banglaMotor.matchesQuery('Uttara'), isFalse);
    });
  });

  group('rankStopsForQuery', () {
    test('prioritizes exact > prefix > alias, official > local, mapped > unmapped', () {
      final results = rankStopsForQuery(
        [
          mirpur10AliasOnly,
          mirpur10Local,
          unmappedStop,
          banglaMotor,
          mirpur10,
        ],
        'mirpur 10',
      );

      expect(
        results.map((s) => s.id).toList(),
        ['1', '6', '3', '4'],
      );
    });

    test('returns candidates unchanged when query is empty', () {
      final list = [banglaMotor, mirpur10];
      expect(rankStopsForQuery(list, '   '), list);
    });
  });
}
