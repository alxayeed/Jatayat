/// Sync watermark for the set of currently active revisions.
///
/// More than one revision can be active at once (e.g. Dhaka on one revision,
/// CTG on another), so the watermark is built from all of them: the sorted ids
/// detect a revision being activated/deactivated, and the newest
/// `data_updated_at` detects a data edit in any of them.
class RevisionWatermark {
  final String revisionKey;
  final String dataUpdatedAt;

  const RevisionWatermark._(this.revisionKey, this.dataUpdatedAt);

  factory RevisionWatermark.from(List<dynamic> activeRevisions) {
    if (activeRevisions.isEmpty) {
      throw ArgumentError('At least one active revision is required');
    }

    final ids = activeRevisions.map((r) => r['id'] as String).toList()..sort();

    final newest = activeRevisions
        .map((r) => r['data_updated_at'] as String)
        .reduce((a, b) => DateTime.parse(a).isAfter(DateTime.parse(b)) ? a : b);

    return RevisionWatermark._(ids.join(','), newest);
  }
}
