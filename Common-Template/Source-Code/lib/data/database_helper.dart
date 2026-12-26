import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/accessibility_profile.dart';
import '../models/place.dart';
import 'demo_seed_data.dart';
import 'migrations.dart';

/// Cross-platform persistence facade.
/// - On Android/iOS and desktop tests (sqflite / sqflite_common_ffi): real SQLite with migrations.
/// - On Web preview (kIsWeb): clearly isolated in-memory store seeded with identical demo records
///   so Chrome web preview works without requiring extra sqlite WASM worker files.
class DatabaseHelper {
  DatabaseHelper._();

  static final DatabaseHelper instance = DatabaseHelper._();

  Database? _db;
  bool _initialized = false;

  /// Optional test hook to inject an in-memory ffi database.
  static Future<DatabaseHelper> openForTest(Database db) async {
    final helper = DatabaseHelper._();
    helper._db = db;
    helper._initialized = true;
    await helper._seedIfEmpty(db);
    return helper;
  }

  bool get usesSqlite => !kIsWeb;

  Future<Database?> get database async {
    if (kIsWeb) return null;
    if (_initialized && _db != null) return _db;
    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, 'accesstrip.db');
    _db = await openDatabase(
      fullPath,
      version: DatabaseMigrations.currentVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: DatabaseMigrations.onCreate,
      onUpgrade: DatabaseMigrations.onUpgrade,
    );
    await _seedIfEmpty(_db!);
    _initialized = true;
    return _db;
  }

  Future<void> _seedIfEmpty(Database db) async {
    final countResult =
        await db.rawQuery('SELECT COUNT(*) AS cnt FROM places');
    final count = (countResult.first['cnt'] as num?)?.toInt() ?? 0;
    if (count > 0) return;

    final batch = db.batch();

    batch.insert(
      'accessibility_profile',
      const AccessibilityProfile().toDbMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    for (final node in DemoSeedData.routeNodes()) {
      batch.insert('route_nodes', node.toDbMap(),
          conflictAlgorithm: ConflictAlgorithm.replace);
    }

    for (final seg in DemoSeedData.routeSegments()) {
      batch.insert('route_segments', seg.toDbMap(),
          conflictAlgorithm: ConflictAlgorithm.replace);
    }

    for (final Place place in DemoSeedData.places()) {
      final map = place.toDbMap();
      if (place.transportDetails != null) {
        map['transport_json'] =
            jsonEncode(place.transportDetails!.toJsonMap());
      }
      batch.insert('places', map, conflictAlgorithm: ConflictAlgorithm.replace);
      for (final ev in place.evidence) {
        batch.insert('accessibility_evidence', ev.toDbMap(),
            conflictAlgorithm: ConflictAlgorithm.replace);
      }
    }

    for (final trip in DemoSeedData.trips()) {
      batch.insert('trips', trip.toDbMap(),
          conflictAlgorithm: ConflictAlgorithm.replace);
      for (final stop in trip.stops) {
        batch.insert('trip_stops', stop.toDbMap(),
            conflictAlgorithm: ConflictAlgorithm.replace);
      }
    }

    for (final rev in DemoSeedData.reviews()) {
      batch.insert('community_reviews', rev.toDbMap(),
          conflictAlgorithm: ConflictAlgorithm.replace);
    }

    for (final alert in DemoSeedData.alerts()) {
      batch.insert('access_alerts', alert.toDbMap(),
          conflictAlgorithm: ConflictAlgorithm.replace);
    }

    await batch.commit(noResult: true);
  }

  /// Wipes all user-generated data and resets preferences to defaults.
  /// Demo catalogue records remain available unless user asks to reset entirely.
  Future<void> deleteUserData() async {
    final db = await database;
    if (db == null) return;
    final batch = db.batch();
    batch.delete('saved_routes');
    batch.delete('trip_stops');
    batch.delete('trips');
    batch.delete('review_reports');
    batch.delete('community_reviews', where: 'is_demo = 0');
    batch.insert(
      'accessibility_profile',
      const AccessibilityProfile().toDbMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    await batch.commit(noResult: true);
  }

  /// Resets the entire local database back to the clean demonstration seed state.
  Future<void> resetToDemoSeed() async {
    final db = await database;
    if (db == null) return;
    final tables = [
      'review_reports',
      'community_reviews',
      'trip_stops',
      'trips',
      'saved_routes',
      'accessibility_evidence',
      'places',
      'route_segments',
      'route_nodes',
      'access_alerts',
      'accessibility_profile',
    ];
    for (final t in tables) {
      await db.delete(t);
    }
    await _seedIfEmpty(db);
  }

  Future<void> close() async {
    if (_db != null) {
      await _db!.close();
      _db = null;
      _initialized = false;
    }
  }
}
