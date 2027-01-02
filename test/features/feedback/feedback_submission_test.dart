import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:jatayat/core/geo/geo_point.dart';
import 'package:jatayat/features/feedback/data/datasources/feedback_local_data_source.dart';
import 'package:jatayat/features/feedback/data/datasources/feedback_remote_data_source.dart';
import 'package:jatayat/features/feedback/data/repositories/feedback_repository_impl.dart';
import 'package:jatayat/features/feedback/domain/entities/feedback_submission.dart';
import 'package:jatayat/features/feedback/presentation/providers/feedback_providers.dart';

class _FakeLocal implements FeedbackLocalDataSource {
  final List<QueuedFeedbackRecord> queue = [];
  int removeCount = 0;
  int retryBumpCount = 0;
  Uint8List? fakeBytes;

  @override
  Future<void> enqueue(FeedbackSubmission submission) async {
    queue.add(
      QueuedFeedbackRecord(
        id: submission.id,
        payload: submission.toDatabaseRow(screenshotPath: null),
        contactEmail: submission.contactEmail,
        screenshotFilePath:
            submission.screenshotBytes != null ? '/tmp/${submission.id}.jpg' : null,
        retryCount: 0,
        createdAt: 1,
      ),
    );
  }

  @override
  Future<String?> getCurrentRevisionWatermark() async => '2027-01-01T00:00:00Z';

  @override
  Future<String> getOrCreateDeviceHash() async => 'device-hash-12345';

  @override
  Future<List<QueuedFeedbackRecord>> getPending({int maxRetries = 10}) async =>
      List.of(queue);

  @override
  Future<void> incrementRetry(String id, int currentRetryCount) async {
    retryBumpCount++;
    final idx = queue.indexWhere((e) => e.id == id);
    if (idx >= 0) {
      final old = queue[idx];
      queue[idx] = QueuedFeedbackRecord(
        id: old.id,
        payload: old.payload,
        contactEmail: old.contactEmail,
        screenshotFilePath: old.screenshotFilePath,
        retryCount: currentRetryCount + 1,
        createdAt: old.createdAt,
      );
    }
  }

  @override
  Future<int> pendingCount() async => queue.length;

  @override
  Future<Uint8List?> readScreenshot(String? filePath) async => fakeBytes;

  @override
  Future<void> remove(String id, {String? screenshotFilePath}) async {
    removeCount++;
    queue.removeWhere((e) => e.id == id);
  }
}

class _FakeRemote implements FeedbackRemoteDataSource {
  bool failInsert = false;
  bool returnNullScreenshot = false;
  final List<Map<String, dynamic>> insertedRows = [];
  final List<({String id, String email})> insertedContacts = [];
  final List<String> uploadedPaths = [];

  @override
  Future<void> insertContact({
    required String feedbackId,
    required String email,
  }) async {
    insertedContacts.add((id: feedbackId, email: email));
  }

  @override
  Future<void> insertFeedback(Map<String, dynamic> row) async {
    if (failInsert) throw Exception('network offline');
    insertedRows.add(row);
  }

  @override
  Future<String?> uploadScreenshot({
    required String objectPath,
    required Uint8List bytes,
  }) async {
    if (returnNullScreenshot) return null;
    uploadedPaths.add(objectPath);
    return objectPath;
  }
}

