import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

import 'geo_point.dart';

/// Pure-Dart camera target computed from geographic points and a viewport size.
class CameraBoundsTarget {
  final GeoPoint center;
  final double zoom;

  const CameraBoundsTarget({
    required this.center,
    required this.zoom,
  });
}

double _latToMercatorY(double latDeg) {
  final clamped = latDeg.clamp(-85.05112878, 85.05112878);
  final rad = clamped * math.pi / 180.0;
  return math.log(math.tan(math.pi / 4.0 + rad / 2.0));
}

double _mercatorYToLat(double y) {
  return (2.0 * math.atan(math.exp(y)) - math.pi / 2.0) * 180.0 / math.pi;
}

/// Computes a Web Mercator camera center and zoom (512px tile scale, matching
/// MapLibre GL JS / native) that fits [points] cleanly inside [viewportSize].
///
/// Guarantees finite coordinates and a sane zoom clamped to
/// `[minZoom, maxZoom]` even when the viewport has not finished measuring yet.
CameraBoundsTarget? computeBoundsCamera(
  List<GeoPoint> points, {
  Size? viewportSize,
  EdgeInsets padding = const EdgeInsets.fromLTRB(48, 64, 48, 64),
  double minZoom = 9.0,
  double maxZoom = 16.5,
  double singlePointZoom = 14.5,
}) {
  final valid = points.where((p) => p.isValid).toList(growable: false);
  if (valid.isEmpty) return null;
  if (valid.length == 1) {
    return CameraBoundsTarget(
      center: valid.first,
      zoom: singlePointZoom.clamp(minZoom, maxZoom),
    );
  }

  var minLat = valid.first.lat;
  var maxLat = valid.first.lat;
  var minLng = valid.first.lng;
  var maxLng = valid.first.lng;
  for (final p in valid) {
    if (p.lat < minLat) minLat = p.lat;
    if (p.lat > maxLat) maxLat = p.lat;
    if (p.lng < minLng) minLng = p.lng;
    if (p.lng > maxLng) maxLng = p.lng;
  }

  final minY = _latToMercatorY(minLat);
  final maxY = _latToMercatorY(maxLat);
  final center = GeoPoint(
    _mercatorYToLat((minY + maxY) / 2.0),
    (minLng + maxLng) / 2.0,
  );

  final latSpan = (maxLat - minLat).abs();
  final lngSpan = (maxLng - minLng).abs();
  if (latSpan < 0.0004 && lngSpan < 0.0004) {
    return CameraBoundsTarget(
      center: center,
      zoom: singlePointZoom.clamp(minZoom, maxZoom),
    );
  }

  // Fallback viewport size if RenderBox has not laid out yet (prevents
  // cameraForBounds from zooming all the way out to world/ocean scale).
  final width = (viewportSize != null && viewportSize.width >= 120)
      ? viewportSize.width
      : 640.0;
  final height = (viewportSize != null && viewportSize.height >= 120)
      ? viewportSize.height
      : 420.0;

  final usableW = math.max(width - padding.horizontal, 80.0);
  final usableH = math.max(height - padding.vertical, 80.0);

  final dx = math.max(lngSpan / 360.0, 1e-6);
  final dy = math.max((maxY - minY).abs() / (2.0 * math.pi), 1e-6);

  // MapLibre GL uses 512px world tile size at zoom 0.
  final zoomX = math.log((usableW / 512.0) / dx) / math.ln2;
  final zoomY = math.log((usableH / 512.0) / dy) / math.ln2;
  final zoom = math.min(zoomX, zoomY).clamp(minZoom, maxZoom);

  return CameraBoundsTarget(center: center, zoom: zoom);
}

/// Computes an initial [CameraPosition] from [points] so `MapLibreMap` opens
/// framed over the actual route even before `style.load` completes.
CameraPosition initialCameraPositionForPoints(
  List<GeoPoint> points, {
  GeoPoint fallbackCenter = const GeoPoint(23.7574, 90.3899),
  double fallbackZoom = 12.0,
  Size? viewportSize,
  EdgeInsets padding = const EdgeInsets.fromLTRB(48, 64, 48, 64),
  double minZoom = 9.0,
  double maxZoom = 16.5,
  double singlePointZoom = 14.5,
}) {
  final target = computeBoundsCamera(
    points,
    viewportSize: viewportSize,
    padding: padding,
    minZoom: minZoom,
    maxZoom: maxZoom,
    singlePointZoom: singlePointZoom,
  );
  if (target == null) {
    return CameraPosition(
      target: LatLng(fallbackCenter.lat, fallbackCenter.lng),
      zoom: fallbackZoom,
    );
  }
  return CameraPosition(
    target: LatLng(target.center.lat, target.center.lng),
    zoom: target.zoom,
  );
}

