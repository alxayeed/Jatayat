import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image/image.dart' as img;
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../../core/config/map_config.dart';
import '../../../../core/geo/geo_math.dart';
import '../../../../core/geo/geo_point.dart';
import '../../../../core/geo/map_camera_bounds.dart';
import '../../../../core/styles/app_colors.dart';
import '../../domain/entities/feedback_submission.dart';
import '../providers/feedback_providers.dart';
import '../widgets/feedback_annotation_widgets.dart';

/// Guided 2-step community correction screen:
/// - For `missingStop` & `wrongStopLocation`: live MapLibre pin placement
///   capturing exact coordinates + annotated snapshot.
/// - For `wrongRoutePath`: transparent drawing canvas directly on top of the
///   live map capturing **both** the annotated screenshot AND real GeoJSON
///   `(lat, lng)` strokes via `MapLibreMapController.toLatLng()`.
/// - Final step: optional bus operator, short note, and optional thank-you email.
class GuidedFeedbackScreen extends ConsumerStatefulWidget {
  final FeedbackContext feedbackContext;
  final FeedbackType type;

  const GuidedFeedbackScreen({
    super.key,
    required this.feedbackContext,
    required this.type,
  });

  @override
  ConsumerState<GuidedFeedbackScreen> createState() =>
      _GuidedFeedbackScreenState();
}

class _GuidedFeedbackScreenState extends ConsumerState<GuidedFeedbackScreen> {
  final _nameController = TextEditingController();
  final _operatorController = TextEditingController();
  final _noteController = TextEditingController();
  final _emailController = TextEditingController();
  final GlobalKey _mapBoxKey = GlobalKey();

  MapLibreMapController? _mapController;
  bool _styleLoaded = false;

  // Step control: map step first for spatial types, straight to form otherwise.
  late bool _isFormStep;
  bool _isDrawMode = false; // Only used for wrongRoutePath; start pannable
  bool _isCapturing = false;
  bool _isSubmitting = false;

  // Spatial capture state
  late GeoPoint _pinCenter;
  String? _selectedStopId;
  String? _afterStopId;
  final List<List<Offset>> _screenStrokes = [];
  final List<List<GeoPoint>> _geoStrokes = [];
  final ValueNotifier<int> _strokeRevision = ValueNotifier<int>(0);
  Uint8List? _capturedScreenshot;
  String? _emailError;
  String? _formError;

  // Screenshot annotation state (used for non-map screens captured globally).
  img.Image? _decodedPreCapture;
  final List<List<Offset>> _screenshotStrokes = [];
  final ValueNotifier<int> _screenshotStrokeRevision = ValueNotifier<int>(0);
  final TransformationController _screenshotTransformController =
      TransformationController();
  final GlobalKey _screenshotBoxKey = GlobalKey();

  bool get _isLiveMapContext =>
      widget.feedbackContext.initialCameraCenter != null &&
      (widget.feedbackContext.sourceScreen == 'route_map' ||
          widget.feedbackContext.sourceScreen == 'route_explorer');

  bool get _usesDrawMapMode =>
      widget.type == FeedbackType.wrongRoutePath ||
      (widget.type == FeedbackType.other && _isLiveMapContext);

  bool get _needsMapStep =>
      !widget.feedbackContext.startAtForm &&
      (widget.type == FeedbackType.missingStop ||
          widget.type == FeedbackType.wrongStopLocation ||
          _usesDrawMapMode);

  bool get _needsScreenshotStep =>
      !widget.feedbackContext.startAtForm &&
      !_needsMapStep &&
      widget.feedbackContext.preCapturedScreenshot != null;

  bool get _noteRequired =>
      !_needsMapStep && !widget.feedbackContext.hasAnnotatedStrokes;

  FeedbackStopOption? get _selectedStop {
    final id = _selectedStopId;
    if (id == null) return null;
    for (final s in widget.feedbackContext.routeStops) {
      if (s.stopId == id) return s;
    }
    return null;
  }

  bool get _hasSavedCamera =>
      widget.feedbackContext.initialCameraCenter != null &&
      widget.feedbackContext.initialCameraZoom != null;

