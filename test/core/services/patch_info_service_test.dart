import 'package:flutter_test/flutter_test.dart';
import 'package:jatayat/core/services/patch_info_service.dart';

void main() {
  group('ShorebirdPatchInfoReader', () {
    test(
      'returns null when the app is not running on a Shorebird build',
      () async {
        // Unit tests (and debug builds) have no Shorebird updater available.
        final reader = ShorebirdPatchInfoReader();

        expect(await reader.currentPatchNumber(), isNull);
      },
    );
  });
}