/// On Web, forces MapLibre GL JS to synchronously resize its WebGL canvas
/// after the current frame so `HtmlElementView` never renders blank or stale.
Future<void> ensureWebMapResized(MapLibreMapController controller) async {
  if (!kIsWeb) return;
  await WidgetsBinding.instance.endOfFrame;
  try {
    controller.forceResizeWebMap();
  } catch (_) {}
}

/// Fits a [MapLibreMapController] cleanly to [points] on both Web and mobile.
///
/// On Web, `maplibre_gl_web`'s `resizeWebMap()` defers resizing via
/// `Timer(Duration.zero, ...)` and skips resizing when CSS sizes match even if
/// the WebGL buffer is stale, while `cameraForBounds` can collapse zoom to
/// ocean scale. Calling `forceResizeWebMap()` after waiting a frame and using
/// [computeBoundsCamera] + `moveCamera(newLatLngZoom(...))` prevents both.
Future<void> fitMapToPoints(
  MapLibreMapController controller,
  List<GeoPoint> points, {
  Size? viewportSize,
  EdgeInsets padding = const EdgeInsets.fromLTRB(48, 64, 48, 64),
  bool animate = true,
  double minZoom = 9.0,
  double maxZoom = 16.5,
  double singlePointZoom = 14.5,
}) async {
  final target = computeBoundsCamera(
    points,
    viewportSize: viewportSize,
    padding: padding,
    minZoom: minZoom,
    maxZoom: maxZoom,
    singlePointZoom: singlePointZoom,
  );
  if (target == null) return;

  if (kIsWeb) {
    final update = CameraUpdate.newLatLngZoom(
      LatLng(target.center.lat, target.center.lng),
      target.zoom,
    );
    await ensureWebMapResized(controller);
    try {
      await controller.moveCamera(update);
    } catch (_) {}
    // Follow-up settle resize + camera snap for containers finishing layout.
    unawaited(
      Future<void>.delayed(const Duration(milliseconds: 180), () async {
        try {
          controller.forceResizeWebMap();
          await controller.moveCamera(update);
        } catch (_) {}
      }),
    );
    return;
  }

  final valid = points.where((p) => p.isValid).toList(growable: false);
  if (valid.length == 1) {
    final update = CameraUpdate.newLatLngZoom(
      LatLng(target.center.lat, target.center.lng),
      target.zoom,
    );
    if (animate) {
      await controller.animateCamera(update);
    } else {
      await controller.moveCamera(update);
    }
    return;
  }

  var minLat = valid.first.lat;
  var maxLat = valid.first.lat;
  var minLng = valid.first.lng;
  var maxLng = valid.first.lng;
  for (final p in valid) {
    if (p.lat < minLat) minLat = p.lat;
    if (p.lat > maxLat) maxLat = p.lat;
    if (p.lng < minLng) minLng = p.lng;
    if (p.lng > maxLng) maxLng = p.lng;
  }

  if ((maxLat - minLat).abs() < 0.0004 && (maxLng - minLng).abs() < 0.0004) {
    final update = CameraUpdate.newLatLngZoom(
      LatLng(target.center.lat, target.center.lng),
      target.zoom,
    );
    if (animate) {
      await controller.animateCamera(update);
    } else {
      await controller.moveCamera(update);
    }
    return;
  }

  final boundsUpdate = CameraUpdate.newLatLngBounds(
    LatLngBounds(
      southwest: LatLng(minLat, minLng),
      northeast: LatLng(maxLat, maxLng),
    ),
    left: padding.left,
    right: padding.right,
    top: padding.top,
    bottom: padding.bottom,
  );
  try {
    if (animate) {
      await controller.animateCamera(boundsUpdate);
    } else {
      await controller.moveCamera(boundsUpdate);
    }
  } catch (_) {
    final fallback = CameraUpdate.newLatLngZoom(
      LatLng(target.center.lat, target.center.lng),
      target.zoom,
    );
    if (animate) {
      await controller.animateCamera(fallback);
    } else {
      await controller.moveCamera(fallback);
    }
  }
}
