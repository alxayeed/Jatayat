import 'dart:developer' as developer;
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

class FeedbackRemoteDataSource {
  static const String screenshotBucket = 'feedback-screenshots';
  final SupabaseClient _supabase;

  FeedbackRemoteDataSource({required SupabaseClient supabase})
      : _supabase = supabase;

  /// Uploads a compressed JPEG screenshot and returns the storage object path,
  /// or `null` when the Storage service is unavailable (e.g. local DB-only stack)
  /// so structured coordinates and notes are still delivered.
  Future<String?> uploadScreenshot({
    required String objectPath,
    required Uint8List bytes,
  }) async {
    try {
      await _supabase.storage.from(screenshotBucket).uploadBinary(
            objectPath,
            bytes,
            fileOptions: const FileOptions(
              contentType: 'image/jpeg',
              upsert: false,
            ),
          );
      return objectPath;
    } on StorageException catch (e) {
      // Duplicate object on retry means the first attempt already uploaded it.
      if (e.statusCode == '409' || e.message.toLowerCase().contains('exists')) {
        return objectPath;
      }
      developer.log(
        '⚠️ Feedback screenshot upload skipped (${e.statusCode}): ${e.message}',
        name: 'Feedback',
      );
      return null;
    } catch (e) {
      developer.log(
        '⚠️ Feedback screenshot upload unavailable: $e',
        name: 'Feedback',
      );
      return null;
    }
  }

  /// Inserts a new `open` feedback row using `Prefer: return=minimal`
  /// (never calls `.select()` because `anon` has INSERT-only RLS).
  Future<void> insertFeedback(Map<String, dynamic> row) async {
    try {
      await _supabase.from('feedback').insert(row);
    } on PostgrestException catch (e) {
      // Duplicate primary key on retry = already inserted safely.
      if (e.code == '23505') return;
      rethrow;
    }
  }

  /// Inserts an optional contact email in the isolated `feedback_contacts` table.
  Future<void> insertContact({
    required String feedbackId,
    required String email,
  }) async {
    try {
      await _supabase.from('feedback_contacts').insert({
        'feedback_id': feedbackId,
        'email': email.trim(),
      });
    } on PostgrestException catch (e) {
      if (e.code == '23505') return;
      rethrow;
    }
  }
}
