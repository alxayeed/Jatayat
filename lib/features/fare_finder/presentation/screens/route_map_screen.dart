import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

import '../../../../core/config/map_config.dart';
import '../../../../core/geo/geo_math.dart';
import '../../../../core/geo/geo_point.dart';
import '../../../../core/geo/location_helper.dart';
import '../../../../core/geo/map_camera_bounds.dart';
import '../../../../core/routing/route_geometry.dart';
import '../../../../core/routing/route_polyline_loader.dart';
import '../../../../core/styles/app_colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../feedback/domain/entities/feedback_submission.dart';
import '../../../feedback/presentation/providers/feedback_providers.dart';
import '../../../feedback/presentation/widgets/report_fix_entry.dart';

/// Marker metadata passed into [RouteMapScreen].
class MapStopMarker {
  final String? stopId;
  final String name;
  final GeoPoint point;
  final double cumulativeKm;
  final bool isVerified;
  final bool isOfficial;
  final bool hasOfficialFare;

  const MapStopMarker({
    this.stopId,
    required this.name,
    required this.point,
    required this.cumulativeKm,
    this.isVerified = true,
    this.isOfficial = true,
    this.hasOfficialFare = true,
  });
}

/// Resolved slice of a full-route polyline and stop list representing the
/// commuter's travelled path between two stops.
class TravelledRouteSegment {
  final List<GeoPoint> polyline;
  final int stopStartIndex;
  final int stopEndIndex;
  final bool swapEndpoints;

  const TravelledRouteSegment({
    required this.polyline,
    required this.stopStartIndex,
    required this.stopEndIndex,
    required this.swapEndpoints,
  });

  int get stopCount => stopEndIndex - stopStartIndex + 1;

  bool containsStopIndex(int index) =>
      index >= stopStartIndex && index <= stopEndIndex;
}

/// Computes the travelled sub-polyline along [fullPolyline] between
/// [startStopId] and [endStopId] inside [stops].
///
/// Returns `null` when either stop is missing, identical, or already spans the
/// entire route.
TravelledRouteSegment? resolveTravelledSegment({
  required List<GeoPoint> fullPolyline,
  required List<MapStopMarker> stops,
  required String? startStopId,
  required String? endStopId,
}) {
  if (fullPolyline.length < 2 ||
      stops.length < 2 ||
      startStopId == null ||
      endStopId == null ||
      startStopId == endStopId) {
    return null;
  }

  final rawStart = stops.indexWhere((s) => s.stopId == startStopId);
  final rawEnd = stops.indexWhere((s) => s.stopId == endStopId);
  if (rawStart == -1 || rawEnd == -1 || rawStart == rawEnd) return null;

  final swapEndpoints = rawStart > rawEnd;
  final stopStart = swapEndpoints ? rawEnd : rawStart;
  final stopEnd = swapEndpoints ? rawStart : rawEnd;
  if (stopStart == 0 && stopEnd == stops.length - 1) return null;

  final startSnap = snapToPolyline(stops[stopStart].point, fullPolyline);
  final remaining = fullPolyline.sublist(startSnap.segmentIndex);
  final endSnapLocal = snapToPolyline(stops[stopEnd].point, remaining);
  final endSegment = startSnap.segmentIndex + endSnapLocal.segmentIndex;

  final sliced = <GeoPoint>[startSnap.snappedPoint];
  if (endSegment >= startSnap.segmentIndex + 1) {
    for (var i = startSnap.segmentIndex + 1; i <= endSegment; i++) {
      sliced.add(fullPolyline[i]);
    }
  }
  sliced.add(endSnapLocal.snappedPoint);

  return TravelledRouteSegment(
    polyline: sliced,
    stopStartIndex: stopStart,
    stopEndIndex: stopEnd,
    swapEndpoints: swapEndpoints,
  );
}

/// Typed navigation payload for [RouteMapScreen].
class RouteMapArgs {
  final String title;
  final String subtitle;
  final List<GeoPoint> polylinePoints;
  final List<MapStopMarker> stops;
  final List<RouteStep> steps;
  final bool isOfflineEstimate;
  final String? startStopId;
  final String? endStopId;
  final FeedbackContext? feedbackContext;
  final bool autoStartTracking;

