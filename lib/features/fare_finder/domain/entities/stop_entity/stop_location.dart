import '../../../../../core/geo/geo_math.dart';
import '../../../../../core/geo/geo_point.dart';
import 'stop_entity.dart';

/// Normalizes stop search text by lowercasing and removing spaces, hyphens,
/// and common punctuation so queries like `"mirpur 10"` match `"Mirpur-10"`
/// and `"banglamotor"` matches `"Bangla Motor"`.
String normalizeStopSearchText(String raw) {
  return raw
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'[\s\-_/.,()]+'), '');
}

/// Spatial and alias-matching helpers for [StopEntity], matching the repo's
/// extension style (`fare_result_proof.dart`) to keep the entity class lean.
extension StopLocationX on StopEntity {
  bool get hasCoordinates {
    if (lat == null || lng == null) return false;
    return GeoPoint(lat!, lng!).isValid;
  }

  GeoPoint? get geoPoint => hasCoordinates ? GeoPoint(lat!, lng!) : null;

  bool get isCoordVerified =>
      coordConfidence == 'verified' || coordConfidence == 'auto_matched';

  /// Matches English name, Bangla name, Bangla aliases, or search keywords
  /// using both raw substring and space/hyphen-normalized matching.
  bool matchesQuery(String rawQuery) {
    final query = rawQuery.trim().toLowerCase();
    if (query.isEmpty) return true;
    final compactQuery = normalizeStopSearchText(query);

    bool matchesField(String? value) {
      if (value == null || value.isEmpty) return false;
      final lower = value.toLowerCase();
      if (lower.contains(query)) return true;
      return compactQuery.isNotEmpty &&
          normalizeStopSearchText(lower).contains(compactQuery);
    }

    if (matchesField(nameBn)) return true;
    if (matchesField(nameEn)) return true;
    if (matchesField(searchTerms)) return true;
    return aliasesBn.any(matchesField);
  }
}

/// Filters and ranks stops for search dropdowns:
/// exact/prefix matches first, official stops ahead of local stops, and
/// mapped stops ahead of unmapped stops.
List<StopEntity> rankStopsForQuery(
  Iterable<StopEntity> candidates,
  String rawQuery,
) {
  final query = rawQuery.trim().toLowerCase();
  final compactQuery = normalizeStopSearchText(query);
  if (query.isEmpty) return candidates.toList();

  int score(StopEntity stop) {
    final en = normalizeStopSearchText(stop.nameEn ?? '');
    final bn = normalizeStopSearchText(stop.nameBn);
    if (en == compactQuery || bn == compactQuery) return 0;
    if (en.startsWith(compactQuery) || bn.startsWith(compactQuery)) return 1;
    if (en.contains(compactQuery) || bn.contains(compactQuery)) return 2;
    return 3;
  }

  final matched = candidates.where((s) => s.matchesQuery(query)).toList();
  matched.sort((a, b) {
    final scoreCmp = score(a).compareTo(score(b));
    if (scoreCmp != 0) return scoreCmp;
    if (a.isOfficial != b.isOfficial) return a.isOfficial ? -1 : 1;
    if (a.hasCoordinates != b.hasCoordinates) return a.hasCoordinates ? -1 : 1;
    final nameA = (a.nameEn ?? a.nameBn).toLowerCase();
    final nameB = (b.nameEn ?? b.nameBn).toLowerCase();
    return nameA.compareTo(nameB);
  });
  return matched;
}

/// Ranks stops with valid coordinates by Haversine distance from [target].
List<({StopEntity stop, double distanceKm})> rankStopsByDistance({
  required GeoPoint target,
  required Iterable<StopEntity> candidates,
  double? maxRadiusKm,
  int limit = 10,
}) {
  final ranked = <({StopEntity stop, double distanceKm})>[];
  for (final stop in candidates) {
    final pt = stop.geoPoint;
    if (pt == null) continue;
    final dist = haversineDistanceKm(target, pt);
    if (maxRadiusKm != null && dist > maxRadiusKm) continue;
    ranked.add((stop: stop, distanceKm: dist));
  }

  ranked.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
  if (ranked.length > limit) {
    return ranked.sublist(0, limit);
  }
  return ranked;
}
