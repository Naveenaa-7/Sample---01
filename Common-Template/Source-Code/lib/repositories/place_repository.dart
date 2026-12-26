import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../data/database_helper.dart';
import '../data/demo_seed_data.dart';
import '../models/accessibility_evidence.dart';
import '../models/place.dart';

class PlaceFilter {
  const PlaceFilter({
    this.query = '',
    this.category,
    this.destination,
    this.maxDistanceKm,
    this.maxBudgetTier,
    this.verifiedOnly = false,
  });

  final String query;
  final PlaceCategory? category;
  final String? destination;
  final double? maxDistanceKm;
  final BudgetTier? maxBudgetTier;
  final bool verifiedOnly;

  bool get hasActiveFilters =>
      category != null ||
      (destination != null && destination!.isNotEmpty) ||
      maxDistanceKm != null ||
      maxBudgetTier != null ||
      verifiedOnly;
}

class PlaceRepository {
  PlaceRepository({DatabaseHelper? dbHelper})
      : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  final DatabaseHelper _dbHelper;
  List<Place>? _webCache;

  Future<List<Place>> getAllPlaces() async {
    final db = await _dbHelper.database;
    if (db == null) {
      _webCache ??= DemoSeedData.places();
      return List.unmodifiable(_webCache!);
    }

    final placeRows = await db.query('places', orderBy: 'distance_km ASC');
    final evRows = await db.query('accessibility_evidence');

    final evByPlace = <String, List<AccessibilityEvidence>>{};
    for (final row in evRows) {
      final ev = AccessibilityEvidence.fromDbMap(row);
      evByPlace.putIfAbsent(ev.placeId, () => []).add(ev);
    }

    return placeRows.map((row) {
      final rawTransport = row['transport_json'] as String?;
      TransportDetails? transport;
      if (rawTransport != null && rawTransport.isNotEmpty) {
        final decoded = jsonDecode(rawTransport) as Map<String, Object?>;
        transport = TransportDetails.fromJsonMap(decoded);
      }
      final id = row['id'] as String;
      return Place.fromDbMap(
        row,
        evidence: evByPlace[id] ?? const [],
        transportDetails: transport,
      );
    }).toList();
  }

  Future<Place?> getPlaceById(String id) async {
    final all = await getAllPlaces();
    for (final p in all) {
      if (p.id == id) return p;
    }
    return null;
  }

  Future<List<Place>> filterPlaces(PlaceFilter filter) async {
    final all = await getAllPlaces();
    return applyFilter(all, filter);
  }

  /// Pure helper usable in unit tests & fast in-memory catalogue search.
  static List<Place> applyFilter(List<Place> places, PlaceFilter filter) {
    final q = filter.query.trim().toLowerCase();
    return places.where((place) {
      if (filter.category != null && place.category != filter.category) {
        return false;
      }
      if (filter.destination != null &&
          filter.destination!.isNotEmpty &&
          place.destination.toLowerCase() !=
              filter.destination!.toLowerCase()) {
        return false;
      }
      if (filter.maxDistanceKm != null &&
          place.distanceKm > filter.maxDistanceKm!) {
        return false;
      }
      if (filter.maxBudgetTier != null &&
          place.budgetTier.rank > filter.maxBudgetTier!.rank) {
        return false;
      }
      if (filter.verifiedOnly &&
          place.verificationLabel != VerificationLabel.verified) {
        return false;
      }
      if (q.isNotEmpty) {
        final haystack = [
          place.name,
          place.destination,
          place.address,
          place.description,
          place.category.label,
        ].join(' ').toLowerCase();
        if (!haystack.contains(q)) return false;
      }
      return true;
    }).toList();
  }

  Future<void> addCommunityEvidence(AccessibilityEvidence evidence) async {
    final db = await _dbHelper.database;
    if (db == null) {
      final list = _webCache ??= DemoSeedData.places();
      final idx = list.indexWhere((p) => p.id == evidence.placeId);
      if (idx != -1) {
        final target = list[idx];
        list[idx] = target.copyWith(evidence: [...target.evidence, evidence]);
      }
      return;
    }
    await db.insert(
      'accessibility_evidence',
      evidence.toDbMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
