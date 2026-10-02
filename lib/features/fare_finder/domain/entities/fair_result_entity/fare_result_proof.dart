import 'fare_result_entity.dart';

/// Which official references a fare result can offer. Routes that are not in
/// the current gazette have no document, so none of these are available.
extension FareResultProof on FareResultEntity {
  bool get hasProof => pdfUrl != null && pdfUrl!.isNotEmpty;

  bool get hasBrtaLink => btrcUrl != null && btrcUrl!.isNotEmpty;

  bool get hasPageReference => pdfPage != null;

  bool get hasAnyReference => hasProof || hasBrtaLink;
}
