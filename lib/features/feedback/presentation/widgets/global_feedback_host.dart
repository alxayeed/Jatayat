import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image/image.dart' as img;

import '../../../../core/geo/geo_point.dart';
import '../../../../core/providers/settings_provider.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/styles/app_colors.dart';
import '../../../../core/ui/widgets/responsive_content.dart';
import '../../../route_explorer/presentation/providers/route_network_provider.dart';
import '../../domain/entities/feedback_submission.dart';
import '../providers/feedback_providers.dart';
import 'feedback_annotation_widgets.dart';
import 'report_fix_entry.dart';

/// Hosts a fixed (non-draggable) global feedback button and an in-place live
/// screen annotation overlay directly above the navigator and its overlays.
///
/// Key UX guarantees:
/// - Wraps the navigator subtree in a [RepaintBoundary] so capturing the frame
///   preserves open `OverlayPortal` suggestions, dialogs, snackbars, and live
///   MapLibre snapshots verbatim.
/// - "Mark issue on this screen" and "Wrong fare or route info" annotate
///   **directly over the real live screen** (no screenshot page, no grey
///   frame, zero map reload). When the brush is off, all touches pass straight
///   through so users can pan, zoom, and scroll the actual screen.
/// - Button uses `canRequestFocus: false` so tapping it never unfocuses a
///   search field or dismisses open suggestions.
class GlobalFeedbackHost extends ConsumerStatefulWidget {
  final Widget child;
  final GoRouter router;

  const GlobalFeedbackHost({
    super.key,
    required this.child,
    required this.router,
  });

  @override
  ConsumerState<GlobalFeedbackHost> createState() => _GlobalFeedbackHostState();
}

