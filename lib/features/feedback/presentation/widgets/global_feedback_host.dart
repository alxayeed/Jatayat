import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/providers/settings_provider.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/styles/app_colors.dart';
import '../../domain/entities/feedback_submission.dart';
import '../providers/feedback_providers.dart';
import 'report_fix_entry.dart';

/// Hosts a fixed (non-draggable) global feedback button above the entire
/// navigator and its overlays.
///
/// Key UX guarantees:
/// - Wraps the navigator subtree in a [RepaintBoundary] so tapping the button
///   captures the exact current frame — including open `OverlayPortal` stop
///   suggestions, dialogs, and snackbars.
/// - Button uses `canRequestFocus: false` and sits above the route tree, so
///   tapping it never unfocuses a search field or dismisses open suggestions.
/// - Excludes itself from the captured screenshot because it is a sibling
///   outside the [RepaintBoundary].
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

class _GlobalFeedbackHostState extends ConsumerState<GlobalFeedbackHost> {
  final GlobalKey _captureKey = GlobalKey();
  bool _isOpening = false;
  String _currentPath = '';

  @override
  void initState() {
    super.initState();
    _syncCurrentPath();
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
    widget.router.routerDelegate.removeListener(_onRouteChanged);
    super.dispose();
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
        _currentPath == AppRoutes.onboarding;
  }

  bool get _isShellRoute {
    return _currentPath == AppRoutes.fareSearch ||
        _currentPath == AppRoutes.routeExplorer ||
        _currentPath == AppRoutes.documents ||
        _currentPath == AppRoutes.bookmarks;
  }

  Future<Uint8List?> _captureCurrentScreen() async {
    try {
      final renderObject = _captureKey.currentContext?.findRenderObject();
      if (renderObject is! RenderRepaintBoundary) return null;
      final width = renderObject.size.width;
      final dpr = MediaQuery.maybeDevicePixelRatioOf(context) ?? 2.0;
      final targetRatio = width > 0 ? (1080.0 / width).clamp(1.0, dpr) : 1.5;
      final image = await renderObject.toImage(pixelRatio: targetRatio);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      return data?.buffer.asUint8List();
    } catch (_) {
      return null;
    }
  }

  String _screenLabelFromPath(String path) {
    if (path.isEmpty) return 'app';
    if (path.startsWith(AppRoutes.routeDetails)) return 'route_details';
    final clean = path.startsWith('/') ? path.substring(1) : path;
    return clean.replaceAll('-', '_').replaceAll('/', '_');
  }

  Future<void> _onFeedbackPressed() async {
    if (_isOpening) return;
    setState(() => _isOpening = true);

    try {
      final navContext = rootNavigatorKey.currentContext;
      if (navContext == null) return;

      // Capture synchronously BEFORE opening any sheet so open search
      // suggestions / overlays are preserved verbatim in the screenshot.
      final capturedBytes = await _captureCurrentScreen();

      final registry = ref.read(feedbackContextRegistryProvider);
      final registered = registry.resolveCurrent();
      final region = ref.read(settingsProvider).selectedRegion.value;

      final currentPath = _readPath();
      final baseContext = registered ??
          FeedbackContext(
            sourceScreen: _screenLabelFromPath(currentPath),
            region: region,
          );

      // Avoid passing a blank PlatformView capture for full-screen map routes;
      // GuidedFeedbackScreen uses MapLibreMapController.takeSnapshot() there.
      final isLiveMapRoute = currentPath == AppRoutes.routeMap ||
          currentPath == AppRoutes.mapStopPicker;
      final enriched = baseContext.copyWith(
        preCapturedScreenshot: isLiveMapRoute ? null : capturedBytes,
      );

      if (!navContext.mounted) return;
      await showReportFixSheet(navContext, enriched);
    } finally {
      if (mounted) {
        setState(() => _isOpening = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final showButton = !_isHiddenRoute && !_isOpening;
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    final baseBottom = switch (_currentPath) {
      AppRoutes.pdfViewer => 148.0,
      _ when _isShellRoute => 102.0,
      _ => 92.0,
    };
    final bottomOffset =
        (keyboardInset > 0 ? keyboardInset + 16.0 : bottomInset + baseBottom);

    return Stack(
      children: [
        Semantics(
          explicitChildNodes: true,
          child: RepaintBoundary(
            key: _captureKey,
            child: widget.child,
          ),
        ),
        if (showButton)
          Positioned(
            right: 16,
            bottom: bottomOffset,
            child: _GlobalFeedbackButton(onPressed: _onFeedbackPressed),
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

    // Never request focus so tapping this button does not unfocus active text
    // fields or dismiss open stop-suggestion dropdowns.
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
