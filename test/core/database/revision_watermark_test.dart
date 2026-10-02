import 'package:flutter_test/flutter_test.dart';
import 'package:jatayat/core/database/revision_watermark.dart';

void main() {
  group('RevisionWatermark.from', () {
    test('single active revision keeps its id and timestamp', () {
      final w = RevisionWatermark.from([
        {'id': 'rev-a', 'data_updated_at': '2026-05-28T02:43:59.854762+00:00'},
      ]);

      expect(w.revisionKey, 'rev-a');
      expect(w.dataUpdatedAt, '2026-05-28T02:43:59.854762+00:00');
    });

    test(
      'several active revisions: ids sorted and joined, newest timestamp wins',
      () {
        final w = RevisionWatermark.from([
          {'id': 'rev-b', 'data_updated_at': '2026-10-01T15:07:41.54232+00:00'},
          {
            'id': 'rev-a',
            'data_updated_at': '2026-05-28T02:43:59.854762+00:00',
          },
        ]);

        expect(w.revisionKey, 'rev-a,rev-b');
        expect(w.dataUpdatedAt, '2026-10-01T15:07:41.54232+00:00');
      },
    );

    test('result does not depend on the order the rows arrive in', () {
      final rows = [
        {'id': 'rev-a', 'data_updated_at': '2026-05-28T02:43:59+00:00'},
        {'id': 'rev-b', 'data_updated_at': '2026-10-01T15:07:41+00:00'},
      ];

      final forward = RevisionWatermark.from(rows);
      final backward = RevisionWatermark.from(rows.reversed.toList());

      expect(forward.revisionKey, backward.revisionKey);
      expect(forward.dataUpdatedAt, backward.dataUpdatedAt);
    });

    test('changes when the set of active revisions changes', () {
      final before = RevisionWatermark.from([
        {'id': 'rev-a', 'data_updated_at': '2026-05-28T02:43:59+00:00'},
      ]);
      final after = RevisionWatermark.from([
        {'id': 'rev-a', 'data_updated_at': '2026-05-28T02:43:59+00:00'},
        {'id': 'rev-b', 'data_updated_at': '2026-05-28T02:43:59+00:00'},
      ]);

      expect(after.revisionKey, isNot(before.revisionKey));
    });

    test('changes when any active revision data is updated', () {
      final before = RevisionWatermark.from([
        {'id': 'rev-a', 'data_updated_at': '2026-05-28T02:43:59+00:00'},
        {'id': 'rev-b', 'data_updated_at': '2026-10-01T15:07:41+00:00'},
      ]);
      final after = RevisionWatermark.from([
        {'id': 'rev-a', 'data_updated_at': '2026-11-01T00:00:00+00:00'},
        {'id': 'rev-b', 'data_updated_at': '2026-10-01T15:07:41+00:00'},
      ]);

      expect(after.dataUpdatedAt, isNot(before.dataUpdatedAt));
    });

    test('empty input is rejected', () {
      expect(() => RevisionWatermark.from([]), throwsArgumentError);
    });
  });
}
