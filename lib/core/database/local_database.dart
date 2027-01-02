import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import 'db_factory_stub.dart'
    if (dart.library.js_interop) 'db_factory_web.dart';

class LocalDatabase {
  static final LocalDatabase instance = LocalDatabase._init();
  static Database? _database;

  LocalDatabase._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('jatayat.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    configureDatabaseFactory();
    final path = kIsWeb ? filePath : join(await getDatabasesPath(), filePath);

    return await openDatabase(
      path,
      version: 6,
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  Future _createDB(Database db, int version) async {
    // Unified Bookmarks Table
    await db.execute('''
      CREATE TABLE bookmarks (
        id TEXT PRIMARY KEY,
        type TEXT NOT NULL,
        data TEXT NOT NULL,
        created_at INTEGER NOT NULL
      )
    ''');

    // Settings Table (key-value store for user preferences)
    await db.execute('''
      CREATE TABLE settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');

    // local-first schema tables
    await _createLocalFirstTables(db);
  }

  Future _createLocalFirstTables(Database db) async {
    await db.execute('''
      CREATE TABLE stops (
        id TEXT PRIMARY KEY,
        name_bn TEXT,
        name_en TEXT,
        lat REAL,
        lng REAL,
        coord_confidence TEXT,
        coord_source TEXT,
        search_terms TEXT,
        region TEXT,
        route_codes TEXT,
        aliases_bn TEXT,
        is_active INTEGER,
        is_official INTEGER NOT NULL DEFAULT 1
      )
    ''');

    await db.execute('''
      CREATE TABLE routes (
        id TEXT PRIMARY KEY,
        route_code TEXT,
        name_bn TEXT,
        name_en TEXT,
        total_distance_km REAL,
        document_id TEXT,
        pdf_page_number INTEGER,
        region TEXT,
        total_stops INTEGER,
        revision_id TEXT,
        is_active INTEGER
      )
    ''');

    await db.execute('''
      CREATE TABLE route_stops (
        id TEXT PRIMARY KEY,
        route_id TEXT,
        stop_id TEXT,
        sequence_order INTEGER,
        cumulative_distance_km REAL,
        revision_id TEXT,
        is_active INTEGER
      )
    ''');

    await db.execute('''
      CREATE TABLE fares (
        id TEXT PRIMARY KEY,
        route_id TEXT,
        from_stop_id TEXT,
        to_stop_id TEXT,
        fare_amount INTEGER,
        travel_distance_km REAL,
        revision_id TEXT,
        is_active INTEGER
      )
    ''');

    await db.execute('''
      CREATE TABLE documents (
        id TEXT PRIMARY KEY,
        title TEXT,
        pdf_url TEXT,
        btrc_url TEXT,
        issued_date TEXT,
        last_revised TEXT,
        total_pages INTEGER,
        region TEXT,
        notes TEXT,
        created_at TEXT,
        updated_at TEXT,
        revision_id TEXT,
        is_active INTEGER
      )
    ''');

    await db.execute('''
      CREATE TABLE revisions (
        id TEXT PRIMARY KEY,
        name TEXT,
        base_fare_per_km REAL,
        minimum_fare INTEGER,
        effective_date TEXT,
        is_active INTEGER,
        created_at TEXT,
        updated_at TEXT,
        data_updated_at TEXT
      )
    ''');
    await _createRoutePolylinesTable(db);
    await _createPendingFeedbackTable(db);
    await _createIndexes(db);
  }

  Future<void> _createPendingFeedbackTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS pending_feedback (
        id TEXT PRIMARY KEY,
        payload_json TEXT NOT NULL,
        contact_email TEXT,
        screenshot_file_path TEXT,
        retry_count INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL
      )
    ''');
  }

  Future<void> _createRoutePolylinesTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS route_polylines (
        cache_key TEXT PRIMARY KEY,
        encoded_polyline TEXT NOT NULL,
        distance_km REAL NOT NULL,
        duration_seconds INTEGER,
        source TEXT NOT NULL,
        steps_json TEXT,
        updated_at INTEGER NOT NULL
      )
    ''');
  }

  Future<void> _createIndexes(Database db) async {
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_stops_coords ON stops (lat, lng)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_stops_region_active ON stops (region, is_active)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_stops_active_official ON stops (region, is_active, is_official)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_route_stops_route_seq ON route_stops (route_id, sequence_order)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_route_stops_stop_id ON route_stops (stop_id)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_fares_from_to ON fares (from_stop_id, to_stop_id)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_fares_route_id ON fares (route_id)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_routes_active_region ON routes (is_active, region)',
    );
  }

  Future _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE settings (
          key TEXT PRIMARY KEY,
          value TEXT NOT NULL
        )
      ''');
    }
    if (oldVersion < 3) {
      await _createLocalFirstTables(db);
      return;
    }
    if (oldVersion < 4) {
      await db.execute('ALTER TABLE stops ADD COLUMN coord_confidence TEXT');
      await db.execute('ALTER TABLE stops ADD COLUMN coord_source TEXT');
      await _createRoutePolylinesTable(db);
      await _createIndexes(db);
    }
    if (oldVersion < 5) {
      await db.execute(
        'ALTER TABLE stops ADD COLUMN is_official INTEGER NOT NULL DEFAULT 1',
      );
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_stops_active_official ON stops (region, is_active, is_official)',
      );
    }
    if (oldVersion < 6) {
      await _createPendingFeedbackTable(db);
    }
  }

  // ── Settings Operations ───────────────────────────────────────────────────

  Future<String?> getSetting(String key) async {
    final db = await instance.database;
    final maps = await db.query(
      'settings',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: [key],
    );
    if (maps.isNotEmpty) {
      return maps.first['value'] as String;
    }
    return null;
  }

  Future<void> setSetting(String key, String value) async {
    final db = await instance.database;
    await db.insert(
      'settings',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ── Bookmark Operations ───────────────────────────────────────────────────

  Future<int> insertBookmark({
    required String id,
    required String type,
    required Map<String, dynamic> data,
  }) async {
    final db = await instance.database;
    return await db.insert(
      'bookmarks',
      {
        'id': id,
        'type': type,
        'data': jsonEncode(data),
        'created_at': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<int> deleteBookmark(String id) async {
    final db = await instance.database;
    return await db.delete(
      'bookmarks',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<bool> isBookmarked(String id) async {
    final db = await instance.database;
    final maps = await db.query(
      'bookmarks',
      columns: ['id'],
      where: 'id = ?',
      whereArgs: [id],
    );
    return maps.isNotEmpty;
  }

  Future<Map<String, dynamic>?> getBookmark(String id) async {
    final db = await instance.database;
    final maps = await db.query(
      'bookmarks',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isNotEmpty) {
      return maps.first;
    }
    return null;
  }

  Future<List<Map<String, dynamic>>> getAllBookmarks() async {
    final db = await instance.database;
    return await db.query('bookmarks', orderBy: 'created_at DESC');
  }

  Future<void> close() async {
    final db = _database;
    if (db != null) {
      await db.close();
    }
  }
}
