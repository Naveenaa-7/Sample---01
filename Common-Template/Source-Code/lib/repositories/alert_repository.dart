import 'package:sqflite/sqflite.dart';

import '../data/database_helper.dart';
import '../data/demo_seed_data.dart';
import '../models/access_alert.dart';

class AlertRepository {
  AlertRepository({DatabaseHelper? dbHelper})
      : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  final DatabaseHelper _dbHelper;
  List<AccessChangeAlert>? _webAlerts;

  Future<List<AccessChangeAlert>> getAllAlerts() async {
    final db = await _dbHelper.database;
    if (db == null) {
      _webAlerts ??= DemoSeedData.alerts();
      return List.unmodifiable(_webAlerts!);
    }
    final rows = await db.query('access_alerts', orderBy: 'reported_at DESC');
    return rows.map(AccessChangeAlert.fromDbMap).toList();
  }

  Future<void> markRead(String alertId) async {
    final db = await _dbHelper.database;
    if (db == null) {
      final list = _webAlerts ??= DemoSeedData.alerts();
      final idx = list.indexWhere((a) => a.id == alertId);
      if (idx != -1) list[idx] = list[idx].copyWith(isRead: true);
      return;
    }
    await db.update(
      'access_alerts',
      {'is_read': 1},
      where: 'id = ?',
      whereArgs: [alertId],
    );
  }

  Future<void> addReminder(AccessChangeAlert alert) async {
    final db = await _dbHelper.database;
    if (db == null) {
      (_webAlerts ??= DemoSeedData.alerts()).insert(0, alert);
      return;
    }
    await db.insert(
      'access_alerts',
      alert.toDbMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> updateLastChecked(DateTime checkedAt) async {
    final db = await _dbHelper.database;
    if (db == null) {
      final list = _webAlerts ??= DemoSeedData.alerts();
      _webAlerts =
          list.map((a) => a.copyWith(lastCheckedAt: checkedAt)).toList();
      return;
    }
    await db.update(
      'access_alerts',
      {'last_checked_at': checkedAt.toIso8601String()},
    );
  }
}
