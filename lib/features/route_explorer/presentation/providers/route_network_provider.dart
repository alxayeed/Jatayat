import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/core_providers.dart';
import '../../../../core/geo/geo_point.dart';

/// Lightweight stop coordinate payload for the interactive Route Network Map.
class RouteNetworkStop {
  final String stopId;
  final String nameBn;
  final String? nameEn;
  final double lat;
  final double lng;
  final bool isOfficial;
  final double cumulativeDistanceKm;

  const RouteNetworkStop({
    required this.stopId,
    required this.nameBn,
    this.nameEn,
    required this.lat,
    required this.lng,
    required this.isOfficial,
    required this.cumulativeDistanceKm,
  });

  GeoPoint get point => GeoPoint(lat, lng);
}

/// Summary route + ordered mappable stops for rendering the full network map.
class RouteNetworkItem {
  final String id;
  final String routeCode;
  final String nameBn;
  final String? nameEn;
  final String region;
  final double? totalDistanceKm;
  final List<RouteNetworkStop> stops;
  final String colorHex;

  const RouteNetworkItem({
    required this.id,
    required this.routeCode,
    required this.nameBn,
    this.nameEn,
    required this.region,
    this.totalDistanceKm,
    required this.stops,
    required this.colorHex,
  });

  List<GeoPoint> get points =>
      stops.map((s) => s.point).toList(growable: false);

  Color get color => Color(int.parse(colorHex.replaceFirst('#', '0xFF')));
}

/// High-contrast transit palette tuned for OpenFreeMap Liberty basemap.
const List<String> kNetworkRouteColors = <String>[
  '#0F7B2D', // Emerald
  '#1A73E8', // Transit Blue
  '#D93025', // Signal Red
  '#E37400', // Amber Orange
  '#7B1FA2', // Deep Purple
  '#00838F', // Teal
  '#C2185B', // Magenta
  '#3949AB', // Indigo
  '#558B2F', // Olive Green
  '#5D4037', // Espresso
  '#0277BD', // Cerulean
  '#BF360C', // Rust
];

String routeNetworkColorHex(int index) {
  return kNetworkRouteColors[index % kNetworkRouteColors.length];
}

int _naturalRouteSortKey(String code) {
  final match = RegExp(r'(\d+)').firstMatch(code);
  return match != null ? int.tryParse(match.group(1)!) ?? 9999 : 9999;
}

/// Currently highlighted route ID on the inline Route Explorer network map.
/// Shared so `RouteDetailsScreen` can jump back to Route Explorer pre-focused
/// on the same route.
final selectedNetworkRouteIdProvider = StateProvider<String?>((ref) => null);

/// Optional user/navigation override for showing the inline network map in
/// `RouteListScreen`. `null` uses the platform default (shown on wide/landscape
/// screens, collapsed to the fast card list on portrait mobile).
final routeExplorerShowMapProvider = StateProvider<bool?>((ref) => null);

/// Loads all active routes and their mapped stops for [region] in a fast
/// paginated batch directly from Supabase so the full network renders in one shot.
final routeNetworkProvider = FutureProvider.autoDispose
    .family<List<RouteNetworkItem>, String>((ref, region) async {
      final supabase = ref.watch(supabaseClientProvider);
      final targetRegion = region.toUpperCase();

      // 1. Resolve all active revisions (Dhaka & CTG may use separate active revisions).
      final revRows = await supabase
          .from('revisions')
          .select('id')
          .eq('is_active', true);
      final revIds = (revRows as List)
          .map((r) => r['id'] as String)
          .toList(growable: false);
      if (revIds.isEmpty) return const [];

      // 2. Fetch active routes for the target region.
      final routeRows = await supabase
          .from('routes')
          .select('id, route_code, name_bn, name_en, region, total_distance_km')
          .inFilter('revision_id', revIds)
          .eq('is_active', true)
          .ilike('region', targetRegion);

      final rawRoutes = List<Map<String, dynamic>>.from(routeRows as List);
      if (rawRoutes.isEmpty) return const [];

      rawRoutes.sort((a, b) {
        final codeA = (a['route_code'] as String?) ?? '';
        final codeB = (b['route_code'] as String?) ?? '';
        final na = _naturalRouteSortKey(codeA);
        final nb = _naturalRouteSortKey(codeB);
        if (na != nb) return na.compareTo(nb);
        return codeA.compareTo(codeB);
      });

      final routeIds = rawRoutes
          .map((r) => r['id'] as String)
          .toList(growable: false);

      // 3. Fetch all active route_stops + stop coordinates in 1000-row pages
      //    so Dhaka's ~3,000 rows are never truncated by PostgREST's default cap.
      final stopsByRoute = <String, List<Map<String, dynamic>>>{};
      const pageSize = 1000;
      var offset = 0;
      while (true) {
        final batch = await supabase
            .from('route_stops')
            .select(
              'route_id, sequence_order, cumulative_distance_km, '
              'stops(id, name_bn, name_en, lat, lng, is_official)',
            )
            .inFilter('route_id', routeIds)
            .eq('is_active', true)
            .order('route_id', ascending: true)
            .order('sequence_order', ascending: true)
            .range(offset, offset + pageSize - 1);

        final list = batch as List;
        if (list.isEmpty) break;
        for (final item in list) {
          final row = item as Map<String, dynamic>;
          final rid = row['route_id'] as String?;
          if (rid == null) continue;
          stopsByRoute.putIfAbsent(rid, () => []).add(row);
        }
        if (list.length < pageSize) break;
        offset += pageSize;
      }

      // 4. Build typed items with deterministic colors.
      final items = <RouteNetworkItem>[];
      for (var i = 0; i < rawRoutes.length; i++) {
        final r = rawRoutes[i];
        final rid = r['id'] as String;
        final rawStops = stopsByRoute[rid] ?? const [];
        rawStops.sort(
          (a, b) => ((a['sequence_order'] as num?) ?? 0).compareTo(
            (b['sequence_order'] as num?) ?? 0,
          ),
        );

        final mappedStops = <RouteNetworkStop>[];
        for (final row in rawStops) {
          final st = row['stops'] as Map<String, dynamic>?;
          if (st == null) continue;
          final lat = (st['lat'] as num?)?.toDouble();
          final lng = (st['lng'] as num?)?.toDouble();
          if (lat == null || lng == null || !GeoPoint(lat, lng).isValid) {
            continue;
          }
          mappedStops.add(
            RouteNetworkStop(
              stopId: st['id'] as String,
              nameBn: (st['name_bn'] as String?) ?? '',
              nameEn: st['name_en'] as String?,
              lat: lat,
              lng: lng,
              isOfficial: st['is_official'] != false,
              cumulativeDistanceKm:
                  (row['cumulative_distance_km'] as num?)?.toDouble() ?? 0.0,
            ),
          );
        }

        if (mappedStops.length < 2) continue;

        items.add(
          RouteNetworkItem(
            id: rid,
            routeCode: (r['route_code'] as String?) ?? '',
            nameBn: (r['name_bn'] as String?) ?? '',
            nameEn: r['name_en'] as String?,
            region: (r['region'] as String?) ?? targetRegion,
            totalDistanceKm: (r['total_distance_km'] as num?)?.toDouble(),
            stops: mappedStops,
            colorHex: routeNetworkColorHex(i),
          ),
        );
      }

      return items;
    });
