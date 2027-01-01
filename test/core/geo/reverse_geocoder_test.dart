import 'package:flutter_test/flutter_test.dart';
import 'package:jatayat/core/geo/reverse_geocoder.dart';

void main() {
  group('formatNominatimPlaceName', () {
    test('combines place name and suburb when distinct', () {
      final result = formatNominatimPlaceName({
        'name': 'Farmgate Overbridge',
        'address': {
          'road': 'Kazi Nazrul Islam Avenue',
          'suburb': 'Tejgaon',
          'city': 'Dhaka',
        },
      });
      expect(result, 'Farmgate Overbridge, Tejgaon');
    });

    test('falls back to road and suburb when name is blank', () {
      final result = formatNominatimPlaceName({
        'name': '   ',
        'address': {
          'road': 'Mirpur Road',
          'suburb': 'Dhanmondi',
          'city': 'Dhaka',
        },
      });
      expect(result, 'Mirpur Road, Dhanmondi');
    });

    test('avoids duplicating identical or contained locality labels', () {
      final result = formatNominatimPlaceName({
        'name': 'Farmgate, Tejgaon',
        'address': {
          'suburb': 'Tejgaon',
        },
      });
      expect(result, 'Farmgate, Tejgaon');
    });

    test('uses first two segments of display_name when address is missing', () {
      final result = formatNominatimPlaceName({
        'display_name': 'Kawran Bazar, Tejgaon, Dhaka, Bangladesh',
      });
      expect(result, 'Kawran Bazar, Tejgaon');
    });

    test('returns null for empty payload', () {
      expect(formatNominatimPlaceName({}), isNull);
    });
  });
}
