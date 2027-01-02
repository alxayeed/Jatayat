import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/feedback_admin_item.dart';

abstract interface class FeedbackAdminRepository {
  String get modeLabel;
  Future<List<FeedbackAdminItem>> fetchItems();
  Future<void> updateStatus({
    required String id,
    required FeedbackStatus status,
    String? resolutionNote,
  });
  Future<String?> resolveScreenshotUrl(String screenshotPath);
  Future<List<FeedbackAdminStopRef>> fetchRouteStops(String routeId);
}

/// Dev-only local proxy repository talking to `tools/feedback_dashboard/server.py`.
/// Used when local Docker Supabase has no Auth container (`FLAVOR != 'prod'`).
class LocalProxyFeedbackAdminRepository implements FeedbackAdminRepository {
  final String baseUrl;
  final http.Client _client;

  LocalProxyFeedbackAdminRepository({
    this.baseUrl = 'http://127.0.0.1:8787',
    http.Client? client,
  }) : _client = client ?? http.Client();

  @override
  String get modeLabel => 'Local Dev Proxy (127.0.0.1:8787)';

  @override
  Future<List<FeedbackAdminItem>> fetchItems() async {
    final resp = await _client
        .get(Uri.parse('$baseUrl/api/feedback'))
        .timeout(const Duration(seconds: 10));
    if (resp.statusCode != 200) {
      throw StateError(
        'Local feedback proxy returned HTTP ${resp.statusCode}. '
        'Ensure tools/feedback_dashboard/server.py is running.',
      );
    }
    final decoded = jsonDecode(resp.body) as Map<String, dynamic>;
    final rawItems = (decoded['items'] as List?) ?? const [];
    return rawItems
        .whereType<Map<String, dynamic>>()
        .map(FeedbackAdminItem.fromJson)
        .toList(growable: false);
  }

  @override
  Future<void> updateStatus({
    required String id,
    required FeedbackStatus status,
    String? resolutionNote,
  }) async {
    final resp = await _client
        .post(
          Uri.parse('$baseUrl/api/feedback/$id/status'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'status': status.dbValue,
            'resolution_note': resolutionNote?.trim(),
          }),
        )
        .timeout(const Duration(seconds: 10));
    if (resp.statusCode != 200) {
      throw StateError('Failed to update status (HTTP ${resp.statusCode})');
    }
  }

  @override
  Future<String?> resolveScreenshotUrl(String screenshotPath) async {
    final safe = screenshotPath.replaceFirst(RegExp(r'^/+'), '');
    if (safe.isEmpty) return null;
    return '$baseUrl/screenshots/$safe';
  }

  @override
  Future<List<FeedbackAdminStopRef>> fetchRouteStops(String routeId) async {
    final resp = await _client
        .get(Uri.parse('$baseUrl/api/route/$routeId'))
        .timeout(const Duration(seconds: 10));
    if (resp.statusCode != 200) return const [];
    final decoded = jsonDecode(resp.body) as Map<String, dynamic>;
    final stops = (decoded['stops'] as List?) ?? const [];
    return stops.whereType<Map<String, dynamic>>().map((s) {
      return FeedbackAdminStopRef(
        sequenceOrder: (s['sequence_order'] as num?)?.toInt() ?? 0,
        id: s['id'] as String,
        nameEn: s['name_en'] as String?,
        nameBn: s['name_bn'] as String?,
        lat: (s['lat'] as num?)?.toDouble(),
        lng: (s['lng'] as num?)?.toDouble(),
        isOfficial: (s['is_official'] as bool?) ?? true,
      );
    }).toList(growable: false);
  }
}

/// Authenticated Supabase repository backed by RLS policies & Storage signed URLs.
class SupabaseFeedbackAdminRepository implements FeedbackAdminRepository {
  final SupabaseClient _supabase;

  SupabaseFeedbackAdminRepository({required SupabaseClient supabase})
      : _supabase = supabase;

