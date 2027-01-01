import 'dart:convert';

import '../../../../core/database/local_database.dart';
import '../../../../core/geo/geo_math.dart';
import '../../../../core/geo/geo_point.dart';
import '../../domain/entities/estimated_fare_result.dart';
import '../../domain/entities/stop_entity/stop_entity.dart';
import '../../domain/entities/stop_entity/stop_location.dart';
import '../models/fare_result_model/fare_result_model.dart';

/// Active statutory fare rate parameters for a region/revision.
class ActiveFareRate {
  final String revisionId;
  final String revisionName;
  final double baseFarePerKm;
  final int minimumFare;

  const ActiveFareRate({
    required this.revisionId,
    required this.revisionName,
    required this.baseFarePerKm,
    required this.minimumFare,
  });
}

/// Shared-route segment and bracketing official BRTA gazette fares for an
/// estimated trip between two stops that share at least one active route.
class SharedRouteBracket {
  final String routeId;
  final String routeCode;
  final String routeNameBn;
  final String? routeNameEn;
  final double distanceKm;
  final double baseFarePerKm;
  final int minimumFare;
  final List<EstimatedSegmentStop> segmentStops;
  final bool swapSegmentEndpoints;
  final FareResultModel? outerOfficialFare;
  final FareResultModel? innerOfficialFare;

  const SharedRouteBracket({
    required this.routeId,
    required this.routeCode,
    required this.routeNameBn,
    required this.distanceKm,
    required this.baseFarePerKm,
    required this.minimumFare,
    required this.segmentStops,
    required this.swapSegmentEndpoints,
    this.routeNameEn,
    this.outerOfficialFare,
    this.innerOfficialFare,
  });
}

/// SQLite-backed spatial & route-bracketing query layer for hybrid fare
/// calculation and nearby official gazette reference lookup.
///
/// Kept separate from `FareRemoteDataSource` (Interface Segregation) because
/// bounding-box spatial and route-bracketing queries operate strictly on the
/// local indexed cache.
class SpatialFareLocalDataSource {
  final LocalDatabase _localDB;

  const SpatialFareLocalDataSource(this._localDB);

  /// Pre-filters `stops` using the B-Tree index on `(lat, lng)` and ranks the
  /// resulting candidates by exact Haversine distance.
  Future<List<({StopEntity stop, double distanceKm})>> findNearbyStops({
    required GeoPoint target,
    double radiusKm = 1.5,
    String? region,
    int limit = 10,
  }) async {
    final db = await _localDB.database;
    final box = computeBoundingBox(target, radiusKm);

    final whereParts = <String>[
      'is_active = 1',
      'lat IS NOT NULL',
      'lng IS NOT NULL',
      'NOT (lat = 0 AND lng = 0)',
      'lat BETWEEN ? AND ?',
      'lng BETWEEN ? AND ?',
    ];
    final args = <Object>[box.minLat, box.maxLat, box.minLng, box.maxLng];

    if (region != null) {
      whereParts.add('region = ?');
      args.add(region);
    }

    final rows = await db.query(
      'stops',
      columns: const [
        'id',
        'name_bn',
        'name_en',
        'lat',
        'lng',
        'coord_confidence',
        'coord_source',
        'search_terms',
        'aliases_bn',
        'is_official',
      ],
      where: whereParts.join(' AND '),
      whereArgs: args,
    );

    final entities = rows.map(stopEntityFromSqliteRow).toList();
    return rankStopsByDistance(
      target: target,
      candidates: entities,
      maxRadiusKm: radiusKm,
      limit: limit,
    );
  }

