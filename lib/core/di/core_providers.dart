import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../database/local_database.dart';
import '../database/database_sync_service.dart';
import '../services/patch_info_service.dart';

// ==========================================
// CORE SYSTEM & INFRASTRUCTURE PROVIDERS
// ==========================================

final supabaseClientProvider = Provider<SupabaseClient>((ref) {
  return Supabase.instance.client;
});

final localDatabaseProvider = Provider<LocalDatabase>((ref) {
  return LocalDatabase.instance;
});

final databaseSyncServiceProvider = Provider<DatabaseSyncService>((ref) {
  return DatabaseSyncService(
    supabase: ref.watch(supabaseClientProvider),
    localDB: ref.watch(localDatabaseProvider),
  );
});

final patchInfoReaderProvider = Provider<PatchInfoReader>((ref) {
  return ShorebirdPatchInfoReader();
});

/// The installed Shorebird patch number, or null when running the base release.
final currentPatchNumberProvider = FutureProvider<int?>((ref) {
  return ref.watch(patchInfoReaderProvider).currentPatchNumber();
});