  const RouteMapArgs({
    required this.title,
    required this.subtitle,
    required this.polylinePoints,
    required this.stops,
    this.steps = const [],
    this.isOfflineEstimate = false,
    this.startStopId,
    this.endStopId,
    this.feedbackContext,
    this.autoStartTracking = false,
  });
}

/// Dedicated full-screen MapLibre route view with optional passenger-first
/// live GPS tracking (Layer A) and collapsible turn-by-turn steps (Layer B).
class RouteMapScreen extends ConsumerStatefulWidget {
  final RouteMapArgs args;

  const RouteMapScreen({super.key, required this.args});

  @override
  ConsumerState<RouteMapScreen> createState() => _RouteMapScreenState();
}

class _RouteMapScreenState extends ConsumerState<RouteMapScreen> {
  final GlobalKey _mapContainerKey = GlobalKey();
  final Object _snapshotToken = Object();
  late LiveMapSnapshotRegistry _snapshotRegistry;
  MapLibreMapController? _controller;
  StreamSubscription<Position>? _positionSub;

  bool _isReversed = false;
  bool _isTracking = false;
  bool _didAutoStartTracking = false;
  bool _showSteps = false;
  bool _styleLoaded = false;
  String? _trackingError;
  PolylineSnapResult? _snap;
  int _nextStopIndex = 1;
  List<GeoPoint>? _snappedPolyline;
  GeoPoint? _lastUserPoint;
  double _lastBearing = 0.0;

  List<GeoPoint> get _basePoints =>
      _snappedPolyline ?? widget.args.polylinePoints;

  List<GeoPoint> get _activePoints =>
      _isReversed ? _basePoints.reversed.toList() : _basePoints;

  List<MapStopMarker> get _activeStops =>
      _isReversed ? widget.args.stops.reversed.toList() : widget.args.stops;

  @override
  void initState() {
    super.initState();
    _snapshotRegistry = ref.read(liveMapSnapshotRegistryProvider);
    _snapshotRegistry.register(_snapshotToken, _captureLiveSnapshot);
    final raw = widget.args.polylinePoints;
    final cached = RoutePolylineLoader.shared.getCached(raw);
    if (cached != null) {
      _snappedPolyline = cached;
    } else if (raw.length >= 2 && raw.length <= 80) {
      _loadRoadPolyline(raw);
    }
  }

