import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:image/image.dart' as img;

import '../../../../core/geo/geo_point.dart';

/// Structured commuter feedback categories matching `public.feedback.type`.
enum FeedbackType {
  missingStop('missing_stop'),
  wrongStopLocation('wrong_stop_location'),
  wrongRoutePath('wrong_route_path'),
  wrongFareOrProof('wrong_fare_or_proof'),
  other('other');

  final String dbValue;
  const FeedbackType(this.dbValue);
}

enum FeedbackSubmitStatus {
  sent,
  queuedOffline,
}

/// Minimal stop representation passed from route/fare screens into feedback UI.
class FeedbackStopOption {
  final String stopId;
  final String nameBn;
  final String? nameEn;
  final double? lat;
  final double? lng;
  final bool isOfficial;

  const FeedbackStopOption({
    required this.stopId,
    required this.nameBn,
    this.nameEn,
    this.lat,
    this.lng,
    this.isOfficial = true,
  });

  bool get hasCoordinates =>
      lat != null && lng != null && GeoPoint(lat!, lng!).isValid;

  String localizedName({required bool isBn}) =>
      isBn ? nameBn : (nameEn ?? nameBn);
}

/// Pre-filled screen context attached automatically when a commuter reports a fix.
class FeedbackContext {
  final String sourceScreen;
  final String region;
  final String? routeId;
  final String? routeCode;
  final String? routeNameBn;
  final String? routeNameEn;
  final String? originStopId;
  final String? destStopId;
  final String? preselectedStopId;
  final List<FeedbackStopOption> routeStops;
  final List<GeoPoint> polylinePoints;
  final FeedbackType? initialType;

  /// Optional in-memory screenshot captured immediately when the global
  /// feedback button is tapped (preserves transient overlays such as open
  /// search suggestions). Never persisted directly in the context payload.
  final Uint8List? preCapturedScreenshot;

  /// Optional in-memory Web Mercator projection mapping normalized `[0..1]`
  /// coordinates on [preCapturedScreenshot] back to real `(lat, lng)` points
  /// when the screenshot contains a live north-up MapLibre map.
  final ScreenshotMapProjection? screenshotMapProjection;

  /// Optional camera center preserved from the live map when opening guided
  /// feedback so the interactive map opens on the exact turn being inspected.
  final GeoPoint? initialCameraCenter;

  /// Optional camera zoom paired with [initialCameraCenter].
  final double? initialCameraZoom;

  /// When true, `GuidedFeedbackScreen` opens directly on the details/submit
  /// form (used after the in-place live screen annotation overlay already
  /// captured and annotated the screen).
  final bool startAtForm;

  /// Whether the user drew strokes during live screen annotation.
  final bool hasAnnotatedStrokes;

  /// Pre-projected GeoJSON strokes captured while annotating over a live map.
  final List<List<GeoPoint>> initialGeoStrokes;

  const FeedbackContext({
    required this.sourceScreen,
    required this.region,
    this.routeId,
    this.routeCode,
    this.routeNameBn,
    this.routeNameEn,
    this.originStopId,
    this.destStopId,
    this.preselectedStopId,
    this.routeStops = const [],
    this.polylinePoints = const [],
    this.initialType,
    this.preCapturedScreenshot,
    this.screenshotMapProjection,
    this.initialCameraCenter,
    this.initialCameraZoom,
    this.startAtForm = false,
    this.hasAnnotatedStrokes = false,
    this.initialGeoStrokes = const [],
  });

  bool get hasRouteContext =>
      routeId != null || routeStops.isNotEmpty || polylinePoints.isNotEmpty;

  FeedbackContext copyWith({
    String? sourceScreen,
    String? region,
    FeedbackType? initialType,
    Uint8List? preCapturedScreenshot,
    ScreenshotMapProjection? screenshotMapProjection,
    GeoPoint? initialCameraCenter,
    double? initialCameraZoom,
    bool? startAtForm,
    bool? hasAnnotatedStrokes,
    List<List<GeoPoint>>? initialGeoStrokes,
  }) {
    return FeedbackContext(
      sourceScreen: sourceScreen ?? this.sourceScreen,
      region: region ?? this.region,
      routeId: routeId,
      routeCode: routeCode,
      routeNameBn: routeNameBn,
      routeNameEn: routeNameEn,
      originStopId: originStopId,
      destStopId: destStopId,
      preselectedStopId: preselectedStopId,
      routeStops: routeStops,
      polylinePoints: polylinePoints,
      initialType: initialType ?? this.initialType,
      preCapturedScreenshot:
          preCapturedScreenshot ?? this.preCapturedScreenshot,
      screenshotMapProjection:
          screenshotMapProjection ?? this.screenshotMapProjection,
      initialCameraCenter: initialCameraCenter ?? this.initialCameraCenter,
      initialCameraZoom: initialCameraZoom ?? this.initialCameraZoom,
      startAtForm: startAtForm ?? this.startAtForm,
      hasAnnotatedStrokes: hasAnnotatedStrokes ?? this.hasAnnotatedStrokes,
      initialGeoStrokes: initialGeoStrokes ?? this.initialGeoStrokes,
    );
  }

