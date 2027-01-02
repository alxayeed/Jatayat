import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../../../../core/database/local_database.dart';
import '../../domain/entities/feedback_submission.dart';

class QueuedFeedbackRecord {
  final String id;
  final Map<String, dynamic> payload;
  final String? contactEmail;
  final String? screenshotFilePath;
  final int retryCount;
  final int createdAt;

  const QueuedFeedbackRecord({
    required this.id,
    required this.payload,
    this.contactEmail,
    this.screenshotFilePath,
    required this.retryCount,
    required this.createdAt,
  });

  String get storageObjectPath {
    final region = (payload['region'] as String?) ?? 'unknown';
    final safeRegion = region.toLowerCase().replaceAll(RegExp(r'[^a-z0-9_-]'), '');
    final folder = safeRegion.isEmpty ? 'unknown' : safeRegion;
    return '$folder/$id.jpg';
  }
}

class FeedbackLocalDataSource {
  static const String _deviceHashKey = 'feedback_device_hash';
  static const String _watermarkKey = 'local_last_data_updated_at';
  final LocalDatabase _localDB;

  FeedbackLocalDataSource({required LocalDatabase localDB}) : _localDB = localDB;

  Future<String> getOrCreateDeviceHash() async {
    final existing = await _localDB.getSetting(_deviceHashKey);
    if (existing != null && existing.trim().length >= 8) {
      return existing.trim();
    }
    final generated = generateFeedbackUuid();
    await _localDB.setSetting(_deviceHashKey, generated);
    return generated;
  }

  Future<String?> getCurrentRevisionWatermark() {
    return _localDB.getSetting(_watermarkKey);
  }

  Future<void> enqueue(FeedbackSubmission submission) async {
    String? screenshotPath;
    if (submission.screenshotBytes != null && submission.screenshotBytes!.isNotEmpty) {
      screenshotPath = await _persistScreenshot(
        submission.id,
        submission.screenshotBytes!,
      );
    }

    final db = await _localDB.database;
    await db.insert(
      'pending_feedback',
      {
        'id': submission.id,
        'payload_json': jsonEncode(submission.toDatabaseRow(screenshotPath: null)),
        'contact_email': _cleanEmail(submission.contactEmail),
        'screenshot_file_path': screenshotPath,
        'retry_count': 0,
        'created_at': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<QueuedFeedbackRecord>> getPending({int maxRetries = 10}) async {
    final db = await _localDB.database;
    final rows = await db.query(
      'pending_feedback',
      where: 'retry_count < ?',
      whereArgs: [maxRetries],
      orderBy: 'created_at ASC',
    );
    return rows.map((row) {
      return QueuedFeedbackRecord(
        id: row['id'] as String,
        payload: jsonDecode(row['payload_json'] as String) as Map<String, dynamic>,
        contactEmail: row['contact_email'] as String?,
        screenshotFilePath: row['screenshot_file_path'] as String?,
        retryCount: (row['retry_count'] as int?) ?? 0,
        createdAt: (row['created_at'] as int?) ?? 0,
      );
    }).toList(growable: false);
  }

  Future<int> pendingCount() async {
    final db = await _localDB.database;
    final result = await db.rawQuery('SELECT COUNT(*) AS cnt FROM pending_feedback');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<void> remove(String id, {String? screenshotFilePath}) async {
    final db = await _localDB.database;
    await db.delete('pending_feedback', where: 'id = ?', whereArgs: [id]);
    if (screenshotFilePath != null && screenshotFilePath.isNotEmpty) {
      try {
        final file = File(screenshotFilePath);
        if (await file.exists()) await file.delete();
      } catch (_) {
        // Best-effort cleanup of temp file.
      }
    }
  }

  Future<void> incrementRetry(String id, int currentRetryCount) async {
    final db = await _localDB.database;
    await db.update(
      'pending_feedback',
      {'retry_count': currentRetryCount + 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<Uint8List?> readScreenshot(String? filePath) async {
    if (filePath == null || filePath.isEmpty) return null;
    try {
      final file = File(filePath);
      if (!await file.exists()) return null;
      return await file.readAsBytes();
    } catch (_) {
      return null;
    }
  }

  Future<String?> _persistScreenshot(String id, Uint8List bytes) async {
    try {
      final dir = await getApplicationSupportDirectory();
      final queueDir = Directory(p.join(dir.path, 'feedback_queue'));
      if (!await queueDir.exists()) {
        await queueDir.create(recursive: true);
      }
      final file = File(p.join(queueDir.path, '$id.jpg'));
      await file.writeAsBytes(bytes, flush: true);
      return file.path;
    } catch (_) {
      return null;
    }
  }

  String? _cleanEmail(String? raw) {
    if (raw == null) return null;
    final t = raw.trim();
    return isValidFeedbackEmail(t) ? t : null;
  }
}