  Future<LiveMapSnapshot?> _captureLiveSnapshot() async {
    final controller = _controller;
    if (!mounted || controller == null || !_styleLoaded) return null;
    if (ModalRoute.of(context)?.isCurrent == false) return null;
    final box = _mapContainerKey.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize || box.size.isEmpty) return null;
    try {
      if (kIsWeb) {
        await ensureWebMapResized(controller);
      }
      final bytes = await controller.takeSnapshot();
      if (bytes.isEmpty) return null;
      ({double north, double south, double east, double west})? visibleBounds;
      try {
        final bearing = controller.cameraPosition?.bearing ?? 0.0;
        if (bearing.abs() < 1.0 || (bearing.abs() - 360.0).abs() < 1.0) {
          final region = await controller.getVisibleRegion();
          visibleBounds = (
            north: region.northeast.latitude,
            south: region.southwest.latitude,
            east: region.northeast.longitude,
            west: region.southwest.longitude,
          );
        }
      } catch (_) {
        // Keep screenshot even if bounds lookup fails transiently.
      }
      final camPos = controller.cameraPosition;
      return LiveMapSnapshot(
        globalRect: box.localToGlobal(Offset.zero) & box.size,
        bytes: bytes,
        borderRadius: BorderRadius.zero,
        visibleBounds: visibleBounds,
        cameraCenter: camPos == null
            ? null
            : GeoPoint(camPos.target.latitude, camPos.target.longitude),
        cameraZoom: camPos?.zoom,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> _loadRoadPolyline(List<GeoPoint> stopPoints) async {
    final road = await RoutePolylineLoader.shared.loadRoadPolyline(stopPoints);
    if (!mounted || identical(road, stopPoints)) return;
    _snappedPolyline = road;
    if (_styleLoaded) {
      await _redrawOverlay();
    }
  }

  @override
  void dispose() {
    _snapshotRegistry.unregister(_snapshotToken);
    _positionSub?.cancel();
    _controller = null;
    super.dispose();
  }

  Future<void> _onMapCreated(MapLibreMapController controller) async {
    _controller = controller;
    await ensureWebMapResized(controller);
  }

  Future<void> _onStyleLoaded() async {
    _styleLoaded = true;
    final controller = _controller;
    if (controller != null) {
      await ensureWebMapResized(controller);
    }
    await _redrawOverlay();
    await _fitRouteBounds();
    if (widget.args.autoStartTracking && !_didAutoStartTracking && mounted) {
      _didAutoStartTracking = true;
      unawaited(_toggleLiveTracking());
    }
  }

  Future<void> _redrawOverlay() async {
    final controller = _controller;
    if (controller == null || !_styleLoaded) return;

    try {
      await controller.clearLines();
      await controller.clearCircles();

      final pts = _activePoints;
      final stops = _activeStops;
      final segment = resolveTravelledSegment(
        fullPolyline: pts,
        stops: stops,
        startStopId: widget.args.startStopId,
        endStopId: widget.args.endStopId,
      );

      if (pts.length >= 2) {
        final fullGeometry = pts.map((p) => LatLng(p.lat, p.lng)).toList();
        if (segment != null) {
          // Draw the complete official route muted underneath so commuters can
          // verify the bus's exact route while focusing on their travelled path.
          await controller.addLine(
            LineOptions(
              geometry: fullGeometry,
              lineColor: '#6E7F73',
              lineWidth: 4.5,
              lineOpacity: 0.55,
              lineJoin: 'round',
            ),
          );
          final segGeometry =
              segment.polyline.map((p) => LatLng(p.lat, p.lng)).toList();
          await controller.addLine(
            LineOptions(
              geometry: segGeometry,
              lineColor: '#00330A',
              lineWidth: 9.0,
              lineOpacity: 0.36,
              lineJoin: 'round',
            ),
          );
          await controller.addLine(
            LineOptions(
              geometry: segGeometry,
              lineColor: '#0F7B2D',
              lineWidth: 5.5,
              lineOpacity: 0.98,
              lineJoin: 'round',
            ),
          );
        } else {
          await controller.addLine(
            LineOptions(
              geometry: fullGeometry,
              lineColor: '#00330A',
              lineWidth: 9.0,
              lineOpacity: 0.36,
              lineJoin: 'round',
            ),
          );
          await controller.addLine(
            LineOptions(
              geometry: fullGeometry,
              lineColor: '#0F7B2D',
              lineWidth: 5.5,
              lineOpacity: 0.98,
              lineJoin: 'round',
            ),
          );
        }
      }

      for (var i = 0; i < stops.length; i++) {
        final stop = stops[i];
        final isTerminal = i == 0 || i == stops.length - 1;
        final isInSegment = segment == null || segment.containsStopIndex(i);
        final isStartStop = segment != null
            ? stop.stopId == widget.args.startStopId
            : i == 0;
        final isEndStop = segment != null
            ? stop.stopId == widget.args.endStopId
            : i == stops.length - 1;
        final isTripEndpoint = isStartStop || isEndStop;
        final isUnofficial = !stop.isOfficial;
        final isOfficialEst = stop.isOfficial && !stop.hasOfficialFare;

        final color = isTripEndpoint
            ? (isStartStop ? '#0F7B2D' : '#D93025')
            : (!isInSegment
                ? '#9AA69E'
                : (isUnofficial
                    ? '#FFD600'
                    : (isOfficialEst ? '#FFFFFF' : '#0F7B2D')));
        final strokeColor = isTripEndpoint
            ? (isUnofficial ? '#FFD600' : '#FFFFFF')
            : (!isInSegment
                ? '#FFFFFF'
                : (isUnofficial
                    ? '#8B6F00'
                    : (isOfficialEst ? '#0F7B2D' : '#FFFFFF')));
        final radius = isTripEndpoint
            ? 8.5
            : (!isInSegment
                ? (isTerminal ? 5.5 : 4.2)
                : (isUnofficial ? 6.0 : 5.5));

        await controller.addCircle(
          CircleOptions(
            geometry: LatLng(stop.point.lat, stop.point.lng),
            circleRadius: radius,
            circleColor: color,
            circleStrokeColor: strokeColor,
            circleStrokeWidth: isTripEndpoint ? 2.8 : (isInSegment ? 2.0 : 1.5),
          ),
        );
      }
    } catch (_) {
      // Ignore transient map teardown errors when user navigates away.
    }
  }

  Size? _currentMapViewportSize() {
    final box = _mapContainerKey.currentContext?.findRenderObject() as RenderBox?;
    if (box != null && box.hasSize && box.size.width >= 120 && box.size.height >= 120) {
      return box.size;
    }
    return MediaQuery.maybeSizeOf(context);
  }

  MapStopMarker? _resolveDestinationStop() {
    final stops = _activeStops;
    if (stops.isEmpty) return null;
    final targetId = _isReversed ? widget.args.startStopId : widget.args.endStopId;
    if (targetId != null) {
      final idx = stops.indexWhere((s) => s.stopId == targetId);
      if (idx != -1) return stops[idx];
    }
    return stops.last;
  }

  /// Rearranges the camera heading-up so [userPt] sits near the bottom of the
  /// viewport and the destination sits straight ahead near the top.
  Future<void> _orientCameraToDestination(
    GeoPoint userPt, {
    bool animate = true,
  }) async {
    final controller = _controller;
    final dest = _resolveDestinationStop();
    if (controller == null || !_styleLoaded || dest == null) return;

    final distKm = haversineDistanceKm(userPt, dest.point);
    final bearing = distKm >= 0.03
        ? initialBearingDegrees(userPt, dest.point)
        : _lastBearing;
    _lastBearing = bearing;

    final viewport = _currentMapViewportSize();
    final mapH = viewport?.height ?? 500.0;

    final GeoPoint target;
    final double zoom;
    if (distKm < 0.03) {
      target = userPt;
      zoom = 16.0;
    } else {
      // Place user ~16% from bottom and destination ~20% from top (64% span).
      // Shifting target 0.531 * distKm along the bearing keeps both clear of
      // the top legend pill and the bottom sheet.
      target = offsetPointByBearing(userPt, bearing, distKm * 0.531);
      final metersPerPxAtZoom0 = 78271.51696 *
          math.cos(target.lat * math.pi / 180.0).abs().clamp(0.05, 1.0);
      final distMeters = math.max(distKm * 1000.0, 200.0);
      final usableH = math.max(mapH * 0.64, 160.0);
      zoom = (math.log((metersPerPxAtZoom0 * usableH) / distMeters) / math.ln2)
          .clamp(9.0, 16.5);
    }

    final update = CameraUpdate.newCameraPosition(
      CameraPosition(
        target: LatLng(target.lat, target.lng),
        zoom: zoom,
        bearing: bearing,
        tilt: 0.0,
      ),
    );
    try {
      if (animate) {
        await controller.animateCamera(update);
      } else {
        await controller.moveCamera(update);
      }
    } catch (_) {
      // Ignore transient camera errors during teardown.
    }
  }

  Future<void> _fitRouteBounds({bool animate = false}) async {
    final controller = _controller;
    final pts = _activePoints;
    if (controller == null || pts.isEmpty) return;

    final viewport = _currentMapViewportSize();
    final target = computeBoundsCamera(
      pts,
      viewportSize: viewport,
      padding: const EdgeInsets.fromLTRB(48, 64, 48, 64),
    );
    if (target != null && _lastBearing != 0.0) {
      _lastBearing = 0.0;
      final uprightUpdate = CameraUpdate.newCameraPosition(
        CameraPosition(
          target: LatLng(target.center.lat, target.center.lng),
          zoom: target.zoom,
          bearing: 0.0,
          tilt: 0.0,
        ),
      );
      try {
        if (animate) {
          await controller.animateCamera(uprightUpdate);
        } else {
          await controller.moveCamera(uprightUpdate);
        }
      } catch (_) {}
      return;
    }

    await fitMapToPoints(
      controller,
      pts,
      viewportSize: viewport,
      padding: const EdgeInsets.fromLTRB(48, 64, 48, 64),
      animate: animate,
    );
  }

  Future<void> _flipDirection() async {
    setState(() {
      _isReversed = !_isReversed;
      _nextStopIndex = 1;
      _snap = null;
    });
    await _redrawOverlay();
    if (_isTracking && _lastUserPoint != null) {
      await _orientCameraToDestination(_lastUserPoint!);
    }
  }

  void _onLocationUpdate(Position pos) {
    if (!mounted) return;
    final userPt = GeoPoint(pos.latitude, pos.longitude);
    _lastUserPoint = userPt;
    final pts = _activePoints;
    if (pts.length >= 2) {
      final snap = snapToPolyline(userPt, pts);
      final totalKm = polylineLengthKm(pts);
      final traveledKm = totalKm * snap.progressFraction;
      final stops = _activeStops;

      var nextIdx = stops.length - 1;
      for (var i = 0; i < stops.length; i++) {
        final stopDist = _isReversed
            ? (stops.first.cumulativeKm - stops[i].cumulativeKm).abs()
            : (stops[i].cumulativeKm - stops.first.cumulativeKm).abs();
        if (stopDist > traveledKm + 0.08) {
          nextIdx = i;
          break;
        }
      }

      setState(() {
        _snap = snap;
        _nextStopIndex = nextIdx.clamp(0, stops.isEmpty ? 0 : stops.length - 1);
      });
    }

    unawaited(_orientCameraToDestination(userPt));
  }

  Future<void> _toggleLiveTracking() async {
    if (_isTracking) {
      await _positionSub?.cancel();
      _positionSub = null;
      _lastUserPoint = null;
      if (mounted) {
        setState(() {
          _isTracking = false;
          _trackingError = null;
        });
      }
      await _fitRouteBounds(animate: true);
      return;
    }

    final permissionFailure = await ensureLocationPermission();
    if (!mounted) return;
    if (permissionFailure != null) {
      final isBn = Localizations.localeOf(context).languageCode == 'bn';
      setState(
        () => _trackingError = locationFailureMessage(permissionFailure, isBn: isBn),
      );
      return;
    }

    // Trigger native Play Services location resolution dialog when GPS is off.
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      final fix = await requestCurrentLocation();
      if (!mounted) return;
      if (fix.failure != null) {
        final isBn = Localizations.localeOf(context).languageCode == 'bn';
        setState(
          () => _trackingError = locationFailureMessage(fix.failure!, isBn: isBn),
        );
        return;
      }
    }

    setState(() {
      _isTracking = true;
      _trackingError = null;
    });

    // Rearrange immediately using a last-known / fresh fix so the destination
    // is framed ahead without waiting for the first 15m stream movement.
    unawaited(() async {
      try {
        final last = await Geolocator.getLastKnownPosition();
        if (last != null && mounted && _isTracking && _lastUserPoint == null) {
          _onLocationUpdate(last);
        }
      } catch (_) {}
      try {
        final fresh = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 8),
          ),
        );
        if (mounted && _isTracking) {
          _onLocationUpdate(fresh);
        }
      } catch (_) {}
    }());

    _positionSub = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 15,
      ),
    ).listen(_onLocationUpdate);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isBn = l10n.localeName == 'bn';
    final stops = _activeStops;
    final segment = resolveTravelledSegment(
      fullPolyline: _activePoints,
      stops: stops,
      startStopId: widget.args.startStopId,
      endStopId: widget.args.endStopId,
    );

    final remainingStops = stops.isEmpty
        ? 0
        : (stops.length - 1 - _nextStopIndex).clamp(0, stops.length);
    final isDropOffNext = _isTracking && stops.length >= 2 && remainingStops == 0;
    final nextStopName = stops.isNotEmpty ? stops[_nextStopIndex].name : '';
    final routeSpanKm = stops.length >= 2
        ? (stops.last.cumulativeKm - stops.first.cumulativeKm).abs()
        : 0.0;
    final remainingKm = _snap == null
        ? 0.0
        : (routeSpanKm > 0
            ? (1.0 - _snap!.progressFraction.clamp(0.0, 1.0)) * routeSpanKm
            : _snap!.remainingDistanceKm);

    final contentColor =
        theme.appBarTheme.foregroundColor ?? theme.colorScheme.onSurface;

    return FeedbackContextScope(
      resolver: () {
        final base = widget.args.feedbackContext;
        if (base == null) return null;
        final camPos = _controller?.cameraPosition;
        return FeedbackContext(
          sourceScreen: 'route_map',
          region: base.region,
          routeId: base.routeId,
          routeCode: base.routeCode,
          routeNameBn: base.routeNameBn,
          routeNameEn: base.routeNameEn,
          originStopId: base.originStopId,
          destStopId: base.destStopId,
          preselectedStopId: base.preselectedStopId,
          routeStops: base.routeStops,
          polylinePoints: _activePoints,
          initialCameraCenter: camPos == null
              ? null
              : GeoPoint(camPos.target.latitude, camPos.target.longitude),
          initialCameraZoom: camPos?.zoom,
        );
      },
      child: Scaffold(
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: theme.iconTheme.copyWith(color: contentColor),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              'assets/icon/transparent_app_logo.png',
              width: 32,
              height: 32,
              fit: BoxFit.contain,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                widget.args.title,
                style: theme.appBarTheme.titleTextStyle?.copyWith(
                  fontSize: 18,
                  color: contentColor,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          if (widget.args.feedbackContext != null)
            IconButton(
              tooltip: isBn ? 'সংশোধনের পরামর্শ দিন' : 'Report a fix',
              icon: const Icon(Icons.edit_location_alt_rounded),
              onPressed: () async {
                final base = widget.args.feedbackContext!;
                final camPos = _controller?.cameraPosition;
                final enriched = FeedbackContext(
                  sourceScreen: 'route_map',
                  region: base.region,
                  routeId: base.routeId,
                  routeCode: base.routeCode,
                  routeNameBn: base.routeNameBn,
                  routeNameEn: base.routeNameEn,
                  originStopId: base.originStopId,
                  destStopId: base.destStopId,
                  preselectedStopId: base.preselectedStopId,
                  routeStops: base.routeStops,
                  polylinePoints: _activePoints,
                  initialCameraCenter: camPos == null
                      ? null
                      : GeoPoint(
                          camPos.target.latitude,
                          camPos.target.longitude,
                        ),
                  initialCameraZoom: camPos?.zoom,
                );
                await showReportFixSheet(context, enriched);
              },
            ),
          IconButton(
            tooltip: isBn ? 'দিক পরিবর্তন' : 'Reverse direction',
            icon: const Icon(Icons.swap_vert_rounded),
            onPressed: _flipDirection,
          ),
            IconButton(
              tooltip: isBn ? 'পুরো রুট দেখুন' : 'Fit route',
              icon: const Icon(Icons.fit_screen_rounded),
              onPressed: () => _fitRouteBounds(animate: true),
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              key: _mapContainerKey,
              children: [
                MapLibreMap(
                  styleString: resolveMapStyleString(),
                  initialCameraPosition: initialCameraPositionForPoints(
                    _activePoints,
                    viewportSize: MediaQuery.maybeSizeOf(context),
                    padding: const EdgeInsets.fromLTRB(48, 64, 48, 64),
                  ),
                  trackCameraPosition: true,
                  compassEnabled: true,
                  myLocationEnabled: _isTracking,
                  myLocationTrackingMode: MyLocationTrackingMode.none,
                  onMapCreated: _onMapCreated,
                  onStyleLoadedCallback: _onStyleLoaded,
                ),
                Positioned(
                  left: 12,
                  top: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: theme.colorScheme.outlineVariant),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const _LegendDot(color: AppColors.success),
                        const SizedBox(width: 4),
                        Text(
                          isBn ? 'অফিসিয়াল' : 'Official',
                          style: theme.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        if (_activeStops.any((s) => s.isOfficial && !s.hasOfficialFare)) ...[
                          const SizedBox(width: 8),
                          const _LegendDot(
                            color: Colors.white,
                            borderColor: AppColors.success,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            isBn ? 'আনু.' : 'Est.',
                            style: theme.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ],
                        if (_activeStops.any((s) => !s.isOfficial)) ...[
                          const SizedBox(width: 8),
                          const _LegendDot(
                            color: AppColors.accentYellow,
                            borderColor: AppColors.tertiary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            isBn ? 'আনঅফিশিয়াল (পিডিএফে নেই)' : 'Unofficial (not in PDF)',
                            style: theme.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ],
                        if (segment != null) ...[
                          const SizedBox(width: 8),
                          const _LegendDot(color: Color(0xFF9AA69E)),
                          const SizedBox(width: 4),
                          Text(
                            isBn ? 'পুরো রুট' : 'Full route',
                            style: theme.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerLowest,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              border: Border(
                top: BorderSide(color: theme.colorScheme.outlineVariant),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 14,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isDropOffNext)
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.tertiaryFixed,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.notifications_active_rounded,
                              size: 16, color: AppColors.onTertiaryFixed),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              isBn
                                  ? 'প্রস্তুত হোন! পরের স্টপেজই আপনার গন্তব্য।'
                                  : 'Get ready! Next stop is your drop-off.',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: AppColors.onTertiaryFixed,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (_trackingError != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        _trackingError!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.error,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _isTracking && nextStopName.isNotEmpty
                                  ? (isBn ? 'পরবর্তী: $nextStopName' : 'Next: $nextStopName')
                                  : widget.args.subtitle,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontFamily: isBn ? 'HindSiliguri' : null,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _isTracking && _snap != null
                                  ? (remainingStops == 0
                                      ? (isBn
                                          ? '${remainingKm.toStringAsFixed(1)} ${l10n.km} বাকি • গন্তব্য আসছে'
                                          : '${remainingKm.toStringAsFixed(1)} ${l10n.km} left • Drop-off is next')
                                      : (isBn
                                          ? '${remainingKm.toStringAsFixed(1)} ${l10n.km} বাকি • $remainingStopsটি স্টপ বাকি'
                                          : '${remainingKm.toStringAsFixed(1)} ${l10n.km} left • $remainingStops ${remainingStops == 1 ? 'stop' : 'stops'} remaining'))
                                  : (widget.args.isOfflineEstimate
                                      ? (isBn ? 'অফলাইন আনুমানিক পথ' : 'Offline approximate path')
                                      : (segment != null
                                          ? (isBn
                                              ? '${segment.stopCount}টি স্টপেজ চিহ্নিত • মোট ${stops.length}টি'
                                              : '${segment.stopCount} of ${stops.length} stops highlighted')
                                          : (isBn ? '${stops.length}টি স্টপেজ' : '${stops.length} stops on route'))),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.icon(
                        onPressed: _toggleLiveTracking,
                        icon: Icon(
                          _isTracking ? Icons.stop_rounded : Icons.my_location_rounded,
                          size: 18,
                        ),
                        label: Text(
                          _isTracking
                              ? (isBn ? 'থামান' : 'Stop')
                              : (isBn ? 'ট্র্যাক' : 'Track'),
                        ),
                      ),
                    ],
                  ),
                  if (_isTracking && _snap != null) ...[
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: _snap!.progressFraction.clamp(0.03, 1.0),
                        minHeight: 6,
                      ),
                    ),
                  ],
                  if (widget.args.steps.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: () => setState(() => _showSteps = !_showSteps),
                      borderRadius: BorderRadius.circular(10),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              isBn ? 'ঐচ্ছিক সড়ক নির্দেশনা' : 'Optional road directions',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Icon(
                              _showSteps ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                              size: 18,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (_showSteps)
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 150),
                        child: ListView.separated(
                          shrinkWrap: true,
                          itemCount: widget.args.steps.length,
                          separatorBuilder: (_, _) =>
                              Divider(height: 1, color: theme.colorScheme.outlineVariant),
                          itemBuilder: (_, i) {
                            final step = widget.args.steps[i];
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      step.instruction,
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ),
                                  Text(
                                    '${step.distanceKm.toStringAsFixed(1)} ${l10n.km}',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final Color? borderColor;
  const _LegendDot({required this.color, this.borderColor});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 9,
      height: 9,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: borderColor != null
            ? Border.all(color: borderColor!, width: 1.4)
            : null,
      ),
    );
  }
}
