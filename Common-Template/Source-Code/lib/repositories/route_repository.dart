import 'package:sqflite/sqflite.dart';

import '../data/database_helper.dart';
import '../data/demo_seed_data.dart';
import '../models/route_models.dart';

class RouteRepository {
  RouteRepository({DatabaseHelper? dbHelper})
      : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  final DatabaseHelper _dbHelper;
  final List<Map<String, Object?>> _webSavedRoutes = [];

  Future<List<RouteNode>> getNodes() async {
    final db = await _dbHelper.database;
    if (db == null) return DemoSeedData.routeNodes();
    final rows = await db.query('route_nodes');
    return rows.map(RouteNode.fromDbMap).toList();
  }

  Future<List<RouteSegment>> getSegments() async {
    final db = await _dbHelper.database;
    if (db == null) return DemoSeedData.routeSegments();
    final rows = await db.query('route_segments');
    return rows.map(RouteSegment.fromDbMap).toList();
  }

  Future<void> saveRoutePlan(RoutePlan plan) async {
    final record = <String, Object?>{
      'id': plan.id,
      'from_node_id': plan.fromNodeId,
      'to_node_id': plan.toNodeId,
      'label': plan.label,
      'directions_text': plan.toReadableDirections(),
      'distance_meters': plan.totalDistanceMeters,
      'duration_minutes': plan.totalDurationMinutes,
      'is_step_free_confirmed': plan.isStepFreeConfirmed ? 1 : 0,
      'saved_at': plan.computedAt.toIso8601String(),
    };
    final db = await _dbHelper.database;
    if (db == null) {
      _webSavedRoutes.removeWhere((r) => r['id'] == plan.id);
      _webSavedRoutes.add(record);
      return;
    }
    await db.insert(
      'saved_routes',
      record,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, Object?>>> getSavedRoutes() async {
    final db = await _dbHelper.database;
    if (db == null) return List.unmodifiable(_webSavedRoutes);
    return db.query('saved_routes', orderBy: 'saved_at DESC');
  }
}