  /// Finds the best active route passing through both [originId] and
  /// [destinationId], extracts the ordered stops in that segment, and fetches
  /// the nearest official BRTA gazette fares bracketing the trip (outer
  /// enclosing fare and optional inner contained fare).
  Future<SharedRouteBracket?> findBestSharedRouteEstimate({
    required String originId,
    required String destinationId,
  }) async {
    if (originId.isEmpty || destinationId.isEmpty || originId == destinationId) {
      return null;
    }

    final db = await _localDB.database;

    // 1. Pick the shortest active route containing both stops.
    final routeRows = await db.rawQuery('''
      SELECT
        r.id AS route_id,
        r.route_code,
        r.name_bn AS route_name_bn,
        r.name_en AS route_name_en,
        CAST(rev.base_fare_per_km AS REAL) AS base_fare_per_km,
        CAST(rev.minimum_fare AS INTEGER) AS minimum_fare,
        ABS(CAST(rs2.cumulative_distance_km AS REAL) - CAST(rs1.cumulative_distance_km AS REAL)) AS segment_km
      FROM route_stops rs1
      JOIN route_stops rs2 ON rs1.route_id = rs2.route_id
      JOIN routes r ON r.id = rs1.route_id
      JOIN revisions rev ON rev.id = r.revision_id
      WHERE rs1.stop_id = ?
        AND rs2.stop_id = ?
        AND rs1.is_active = 1
        AND rs2.is_active = 1
        AND r.is_active = 1
        AND rev.is_active = 1
        AND rs1.cumulative_distance_km IS NOT NULL
        AND rs2.cumulative_distance_km IS NOT NULL
      ORDER BY segment_km ASC, r.route_code ASC
      LIMIT 1
    ''', [originId, destinationId]);

    if (routeRows.isEmpty) return null;
    final routeRow = routeRows.first;
    final routeId = routeRow['route_id'] as String;
    final segmentKm = (routeRow['segment_km'] as num?)?.toDouble() ?? 0.0;
    final baseRate = (routeRow['base_fare_per_km'] as num?)?.toDouble();
    final minFare = (routeRow['minimum_fare'] as num?)?.toInt();
    if (segmentKm <= 0 || baseRate == null || minFare == null) return null;

    // 2. Load the full ordered route stop list with per-route official status.
    final stopRows = await db.rawQuery('''
      SELECT
        rs.stop_id,
        rs.sequence_order,
        CAST(rs.cumulative_distance_km AS REAL) AS cumulative_distance_km,
        s.name_bn,
        s.name_en,
        s.lat,
        s.lng,
        s.coord_confidence,
        s.is_official,
        CASE WHEN EXISTS (
          SELECT 1 FROM fares f
          WHERE f.route_id = rs.route_id
            AND f.is_active = 1
            AND (f.from_stop_id = rs.stop_id OR f.to_stop_id = rs.stop_id)
        ) THEN 1 ELSE 0 END AS has_official_fare
      FROM route_stops rs
      JOIN stops s ON s.id = rs.stop_id
      WHERE rs.route_id = ?
        AND rs.is_active = 1
        AND s.is_active = 1
      ORDER BY rs.sequence_order ASC
    ''', [routeId]);

    final allStops = stopRows
        .map(
          (row) => EstimatedSegmentStop(
            stopId: row['stop_id'] as String,
            nameBn: (row['name_bn'] as String?) ?? '',
            nameEn: row['name_en'] as String?,
            lat: (row['lat'] as num?)?.toDouble(),
            lng: (row['lng'] as num?)?.toDouble(),
            cumulativeDistanceKm:
                (row['cumulative_distance_km'] as num?)?.toDouble() ?? 0.0,
            isOfficial: row['is_official'] != 0 && row['is_official'] != false,
            hasOfficialFare: row['has_official_fare'] != 0,
            coordConfidence: row['coord_confidence'] as String?,
          ),
        )
        .toList();

    final originIdx = allStops.indexWhere((s) => s.stopId == originId);
    final destIdx = allStops.indexWhere((s) => s.stopId == destinationId);
    if (originIdx == -1 || destIdx == -1 || originIdx == destIdx) return null;

    final startIdx = originIdx < destIdx ? originIdx : destIdx;
    final endIdx = originIdx < destIdx ? destIdx : originIdx;
    final swapEndpoints = originIdx > destIdx;
    final segmentStops = allStops.sublist(startIdx, endIdx + 1);

    // 3. Find outer official checkpoints (nearest official at/before start & at/after end).
    var outerStartIdx = -1;
    for (var i = startIdx; i >= 0; i--) {
      if (allStops[i].hasOfficialFare) {
        outerStartIdx = i;
        break;
      }
    }
    var outerEndIdx = -1;
    for (var i = endIdx; i < allStops.length; i++) {
      if (allStops[i].hasOfficialFare) {
        outerEndIdx = i;
        break;
      }
    }

    // 4. Find inner official checkpoints (nearest official at/after start & at/before end).
    var innerStartIdx = -1;
    for (var i = startIdx; i <= endIdx; i++) {
      if (allStops[i].hasOfficialFare) {
        innerStartIdx = i;
        break;
      }
    }
    var innerEndIdx = -1;
    for (var i = endIdx; i >= startIdx; i--) {
      if (allStops[i].hasOfficialFare) {
        innerEndIdx = i;
        break;
      }
    }

    FareResultModel? outerFare;
    if (outerStartIdx != -1 && outerEndIdx != -1 && outerStartIdx < outerEndIdx) {
      outerFare = await _findRouteFareBetween(
        routeId: routeId,
        stopA: allStops[outerStartIdx].stopId,
        stopB: allStops[outerEndIdx].stopId,
      );
    }

    FareResultModel? innerFare;
    if (innerStartIdx != -1 &&
        innerEndIdx != -1 &&
        innerStartIdx < innerEndIdx &&
        (innerStartIdx != outerStartIdx || innerEndIdx != outerEndIdx)) {
      innerFare = await _findRouteFareBetween(
        routeId: routeId,
        stopA: allStops[innerStartIdx].stopId,
        stopB: allStops[innerEndIdx].stopId,
      );
    }

    return SharedRouteBracket(
      routeId: routeId,
      routeCode: (routeRow['route_code'] as String?) ?? '',
      routeNameBn: (routeRow['route_name_bn'] as String?) ?? '',
      routeNameEn: routeRow['route_name_en'] as String?,
      distanceKm: segmentKm,
      baseFarePerKm: baseRate,
      minimumFare: minFare,
      segmentStops: segmentStops,
      swapSegmentEndpoints: swapEndpoints,
      outerOfficialFare: outerFare,
      innerOfficialFare: innerFare,
    );
  }

