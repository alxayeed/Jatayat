import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/core_providers.dart';
import '../../../../core/geo/geo_point.dart';
import '../../data/datasources/feedback_local_data_source.dart';
import '../../data/datasources/feedback_remote_data_source.dart';
import '../../data/repositories/feedback_repository_impl.dart';
import '../../domain/entities/feedback_submission.dart';
import '../../domain/repositories/feedback_repository.dart';

final feedbackLocalDataSourceProvider = Provider<FeedbackLocalDataSource>((ref) {
  return FeedbackLocalDataSource(localDB: ref.watch(localDatabaseProvider));
});

final feedbackRemoteDataSourceProvider = Provider<FeedbackRemoteDataSource>((ref) {
  return FeedbackRemoteDataSource(supabase: ref.watch(supabaseClientProvider));
});

final feedbackRepositoryProvider = Provider<FeedbackRepository>((ref) {
  return FeedbackRepositoryImpl(
    local: ref.watch(feedbackLocalDataSourceProvider),
    remote: ref.watch(feedbackRemoteDataSourceProvider),
  );
});

final pendingFeedbackCountProvider = FutureProvider.autoDispose<int>((ref) {
  return ref.watch(feedbackRepositoryProvider).pendingCount();
});

/// Stack of active screen feedback context resolvers so the global feedback
/// button automatically picks up the topmost route, fare, or map context
/// without leaking stale state across route pushes/pops.
class FeedbackContextRegistry {
  final List<_ContextEntry> _entries = [];

  void register(Object token, FeedbackContext? Function() resolver) {
    _entries.removeWhere((e) => identical(e.token, token));
    _entries.add(_ContextEntry(token, resolver));
  }

  /// Updates an existing entry's resolver in place without changing stack
  /// ordering, preventing background routes from stealing top-of-stack priority
  /// when they rebuild.
  void update(Object token, FeedbackContext? Function() resolver) {
    final idx = _entries.indexWhere((e) => identical(e.token, token));
    if (idx >= 0) {
      _entries[idx] = _ContextEntry(token, resolver);
    } else {
      _entries.add(_ContextEntry(token, resolver));
    }
  }

  void unregister(Object token) {
    _entries.removeWhere((e) => identical(e.token, token));
  }

  FeedbackContext? resolveCurrent() {
    for (var i = _entries.length - 1; i >= 0; i--) {
      final ctx = _entries[i].resolver();
      if (ctx != null) return ctx;
    }
    return null;
  }
}

class _ContextEntry {
  final Object token;
  final FeedbackContext? Function() resolver;
  const _ContextEntry(this.token, this.resolver);
}

final feedbackContextRegistryProvider = Provider<FeedbackContextRegistry>((ref) {
  return FeedbackContextRegistry();
});

/// Snapshot captured from a live embedded MapLibre canvas so global feedback
/// can composite the exact rendered map view into the screen screenshot and
/// project freehand screenshot strokes back to real `(lat, lng)` coordinates.
class LiveMapSnapshot {
  final Rect globalRect;
  final Uint8List bytes;
  final BorderRadius borderRadius;
  final ({double north, double south, double east, double west})? visibleBounds;
  final GeoPoint? cameraCenter;
  final double? cameraZoom;

  const LiveMapSnapshot({
    required this.globalRect,
    required this.bytes,
    this.borderRadius = BorderRadius.zero,
    this.visibleBounds,
    this.cameraCenter,
    this.cameraZoom,
  });
}

/// Registry of active embedded MapLibre widgets that can supply a live WebGL /
/// PlatformView snapshot for pixel-accurate feedback screenshots.
class LiveMapSnapshotRegistry {
  final List<_MapSnapshotEntry> _entries = [];

  void register(
    Object token,
    Future<LiveMapSnapshot?> Function() capturer,
  ) {
    _entries.removeWhere((e) => identical(e.token, token));
    _entries.add(_MapSnapshotEntry(token, capturer));
  }