  @override
  void initState() {
    super.initState();
    _isFormStep =
        widget.feedbackContext.startAtForm ||
        (!_needsMapStep && !_needsScreenshotStep);
    // Start wrongRoutePath in pan/zoom mode so users can move and zoom freely
    // before switching to drawing strokes.
    _isDrawMode = false;
    if (widget.feedbackContext.initialGeoStrokes.isNotEmpty) {
      _geoStrokes.addAll(
        widget.feedbackContext.initialGeoStrokes
            .map((s) => List<GeoPoint>.of(s)),
      );
    }
    if (widget.feedbackContext.preCapturedScreenshot != null) {
      _capturedScreenshot = widget.feedbackContext.preCapturedScreenshot;
      if (_needsScreenshotStep) {
        _decodedPreCapture =
            img.decodeImage(widget.feedbackContext.preCapturedScreenshot!);
      }
    }
    _pinCenter = widget.feedbackContext.initialCameraCenter ??
        widget.feedbackContext.initialCenter ??
        const GeoPoint(23.7574, 90.3899);

    if (widget.type == FeedbackType.wrongStopLocation) {
      _selectedStopId = widget.feedbackContext.preselectedStopId ??
          _firstMappedStopId(widget.feedbackContext.routeStops);
      final s = _selectedStop;
      if (s != null && s.hasCoordinates) {
        _pinCenter = GeoPoint(s.lat!, s.lng!);
      }
    } else if (widget.type == FeedbackType.missingStop &&
        widget.feedbackContext.routeStops.isNotEmpty) {
      _afterStopId = widget.feedbackContext.originStopId ??
          widget.feedbackContext.routeStops.first.stopId;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _operatorController.dispose();
    _noteController.dispose();
    _emailController.dispose();
    _strokeRevision.dispose();
    _screenshotStrokeRevision.dispose();
    _screenshotTransformController.dispose();
    _mapController = null;
    super.dispose();
  }

  String? _firstMappedStopId(List<FeedbackStopOption> stops) {
    for (final s in stops) {
      if (s.hasCoordinates) return s.stopId;
    }
    return stops.isNotEmpty ? stops.first.stopId : null;
  }

  Future<void> _onMapCreated(MapLibreMapController controller) async {
    _mapController = controller;
    await ensureWebMapResized(controller);
  }

  Future<void> _onStyleLoaded() async {
    _styleLoaded = true;
    if (_usesDrawMapMode &&
        !_hasSavedCamera &&
        widget.feedbackContext.polylinePoints.length >= 2) {
      await _fitInitialPolyline();
    }
    await _redrawMapContext();
  }

  Future<void> _redrawMapContext() async {
    final controller = _mapController;
    if (controller == null || !_styleLoaded) return;
    try {
      await controller.clearLines();
      await controller.clearCircles();

      final pts = widget.feedbackContext.polylinePoints;
      if (pts.length >= 2) {
        await controller.addLine(
          LineOptions(
            geometry: pts.map((p) => LatLng(p.lat, p.lng)).toList(),
            lineColor: '#0F7B2D',
            lineWidth: 4.5,
            lineOpacity: 0.85,
            lineJoin: 'round',
          ),
        );
      }

      for (final s in widget.feedbackContext.routeStops) {
        if (!s.hasCoordinates) continue;
        final isTarget = widget.type == FeedbackType.wrongStopLocation &&
            s.stopId == _selectedStopId;
        await controller.addCircle(
          CircleOptions(
            geometry: LatLng(s.lat!, s.lng!),
            circleRadius: isTarget ? 9.0 : 5.0,
            circleColor: isTarget
                ? '#D93025'
                : (s.isOfficial ? '#0F7B2D' : '#FFD600'),
            circleStrokeColor: '#FFFFFF',
            circleStrokeWidth: isTarget ? 2.8 : 1.5,
          ),
        );
      }
    } catch (_) {
      // Ignore transient map teardown exceptions.
    }
  }

  Future<void> _fitInitialPolyline() async {
    final controller = _mapController;
    final pts = widget.feedbackContext.polylinePoints;
    if (controller == null || pts.length < 2) return;
    final box = _mapBoxKey.currentContext?.findRenderObject() as RenderBox?;
    try {
      await fitMapToPoints(
        controller,
        pts,
        viewportSize:
            box?.hasSize == true ? box!.size : MediaQuery.maybeSizeOf(context),
        padding: const EdgeInsets.fromLTRB(44, 56, 44, 56),
        animate: false,
      );
    } catch (_) {}
  }

  Future<void> _selectStopToFix(FeedbackStopOption stop) async {
    setState(() => _selectedStopId = stop.stopId);
    await _redrawMapContext();
    if (stop.hasCoordinates && _mapController != null) {
      final target = GeoPoint(stop.lat!, stop.lng!);
      setState(() => _pinCenter = target);
      try {
        await _mapController!.animateCamera(
          CameraUpdate.newLatLngZoom(LatLng(stop.lat!, stop.lng!), 15.5),
        );
      } catch (_) {}
    }
  }

  void _onDrawStart(DragStartDetails details) {
    final wasEmpty = _screenStrokes.isEmpty;
    _screenStrokes.add([details.localPosition]);
    _geoStrokes.add([]);
    _strokeRevision.value++;
    // Only rebuild the toolbar when Undo/Clear first become visible so the
    // MapLibre PlatformView is never rebuilt or resized mid-stroke.
    if (wasEmpty) {
      setState(() {});
    }
    _recordGeoPoint(details.localPosition, _geoStrokes.length - 1);
  }

  void _onDrawUpdate(DragUpdateDetails details) {
    if (_screenStrokes.isEmpty) return;
    final stroke = _screenStrokes.last;
    if (stroke.isNotEmpty && (stroke.last - details.localPosition).distance < 6) {
      return;
    }
    stroke.add(details.localPosition);
    _strokeRevision.value++;
    _recordGeoPoint(details.localPosition, _geoStrokes.length - 1);
  }

  Future<void> _recordGeoPoint(Offset localPos, int strokeIdx) async {
    final controller = _mapController;
    if (controller == null || strokeIdx < 0 || strokeIdx >= _geoStrokes.length) {
      return;
    }
    try {
      // maplibre_gl 0.28.2 expects logical pixels relative to map top-left.
      final latLng = await controller.toLatLng(
        math.Point<double>(localPos.dx, localPos.dy),
      );
      if (isInsideBangladesh(latLng.latitude, latLng.longitude) &&
          strokeIdx < _geoStrokes.length) {
        _geoStrokes[strokeIdx].add(
          GeoPoint(latLng.latitude, latLng.longitude),
        );
      }
    } catch (_) {
      // Ignore projection errors if widget is tearing down.
    }
  }

  Future<void> _captureAndProceed() async {
    if (_isCapturing) return;
    final isBn = Localizations.localeOf(context).languageCode == 'bn';
    if (widget.type == FeedbackType.wrongRoutePath && _screenStrokes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isBn
                ? 'ব্রাশ আইকনে চেপে ম্যাপের উপর অন্তত একটি সঠিক পথ আঁকুন'
                : 'Tap the brush icon and trace the corrected road first',
          ),
        ),
      );
      return;
    }

    setState(() => _isCapturing = true);
    try {
      Uint8List? snapshot;
      final controller = _mapController;
      if (controller != null) {
        try {
          if (kIsWeb) {
            await ensureWebMapResized(controller);
          }
          final raw = await controller.takeSnapshot();
          final box =
              _mapBoxKey.currentContext?.findRenderObject() as RenderBox?;
          // On Web, `takeSnapshot()` already captures WebGL lines and circles,
          // so only composite them on mobile (where native snapshots omit them).
          final projectedPolyline = kIsWeb
              ? const <Offset>[]
              : await _projectPointsToScreen(
                  controller,
                  widget.feedbackContext.polylinePoints,
                );
          final mappedStops = widget.feedbackContext.routeStops
              .where((s) => s.hasCoordinates)
              .toList();
          final projectedStops = kIsWeb
              ? const <Offset>[]
              : await _projectPointsToScreen(
                  controller,
                  mappedStops.map((s) => GeoPoint(s.lat!, s.lng!)).toList(),
                );
          snapshot = _annotateAndCompressSnapshot(
            raw,
            widgetSize: box?.size,
            projectedPolyline: projectedPolyline,
            mappedStops: mappedStops,
            projectedStops: projectedStops,
          );
        } catch (_) {
          // Graceful fallback: still submit real lat/lng & GeoJSON stroke.
          snapshot = null;
        }
      }
      if (!mounted) return;
      setState(() {
        _capturedScreenshot = snapshot;
        _isFormStep = true;
      });
    } finally {
      if (mounted) setState(() => _isCapturing = false);
    }
  }

  Future<List<Offset>> _projectPointsToScreen(
    MapLibreMapController controller,
    List<GeoPoint> points,
  ) async {
    if (points.isEmpty) return const [];
    try {
      final projected = await controller.toScreenLocationBatch(
        points.map((p) => LatLng(p.lat, p.lng)),
      );
      return projected
          .map((p) => Offset(p.x.toDouble(), p.y.toDouble()))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> _captureScreenshotAnnotationAndProceed() async {
    if (_isCapturing) return;
    setState(() => _isCapturing = true);
    try {
      final base = _decodedPreCapture ??
          img.decodeImage(widget.feedbackContext.preCapturedScreenshot!);
      final box =
          _screenshotBoxKey.currentContext?.findRenderObject() as RenderBox?;
      final widgetSize = box?.size;
      Uint8List? result;
      if (base != null) {
        final copy = base.clone();
        if (widgetSize != null &&
            widgetSize.width > 0 &&
            widgetSize.height > 0 &&
            _screenshotStrokes.isNotEmpty) {
          final scaleX = copy.width / widgetSize.width;
          final scaleY = copy.height / widgetSize.height;
          drawFeedbackStrokesOnImage(copy, _screenshotStrokes, scaleX, scaleY);
        }
        final resized =
            copy.width > 1080 ? img.copyResize(copy, width: 1080) : copy;
        result = Uint8List.fromList(img.encodeJpg(resized, quality: 78));
      }

      // Project freehand strokes over a live-captured map screenshot into real
      // GeoJSON (lat, lng) coordinates so reviews have exact geographic points.
      final projection = widget.feedbackContext.screenshotMapProjection;
      final projectedStrokes = <List<GeoPoint>>[];
      if (projection != null &&
          widgetSize != null &&
          widgetSize.width > 0 &&
          widgetSize.height > 0) {
        for (final stroke in _screenshotStrokes) {
          final geo = <GeoPoint>[];
          for (final pt in stroke) {
            final gp = projection.toGeoPoint(
              pt.dx / widgetSize.width,
              pt.dy / widgetSize.height,
            );
            if (gp != null) geo.add(gp);
          }
          if (geo.length >= 2) projectedStrokes.add(geo);
        }
      }

      if (!mounted) return;
      setState(() {
        _geoStrokes
          ..clear()
          ..addAll(projectedStrokes);
        _capturedScreenshot = result ?? widget.feedbackContext.preCapturedScreenshot;
        _isFormStep = true;
      });
    } finally {
      if (mounted) setState(() => _isCapturing = false);
    }
  }

  /// Composites route overlays (which MapLibre `takeSnapshot()` omits on
  /// Android), plus the user's drawn stroke(s) or pin marker, onto the real
  /// snapshot and compresses it to a compact JPEG (<= 1080px wide).
  Uint8List? _annotateAndCompressSnapshot(
    Uint8List rawBytes, {
    Size? widgetSize,
    List<Offset> projectedPolyline = const [],
    List<FeedbackStopOption> mappedStops = const [],
    List<Offset> projectedStops = const [],
  }) {
    final decoded = img.decodeImage(rawBytes);
    if (decoded == null) return null;

    if (widgetSize != null && widgetSize.width > 0 && widgetSize.height > 0) {
      final scaleX = decoded.width / widgetSize.width;
      final scaleY = decoded.height / widgetSize.height;

      // 1) Draw route polyline (MapLibre takeSnapshot renders base tiles only).
      if (projectedPolyline.length >= 2) {
        final routeOutline = img.ColorRgba8(255, 255, 255, 200);
        final routeGreen = img.ColorRgba8(15, 123, 45, 225);
        for (var i = 1; i < projectedPolyline.length; i++) {
          final x1 = (projectedPolyline[i - 1].dx * scaleX).round();
          final y1 = (projectedPolyline[i - 1].dy * scaleY).round();
          final x2 = (projectedPolyline[i].dx * scaleX).round();
          final y2 = (projectedPolyline[i].dy * scaleY).round();
          img.drawLine(
            decoded,
            x1: x1,
            y1: y1,
            x2: x2,
            y2: y2,
            color: routeOutline,
            thickness: 9,
          );
          img.drawLine(
            decoded,
            x1: x1,
            y1: y1,
            x2: x2,
            y2: y2,
            color: routeGreen,
            thickness: 6,
          );
        }
      }

      // 2) Draw stop dots on top of polyline.
      final count = math.min(mappedStops.length, projectedStops.length);
      for (var i = 0; i < count; i++) {
        final stop = mappedStops[i];
        final pt = projectedStops[i];
        final cx = (pt.dx * scaleX).round();
        final cy = (pt.dy * scaleY).round();
        if (cx < -20 ||
            cx > decoded.width + 20 ||
            cy < -20 ||
            cy > decoded.height + 20) {
          continue;
        }
        final isTarget = widget.type == FeedbackType.wrongStopLocation &&
            stop.stopId == _selectedStopId;
        final outerR = isTarget ? 12 : 8;
        final innerR = isTarget ? 9 : 6;
        final dotColor = isTarget
            ? img.ColorRgba8(217, 48, 37, 255)
            : (stop.isOfficial
                ? img.ColorRgba8(15, 123, 45, 255)
                : img.ColorRgba8(255, 214, 0, 255));
        img.fillCircle(
          decoded,
          x: cx,
          y: cy,
          radius: outerR,
          color: img.ColorRgba8(255, 255, 255, 255),
        );
        img.fillCircle(decoded, x: cx, y: cy, radius: innerR, color: dotColor);
      }

      // 3) Draw user's correction strokes (wrongRoutePath / live-map mark).
      if (_usesDrawMapMode) {
        drawFeedbackStrokesOnImage(decoded, _screenStrokes, scaleX, scaleY);
      }
    }

    if (widget.type == FeedbackType.missingStop ||
        widget.type == FeedbackType.wrongStopLocation) {
      final cx = decoded.width ~/ 2;
      final cy = decoded.height ~/ 2;
      final pinColor = widget.type == FeedbackType.missingStop
          ? img.ColorRgba8(15, 123, 45, 255)
          : img.ColorRgba8(25, 118, 210, 255);
      img.fillCircle(
        decoded,
        x: cx,
        y: cy,
        radius: 18,
        color: img.ColorRgba8(255, 255, 255, 255),
      );
      img.fillCircle(decoded, x: cx, y: cy, radius: 13, color: pinColor);
    }

    final resized = decoded.width > 1080
        ? img.copyResize(decoded, width: 1080)
        : decoded;
    return Uint8List.fromList(img.encodeJpg(resized, quality: 76));
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    final isBn = Localizations.localeOf(context).languageCode == 'bn';
    final email = _emailController.text.trim();
    final stopName = _nameController.text.trim();
    final note = _noteController.text.trim();

    setState(() {
      _emailError = null;
      _formError = null;
    });

    if (widget.type == FeedbackType.missingStop && stopName.isEmpty) {
      setState(() {
        _formError = isBn
            ? 'অনুগ্রহ করে মিসিং স্টপের নাম লিখুন'
            : 'Please enter the missing stop name';
      });
      return;
    }
    if (_noteRequired && note.isEmpty) {
      setState(() {
        _formError = isBn
            ? 'অনুগ্রহ করে সংক্ষিপ্ত বিবরণ লিখুন'
            : 'Please add a short description';
      });
      return;
    }
    if (email.isNotEmpty && !isValidFeedbackEmail(email)) {
      setState(() {
        _emailError = isBn
            ? 'সঠিক ইমেইল ঠিকানা লিখুন অথবা খালি রাখুন'
            : 'Enter a valid email address or leave it blank';
      });
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final repo = ref.read(feedbackRepositoryProvider);
      final deviceHash = await repo.getOrCreateDeviceHash();
      final watermark = await repo.getCurrentRevisionWatermark();
      String? appVersion;
      try {
        final info = await PackageInfo.fromPlatform();
        appVersion = '${info.version}+${info.buildNumber}';
      } catch (_) {}

      final selected = _selectedStop;
      final isPinMode = widget.type == FeedbackType.missingStop ||
          widget.type == FeedbackType.wrongStopLocation;
      final containsBangla = RegExp(r'[\u0980-\u09FF]').hasMatch(stopName);

      final submission = FeedbackSubmission(
        id: generateFeedbackUuid(),
        type: widget.type,
        sourceScreen: widget.feedbackContext.sourceScreen,
        region: widget.feedbackContext.region,
        deviceHash: deviceHash,
        routeId: widget.feedbackContext.routeId,
        routeCode: widget.feedbackContext.routeCode,
        stopId: widget.type == FeedbackType.wrongStopLocation
            ? _selectedStopId
            : null,
        afterStopId:
            widget.type == FeedbackType.missingStop ? _afterStopId : null,
        originStopId: widget.feedbackContext.originStopId,
        destStopId: widget.feedbackContext.destStopId,
        suggestedNameBn: widget.type == FeedbackType.missingStop && containsBangla
            ? stopName
            : null,
        suggestedNameEn:
            widget.type == FeedbackType.missingStop && !containsBangla
                ? stopName
                : null,
        currentLat: selected?.lat,
        currentLng: selected?.lng,
        suggestedLat: isPinMode ? _pinCenter.lat : null,
        suggestedLng: isPinMode ? _pinCenter.lng : null,
        drawnPathGeoJson: _geoStrokes.isNotEmpty
            ? buildDrawnPathGeoJson(_geoStrokes)
            : null,
        screenshotBytes: _capturedScreenshot,
        busOperator: _operatorController.text.trim(),
        note: note,
        contactEmail: email.isEmpty ? null : email,
        appVersion: appVersion,
        dbRevisionWatermark: watermark,
      );

      final status = await repo.submitFeedback(submission);
      ref.invalidate(pendingFeedbackCountProvider);
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            status == FeedbackSubmitStatus.sent
                ? (isBn
                    ? 'ধন্যবাদ! আপনার পরামর্শ সফলভাবে পাঠানো হয়েছে।'
                    : 'Thank you! Your feedback has been submitted.')
                : (isBn
                    ? 'অফলাইনে সংরক্ষিত হয়েছে — ইন্টারনেট পেলেই স্বয়ংক্রিয়ভাবে পাঠানো হবে।'
                    : 'Saved offline — we will send it automatically when you are back online.'),
          ),
        ),
      );
      Navigator.of(context).pop(status);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  String _titleForType(bool isBn) {
    return switch (widget.type) {
      FeedbackType.missingStop => isBn ? 'মিসিং স্টপ চিহ্নিত করুন' : 'Mark missing stop',
      FeedbackType.wrongStopLocation =>
        isBn ? 'স্টপের সঠিক পিন দিন' : 'Fix stop location',
      FeedbackType.wrongRoutePath =>
        isBn ? 'সঠিক পথ এঁকে দেখান' : 'Draw corrected path',
      FeedbackType.wrongFareOrProof =>
        isBn ? 'ভাড়া বা রুট তথ্য' : 'Report fare or route info',
      FeedbackType.other => isBn ? 'মতামত পাঠান' : 'Share feedback',
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isBn = Localizations.localeOf(context).languageCode == 'bn';

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _titleForType(isBn),
          style: theme.appBarTheme.titleTextStyle?.copyWith(
            fontFamily: isBn ? 'HindSiliguri' : null,
            fontSize: 18,
          ),
        ),
        actions: [
          if ((_needsMapStep || _needsScreenshotStep) && _isFormStep)
            TextButton(
              onPressed: () => setState(() => _isFormStep = false),
              child: Text(
                _needsMapStep
                    ? (isBn ? 'ম্যাপে ফিরুন' : 'Edit map')
                    : (isBn ? 'দাগ দিন' : 'Edit image'),
              ),
            ),
        ],
      ),
      body: _isFormStep
          ? _buildFormStep(theme, isBn)
          : (_needsScreenshotStep
              ? _buildScreenshotAnnotateStep(theme, isBn)
              : _buildMapStep(theme, isBn)),
    );
  }

  Widget _buildScreenshotAnnotateStep(ThemeData theme, bool isBn) {
    final decoded = _decodedPreCapture;
    final rawBytes = widget.feedbackContext.preCapturedScreenshot!;
    final aspectRatio = (decoded != null && decoded.height > 0)
        ? decoded.width / decoded.height
        : 9 / 19.5;

    return Column(
      children: [
        // Fixed-height single-row icon bar matching wrongRoutePath so pan/zoom
        // is always active when the brush is unselected and showing Undo/Clear
        // never shifts the canvas.
        Container(
          width: double.infinity,
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerLowest,
            border: Border(
              bottom: BorderSide(color: theme.colorScheme.outlineVariant),
            ),
          ),
          child: Row(
            children: [
              FeedbackToolbarIconButton(
                icon: Icons.brush_rounded,
                tooltip: _isDrawMode
                    ? (isBn
                        ? 'আঁকার মোড চালু (বন্ধ করে সরান)'
                        : 'Drawing on (tap to pan)')
                    : (isBn ? 'স্ক্রিনে দাগ দিন' : 'Draw on screen'),
                active: _isDrawMode,
                onPressed: () => setState(() => _isDrawMode = !_isDrawMode),
              ),
              if (!_isDrawMode) ...[
                const SizedBox(width: 8),
                FeedbackToolbarIconButton(
                  icon: Icons.fit_screen_rounded,
                  tooltip: isBn ? 'পুরো স্ক্রিন দেখুন' : 'Fit screen',
                  onPressed: () =>
                      _screenshotTransformController.value = Matrix4.identity(),
                ),
              ],
              const Spacer(),
              if (_screenshotStrokes.isNotEmpty) ...[
                FeedbackToolbarIconButton(
                  icon: Icons.undo_rounded,
                  tooltip: isBn ? 'পূর্বাবস্থা' : 'Undo',
                  onPressed: () {
                    final hadOne = _screenshotStrokes.length == 1;
                    _screenshotStrokes.removeLast();
                    _screenshotStrokeRevision.value++;
                    if (hadOne) setState(() {});
                  },
                ),
                const SizedBox(width: 8),
                FeedbackToolbarIconButton(
                  icon: Icons.delete_outline_rounded,
                  tooltip: isBn ? 'সব মুছুন' : 'Clear',
                  onPressed: () {
                    _screenshotStrokes.clear();
                    _screenshotStrokeRevision.value++;
                    setState(() {});
                  },
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: Container(
            width: double.infinity,
            color: theme.colorScheme.surfaceContainerHighest,
            child: LayoutBuilder(
              builder: (context, constraints) {
                const padding = 12.0;
                final maxW = math.max(1.0, constraints.maxWidth - padding * 2);
                final maxH = math.max(1.0, constraints.maxHeight - padding * 2);
                var w = maxW;
                var h = w / aspectRatio;
                if (h > maxH) {
                  h = maxH;
                  w = h * aspectRatio;
                }

                Offset clampPt(Offset p) => Offset(
                      p.dx.clamp(0.0, w),
                      p.dy.clamp(0.0, h),
                    );

                return InteractiveViewer(
                  transformationController: _screenshotTransformController,
                  panEnabled: !_isDrawMode,
                  scaleEnabled: !_isDrawMode,
                  minScale: 1.0,
                  maxScale: 5.0,
                  boundaryMargin: const EdgeInsets.all(32),
                  clipBehavior: Clip.hardEdge,
                  child: Center(
                    child: SizedBox(
                      key: _screenshotBoxKey,
                      width: w,
                      height: h,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.16),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.memory(rawBytes, fit: BoxFit.fill),
                              IgnorePointer(
                                ignoring: !_isDrawMode,
                                child: RepaintBoundary(
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onPanStart: (details) {
                                      final wasEmpty =
                                          _screenshotStrokes.isEmpty;
                                      _screenshotStrokes
                                          .add([clampPt(details.localPosition)]);
                                      _screenshotStrokeRevision.value++;
                                      if (wasEmpty) setState(() {});
                                    },
                                    onPanUpdate: (details) {
                                      if (_screenshotStrokes.isEmpty) return;
                                      final pt = clampPt(details.localPosition);
                                      final last = _screenshotStrokes.last;
                                      if (last.isNotEmpty &&
                                          (last.last - pt).distance < 5) {
                                        return;
                                      }
                                      last.add(pt);
                                      _screenshotStrokeRevision.value++;
                                    },
                                    child: ValueListenableBuilder<int>(
                                      valueListenable:
                                          _screenshotStrokeRevision,
                                      builder: (_, _, _) => CustomPaint(
                                        painter: FeedbackStrokePainter(
                                          strokes: _screenshotStrokes,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        SafeArea(
          top: false,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerLowest,
              border: Border(
                top: BorderSide(color: theme.colorScheme.outlineVariant),
              ),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final hint = SizedBox(
                  height: 36,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      _isDrawMode
                          ? (isBn
                              ? 'সমস্যার জায়গাটিতে দাগ দিন। সরাতে বা জুম করতে আবার ব্রাশ আইকন চাপুন।'
                              : 'Highlight the issue. Tap the brush icon again to pan or zoom.')
                          : (isBn
                              ? 'প্রথমে জুম ও সরিয়ে নিন, তারপর ব্রাশ আইকনে চেপে দাগ দিন (ঐচ্ছিক)।'
                              : 'Pan and zoom freely, then tap the brush icon to draw (optional).'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontFamily: isBn ? 'HindSiliguri' : null,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                );
                final continueButton = FilledButton.icon(
                  onPressed: _isCapturing
                      ? null
                      : _captureScreenshotAnnotationAndProceed,
                  icon: _isCapturing
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.arrow_forward_rounded),
                  label: Text(isBn ? 'পরবর্তী ধাপ' : 'Continue'),
                );

                if (constraints.maxWidth >= 600) {
                  return Row(
                    children: [
                      Expanded(child: hint),
                      const SizedBox(width: 16),
                      continueButton,
                    ],
                  );
                }

                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    hint,
                    const SizedBox(height: 10),
                    SizedBox(width: double.infinity, child: continueButton),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMapStep(ThemeData theme, bool isBn) {
    final selected = _selectedStop;
    final movedMeters = (widget.type == FeedbackType.wrongStopLocation &&
            selected != null &&
            selected.hasCoordinates)
        ? (haversineDistanceKm(
                  GeoPoint(selected.lat!, selected.lng!),
                  _pinCenter,
                ) *
                1000)
            .round()
        : null;

    return Column(
      children: [
        if (widget.type == FeedbackType.wrongStopLocation &&
            widget.feedbackContext.routeStops.isNotEmpty)
          SizedBox(
            height: 50,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              scrollDirection: Axis.horizontal,
              itemCount: widget.feedbackContext.routeStops.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final stop = widget.feedbackContext.routeStops[i];
                final isSelected = stop.stopId == _selectedStopId;
                return ChoiceChip(
                  label: Text(
                    stop.localizedName(isBn: isBn),
                    style: TextStyle(
                      fontFamily: isBn ? 'HindSiliguri' : null,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                  selected: isSelected,
                  onSelected: (_) => _selectStopToFix(stop),
                );
              },
            ),
          ),
        if (_usesDrawMapMode)
          // Fixed-height single-row icon bar outside the MapLibre Stack so
          // WebGL HtmlElementView never intercepts clicks AND adding Undo/Clear
          // never resizes the native map view (which causes a blink/refresh).
          Container(
            width: double.infinity,
            height: 52,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerLowest,
              border: Border(
                bottom: BorderSide(color: theme.colorScheme.outlineVariant),
              ),
            ),
            child: Row(
              children: [
                FeedbackToolbarIconButton(
                  icon: Icons.brush_rounded,
                  tooltip: _isDrawMode
                      ? (isBn ? 'আঁকার মোড চালু (বন্ধ করে সরান)' : 'Drawing on (tap to pan)')
                      : (widget.type == FeedbackType.wrongRoutePath
                          ? (isBn ? 'সঠিক পথ আঁকুন' : 'Draw path')
                          : (isBn ? 'ম্যাপে দাগ দিন' : 'Mark on map')),
                  active: _isDrawMode,
                  onPressed: () => setState(() => _isDrawMode = !_isDrawMode),
                ),
                if (!_isDrawMode &&
                    widget.feedbackContext.polylinePoints.length >= 2) ...[
                  const SizedBox(width: 8),
                  FeedbackToolbarIconButton(
                    icon: Icons.fit_screen_rounded,
                    tooltip: isBn ? 'পুরো রুট দেখুন' : 'Fit route',
                    onPressed: _fitInitialPolyline,
                  ),
                ],
                const Spacer(),
                if (_screenStrokes.isNotEmpty) ...[
                  FeedbackToolbarIconButton(
                    icon: Icons.undo_rounded,
                    tooltip: isBn ? 'পূর্বাবস্থা' : 'Undo',
                    onPressed: () {
                      final hadOne = _screenStrokes.length == 1;
                      _screenStrokes.removeLast();
                      if (_geoStrokes.isNotEmpty) _geoStrokes.removeLast();
                      _strokeRevision.value++;
                      if (hadOne) setState(() {});
                    },
                  ),
                  const SizedBox(width: 8),
                  FeedbackToolbarIconButton(
                    icon: Icons.delete_outline_rounded,
                    tooltip: isBn ? 'সব মুছুন' : 'Clear',
                    onPressed: () {
                      _screenStrokes.clear();
                      _geoStrokes.clear();
                      _strokeRevision.value++;
                      setState(() {});
                    },
                  ),
                ],
              ],
            ),
          ),
        Expanded(
          child: Stack(
            key: _mapBoxKey,
            children: [
              MapLibreMap(
                styleString: resolveMapStyleString(),
                initialCameraPosition: _hasSavedCamera
                    ? CameraPosition(
                        target: LatLng(
                          widget.feedbackContext.initialCameraCenter!.lat,
                          widget.feedbackContext.initialCameraCenter!.lng,
                        ),
                        zoom: widget.feedbackContext.initialCameraZoom!,
                      )
                    : (_usesDrawMapMode &&
                              widget.feedbackContext.polylinePoints.length >= 2
                          ? initialCameraPositionForPoints(
                              widget.feedbackContext.polylinePoints,
                              fallbackCenter: _pinCenter,
                              fallbackZoom: 13.5,
                              viewportSize: MediaQuery.maybeSizeOf(context),
                              padding: const EdgeInsets.fromLTRB(44, 56, 44, 56),
                            )
                          : CameraPosition(
                              target: LatLng(_pinCenter.lat, _pinCenter.lng),
                              zoom: _usesDrawMapMode ? 13.5 : 15.2,
                            )),
                trackCameraPosition: true,
                scrollGesturesEnabled: !(_usesDrawMapMode && _isDrawMode),
                zoomGesturesEnabled: !(_usesDrawMapMode && _isDrawMode),
                rotateGesturesEnabled: false,
                tiltGesturesEnabled: false,
                onMapCreated: _onMapCreated,
                onStyleLoadedCallback: _onStyleLoaded,
                onCameraIdle: () async {
                  if (_usesDrawMapMode) return;
                  final pos = _mapController?.cameraPosition;
                  if (pos == null || !mounted) return;
                  setState(() {
                    _pinCenter = GeoPoint(
                      pos.target.latitude,
                      pos.target.longitude,
                    );
                  });
                },
              ),
              if (_usesDrawMapMode)
                Positioned.fill(
                  child: IgnorePointer(
                    ignoring: !_isDrawMode,
                    child: RepaintBoundary(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onPanStart: _onDrawStart,
                        onPanUpdate: _onDrawUpdate,
                        child: ValueListenableBuilder<int>(
                          valueListenable: _strokeRevision,
                          builder: (_, _, _) => CustomPaint(
                            painter: FeedbackStrokePainter(
                              strokes: _screenStrokes,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              if (widget.type == FeedbackType.missingStop ||
                  widget.type == FeedbackType.wrongStopLocation)
                IgnorePointer(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 32),
                      child: Icon(
                        Icons.location_on_rounded,
                        size: 44,
                        color: widget.type == FeedbackType.missingStop
                            ? AppColors.success
                            : Colors.blue.shade700,
                      ),
                    ),
                  ),
                ),
              if (!_usesDrawMapMode)
                Positioned(
                  left: 12,
                  right: 12,
                  top: 12,
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _FloatingPill(
                        icon: Icons.touch_app_rounded,
                        label: widget.type == FeedbackType.missingStop
                            ? (isBn
                                ? 'ম্যাপ সরিয়ে মিসিং স্টপে পিন রাখুন'
                                : 'Pan map to place pin on the missing stop')
                            : (movedMeters != null
                                ? (isBn
                                    ? 'নতুন পিন (আগের স্থান থেকে ~$movedMeters মি.)'
                                    : 'Move pin to right spot (~$movedMeters m from current)')
                                : (isBn
                                    ? 'ম্যাপ সরিয়ে সঠিক জায়গায় পিন রাখুন'
                                    : 'Pan map to the correct stop spot')),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerLowest,
              border: Border(
                top: BorderSide(color: theme.colorScheme.outlineVariant),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_usesDrawMapMode)
                  SizedBox(
                    height: 36,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        _isDrawMode
                            ? (widget.type == FeedbackType.wrongRoutePath
                                ? (isBn
                                    ? 'সঠিক রাস্তার উপর দিয়ে দাগ দিন। সরাতে বা জুম করতে আবার ব্রাশ আইকন চাপুন।'
                                    : 'Draw the correct road. Tap the brush icon again to pan or zoom.')
                                : (isBn
                                    ? 'সমস্যার জায়গাটিতে দাগ দিন। সরাতে বা জুম করতে আবার ব্রাশ আইকন চাপুন।'
                                    : 'Highlight the issue on the map. Tap the brush icon again to pan or zoom.'))
                            : (widget.type == FeedbackType.wrongRoutePath
                                ? (isBn
                                    ? 'ভুল বাঁকে জুম করুন, তারপর ব্রাশ আইকনে চেপে সঠিক পথ আঁকুন।'
                                    : 'Pan and zoom freely, then tap the brush icon to draw.')
                                : (isBn
                                    ? 'ম্যাপ সরিয়ে ও জুম করে নিন, তারপর ব্রাশ আইকনে চেপে দাগ দিন (ঐচ্ছিক)।'
                                    : 'Pan and zoom freely, then tap the brush icon to mark (optional).')),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontFamily: isBn ? 'HindSiliguri' : null,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  )
                else
                  Text(
                    '${_pinCenter.lat.toStringAsFixed(5)}, ${_pinCenter.lng.toStringAsFixed(5)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontFamily: isBn ? 'HindSiliguri' : null,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _isCapturing ? null : _captureAndProceed,
                    icon: _isCapturing
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.arrow_forward_rounded),
                    label: Text(
                      isBn ? 'পরবর্তী ধাপ' : 'Continue',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFormStep(ThemeData theme, bool isBn) {
    final selected = _selectedStop;
    final hasStops = widget.feedbackContext.routeStops.isNotEmpty;
    final geoPointCount =
        _geoStrokes.fold<int>(0, (sum, s) => sum + s.length);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      children: [
        if (_capturedScreenshot != null) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: (widget.feedbackContext.startAtForm || _needsScreenshotStep)
                ? Container(
                    height: 260,
                    width: double.infinity,
                    color: theme.colorScheme.surfaceContainerHighest,
                    padding: const EdgeInsets.all(6),
                    child: Image.memory(
                      _capturedScreenshot!,
                      fit: BoxFit.contain,
                    ),
                  )
                : Image.memory(
                    _capturedScreenshot!,
                    height: 190,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
          ),
          const SizedBox(height: 12),
        ],
        if (_needsMapStep)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(
                  _usesDrawMapMode
                      ? Icons.gesture_rounded
                      : Icons.location_on_rounded,
                  size: 16,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _usesDrawMapMode
                        ? (_screenStrokes.isEmpty
                            ? (isBn
                                ? 'লাইভ ম্যাপ ভিউ সংযুক্ত হয়েছে (কোনো দাগ নেই)'
                                : 'Live map view captured (no strokes drawn)')
                            : (isBn
                                ? '${_screenStrokes.length}টি রেখা যুক্ত হয়েছে ($geoPointCount ম্যাপ পয়েন্ট)'
                                : '${_screenStrokes.length} drawn path(s) captured ($geoPointCount map pts)'))
                        : (widget.type == FeedbackType.wrongStopLocation &&
                                selected != null
                            ? '${selected.localizedName(isBn: isBn)} → ${_pinCenter.lat.toStringAsFixed(5)}, ${_pinCenter.lng.toStringAsFixed(5)}'
                            : '${_pinCenter.lat.toStringAsFixed(5)}, ${_pinCenter.lng.toStringAsFixed(5)}'),
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (widget.feedbackContext.routeCode != null) ...[
          const SizedBox(height: 8),
          Text(
            '${isBn ? 'রুট' : 'Route'}: ${widget.feedbackContext.routeCode}',
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
        const SizedBox(height: 16),
        if (widget.type == FeedbackType.missingStop) ...[
          TextField(
            controller: _nameController,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: isBn ? 'মিসিং স্টপের নাম *' : 'Missing stop name *',
              hintText: isBn ? 'যেমন: কালশী মোড়' : 'e.g. Kalshi Mor',
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          if (hasStops) ...[
            DropdownButtonFormField<String>(
              initialValue: _afterStopId,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: isBn ? 'কোন স্টপের পরে?' : 'Comes after which stop?',
                border: const OutlineInputBorder(),
              ),
              items: widget.feedbackContext.routeStops
                  .map(
                    (s) => DropdownMenuItem(
                      value: s.stopId,
                      child: Text(
                        s.localizedName(isBn: isBn),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(growable: false),
              onChanged: (v) => setState(() => _afterStopId = v),
            ),
            const SizedBox(height: 12),
          ],
        ],
        if (widget.type == FeedbackType.wrongRoutePath ||
            widget.type == FeedbackType.missingStop) ...[
          TextField(
            controller: _operatorController,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: isBn ? 'বাসের নাম (ঐচ্ছিক)' : 'Bus name (optional)',
              hintText: isBn ? 'যেমন: বসুমতি' : 'e.g. Basumati',
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
        ],
        TextField(
          controller: _noteController,
          maxLines: 3,
          maxLength: 500,
          decoration: InputDecoration(
            labelText: _noteRequired
                ? (isBn ? 'কী ভুল বা পরামর্শ? *' : 'What should be fixed? *')
                : (isBn ? 'অতিরিক্ত বিবরণ (ঐচ্ছিক)' : 'Short note (optional)'),
            hintText: widget.type == FeedbackType.wrongRoutePath
                ? (isBn
                    ? 'যেমন: মেট্রোর নিচ দিয়ে ১১.৫ এ ইউ-টার্ন নিয়ে কালশী রোডে যায়'
                    : 'e.g. Goes under metro, U-turn at 11.5 then left onto Kalshi Rd')
                : null,
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(
            labelText: isBn ? 'ইমেইল (ঐচ্ছিক)' : 'Email (optional)',
            helperText: isBn
                ? 'শুধুমাত্র সমস্যাটি ঠিক হলে আপনাকে ধন্যবাদ জানাতে ব্যবহার করা হবে।'
                : 'Optional — only used to send a thank-you note once we fix it.',
            helperMaxLines: 2,
            errorText: _emailError,
            border: const OutlineInputBorder(),
            prefixIcon: const Icon(Icons.email_outlined),
          ),
        ),
        if (_formError != null) ...[
          const SizedBox(height: 12),
          Text(
            _formError!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.error,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: FilledButton.icon(
            onPressed: _isSubmitting ? null : _submit,
            icon: _isSubmitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.send_rounded),
            label: Text(
              isBn ? 'সংশোধন পাঠান' : 'Submit feedback',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
    );
  }
}

class _FloatingPill extends StatelessWidget {
  final IconData icon;
  final String label;

  const _FloatingPill({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surfaceContainerLowest,
      elevation: 2,
      borderRadius: BorderRadius.circular(999),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: theme.colorScheme.onSurface,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}


