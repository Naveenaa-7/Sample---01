import 'package:sqflite/sqflite.dart';

import '../data/database_helper.dart';
import '../data/demo_seed_data.dart';
import '../models/trip.dart';

class TripRepository {
  TripRepository({DatabaseHelper? dbHelper})
      : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  final DatabaseHelper _dbHelper;
  List<Trip>? _webTrips;

  Future<List<Trip>> getAllTrips() async {
    final db = await _dbHelper.database;
    if (db == null) {
      _webTrips ??= DemoSeedData.trips();
      return List.unmodifiable(_webTrips!);
    }

    final tripRows = await db.query('trips', orderBy: 'start_date ASC');
    final stopRows = await db.query('trip_stops', orderBy: 'order_index ASC');

    final stopsByTrip = <String, List<TripStop>>{};
    for (final row in stopRows) {
      final stop = TripStop.fromDbMap(row);
      stopsByTrip.putIfAbsent(stop.tripId, () => []).add(stop);
    }

    return tripRows.map((row) {
      final id = row['id'] as String;
      return Trip.fromDbMap(row, stops: stopsByTrip[id] ?? const []);
    }).toList();
  }

  Future<void> upsertTrip(Trip trip) async {
    final db = await _dbHelper.database;
    if (db == null) {
      final list = _webTrips ??= DemoSeedData.trips();
      final idx = list.indexWhere((t) => t.id == trip.id);
      if (idx == -1) {
        list.add(trip);
      } else {
        list[idx] = trip;
      }
      return;
    }

    await db.transaction((txn) async {
      await txn.insert(
        'trips',
        trip.toDbMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await txn.delete('trip_stops', where: 'trip_id = ?', whereArgs: [trip.id]);
      for (var i = 0; i < trip.stops.length; i++) {
        final normalized = trip.stops[i].copyWith(orderIndex: i);
        await txn.insert(
          'trip_stops',
          normalized.toDbMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  Future<void> deleteTrip(String tripId) async {
    final db = await _dbHelper.database;
    if (db == null) {
      _webTrips?.removeWhere((t) => t.id == tripId);
      return;
    }
    await db.delete('trips', where: 'id = ?', whereArgs: [tripId]);
  }
}