  @override
  String get modeLabel {
    final email = _supabase.auth.currentUser?.email ?? 'authenticated';
    return 'Supabase Auth • $email';
  }

  @override
  Future<List<FeedbackAdminItem>> fetchItems() async {
    final rows = await _supabase
        .from('feedback')
        .select('''
          *,
          routes:route_id(name_en, name_bn),
          stops:stop_id(name_en, name_bn, is_official),
          after_stops:after_stop_id(name_en, name_bn)
        ''')
        .order('created_at', ascending: false);

    return (rows as List).whereType<Map<String, dynamic>>().map((row) {
      final route = row['routes'] as Map<String, dynamic>?;
      final stop = row['stops'] as Map<String, dynamic>?;
      final after = row['after_stops'] as Map<String, dynamic>?;
      final merged = Map<String, dynamic>.from(row)
        ..['route_name_en'] = route?['name_en']
        ..['route_name_bn'] = route?['name_bn']
        ..['stop_name_en'] = stop?['name_en']
        ..['stop_name_bn'] = stop?['name_bn']
        ..['stop_is_official'] = stop?['is_official']
        ..['after_stop_name_en'] = after?['name_en']
        ..['after_stop_name_bn'] = after?['name_bn'];
      final geo = row['drawn_path_geojson'];
      if (geo is Map && geo['coordinates'] is List) {
        final coords = geo['coordinates'] as List;
        merged['stroke_count'] = coords.length;
        merged['point_count'] = coords.fold<int>(
          0,
          (acc, seg) => acc + (seg is List ? seg.length : 0),
        );
      }
      return FeedbackAdminItem.fromJson(merged);
    }).toList(growable: false);
  }

  @override
  Future<void> updateStatus({
    required String id,
    required FeedbackStatus status,
    String? resolutionNote,
  }) async {
    final isResolved = status == FeedbackStatus.fixed ||
        status == FeedbackStatus.wontFix ||
        status == FeedbackStatus.duplicate;
    final payload = <String, dynamic>{
      'status': status.dbValue,
      'resolution_note': (resolutionNote?.trim().isEmpty ?? true)
          ? null
          : resolutionNote!.trim(),
    };
    // Preserve the original `resolved_at` timestamp when archiving a fixed item.
    if (status != FeedbackStatus.archived) {
      payload['resolved_at'] =
          isResolved ? DateTime.now().toUtc().toIso8601String() : null;
    }
    await _supabase.from('feedback').update(payload).eq('id', id);
  }

  @override
  Future<String?> resolveScreenshotUrl(String screenshotPath) async {
    final safe = screenshotPath.replaceFirst(RegExp(r'^/+'), '');
    if (safe.isEmpty) return null;
    try {
      return await _supabase.storage
          .from('feedback-screenshots')
          .createSignedUrl(safe, 300);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<List<FeedbackAdminStopRef>> fetchRouteStops(String routeId) async {
    final rows = await _supabase
        .from('route_stops')
        .select('sequence_order, stops:stop_id(id, name_en, name_bn, lat, lng, is_official)')
        .eq('route_id', routeId)
        .eq('is_active', true)
        .order('sequence_order', ascending: true);

    return (rows as List).whereType<Map<String, dynamic>>().map((r) {
      final s = r['stops'] as Map<String, dynamic>?;
      if (s == null) return null;
      return FeedbackAdminStopRef(
        sequenceOrder: (r['sequence_order'] as num?)?.toInt() ?? 0,
        id: s['id'] as String,
        nameEn: s['name_en'] as String?,
        nameBn: s['name_bn'] as String?,
        lat: (s['lat'] as num?)?.toDouble(),
        lng: (s['lng'] as num?)?.toDouble(),
        isOfficial: (s['is_official'] as bool?) ?? true,
      );
    }).whereType<FeedbackAdminStopRef>().toList(growable: false);
  }
}
