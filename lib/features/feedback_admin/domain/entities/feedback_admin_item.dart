import '../../../../core/geo/geo_point.dart';

enum FeedbackStatus {
  open('open', 'Open'),
  inReview('in_review', 'In Review'),
  fixed('fixed', 'Fixed'),
  archived('archived', 'Archived'),
  wontFix('wont_fix', "Won't Fix"),
  duplicate('duplicate', 'Duplicate');

  final String dbValue;
  final String label;
  const FeedbackStatus(this.dbValue, this.label);

  static FeedbackStatus fromDb(String? raw) {
    for (final s in values) {
      if (s.dbValue == raw) return s;
    }
    return FeedbackStatus.open;
  }
}

class FeedbackAdminStopRef {
  final int sequenceOrder;
  final String id;
  final String? nameEn;
  final String? nameBn;
  final double? lat;
  final double? lng;
  final bool isOfficial;

  const FeedbackAdminStopRef({
    required this.sequenceOrder,
    required this.id,
    this.nameEn,
    this.nameBn,
    this.lat,
    this.lng,
    this.isOfficial = true,
  });

  bool get hasCoordinates =>
      lat != null && lng != null && GeoPoint(lat!, lng!).isValid;

  String displayName({required bool isBn}) {
    if (isBn) return (nameBn?.isNotEmpty == true ? nameBn : nameEn) ?? id;
    return (nameEn?.isNotEmpty == true ? nameEn : nameBn) ?? id;
  }
}

class FeedbackAdminItem {
  final String id;
  final String type;
  final FeedbackStatus status;
  final String sourceScreen;
  final String region;
  final String? routeId;
  final String? routeCode;
  final String? routeNameEn;
  final String? routeNameBn;
  final String? stopId;
  final String? stopNameEn;
  final String? stopNameBn;
  final bool? stopIsOfficial;
  final String? afterStopId;
  final String? afterStopNameEn;
  final String? afterStopNameBn;
  final String? suggestedNameBn;
  final String? suggestedNameEn;
  final double? currentLat;
  final double? currentLng;
  final double? suggestedLat;
  final double? suggestedLng;
  final Map<String, dynamic>? drawnPathGeoJson;
  final String? screenshotPath;
  final String? busOperator;
  final String? note;
  final String? appVersion;
  final String? contactEmail;
  final String? resolutionNote;
  final DateTime? resolvedAt;
  final DateTime? createdAt;
  final int affectedRoutes;
  final int strokeCount;
  final int pointCount;

  const FeedbackAdminItem({
    required this.id,
    required this.type,
    required this.status,
    required this.sourceScreen,
    required this.region,
    this.routeId,
    this.routeCode,
    this.routeNameEn,
    this.routeNameBn,
    this.stopId,
    this.stopNameEn,
    this.stopNameBn,
    this.stopIsOfficial,
    this.afterStopId,
    this.afterStopNameEn,
    this.afterStopNameBn,
    this.suggestedNameBn,
    this.suggestedNameEn,
    this.currentLat,
    this.currentLng,
    this.suggestedLat,
    this.suggestedLng,
    this.drawnPathGeoJson,
    this.screenshotPath,
    this.busOperator,
    this.note,
    this.appVersion,
    this.contactEmail,
    this.resolutionNote,
    this.resolvedAt,
    this.createdAt,
    this.affectedRoutes = 0,
    this.strokeCount = 0,
    this.pointCount = 0,
  });

  bool get isSpatial =>
      type == 'wrong_route_path' ||
      type == 'wrong_stop_location' ||
      type == 'missing_stop';

  bool get hasScreenshot =>
      screenshotPath != null && screenshotPath!.trim().isNotEmpty;

  String get typeLabel {
    switch (type) {
      case 'wrong_route_path':
        return 'Wrong Route Path';
      case 'wrong_stop_location':
        return 'Wrong Stop Pin';
      case 'missing_stop':
        return 'Missing Stop';
      case 'wrong_fare_or_proof':
        return 'Wrong Fare / Proof';
      case 'other':
        return 'Other';
      default:
        return type.replaceAll('_', ' ');
    }
  }

  String get maskedEmail {
    final raw = contactEmail?.trim();
    if (raw == null || raw.isEmpty) return '';
    final at = raw.indexOf('@');
    if (at <= 1) return '***';
    return '${raw[0]}***${raw.substring(at)}';
  }

