import 'dart:developer' as developer;

import '../../domain/entities/feedback_submission.dart';
import '../../domain/repositories/feedback_repository.dart';
import '../datasources/feedback_local_data_source.dart';
import '../datasources/feedback_remote_data_source.dart';

class FeedbackRepositoryImpl implements FeedbackRepository {
  /// Number of flush attempts that wait for Storage before falling back to
  /// sending structured feedback without its screenshot.
  static const int maxScreenshotRetryAttempts = 2;

  final FeedbackLocalDataSource _local;
  final FeedbackRemoteDataSource _remote;

  FeedbackRepositoryImpl({
    required FeedbackLocalDataSource local,
    required FeedbackRemoteDataSource remote,
  })  : _local = local,
        _remote = remote;

  @override
  Future<String> getOrCreateDeviceHash() => _local.getOrCreateDeviceHash();

  @override
  Future<String?> getCurrentRevisionWatermark() =>
      _local.getCurrentRevisionWatermark();

  @override
  Future<int> pendingCount() => _local.pendingCount();

  @override
  Future<FeedbackSubmitStatus> submitFeedback(
    FeedbackSubmission submission,
  ) async {
    try {
      String? screenshotPath;
      final bytes = submission.screenshotBytes;
      if (bytes != null && bytes.isNotEmpty) {
        screenshotPath = await _remote.uploadScreenshot(
          objectPath: submission.storageObjectPath,
          bytes: bytes,
        );
      }

      await _remote.insertFeedback(
        submission.toDatabaseRow(screenshotPath: screenshotPath),
      );

      final email = submission.contactEmail?.trim();
      if (email != null && isValidFeedbackEmail(email)) {
        await _remote.insertContact(feedbackId: submission.id, email: email);
      }

      return FeedbackSubmitStatus.sent;
    } catch (e, st) {
      developer.log(
        '📥 Feedback queued offline (id=${submission.id}): $e',
        name: 'Feedback',
        error: e,
        stackTrace: st,
      );
      await _local.enqueue(submission);
      return FeedbackSubmitStatus.queuedOffline;
    }
  }

  @override
  Future<int> flushPendingQueue() async {
    final queued = await _local.getPending();
    if (queued.isEmpty) return 0;

    var sent = 0;
    for (final item in queued) {
      try {
        String? screenshotPath;
        final bytes = await _local.readScreenshot(item.screenshotFilePath);
        if (bytes != null && bytes.isNotEmpty) {
          screenshotPath = await _remote.uploadScreenshot(
            objectPath: item.storageObjectPath,
            bytes: bytes,
          );
          if (screenshotPath == null &&
              item.retryCount < maxScreenshotRetryAttempts) {
            developer.log(
              '🖼️ Keeping queued feedback ${item.id} so screenshot can retry '
              '(${item.retryCount + 1}/$maxScreenshotRetryAttempts)',
              name: 'Feedback',
            );
            await _local.incrementRetry(item.id, item.retryCount);
            continue;
          }
        }

        final row = Map<String, dynamic>.from(item.payload);
        row['screenshot_path'] = screenshotPath;
        await _remote.insertFeedback(row);

        final email = item.contactEmail?.trim();
        if (email != null && isValidFeedbackEmail(email)) {
          await _remote.insertContact(feedbackId: item.id, email: email);
        }

        await _local.remove(
          item.id,
          screenshotFilePath: item.screenshotFilePath,
        );
        sent++;
      } catch (e) {
        developer.log(
          '⏳ Retry failed for queued feedback ${item.id}: $e',
          name: 'Feedback',
        );
        await _local.incrementRetry(item.id, item.retryCount);
      }
    }
    return sent;
  }
}
