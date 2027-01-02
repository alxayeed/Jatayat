import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/repositories/feedback_admin_repository.dart';
import '../../domain/entities/feedback_admin_item.dart';

enum FeedbackAdminAuthMode { signedOut, localDevProxy, supabaseAuth }

class FeedbackAdminSession {
  final FeedbackAdminAuthMode mode;
  final String? displayIdentity;
  final String? errorMessage;
  final bool isSubmitting;

  const FeedbackAdminSession({
    this.mode = FeedbackAdminAuthMode.signedOut,
    this.displayIdentity,
    this.errorMessage,
    this.isSubmitting = false,
  });

  bool get isAuthenticated => mode != FeedbackAdminAuthMode.signedOut;

  static const bool allowLocalDevProxy =
      String.fromEnvironment('FLAVOR', defaultValue: 'dev') != 'prod';
}

class FeedbackAdminSessionNotifier extends Notifier<FeedbackAdminSession> {
  @override
  FeedbackAdminSession build() {
    final user = _tryCurrentSupabaseUser();
    if (user != null) {
      return FeedbackAdminSession(
        mode: FeedbackAdminAuthMode.supabaseAuth,
        displayIdentity: user.email,
      );
    }
    return const FeedbackAdminSession();
  }

  User? _tryCurrentSupabaseUser() {
    try {
      return Supabase.instance.client.auth.currentUser;
    } catch (_) {
      return null;
    }
  }

  void enterLocalDevProxy() {
    if (!FeedbackAdminSession.allowLocalDevProxy) return;
    state = const FeedbackAdminSession(
      mode: FeedbackAdminAuthMode.localDevProxy,
      displayIdentity: 'Local Dev Admin',
    );
  }

  Future<void> signInWithSupabase({
    required String email,
    required String password,
  }) async {
    state = const FeedbackAdminSession(isSubmitting: true);
    try {
      final res = await Supabase.instance.client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      if (res.user == null) {
        state = const FeedbackAdminSession(
          errorMessage: 'Sign-in did not return an active session.',
        );
        return;
      }
      state = FeedbackAdminSession(
        mode: FeedbackAdminAuthMode.supabaseAuth,
        displayIdentity: res.user!.email,
      );
    } on AuthException catch (e) {
      state = FeedbackAdminSession(errorMessage: e.message);
    } catch (e) {
      state = FeedbackAdminSession(
        errorMessage: 'Could not reach Supabase Auth: $e',
      );
    }
  }

  Future<void> signOut() async {
    if (state.mode == FeedbackAdminAuthMode.supabaseAuth) {
      try {
        await Supabase.instance.client.auth.signOut();
      } catch (_) {}
    }
    state = const FeedbackAdminSession();
  }
}

final feedbackAdminSessionProvider =
    NotifierProvider<FeedbackAdminSessionNotifier, FeedbackAdminSession>(
  FeedbackAdminSessionNotifier.new,
);

final feedbackAdminRepositoryProvider =
    Provider<FeedbackAdminRepository?>((ref) {
  final session = ref.watch(feedbackAdminSessionProvider);
  switch (session.mode) {
    case FeedbackAdminAuthMode.signedOut:
      return null;
    case FeedbackAdminAuthMode.localDevProxy:
      return LocalProxyFeedbackAdminRepository();
    case FeedbackAdminAuthMode.supabaseAuth:
      return SupabaseFeedbackAdminRepository(
        supabase: Supabase.instance.client,
      );
  }
});

class FeedbackAdminItemsNotifier
    extends AsyncNotifier<List<FeedbackAdminItem>> {
  @override
  Future<List<FeedbackAdminItem>> build() async {
    final repo = ref.watch(feedbackAdminRepositoryProvider);
    if (repo == null) return const [];
    return repo.fetchItems();
  }

  Future<void> refresh() async {
    final repo = ref.read(feedbackAdminRepositoryProvider);
    if (repo == null) return;
    state = const AsyncLoading();
    state = await AsyncValue.guard(repo.fetchItems);
  }

  /// Refreshes items in the background without blanking the current list.
  Future<void> refreshSilently() async {
    final repo = ref.read(feedbackAdminRepositoryProvider);
    if (repo == null) return;
    try {
      final items = await repo.fetchItems();
      state = AsyncData(items);
    } catch (_) {
      // Keep existing state visible if background refresh fails.
    }
  }

  Future<void> updateStatus({
    required String id,
    required FeedbackStatus status,
    String? resolutionNote,
  }) async {
    final repo = ref.read(feedbackAdminRepositoryProvider);
    if (repo == null) return;
    await repo.updateStatus(
      id: id,
      status: status,
      resolutionNote: resolutionNote,
    );
    final current = state.valueOrNull;
    if (current != null) {
      final isResolved = status == FeedbackStatus.fixed ||
          status == FeedbackStatus.wontFix ||
          status == FeedbackStatus.duplicate;
      state = AsyncData(
        current
            .map(
              (item) => item.id == id
                  ? item.copyWith(
                      status: status,
                      resolutionNote: resolutionNote?.trim(),
                      resolvedAt: status == FeedbackStatus.archived
                          ? (item.resolvedAt ?? DateTime.now().toUtc())
                          : (isResolved ? DateTime.now().toUtc() : null),
                    )
                  : item,
            )
            .toList(growable: false),
      );
    }
  }
}

final feedbackAdminItemsProvider = AsyncNotifierProvider<
    FeedbackAdminItemsNotifier, List<FeedbackAdminItem>>(
  FeedbackAdminItemsNotifier.new,
);

final feedbackAdminOpenCountProvider = Provider<int>((ref) {
  final items = ref.watch(feedbackAdminItemsProvider).valueOrNull;
  if (items == null) return 0;
  return items.where((i) => i.status == FeedbackStatus.open).length;
});

final feedbackAdminRouteStopsProvider =
    FutureProvider.family<List<FeedbackAdminStopRef>, String>((ref, routeId) {
  final repo = ref.watch(feedbackAdminRepositoryProvider);
  if (repo == null) return Future.value(const []);
  return repo.fetchRouteStops(routeId);
});

final feedbackAdminScreenshotUrlProvider =
    FutureProvider.family<String?, String>((ref, screenshotPath) {
  final repo = ref.watch(feedbackAdminRepositoryProvider);
  if (repo == null) return Future.value(null);
  return repo.resolveScreenshotUrl(screenshotPath);
});