  Future<FareResultModel?> _findRouteFareBetween({
    required String routeId,
    required String stopA,
    required String stopB,
  }) async {
    final db = await _localDB.database;
    final rows = await db.rawQuery('''
      SELECT
        f.id AS fare_id,
        f.from_stop_id,
        s1.name_bn AS origin_name_bn,
        s1.name_en AS origin_name_en,
        f.to_stop_id,
        s2.name_bn AS destination_name_bn,
        s2.name_en AS destination_name_en,
        CAST(f.fare_amount AS REAL) AS fare_amount,
        CAST(f.travel_distance_km AS REAL) AS travel_distance_km,
        r.id AS route_id,
        r.route_code,
        r.name_bn AS route_name_bn,
        r.name_en AS route_name_en,
        CAST(r.total_distance_km AS REAL) AS route_total_distance,
        r.pdf_page_number AS pdf_page_number,
        CAST(rev.base_fare_per_km AS REAL) AS base_rate,
        CAST(rev.minimum_fare AS REAL) AS min_fare,
        d.pdf_url,
        d.btrc_url
      FROM fares f
      JOIN routes r ON f.route_id = r.id
      JOIN revisions rev ON f.revision_id = rev.id
      LEFT JOIN documents d ON r.document_id = d.id
      JOIN stops s1 ON f.from_stop_id = s1.id
      JOIN stops s2 ON f.to_stop_id = s2.id
      WHERE f.route_id = ?
        AND f.is_active = 1
        AND r.is_active = 1
        AND rev.is_active = 1
        AND (d.id IS NULL OR d.is_active = 1)
        AND (
          (f.from_stop_id = ? AND f.to_stop_id = ?)
          OR (f.from_stop_id = ? AND f.to_stop_id = ?)
        )
      LIMIT 1
    ''', [routeId, stopA, stopB, stopB, stopA]);

    if (rows.isEmpty) return null;
    return FareResultModel.fromJson(rows.first);
  }