  GeoPoint? get initialCenter {
    if (preselectedStopId != null) {
      for (final s in routeStops) {
        if (s.stopId == preselectedStopId && s.hasCoordinates) {
          return GeoPoint(s.lat!, s.lng!);
        }
      }
    }
    if (originStopId != null) {
      for (final s in routeStops) {
        if (s.stopId == originStopId && s.hasCoordinates) {
          return GeoPoint(s.lat!, s.lng!);
        }
      }
    }
    if (polylinePoints.isNotEmpty) return polylinePoints.first;
    for (final s in routeStops) {
      if (s.hasCoordinates) return GeoPoint(s.lat!, s.lng!);
    }
    return region.toUpperCase().contains('CTG')
        ? const GeoPoint(22.3569, 91.7832)
        : const GeoPoint(23.7574, 90.3899);
  }
}

/// Domain payload representing a single commuter feedback report.
class FeedbackSubmission {
  final String id;
  final FeedbackType type;
  final String sourceScreen;
  final String region;
  final String? routeId;
  final String? routeCode;
  final String? stopId;
  final String? afterStopId;
  final String? originStopId;
  final String? destStopId;
  final String? suggestedNameBn;
  final String? suggestedNameEn;
  final double? currentLat;
  final double? currentLng;
  final double? suggestedLat;
  final double? suggestedLng;
  final Map<String, dynamic>? drawnPathGeoJson;
  final Uint8List? screenshotBytes;
  final String? busOperator;
  final String? note;
  final String? contactEmail;
  final String deviceHash;
  final String? appVersion;
  final String? dbRevisionWatermark;

  const FeedbackSubmission({
    required this.id,
    required this.type,
    required this.sourceScreen,
    required this.region,
    required this.deviceHash,
    this.routeId,
    this.routeCode,
    this.stopId,
    this.afterStopId,
    this.originStopId,
    this.destStopId,
    this.suggestedNameBn,
    this.suggestedNameEn,
    this.currentLat,
    this.currentLng,
    this.suggestedLat,
    this.suggestedLng,
    this.drawnPathGeoJson,
    this.screenshotBytes,
    this.busOperator,
    this.note,
    this.contactEmail,
    this.appVersion,
    this.dbRevisionWatermark,
  });

  String get storageObjectPath {
    final safeRegion = region.toLowerCase().replaceAll(RegExp(r'[^a-z0-9_-]'), '');
    final folder = safeRegion.isEmpty ? 'unknown' : safeRegion;
    return '$folder/$id.jpg';
  }

  Map<String, dynamic> toDatabaseRow({String? screenshotPath}) {
    final cleanNote = _trimOrNull(note, maxLen: 1000);
    final cleanOp = _trimOrNull(busOperator, maxLen: 100);
    final cleanBn = _trimOrNull(suggestedNameBn, maxLen: 120);
    final cleanEn = _trimOrNull(suggestedNameEn, maxLen: 120);
    final hasCurrent = currentLat != null && currentLng != null &&
        isInsideBangladesh(currentLat!, currentLng!);
    final hasSuggested = suggestedLat != null && suggestedLng != null &&
        isInsideBangladesh(suggestedLat!, suggestedLng!);

    return <String, dynamic>{
      'id': id,
      'type': type.dbValue,
      'status': 'open',
      'source_screen': sourceScreen.length > 64
          ? sourceScreen.substring(0, 64)
          : sourceScreen,
      'region': region.length > 32 ? region.substring(0, 32) : region,
      'route_id': _nullIfEmpty(routeId),
      'route_code': _trimOrNull(routeCode, maxLen: 40),
      'stop_id': _nullIfEmpty(stopId),
      'after_stop_id': _nullIfEmpty(afterStopId),
      'origin_stop_id': _nullIfEmpty(originStopId),
      'dest_stop_id': _nullIfEmpty(destStopId),
      'suggested_name_bn': cleanBn,
      'suggested_name_en': cleanEn,
      'current_lat': hasCurrent ? currentLat : null,
      'current_lng': hasCurrent ? currentLng : null,
      'suggested_lat': hasSuggested ? suggestedLat : null,
      'suggested_lng': hasSuggested ? suggestedLng : null,
      'drawn_path_geojson': drawnPathGeoJson,
      'screenshot_path': screenshotPath,
      'bus_operator': cleanOp,
      'note': cleanNote,
      'device_hash': deviceHash.length > 80
          ? deviceHash.substring(0, 80)
          : deviceHash,
      'app_version': _trimOrNull(appVersion, maxLen: 40),
      'db_revision_watermark': _trimOrNull(dbRevisionWatermark, maxLen: 80),
    };
  }

