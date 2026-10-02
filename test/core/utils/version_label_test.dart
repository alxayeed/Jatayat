import 'package:flutter_test/flutter_test.dart';
import 'package:jatayat/core/utils/version_label.dart';

void main() {
  group('versionLabel', () {
    test('no patch installed shows only version and build', () {
      expect(
        versionLabel(version: '1.1.0', build: '21', patchWord: 'Patch'),
        '1.1.0+21',
      );
    });

    test('an installed patch is appended with the localized word', () {
      expect(
        versionLabel(
          version: '1.1.0',
          build: '21',
          patch: 1,
          patchWord: 'Patch',
        ),
        '1.1.0+21 · Patch 1',
      );
      expect(
        versionLabel(
          version: '1.1.0',
          build: '21',
          patch: 12,
          patchWord: 'প্যাচ',
        ),
        '1.1.0+21 · প্যাচ 12',
      );
    });

    test('patch 0 is not a real patch and is not shown', () {
      expect(
        versionLabel(
          version: '1.1.0',
          build: '21',
          patch: 0,
          patchWord: 'Patch',
        ),
        '1.1.0+21',
      );
    });
  });
}