class _GlobalFeedbackHostState extends ConsumerState<GlobalFeedbackHost>
    with WidgetsBindingObserver {
  final GlobalKey _captureKey = GlobalKey();
  bool _isOpening = false;
  String _currentPath = '';
  bool? _lastAllowedLandscape;

  // In-place live screen annotation state.
  ({FeedbackContext context, FeedbackType type})? _annotationSession;
  bool _isAnnotationDrawMode = false;
  bool _isFinishingAnnotation = false;
  final List<List<Offset>> _annotationStrokes = [];
  final ValueNotifier<int> _annotationStrokeRevision = ValueNotifier<int>(0);

  late FeedbackScreenCaptureHost _captureHost;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _syncCurrentPath();
    _captureHost = ref.read(feedbackScreenCaptureHostProvider);
    _captureHost.attach(_captureCurrentScreen);
    _captureHost.attachLiveAnnotation(_startLiveAnnotation);
    widget.router.routerDelegate.addListener(_onRouteChanged);
  }

  @override
  void didUpdateWidget(covariant GlobalFeedbackHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.router != widget.router) {
      oldWidget.router.routerDelegate.removeListener(_onRouteChanged);
      widget.router.routerDelegate.addListener(_onRouteChanged);
      _syncCurrentPath();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _captureHost.detach(_captureCurrentScreen);
    _captureHost.detachLiveAnnotation(_startLiveAnnotation);
    _annotationStrokeRevision.dispose();
    widget.router.routerDelegate.removeListener(_onRouteChanged);
    super.dispose();
  }

  @override
  Future<bool> didPopRoute() async {
    if (_annotationSession != null) {
      _cancelLiveAnnotation();
      return true;
    }
    return false;
  }

  void _onRouteChanged() {
    final next = _readPath();
    if (next != _currentPath && mounted) {
      setState(() => _currentPath = next);
    }
  }

  void _syncCurrentPath() {
    _currentPath = _readPath();
  }

  String _readPath() {
    try {
      final config = widget.router.routerDelegate.currentConfiguration;
      if (config.matches.isNotEmpty) {
        final top = config.last;
        if (top is ImperativeRouteMatch) {
          return top.matches.uri.path;
        }
        return top.matchedLocation;
      }
      return config.uri.path;
    } catch (_) {
      return '';
    }
  }

  bool get _isHiddenRoute {
    return _currentPath == AppRoutes.feedbackReport ||
        _currentPath == AppRoutes.onboarding ||
        _currentPath == AppRoutes.fareDetails ||
        _currentPath == AppRoutes.estimatedFareDetails ||
        _currentPath.startsWith(AppRoutes.routeDetails);
  }

  bool get _isShellRoute {
    return _currentPath == AppRoutes.fareSearch ||
        _currentPath == AppRoutes.routeExplorer ||
        _currentPath == AppRoutes.documents ||
        _currentPath == AppRoutes.bookmarks;
  }

  bool _shouldCompositeLiveMap(String currentPath) {
    final mediaSize = MediaQuery.sizeOf(context);
    final isLandscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    final isDesktopWide =
        mediaSize.width >= kDesktopBreakpoint &&
        (kIsWeb || mediaSize.height >= 520);
    final isMobileLandscape = !kIsWeb && isLandscape && !isDesktopWide;
    final showRouteExplorerMap =
        ref.read(routeExplorerShowMapProvider) ??
        (isDesktopWide || isMobileLandscape);
    final isRouteExplorerMap =
        currentPath == AppRoutes.routeExplorer && showRouteExplorerMap;
    return isRouteExplorerMap || currentPath == AppRoutes.routeMap;
  }

  Future<CapturedFeedbackScreen> _captureCurrentScreen({
    required bool compositeLiveMap,
  }) async {
    ui.Image? uiImage;
    ui.Codec? mapCodec;
    ui.Image? mapImage;
    ui.Picture? picture;
    ui.Image? composed;
    try {
      final renderObject = _captureKey.currentContext?.findRenderObject();
      if (renderObject is! RenderRepaintBoundary) {
        return (
          bytes: null,
          projection: null,
          cameraCenter: null,
          cameraZoom: null,
        );
      }
      final width = renderObject.size.width;
      final height = renderObject.size.height;
      final dpr = MediaQuery.maybeDevicePixelRatioOf(context) ?? 2.0;
      final targetRatio = width > 0 ? (1080.0 / width).clamp(1.0, dpr) : 1.5;
      uiImage = await renderObject.toImage(pixelRatio: targetRatio);

      if (!compositeLiveMap) {
        final data = await uiImage.toByteData(format: ui.ImageByteFormat.png);
        return (
          bytes: data?.buffer.asUint8List(),
          projection: null,
          cameraCenter: null,
          cameraZoom: null,
        );
      }

      final mapSnap = await ref
          .read(liveMapSnapshotRegistryProvider)
          .captureTop();
      if (mapSnap == null) {
        return (
          bytes: null,
          projection: null,
          cameraCenter: null,
          cameraZoom: null,
        );
      }

      mapCodec = await ui.instantiateImageCodec(mapSnap.bytes);
      final frame = await mapCodec.getNextFrame();
      mapImage = frame.image;

      final topLeft = renderObject.globalToLocal(mapSnap.globalRect.topLeft);
      final dstRect = Rect.fromLTWH(
        topLeft.dx * targetRatio,
        topLeft.dy * targetRatio,
        mapSnap.globalRect.width * targetRatio,
        mapSnap.globalRect.height * targetRatio,
      );
      final scaledRadius = BorderRadius.only(
        topLeft: Radius.elliptical(
          mapSnap.borderRadius.topLeft.x * targetRatio,
          mapSnap.borderRadius.topLeft.y * targetRatio,
        ),
        topRight: Radius.elliptical(
          mapSnap.borderRadius.topRight.x * targetRatio,
          mapSnap.borderRadius.topRight.y * targetRatio,
        ),
        bottomLeft: Radius.elliptical(
          mapSnap.borderRadius.bottomLeft.x * targetRatio,
          mapSnap.borderRadius.bottomLeft.y * targetRatio,
        ),
        bottomRight: Radius.elliptical(
          mapSnap.borderRadius.bottomRight.x * targetRatio,
          mapSnap.borderRadius.bottomRight.y * targetRatio,
        ),
      );

      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);
      canvas.drawImage(uiImage, Offset.zero, Paint());
      canvas.save();
      canvas.clipRRect(scaledRadius.toRRect(dstRect));
      canvas.drawImageRect(
        mapImage,
        Rect.fromLTWH(
          0,
          0,
          mapImage.width.toDouble(),
          mapImage.height.toDouble(),
        ),
        dstRect,
        Paint()..filterQuality = FilterQuality.high,
      );
      canvas.restore();

      picture = recorder.endRecording();
      composed = await picture.toImage(uiImage.width, uiImage.height);
      final data = await composed.toByteData(format: ui.ImageByteFormat.png);

      ScreenshotMapProjection? projection;
      final bounds = mapSnap.visibleBounds;
      if (bounds != null && width > 0 && height > 0) {
        projection = ScreenshotMapProjection(
          normalizedMapRect: Rect.fromLTWH(
            topLeft.dx / width,
            topLeft.dy / height,
            mapSnap.globalRect.width / width,
            mapSnap.globalRect.height / height,
          ),
          north: bounds.north,
          south: bounds.south,
          east: bounds.east,
          west: bounds.west,
        );
      }

      return (
        bytes: data?.buffer.asUint8List(),
        projection: projection,
        cameraCenter: mapSnap.cameraCenter,
        cameraZoom: mapSnap.cameraZoom,
      );
    } catch (_) {
      return (
        bytes: null,
        projection: null,
        cameraCenter: null,
        cameraZoom: null,
      );
    } finally {
      composed?.dispose();
      picture?.dispose();
      mapImage?.dispose();
      mapCodec?.dispose();
      uiImage?.dispose();
    }
  }

  String _screenLabelFromPath(String path) {
    if (path.isEmpty) return 'app';
    if (path.startsWith(AppRoutes.routeDetails)) return 'route_details';
    final clean = path.startsWith('/') ? path.substring(1) : path;
    return clean.replaceAll('-', '_').replaceAll('/', '_');
  }

  void _startLiveAnnotation(FeedbackContext ctx, FeedbackType type) {
    if (!mounted) return;
    _annotationStrokes.clear();
    _annotationStrokeRevision.value++;
    setState(() {
      _annotationSession = (context: ctx, type: type);
      _isAnnotationDrawMode = false;
      _isFinishingAnnotation = false;
    });
  }

  void _cancelLiveAnnotation() {
    if (!mounted) return;
    _annotationStrokes.clear();
    _annotationStrokeRevision.value++;
    setState(() {
      _annotationSession = null;
      _isAnnotationDrawMode = false;
      _isFinishingAnnotation = false;
    });
  }

  void _onAnnotationDrawStart(DragStartDetails details) {
    final wasEmpty = _annotationStrokes.isEmpty;
    _annotationStrokes.add([details.localPosition]);
    _annotationStrokeRevision.value++;
    if (wasEmpty && mounted) setState(() {});
  }

  void _onAnnotationDrawUpdate(DragUpdateDetails details) {
    if (_annotationStrokes.isEmpty) return;
    final stroke = _annotationStrokes.last;
    if (stroke.isNotEmpty &&
        (stroke.last - details.localPosition).distance < 5) {
      return;
    }
    stroke.add(details.localPosition);
    _annotationStrokeRevision.value++;
  }

  Future<void> _finishLiveAnnotation() async {
    final session = _annotationSession;
    if (session == null || _isFinishingAnnotation) return;
    setState(() => _isFinishingAnnotation = true);

    try {
      final currentPath = _readPath();
      final compositeLiveMap = _shouldCompositeLiveMap(currentPath);
      final capture = await _captureCurrentScreen(
        compositeLiveMap: compositeLiveMap,
      );

      final strokesSnapshot = _annotationStrokes
          .map((s) => List<Offset>.of(s))
          .toList(growable: false);
      final hasStrokes = strokesSnapshot.isNotEmpty;
      final renderObject = _captureKey.currentContext?.findRenderObject();
      final boxSize = renderObject is RenderBox && renderObject.hasSize
          ? renderObject.size
          : null;

      Uint8List? annotatedBytes = capture.bytes;
      if (capture.bytes != null) {
        final decoded = img.decodeImage(capture.bytes!);
        if (decoded != null) {
          if (boxSize != null &&
              boxSize.width > 0 &&
              boxSize.height > 0 &&
              hasStrokes) {
            final scaleX = decoded.width / boxSize.width;
            final scaleY = decoded.height / boxSize.height;
            drawFeedbackStrokesOnImage(
              decoded,
              strokesSnapshot,
              scaleX,
              scaleY,
            );
          }
          final resized =
              decoded.width > 1080 ? img.copyResize(decoded, width: 1080) : decoded;
          annotatedBytes = Uint8List.fromList(img.encodeJpg(resized, quality: 78));
        }
      }

      final projectedStrokes = <List<GeoPoint>>[];
      final projection = capture.projection;
      if (projection != null &&
          boxSize != null &&
          boxSize.width > 0 &&
          boxSize.height > 0) {
        for (final stroke in strokesSnapshot) {
          final geo = <GeoPoint>[];
          for (final pt in stroke) {
            final gp = projection.toGeoPoint(
              pt.dx / boxSize.width,
              pt.dy / boxSize.height,
            );
            if (gp != null) geo.add(gp);
          }
          if (geo.length >= 2) projectedStrokes.add(geo);
        }
      }

      final enriched = session.context.copyWith(
        preCapturedScreenshot: annotatedBytes,
        screenshotMapProjection: capture.projection,
        initialCameraCenter:
            session.context.initialCameraCenter ?? capture.cameraCenter,
        initialCameraZoom:
            session.context.initialCameraZoom ?? capture.cameraZoom,
        startAtForm: true,
        hasAnnotatedStrokes: hasStrokes,
        initialGeoStrokes: projectedStrokes,
      );

      if (!mounted) return;
      _annotationStrokes.clear();
      _annotationStrokeRevision.value++;
      setState(() {
        _annotationSession = null;
        _isAnnotationDrawMode = false;
        _isFinishingAnnotation = false;
      });

      final navContext = rootNavigatorKey.currentContext;
      if (navContext == null || !navContext.mounted) return;
      await navContext.push(
        AppRoutes.feedbackReport,
        extra: (context: enriched, type: session.type),
      );
    } finally {
      if (mounted && _isFinishingAnnotation) {
        setState(() => _isFinishingAnnotation = false);
      }
    }
  }

  Future<void> _onFeedbackPressed() async {
    if (_isOpening || _annotationSession != null) return;
    setState(() => _isOpening = true);

    try {
      final navContext = rootNavigatorKey.currentContext;
      if (navContext == null) return;

      final currentPath = _readPath();
      final compositeLiveMap = _shouldCompositeLiveMap(currentPath);

      // Capture camera center/zoom on live map screens so spatial options
      // (Missing stop / Wrong stop location / Wrong road path) open at the
      // exact turn being inspected. Non-map screens open the picker instantly
      // and capture only when Continue is tapped in live annotation mode.
      final capture = compositeLiveMap
          ? await _captureCurrentScreen(compositeLiveMap: true)
          : null;

      final registry = ref.read(feedbackContextRegistryProvider);
      final registered = registry.resolveCurrent();
      final effectiveRegistered =
          (registered != null &&
              registered.sourceScreen == 'route_explorer' &&
              currentPath != AppRoutes.routeExplorer)
          ? null
          : registered;
      final region = ref.read(settingsProvider).selectedRegion.value;

      final baseContext = effectiveRegistered ??
          FeedbackContext(
            sourceScreen: _screenLabelFromPath(currentPath),
            region: region,
          );

      final enriched = capture == null
          ? baseContext
          : baseContext.copyWith(
              initialCameraCenter:
                  baseContext.initialCameraCenter ?? capture.cameraCenter,
              initialCameraZoom:
                  baseContext.initialCameraZoom ?? capture.cameraZoom,
            );

      if (!navContext.mounted) return;
      await showReportFixSheet(navContext, enriched);
    } finally {
      if (mounted) {
        setState(() => _isOpening = false);
      }
    }
  }

  void _syncOrientationPolicy({required bool allowLandscape}) {
    if (kIsWeb || _lastAllowedLandscape == allowLandscape) return;
    _lastAllowedLandscape = allowLandscape;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _lastAllowedLandscape != allowLandscape) return;
      SystemChrome.setPreferredOrientations(
        allowLandscape
            ? DeviceOrientation.values
            : const [
                DeviceOrientation.portraitUp,
                DeviceOrientation.portraitDown,
              ],
      );
    });
  }

  Widget _buildLiveAnnotationOverlay(BuildContext context) {
    final theme = Theme.of(context);
    final isBn = Localizations.localeOf(context).languageCode == 'bn';
    final hasStrokes = _annotationStrokes.isNotEmpty;

    return Stack(
      children: [
        // Full-screen transparent drawing surface directly over the real live
        // screen. When Brush is off, all touches pass straight through to the
        // underlying map, list, or form.
        Positioned.fill(
          child: IgnorePointer(
            ignoring: !_isAnnotationDrawMode,
            child: RepaintBoundary(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onPanStart: _onAnnotationDrawStart,
                onPanUpdate: _onAnnotationDrawUpdate,
                child: ValueListenableBuilder<int>(
                  valueListenable: _annotationStrokeRevision,
                  builder: (_, _, _) => CustomPaint(
                    painter: FeedbackStrokePainter(
                      strokes: _annotationStrokes,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        // Fixed-height top icon bar (outside _captureKey so it is excluded
        // from the saved screenshot).
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: Material(
            color: theme.colorScheme.surfaceContainerLowest
                .withValues(alpha: 0.94),
            elevation: 2,
            child: SafeArea(
              bottom: false,
              child: Container(
                height: 52,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: theme.colorScheme.outlineVariant),
                  ),
                ),
                child: Row(
                  children: [
                    FeedbackToolbarIconButton(
                      icon: Icons.close_rounded,
                      tooltip: isBn ? 'বাতিল করুন' : 'Cancel',
                      onPressed:
                          _isFinishingAnnotation ? null : _cancelLiveAnnotation,
                    ),
                    const SizedBox(width: 8),
                    FeedbackToolbarIconButton(
                      icon: Icons.brush_rounded,
                      tooltip: _isAnnotationDrawMode
                          ? (isBn
                              ? 'আঁকার মোড চালু (বন্ধ করে স্ক্রিন সরান)'
                              : 'Drawing on (tap to interact)')
                          : (isBn ? 'স্ক্রিনে দাগ দিন' : 'Draw on screen'),
                      active: _isAnnotationDrawMode,
                      onPressed: _isFinishingAnnotation
                          ? null
                          : () => setState(
                              () => _isAnnotationDrawMode =
                                  !_isAnnotationDrawMode,
                            ),
                    ),
                    const Spacer(),
                    if (hasStrokes) ...[
                      FeedbackToolbarIconButton(
                        icon: Icons.undo_rounded,
                        tooltip: isBn ? 'পূর্বাবস্থা' : 'Undo',
                        onPressed: _isFinishingAnnotation
                            ? null
                            : () {
                                final hadOne = _annotationStrokes.length == 1;
                                _annotationStrokes.removeLast();
                                _annotationStrokeRevision.value++;
                                if (hadOne) setState(() {});
                              },
                      ),
                      const SizedBox(width: 8),
                      FeedbackToolbarIconButton(
                        icon: Icons.delete_outline_rounded,
                        tooltip: isBn ? 'সব মুছুন' : 'Clear',
                        onPressed: _isFinishingAnnotation
                            ? null
                            : () {
                                _annotationStrokes.clear();
                                _annotationStrokeRevision.value++;
                                setState(() {});
                              },
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
        // Bottom hint + Continue bar (outside _captureKey so it is excluded
        // from the saved screenshot).
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Material(
            color: theme.colorScheme.surfaceContainerLowest
                .withValues(alpha: 0.94),
            elevation: 4,
            child: SafeArea(
              top: false,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(color: theme.colorScheme.outlineVariant),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      height: 36,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          _isAnnotationDrawMode
                              ? (isBn
                                  ? 'স্ক্রিনের উপর দাগ দিন। সরাতে বা জুম করতে আবার ব্রাশ আইকন চাপুন।'
                                  : 'Highlight the issue directly on screen. Tap the brush icon to interact.')
                              : (isBn
                                  ? 'স্ক্রিন সরিয়ে ও জুম করে নিন, তারপর ব্রাশ আইকনে চেপে দাগ দিন (ঐচ্ছিক)।'
                                  : 'Pan, scroll, or zoom freely, then tap the brush icon to mark (optional).'),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontFamily: isBn ? 'HindSiliguri' : null,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _isFinishingAnnotation
                            ? null
                            : _finishLiveAnnotation,
                        icon: _isFinishingAnnotation
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.arrow_forward_rounded),
                        label: Text(isBn ? 'পরবর্তী ধাপ' : 'Continue'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final showRouteMapOverride = ref.watch(routeExplorerShowMapProvider);
    final allowLandscape = !kIsWeb &&
        _currentPath == AppRoutes.routeExplorer &&
        showRouteMapOverride != false;
    _syncOrientationPolicy(allowLandscape: allowLandscape);

    final viewPadding = MediaQuery.viewPaddingOf(context);
    final bottomInset = viewPadding.bottom;
    final rightInset = viewPadding.right;
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    final mediaSize = MediaQuery.sizeOf(context);
    final isLandscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    final isDesktopWide = mediaSize.width >= kDesktopBreakpoint &&
        (kIsWeb || mediaSize.height >= 520);
    final hideBottomNav = !kIsWeb &&
        isLandscape &&
        _currentPath == AppRoutes.routeExplorer &&
        (showRouteMapOverride ?? true);
    final hasBottomNav = _isShellRoute && !isDesktopWide && !hideBottomNav;

    final isAnnotating = _annotationSession != null;
    final showButton =
        !_isHiddenRoute && !_isOpening && !isAnnotating && keyboardInset == 0;
    final double bottomOffset = switch (_currentPath) {
      AppRoutes.pdfViewer => bottomInset + 148.0,
      AppRoutes.routeMap => bottomInset + 112.0,
      _ when hasBottomNav => 85.0 + kFloatingActionButtonMargin,
      _ => bottomInset + kFloatingActionButtonMargin,
    };

    return Stack(
      children: [
        Semantics(
          explicitChildNodes: true,
          child: RepaintBoundary(
            key: _captureKey,
            child: widget.child,
          ),
        ),
        if (isAnnotating)
          Positioned.fill(
            child: _buildLiveAnnotationOverlay(context),
          ),
        AnimatedPositioned(
          duration: kIsWeb ? Duration.zero : const Duration(milliseconds: 280),
          curve: Curves.easeInOutCubic,
          right: rightInset + kFloatingActionButtonMargin,
          bottom: bottomOffset,
          child: IgnorePointer(
            ignoring: !showButton,
            child: AnimatedOpacity(
              opacity: showButton ? 1.0 : 0.0,
              duration: kIsWeb
                  ? Duration.zero
                  : const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              child: AnimatedScale(
                scale: showButton ? 1.0 : 0.8,
                duration: kIsWeb
                    ? Duration.zero
                    : const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                child: _GlobalFeedbackButton(onPressed: _onFeedbackPressed),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _GlobalFeedbackButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _GlobalFeedbackButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isBn = Localizations.localeOf(context).languageCode == 'bn';
    final bgColor = isDark ? AppColors.tertiaryFixed : AppColors.tertiary;
    final fgColor = isDark ? const Color(0xFF1F1A07) : Colors.white;

    return Focus(
      canRequestFocus: false,
      descendantsAreFocusable: false,
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        button: true,
        label: isBn ? 'সংশোধন বা মতামত দিন' : 'Report feedback',
        onTap: onPressed,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: onPressed,
          child: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: bgColor,
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: isDark ? 0.5 : 0.85),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.22),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(
              Icons.feedback_outlined,
              color: fgColor,
              size: 22,
            ),
          ),
        ),
      ),
    );
  }
}