  static String? _nullIfEmpty(String? raw) {
    if (raw == null) return null;
    final t = raw.trim();
    return t.isEmpty ? null : t;
  }

  static String? _trimOrNull(String? raw, {required int maxLen}) {
    final t = _nullIfEmpty(raw);
    if (t == null) return null;
    return t.length > maxLen ? t.substring(0, maxLen) : t;
  }
}

/// Validates Bangladesh bounding box used by `public.feedback` CHECK constraints.
bool isInsideBangladesh(double lat, double lng) {
  return lat >= 20.0 && lat <= 27.0 && lng >= 88.0 && lng <= 93.0;
}

/// Basic email validation matching the SQL constraint on `feedback_contacts`.
bool isValidFeedbackEmail(String raw) {
  final t = raw.trim();
  if (t.length < 5 || t.length > 254) return false;
  return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(t);
}

/// Generates a RFC 4122 UUID v4 without adding an external dependency.
String generateFeedbackUuid() {
  final rng = math.Random.secure();
  final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  String hex(int b) => b.toRadixString(16).padLeft(2, '0');
  return '${hex(bytes[0])}${hex(bytes[1])}${hex(bytes[2])}${hex(bytes[3])}-'
      '${hex(bytes[4])}${hex(bytes[5])}-'
      '${hex(bytes[6])}${hex(bytes[7])}-'
      '${hex(bytes[8])}${hex(bytes[9])}-'
      '${hex(bytes[10])}${hex(bytes[11])}${hex(bytes[12])}${hex(bytes[13])}${hex(bytes[14])}${hex(bytes[15])}';
}

/// Converts drawn map strokes into a GeoJSON MultiLineString (`[lng, lat]`).
Map<String, dynamic>? buildDrawnPathGeoJson(List<List<GeoPoint>> strokes) {
  final validStrokes = strokes
      .map(
        (s) => s
            .where((p) => isInsideBangladesh(p.lat, p.lng))
            .map((p) => [
                  double.parse(p.lng.toStringAsFixed(6)),
                  double.parse(p.lat.toStringAsFixed(6)),
                ])
            .toList(growable: false),
      )
      .where((s) => s.length >= 2)
      .toList(growable: false);

  if (validStrokes.isEmpty) return null;
  return {
    'type': 'MultiLineString',
    'coordinates': validStrokes,
  };
}

/// Resizes and compresses a captured PNG/RGBA screenshot into a compact JPEG
/// suitable for mobile data and the 2 MB `feedback-screenshots` bucket limit.
Uint8List? compressFeedbackScreenshot(
  Uint8List rawBytes, {
  int maxWidth = 1080,
  int quality = 76,
}) {
  final decoded = img.decodeImage(rawBytes);
  if (decoded == null) return null;
  final resized = decoded.width > maxWidth
      ? img.copyResize(decoded, width: maxWidth)
      : decoded;
  return Uint8List.fromList(img.encodeJpg(resized, quality: quality));
}

/// Projects normalized `[0..1]` screenshot coordinates inside a north-up
/// embedded map rectangle back to real `(lat, lng)` coordinates using Web
/// Mercator bounds (independent of tile size, DPR, and JPEG resize width).
class ScreenshotMapProjection {
  final Rect normalizedMapRect;
  final double north;
  final double south;
  final double east;
  final double west;

  const ScreenshotMapProjection({
    required this.normalizedMapRect,
    required this.north,
    required this.south,
    required this.east,
    required this.west,
  });

  /// Converts a normalized screenshot point `(nx, ny)` in `[0..1]` into a
  /// [GeoPoint], returning `null` if the point lies outside the map rectangle.
  GeoPoint? toGeoPoint(double nx, double ny) {
    if (normalizedMapRect.width <= 0 || normalizedMapRect.height <= 0) {
      return null;
    }
    final u = (nx - normalizedMapRect.left) / normalizedMapRect.width;
    final v = (ny - normalizedMapRect.top) / normalizedMapRect.height;
    if (u < 0.0 || u > 1.0 || v < 0.0 || v > 1.0) return null;

    final lng = west + u * (east - west);
    final northMerc = _latToMercatorY(north);
    final southMerc = _latToMercatorY(south);
    final mercY = northMerc + v * (southMerc - northMerc);
    final lat = _mercatorYToLat(mercY);
    final point = GeoPoint(lat, lng);
    return point.isValid ? point : null;
  }

  static double _latToMercatorY(double latDeg) {
    final clamped = latDeg.clamp(-85.05112878, 85.05112878);
    final rad = clamped * math.pi / 180.0;
    return math.log(math.tan(math.pi / 4.0 + rad / 2.0));
  }

  static double _mercatorYToLat(double mercY) {
    final expVal = math.exp(mercY);
    return (2.0 * math.atan(expVal) - math.pi / 2.0) * 180.0 / math.pi;
  }
}
