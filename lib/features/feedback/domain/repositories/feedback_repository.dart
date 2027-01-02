import '../entities/feedback_submission.dart';

abstract class FeedbackRepository {
  /// Submits [submission] immediately when online, or persists it in the local
  /// SQLite offline queue (`pending_feedback`) to retry later.
  Future<FeedbackSubmitStatus> submitFeedback(FeedbackSubmission submission);

  /// Retries all queued feedback reports and returns how many succeeded.
  Future<int> flushPendingQueue();

  /// Returns the number of reports waiting in the local offline queue.
  Future<int> pendingCount();

  /// Returns a stable anonymous install identifier for clustering/rate limiting.
  Future<String> getOrCreateDeviceHash();

  /// Returns the currently synced revision watermark, if available.
  Future<String?> getCurrentRevisionWatermark();
}