  List<List<GeoPoint>> get drawnStrokes {
    final geo = drawnPathGeoJson;
    if (geo == null) return const [];
    final coords = geo['coordinates'];
    if (coords is! List) return const [];
    final strokes = <List<GeoPoint>>[];
    for (final seg in coords) {
      if (seg is! List) continue;
      final pts = <GeoPoint>[];
      for (final pt in seg) {
        if (pt is List && pt.length >= 2) {
          final lng = (pt[0] as num?)?.toDouble();
          final lat = (pt[1] as num?)?.toDouble();
          if (lat != null && lng != null) {
            pts.add(GeoPoint(lat, lng));
          }
        }
      }
      if (pts.length >= 2) strokes.add(pts);
    }
    return strokes;
  }

  FeedbackAdminItem copyWith({
    FeedbackStatus? status,
    String? resolutionNote,
    DateTime? resolvedAt,
  }) {
    return FeedbackAdminItem(
      id: id,
      type: type,
      status: status ?? this.status,
      sourceScreen: sourceScreen,
      region: region,
      routeId: routeId,
      routeCode: routeCode,
      routeNameEn: routeNameEn,
      routeNameBn: routeNameBn,
      stopId: stopId,
      stopNameEn: stopNameEn,
      stopNameBn: stopNameBn,
      stopIsOfficial: stopIsOfficial,
      afterStopId: afterStopId,
      afterStopNameEn: afterStopNameEn,
      afterStopNameBn: afterStopNameBn,
      suggestedNameBn: suggestedNameBn,
      suggestedNameEn: suggestedNameEn,
      currentLat: currentLat,
      currentLng: currentLng,
      suggestedLat: suggestedLat,
      suggestedLng: suggestedLng,
      drawnPathGeoJson: drawnPathGeoJson,
      screenshotPath: screenshotPath,
      busOperator: busOperator,
      note: note,
      appVersion: appVersion,
      contactEmail: contactEmail,
      resolutionNote: resolutionNote ?? this.resolutionNote,
      resolvedAt: resolvedAt ?? this.resolvedAt,
      createdAt: createdAt,
      affectedRoutes: affectedRoutes,
      strokeCount: strokeCount,
      pointCount: pointCount,
    );
  }

  factory FeedbackAdminItem.fromJson(Map<String, dynamic> j) {
    double? toDouble(Object? v) => (v is num) ? v.toDouble() : double.tryParse('$v');
    int toInt(Object? v) => (v is num) ? v.toInt() : (int.tryParse('$v') ?? 0);
    DateTime? toDate(Object? v) => v is String ? DateTime.tryParse(v) : null;

    return FeedbackAdminItem(
      id: j['id'] as String,
      type: (j['type'] as String?) ?? 'other',
      status: FeedbackStatus.fromDb(j['status'] as String?),
      sourceScreen: (j['source_screen'] as String?) ?? 'unknown',
      region: (j['region'] as String?) ?? 'unknown',
      routeId: j['route_id'] as String?,
      routeCode: j['route_code'] as String?,
      routeNameEn: j['route_name_en'] as String?,
      routeNameBn: j['route_name_bn'] as String?,
      stopId: j['stop_id'] as String?,
      stopNameEn: j['stop_name_en'] as String?,
      stopNameBn: j['stop_name_bn'] as String?,
      stopIsOfficial: j['stop_is_official'] as bool?,
      afterStopId: j['after_stop_id'] as String?,
      afterStopNameEn: j['after_stop_name_en'] as String?,
      afterStopNameBn: j['after_stop_name_bn'] as String?,
      suggestedNameBn: j['suggested_name_bn'] as String?,
      suggestedNameEn: j['suggested_name_en'] as String?,
      currentLat: toDouble(j['current_lat']),
      currentLng: toDouble(j['current_lng']),
      suggestedLat: toDouble(j['suggested_lat']),
      suggestedLng: toDouble(j['suggested_lng']),
      drawnPathGeoJson: j['drawn_path_geojson'] is Map<String, dynamic>
          ? j['drawn_path_geojson'] as Map<String, dynamic>
          : null,
      screenshotPath: j['screenshot_path'] as String?,
      busOperator: j['bus_operator'] as String?,
      note: j['note'] as String?,
      appVersion: j['app_version'] as String?,
      contactEmail: j['contact_email'] as String?,
      resolutionNote: j['resolution_note'] as String?,
      resolvedAt: toDate(j['resolved_at']),
      createdAt: toDate(j['created_at']),
      affectedRoutes: toInt(j['affected_routes']),
      strokeCount: toInt(j['stroke_count']),
      pointCount: toInt(j['point_count']),
    );
  }
}