  /// Finds official BRTA gazette fares whose origin and destination stops lie
  /// within [radiusKm] of [origin] and [destination] respectively.
  Future<List<FareResultModel>> findNearbyGazetteFares({
    required GeoPoint origin,
    required GeoPoint destination,
    double radiusKm = 1.5,
    String? region,
    int limit = 5,
  }) async {
    final nearOrigins = await findNearbyStops(
      target: origin,
      radiusKm: radiusKm,
      region: region,
      limit: 6,
    );
    final nearDestinations = await findNearbyStops(
      target: destination,
      radiusKm: radiusKm,
      region: region,
      limit: 6,
    );

    if (nearOrigins.isEmpty || nearDestinations.isEmpty) {
      return const [];
    }

    final originIds = nearOrigins.map((e) => e.stop.id).toList();
    final destIds = nearDestinations.map((e) => e.stop.id).toList();
    final oPlaceholders = List.filled(originIds.length, '?').join(',');
    final dPlaceholders = List.filled(destIds.length, '?').join(',');

    final db = await _localDB.database;
    final rows = await db.rawQuery('''
      SELECT
        f.id AS fare_id,
        f.from_stop_id,
        s1.name_bn AS origin_name_bn,
        s1.name_en AS origin_name_en,
        f.to_stop_id,
        s2.name_bn AS destination_name_bn,
        s2.name_en AS destination_name_en,
        CAST(f.fare_amount AS REAL) AS fare_amount,
        CAST(f.travel_distance_km AS REAL) AS travel_distance_km,
        r.id AS route_id,
        r.route_code,
        r.name_bn AS route_name_bn,
        r.name_en AS route_name_en,
        CAST(r.total_distance_km AS REAL) AS route_total_distance,
        r.pdf_page_number AS pdf_page_number,
        CAST(rev.base_fare_per_km AS REAL) AS base_rate,
        CAST(rev.minimum_fare AS REAL) AS min_fare,
        d.pdf_url,
        d.btrc_url
      FROM fares f
      JOIN routes r ON f.route_id = r.id
      JOIN revisions rev ON f.revision_id = rev.id
      LEFT JOIN documents d ON r.document_id = d.id
      JOIN stops s1 ON f.from_stop_id = s1.id
      JOIN stops s2 ON f.to_stop_id = s2.id
      WHERE rev.is_active = 1
        AND f.is_active = 1
        AND r.is_active = 1
        AND (d.id IS NULL OR d.is_active = 1)
        AND s1.is_active = 1
        AND s2.is_active = 1
        AND (
          (f.from_stop_id IN ($oPlaceholders) AND f.to_stop_id IN ($dPlaceholders))
          OR (f.from_stop_id IN ($dPlaceholders) AND f.to_stop_id IN ($oPlaceholders))
        )
      ORDER BY f.travel_distance_km ASC
      LIMIT ?
    ''', [
      ...originIds,
      ...destIds,
      ...destIds,
      ...originIds,
      limit,
    ]);

    return rows.map(FareResultModel.fromJson).toList();
  }

  /// Resolves the active statutory fare rate for [region], avoiding arbitrary
  /// cross-region selection when Dhaka and Chattogram run separate revisions.
  Future<ActiveFareRate?> getActiveFareRate({String? region}) async {
    final db = await _localDB.database;

    List<Map<String, dynamic>> rows = const [];
    if (region != null) {
      rows = await db.rawQuery('''
        SELECT rev.id, rev.name, rev.base_fare_per_km, rev.minimum_fare
        FROM revisions rev
        JOIN routes r ON r.revision_id = rev.id
        WHERE rev.is_active = 1 AND r.is_active = 1 AND r.region = ?
        ORDER BY rev.effective_date DESC
        LIMIT 1
      ''', [region]);
    }

    if (rows.isEmpty) {
      rows = await db.rawQuery('''
        SELECT id, name, base_fare_per_km, minimum_fare
        FROM revisions
        WHERE is_active = 1
        ORDER BY effective_date DESC
        LIMIT 1
      ''');
    }

    if (rows.isEmpty) return null;
    final row = rows.first;
    final rate = (row['base_fare_per_km'] as num?)?.toDouble();
    final minFare = (row['minimum_fare'] as num?)?.toInt();
    if (rate == null || minFare == null) return null;

    return ActiveFareRate(
      revisionId: row['id'] as String,
      revisionName: (row['name'] as String?) ?? '',
      baseFarePerKm: rate,
      minimumFare: minFare,
    );
  }
}

/// Decodes a raw SQLite `stops` row into a domain [StopEntity], handling the
/// JSON-encoded `aliases_bn` array stored by `DatabaseSyncService`.
StopEntity stopEntityFromSqliteRow(Map<String, dynamic> row) {
  return StopEntity(
    id: row['id'] as String,
    nameBn: (row['name_bn'] as String?) ?? '',
    nameEn: row['name_en'] as String?,
    lat: (row['lat'] as num?)?.toDouble(),
    lng: (row['lng'] as num?)?.toDouble(),
    coordConfidence: row['coord_confidence'] as String?,
    coordSource: row['coord_source'] as String?,
    searchTerms: row['search_terms'] as String?,
    aliasesBn: decodeSqliteStringList(row['aliases_bn']),
    isOfficial: row['is_official'] != 0 && row['is_official'] != false,
  );
}

List<String> decodeSqliteStringList(dynamic raw) {
  if (raw == null) return const [];
  if (raw is List) {
    return raw.map((e) => e.toString()).toList();
  }
  if (raw is String && raw.isNotEmpty) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.map((e) => e.toString()).toList();
      }
    } catch (_) {
      return const [];
    }
  }
  return const [];
}
