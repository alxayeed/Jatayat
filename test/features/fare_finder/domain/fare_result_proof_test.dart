import 'package:flutter_test/flutter_test.dart';
import 'package:jatayat/features/fare_finder/domain/entities/fair_result_entity/fare_result_entity.dart';
import 'package:jatayat/features/fare_finder/domain/entities/fair_result_entity/fare_result_proof.dart';

FareResultEntity _fare({int? pdfPage, String? pdfUrl, String? btrcUrl}) {
  return FareResultEntity(
    fareId: 'f1',
    fareAmount: 54,
    travelDistanceKm: 20.1,
    fromStopId: 'a',
    toStopId: 'b',
    originNameBn: 'মিরপুর-১০',
    originNameEn: 'Mirpur-10',
    destinationNameBn: 'সাইনবোর্ড',
    destinationNameEn: 'Signboard',
    routeId: 'r1',
    routeCode: 'A-101',
    routeNameBn: 'কালশী হতে কাঁচপুর ব্রীজ (এ-১০১নং)',
    routeTotalDistance: 28.8,
    pdfPage: pdfPage,
    pdfUrl: pdfUrl,
    btrcUrl: btrcUrl,
    baseRate: 2.70,
    minFare: 10,
  );
}

void main() {
  group('FareResultProof', () {
    test('route with a document shows proof, BRTA link and page', () {
      final fare = _fare(
        pdfPage: 1,
        pdfUrl: 'https://x/Dhaka-2026-09.pdf',
        btrcUrl: 'https://brta/gazette.pdf',
      );

      expect(fare.hasProof, isTrue);
      expect(fare.hasBrtaLink, isTrue);
      expect(fare.hasPageReference, isTrue);
      expect(fare.hasAnyReference, isTrue);
    });

    test('route without a document hides proof, BRTA link and page', () {
      final fare = _fare();

      expect(fare.hasProof, isFalse);
      expect(fare.hasBrtaLink, isFalse);
      expect(fare.hasPageReference, isFalse);
      expect(fare.hasAnyReference, isFalse);
    });

    test('empty strings are treated like missing links', () {
      final fare = _fare(pdfPage: 3, pdfUrl: '', btrcUrl: '');

      expect(fare.hasProof, isFalse);
      expect(fare.hasBrtaLink, isFalse);
      expect(fare.hasAnyReference, isFalse);
    });

    test('proof needs a PDF url, not just a page number', () {
      final fare = _fare(
        pdfPage: 7,
        pdfUrl: null,
        btrcUrl: 'https://brta/x.pdf',
      );

      expect(fare.hasProof, isFalse);
      expect(fare.hasBrtaLink, isTrue);
      expect(fare.hasAnyReference, isTrue);
    });
  });
}