  void unregister(Object token) {
    _entries.removeWhere((e) => identical(e.token, token));
  }

  Future<LiveMapSnapshot?> captureTop() async {
    for (var i = _entries.length - 1; i >= 0; i--) {
      final result = await _entries[i].capturer();
      if (result != null) return result;
    }
    return null;
  }
}

class _MapSnapshotEntry {
  final Object token;
  final Future<LiveMapSnapshot?> Function() capturer;
  const _MapSnapshotEntry(this.token, this.capturer);
}

final liveMapSnapshotRegistryProvider = Provider<LiveMapSnapshotRegistry>((ref) {
  return LiveMapSnapshotRegistry();
});

/// Result of capturing the current screen (optionally composited with the
/// active embedded MapLibre snapshot and its geo projection).
typedef CapturedFeedbackScreen = ({
  Uint8List? bytes,
  ScreenshotMapProjection? projection,
  GeoPoint? cameraCenter,
  double? cameraZoom,
});

/// Exposes [GlobalFeedbackHost]'s root `RepaintBoundary` capture method and
/// in-place live screen annotation overlay so inline entry points
/// (`ReportFixCard`, `RouteMapScreen` app bar) share the exact same flow as
/// the global feedback button.
class FeedbackScreenCaptureHost {
  Future<CapturedFeedbackScreen> Function({required bool compositeLiveMap})?
      _capturer;
  void Function(FeedbackContext context, FeedbackType type)?
      _liveAnnotationStarter;

  void attach(
    Future<CapturedFeedbackScreen> Function({required bool compositeLiveMap})
        capturer,
  ) {
    _capturer = capturer;
  }

  void detach(
    Future<CapturedFeedbackScreen> Function({required bool compositeLiveMap})
        capturer,
  ) {
    if (identical(_capturer, capturer)) {
      _capturer = null;
    }
  }

  void attachLiveAnnotation(
    void Function(FeedbackContext context, FeedbackType type) starter,
  ) {
    _liveAnnotationStarter = starter;
  }

  void detachLiveAnnotation(
    void Function(FeedbackContext context, FeedbackType type) starter,
  ) {
    if (identical(_liveAnnotationStarter, starter)) {
      _liveAnnotationStarter = null;
    }
  }

  bool startLiveAnnotation(FeedbackContext context, FeedbackType type) {
    final starter = _liveAnnotationStarter;
    if (starter == null) return false;
    starter(context, type);
    return true;
  }

  Future<CapturedFeedbackScreen> capture({bool compositeLiveMap = false}) {
    final fn = _capturer;
    if (fn == null) {
      return Future.value((
        bytes: null,
        projection: null,
        cameraCenter: null,
        cameraZoom: null,
      ));
    }
    return fn(compositeLiveMap: compositeLiveMap);
  }
}

final feedbackScreenCaptureHostProvider =
    Provider<FeedbackScreenCaptureHost>((ref) {
  return FeedbackScreenCaptureHost();
});

/// Registers a [FeedbackContext] resolver for the lifetime of its subtree.
class FeedbackContextScope extends ConsumerStatefulWidget {
  final FeedbackContext? Function() resolver;
  final Widget child;

  const FeedbackContextScope({
    super.key,
    required this.resolver,
    required this.child,
  });

  @override
  ConsumerState<FeedbackContextScope> createState() =>
      _FeedbackContextScopeState();
}

class _FeedbackContextScopeState extends ConsumerState<FeedbackContextScope> {
  final Object _token = Object();
  late FeedbackContextRegistry _registry;

  @override
  void initState() {
    super.initState();
    _registry = ref.read(feedbackContextRegistryProvider);
    _registry.register(_token, widget.resolver);
  }

  @override
  void didUpdateWidget(covariant FeedbackContextScope oldWidget) {
    super.didUpdateWidget(oldWidget);
    _registry.update(_token, widget.resolver);
  }

  @override
  void dispose() {
    _registry.unregister(_token);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
