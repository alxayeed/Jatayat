import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../database/local_database.dart';
import '../geo/geo_math.dart';
import 'route_engine.dart';
import 'route_geometry.dart';

/// SQLite-backed [RouteCacheStore] persisting encoded polylines and optional
/// turn-by-turn maneuver steps in the `route_polylines` table.
class SqliteRouteCacheStore implements RouteCacheStore {
  final LocalDatabase _localDB;

  const SqliteRouteCacheStore(this._localDB);

  @override
  Future<RouteGeometry?> get(String cacheKey) async {
    final db = await _localDB.database;
    final rows = await db.query(
      'route_polylines',
      where: 'cache_key = ?',
      whereArgs: [cacheKey],
      limit: 1,
    );
    if (rows.isEmpty) return null;

    final row = rows.first;
    final encoded = (row['encoded_polyline'] as String?) ?? '';
    final stepsRaw = row['steps_json'] as String?;

    final steps = <RouteStep>[];
    if (stepsRaw != null && stepsRaw.isNotEmpty) {
      final decoded = jsonDecode(stepsRaw) as List<dynamic>;
      for (final item in decoded) {
        steps.add(RouteStep.fromJson(item as Map<String, dynamic>));
      }
    }

    return RouteGeometry(
      points: decodePolyline(encoded),
      distanceKm: (row['distance_km'] as num).toDouble(),
      durationSeconds: (row['duration_seconds'] as num?)?.toInt(),
      source: RouteSource.cached,
      steps: steps,
    );
  }

  @override
  Future<void> put(String cacheKey, RouteGeometry geometry) async {
    final db = await _localDB.database;
    final encoded = encodePolyline(geometry.points);
    final stepsJson = geometry.steps.isEmpty
        ? null
        : jsonEncode(geometry.steps.map((s) => s.toJson()).toList());

    await db.insert(
      'route_polylines',
      {
        'cache_key': cacheKey,
        'encoded_polyline': encoded,
        'distance_km': geometry.distanceKm,
        'duration_seconds': geometry.durationSeconds,
        'source': geometry.source.value,
        'steps_json': stepsJson,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
