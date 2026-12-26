import 'package:sqflite/sqflite.dart';

/// Versioned SQLite schema migrations for AccessTrip.
class DatabaseMigrations {
  static const int currentVersion = 1;

  static Future<void> onCreate(Database db, int version) async {
    await _createV1(db);
  }

  static Future<void> onUpgrade(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 1) {
      await _createV1(db);
    }
    // Future migrations go here sequentially: if (oldVersion < 2) { ... }
  }

  static Future<void> _createV1(Database db) async {
    await db.execute('''
      CREATE TABLE accessibility_profile (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        step_free_access TEXT NOT NULL,
        mobility_aid TEXT NOT NULL,
        min_door_width_cm INTEGER NOT NULL,
        max_gradient_percent REAL NOT NULL,
        accessible_toilet TEXT NOT NULL,
        lift_required TEXT NOT NULL,
        accessible_room TEXT NOT NULL,
        quiet_spaces TEXT NOT NULL,
        hearing_assistance TEXT NOT NULL,
        visual_assistance TEXT NOT NULL,
        frequent_seating TEXT NOT NULL,
        travel_buffer_minutes INTEGER NOT NULL,
        include_unverified_routes INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE places (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        category TEXT NOT NULL,
        destination TEXT NOT NULL,
        address TEXT NOT NULL,
        description TEXT NOT NULL,
        latitude REAL NOT NULL,
        longitude REAL NOT NULL,
        distance_km REAL NOT NULL,
        budget_tier TEXT NOT NULL,
        estimated_cost_label TEXT NOT NULL,
        verification_label TEXT NOT NULL,
        source_name TEXT NOT NULL,
        last_updated_at TEXT NOT NULL,
        route_node_id TEXT NOT NULL,
        phone TEXT,
        transport_json TEXT,
        is_demo INTEGER NOT NULL DEFAULT 1
      )
    ''');

    await db.execute('''
      CREATE TABLE accessibility_evidence (
        id TEXT PRIMARY KEY,
        place_id TEXT NOT NULL,
        feature TEXT NOT NULL,
        status TEXT NOT NULL,
        source_type TEXT NOT NULL,
        source_name TEXT NOT NULL,
        verified_at TEXT NOT NULL,
        measurement TEXT,
        numeric_value_cm INTEGER,
        notes TEXT,
        is_demo INTEGER NOT NULL DEFAULT 1,
        FOREIGN KEY (place_id) REFERENCES places (id) ON DELETE CASCADE
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_evidence_place ON accessibility_evidence (place_id)',
    );

    await db.execute('''
      CREATE TABLE route_nodes (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        latitude REAL NOT NULL,
        longitude REAL NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE route_segments (
        id TEXT PRIMARY KEY,
        from_node_id TEXT NOT NULL,
        to_node_id TEXT NOT NULL,
        name TEXT NOT NULL,
        instruction TEXT NOT NULL,
        distance_meters INTEGER NOT NULL,
        duration_minutes INTEGER NOT NULL,
        has_stairs INTEGER NOT NULL DEFAULT 0,
        stair_count INTEGER NOT NULL DEFAULT 0,
        has_step_free_kerb INTEGER NOT NULL DEFAULT 1,
        gradient_percent REAL NOT NULL DEFAULT 0,
        surface TEXT NOT NULL,
        has_lift INTEGER NOT NULL DEFAULT 0,
        lift_operational INTEGER NOT NULL DEFAULT 1,
        has_accessible_crossing INTEGER NOT NULL DEFAULT 1,
        verification TEXT NOT NULL,
        source_name TEXT NOT NULL,
        verified_at TEXT NOT NULL,
        is_demo INTEGER NOT NULL DEFAULT 1,
        warning_note TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE saved_routes (
        id TEXT PRIMARY KEY,
        from_node_id TEXT NOT NULL,
        to_node_id TEXT NOT NULL,
        label TEXT NOT NULL,
        directions_text TEXT NOT NULL,
        distance_meters INTEGER NOT NULL,
        duration_minutes INTEGER NOT NULL,
        is_step_free_confirmed INTEGER NOT NULL,
        saved_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE trips (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        destination TEXT NOT NULL,
        start_date TEXT NOT NULL,
        end_date TEXT NOT NULL,
        default_buffer_minutes INTEGER NOT NULL,
        saved_offline_at TEXT NOT NULL,
        notes TEXT NOT NULL,
        is_demo INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE trip_stops (
        id TEXT PRIMARY KEY,
        trip_id TEXT NOT NULL,
        place_id TEXT NOT NULL,
        order_index INTEGER NOT NULL,
        planned_date TEXT NOT NULL,
        time_label TEXT NOT NULL,
        notes TEXT NOT NULL,
        travel_minutes_from_prev INTEGER NOT NULL,
        buffer_minutes INTEGER NOT NULL,
        cached_directions TEXT,
        FOREIGN KEY (trip_id) REFERENCES trips (id) ON DELETE CASCADE
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_stops_trip ON trip_stops (trip_id, order_index)',
    );

    await db.execute('''
      CREATE TABLE community_reviews (
        id TEXT PRIMARY KEY,
        place_id TEXT NOT NULL,
        place_name TEXT NOT NULL,
        author_display_name TEXT NOT NULL,
        feature TEXT NOT NULL,
        observed_status TEXT NOT NULL,
        rating INTEGER NOT NULL,
        visit_date TEXT NOT NULL,
        created_at TEXT NOT NULL,
        comment TEXT NOT NULL,
        is_firsthand_report INTEGER NOT NULL DEFAULT 1,
        photo_consent_given INTEGER NOT NULL DEFAULT 0,
        metadata_stripped INTEGER NOT NULL DEFAULT 1,
        moderation_status TEXT NOT NULL,
        photo_path TEXT,
        is_demo INTEGER NOT NULL DEFAULT 1,
        report_count INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_reviews_place ON community_reviews (place_id)',
    );

    await db.execute('''
      CREATE TABLE review_reports (
        id TEXT PRIMARY KEY,
        review_id TEXT NOT NULL,
        reason TEXT NOT NULL,
        created_at TEXT NOT NULL,
        FOREIGN KEY (review_id) REFERENCES community_reviews (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE access_alerts (
        id TEXT PRIMARY KEY,
        place_id TEXT,
        title TEXT NOT NULL,
        message TEXT NOT NULL,
        severity TEXT NOT NULL,
        source_name TEXT NOT NULL,
        reported_at TEXT NOT NULL,
        last_checked_at TEXT NOT NULL,
        is_live INTEGER NOT NULL DEFAULT 0,
        is_demo INTEGER NOT NULL DEFAULT 1,
        is_read INTEGER NOT NULL DEFAULT 0
      )
    ''');
  }
}