void main() {
  test('generateFeedbackUuid produces valid UUID v4 strings', () {
    final a = generateFeedbackUuid();
    final b = generateFeedbackUuid();
    final uuidRe = RegExp(
      r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
    );
    expect(uuidRe.hasMatch(a), isTrue);
    expect(uuidRe.hasMatch(b), isTrue);
    expect(a, isNot(equals(b)));
  });

  test('validates Bangladesh bounds and optional emails', () {
    expect(isInsideBangladesh(23.8157, 90.3661), isTrue);
    expect(isInsideBangladesh(22.3569, 91.7832), isTrue);
    expect(isInsideBangladesh(0.0, 0.0), isFalse);
    expect(isInsideBangladesh(51.5, -0.12), isFalse);

    expect(isValidFeedbackEmail('commuter@example.com'), isTrue);
    expect(isValidFeedbackEmail('not-an-email'), isFalse);
    expect(isValidFeedbackEmail(''), isFalse);
  });

  test('buildDrawnPathGeoJson emits valid MultiLineString and drops invalid points', () {
    final geo = buildDrawnPathGeoJson([
      const [
        GeoPoint(23.8157, 90.3661),
        GeoPoint(23.8191, 90.3652),
        GeoPoint(0.0, 0.0),
      ],
      const [GeoPoint(23.8200, 90.3700)], // single point ignored
    ]);

    expect(geo, isNotNull);
    expect(geo!['type'], 'MultiLineString');
    final coords = geo['coordinates'] as List;
    expect(coords.length, 1);
    expect((coords.first as List).first, [90.3661, 23.8157]);
  });

  test('toDatabaseRow always forces open status and strips out-of-bounds coords', () {
    final sub = FeedbackSubmission(
      id: '11111111-1111-4111-8111-111111111111',
      type: FeedbackType.wrongStopLocation,
      sourceScreen: 'route_map',
      region: 'dhaka',
      deviceHash: 'device-123456',
      currentLat: 0.0,
      currentLng: 0.0,
      suggestedLat: 23.8191,
      suggestedLng: 90.3652,
      note: '   Slightly north of junction   ',
    );

    final row = sub.toDatabaseRow(screenshotPath: 'dhaka/x.jpg');
    expect(row['status'], 'open');
    expect(row['current_lat'], isNull);
    expect(row['current_lng'], isNull);
    expect(row['suggested_lat'], 23.8191);
    expect(row['suggested_lng'], 90.3652);
    expect(row['note'], 'Slightly north of junction');
    expect(row['screenshot_path'], 'dhaka/x.jpg');
  });

  test('submits screenshot, feedback row, and contact online cleanly', () async {
    final local = _FakeLocal();
    final remote = _FakeRemote();
    final repo = FeedbackRepositoryImpl(local: local, remote: remote);

    final sub = FeedbackSubmission(
      id: '22222222-2222-4222-8222-222222222222',
      type: FeedbackType.wrongRoutePath,
      sourceScreen: 'route_map',
      region: 'dhaka',
      deviceHash: 'device-123456',
      screenshotBytes: Uint8List.fromList([1, 2, 3]),
      contactEmail: 'helper@example.com',
      note: 'U-turn at 11.5',
    );

    final status = await repo.submitFeedback(sub);
    expect(status, FeedbackSubmitStatus.sent);
    expect(remote.uploadedPaths, ['dhaka/22222222-2222-4222-8222-222222222222.jpg']);
    expect(remote.insertedRows.length, 1);
    expect(remote.insertedContacts.single.email, 'helper@example.com');
    expect(local.queue, isEmpty);
  });

  test('queues offline on failure and flushes cleanly when back online', () async {
    final local = _FakeLocal();
    final remote = _FakeRemote()..failInsert = true;
    final repo = FeedbackRepositoryImpl(local: local, remote: remote);

    final sub = FeedbackSubmission(
      id: '33333333-3333-4333-8333-333333333333',
      type: FeedbackType.missingStop,
      sourceScreen: 'route_details',
      region: 'dhaka',
      deviceHash: 'device-123456',
      suggestedNameEn: 'Kalshi Mor',
      suggestedLat: 23.8232,
      suggestedLng: 90.3784,
      contactEmail: 'offline@example.com',
    );

    final status = await repo.submitFeedback(sub);
    expect(status, FeedbackSubmitStatus.queuedOffline);
    expect(local.queue.length, 1);

    remote.failInsert = false;
    final flushed = await repo.flushPendingQueue();
    expect(flushed, 1);
    expect(local.queue, isEmpty);
    expect(local.removeCount, 1);
    expect(remote.insertedRows.length, 1);
    expect(remote.insertedContacts.single.email, 'offline@example.com');
  });

  test('FeedbackContextRegistry.update preserves stack ordering', () {
    final registry = FeedbackContextRegistry();
    final underlyingToken = Object();
    final topToken = Object();

    registry.register(
      underlyingToken,
      () => const FeedbackContext(
        sourceScreen: 'estimated_fare_details',
        region: 'dhaka',
      ),
    );
    registry.register(
      topToken,
      () => const FeedbackContext(
        sourceScreen: 'route_map',
        region: 'dhaka',
      ),
    );

    expect(registry.resolveCurrent()?.sourceScreen, 'route_map');

    // Simulating didUpdateWidget on the background screen must NOT steal top.
    registry.update(
      underlyingToken,
      () => const FeedbackContext(
        sourceScreen: 'estimated_fare_details',
        routeCode: 'A-271',
        region: 'dhaka',
      ),
    );
    expect(registry.resolveCurrent()?.sourceScreen, 'route_map');

    // Once the top route is popped, the updated underlying entry is used.
    registry.unregister(topToken);
    expect(registry.resolveCurrent()?.sourceScreen, 'estimated_fare_details');
    expect(registry.resolveCurrent()?.routeCode, 'A-271');

    // Updating an unknown token appends it cleanly.
    final fallbackToken = Object();
    registry.update(
      fallbackToken,
      () => const FeedbackContext(
        sourceScreen: 'fare_details',
        region: 'dhaka',
      ),
    );
    expect(registry.resolveCurrent()?.sourceScreen, 'fare_details');
  });

  test('flushPendingQueue retries when screenshot upload returns null then delivers', () async {
    final local = _FakeLocal()..fakeBytes = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xD9]);
    final remote = _FakeRemote()..returnNullScreenshot = true;
    final repo = FeedbackRepositoryImpl(local: local, remote: remote);

    final sub = FeedbackSubmission(
      id: '44444444-4444-4444-8444-444444444444',
      type: FeedbackType.other,
      sourceScreen: 'fare_search',
      region: 'dhaka',
      deviceHash: 'device-123456',
      screenshotBytes: Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xD9]),
      note: 'Marked screen while Storage was restarting',
    );
    await local.enqueue(sub);

    // First two flush attempts preserve the queued screenshot for retry.
    expect(await repo.flushPendingQueue(), 0);
    expect(local.queue.length, 1);
    expect(local.retryBumpCount, 1);
    expect(remote.insertedRows, isEmpty);

    expect(await repo.flushPendingQueue(), 0);
    expect(local.queue.length, 1);
    expect(local.retryBumpCount, 2);
    expect(remote.insertedRows, isEmpty);

    // Once Storage recovers before fallback, the screenshot uploads cleanly.
    remote.returnNullScreenshot = false;
    expect(await repo.flushPendingQueue(), 1);
    expect(local.queue, isEmpty);
    expect(
      remote.insertedRows.single['screenshot_path'],
      'dhaka/44444444-4444-4444-8444-444444444444.jpg',
    );
  });

  test('flushPendingQueue falls back to metadata-only after max screenshot retries', () async {
    final local = _FakeLocal()..fakeBytes = Uint8List.fromList([1, 2, 3]);
    final remote = _FakeRemote()..returnNullScreenshot = true;
    final repo = FeedbackRepositoryImpl(local: local, remote: remote);

    final sub = FeedbackSubmission(
      id: '55555555-5555-4555-8555-555555555555',
      type: FeedbackType.other,
      sourceScreen: 'fare_search',
      region: 'dhaka',
      deviceHash: 'device-123456',
      screenshotBytes: Uint8List.fromList([1, 2, 3]),
      note: 'DB-only local environment',
    );
    await local.enqueue(sub);

    expect(await repo.flushPendingQueue(), 0);
    expect(await repo.flushPendingQueue(), 0);
    expect(await repo.flushPendingQueue(), 1);
    expect(local.queue, isEmpty);
    expect(remote.insertedRows.single['screenshot_path'], isNull);
  });
}
