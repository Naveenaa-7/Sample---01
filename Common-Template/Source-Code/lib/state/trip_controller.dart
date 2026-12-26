import 'package:flutter/foundation.dart';

import '../models/accessibility_profile.dart';
import '../models/place.dart';
import '../models/route_models.dart';
import '../models/trip.dart';
import '../repositories/route_repository.dart';
import '../repositories/trip_repository.dart';
import '../services/routing_service.dart';

class TripController extends ChangeNotifier {
  TripController({
    TripRepository? tripRepository,
    RouteRepository? routeRepository,
    RoutingService? routingService,
  })  : _tripRepo = tripRepository ?? TripRepository(),
        _routeRepo = routeRepository ?? RouteRepository(),
        _routingService = routingService ?? const RoutingService();

  final TripRepository _tripRepo;
  final RouteRepository _routeRepo;
  final RoutingService _routingService;

  List<Trip> _trips = [];
  List<RouteNode> _nodes = [];
  List<RouteSegment> _segments = [];
  List<Map<String, Object?>> _savedRoutes = [];

  RoutingOutcome? _lastRoutingOutcome;
  bool _loading = false;
  String? _errorMessage;

  List<Trip> get trips => _trips;
  List<RouteNode> get nodes => _nodes;
  List<RouteSegment> get segments => _segments;
  List<Map<String, Object?>> get savedRoutes => _savedRoutes;
  RoutingOutcome? get lastRoutingOutcome => _lastRoutingOutcome;
  bool get loading => _loading;
  String? get errorMessage => _errorMessage;

  Future<void> loadAll() async {
    _loading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _trips = await _tripRepo.getAllTrips();
      _nodes = await _routeRepo.getNodes();
      _segments = await _routeRepo.getSegments();
      _savedRoutes = await _routeRepo.getSavedRoutes();
    } catch (_) {
      _errorMessage = 'Could not load saved trips or route graph.';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Trip? getTripById(String id) {
    for (final t in _trips) {
      if (t.id == id) return t;
    }
    return null;
  }

  Future<Trip> createTrip({
    required String title,
    required String destination,
    required DateTime startDate,
    required DateTime endDate,
    required int defaultBufferMinutes,
    String notes = '',
  }) async {
    final trip = Trip(
      id: 'trip_${DateTime.now().microsecondsSinceEpoch}',
      title: title.trim(),
      destination: destination.trim(),
      startDate: startDate,
      endDate: endDate,
      defaultBufferMinutes: defaultBufferMinutes,
      savedOfflineAt: DateTime.now(),
      notes: notes.trim(),
      isDemo: false,
      stops: const [],
    );
    await _tripRepo.upsertTrip(trip);
    _trips = await _tripRepo.getAllTrips();
    notifyListeners();
    return trip;
  }

  Future<void> deleteTrip(String tripId) async {
    await _tripRepo.deleteTrip(tripId);
    _trips = await _tripRepo.getAllTrips();
    notifyListeners();
  }

  Future<void> addPlaceToTrip({
    required String tripId,
    required Place place,
    required AccessibilityProfile profile,
    required Map<String, Place> placesById,
    String notes = '',
    String timeLabel = '',
  }) async {
    final trip = getTripById(tripId);
    if (trip == null) return;

    var travelMinutes = 0;
    String? cachedDirs;
    if (trip.stops.isNotEmpty) {
      final prevPlace = placesById[trip.stops.last.placeId];
      if (prevPlace != null) {
        final outcome = _routingService.planRoute(
          fromNodeId: prevPlace.routeNodeId,
          toNodeId: place.routeNodeId,
          nodes: _nodes,
          segments: _segments,
          stepFreeOnly: profile.stepFreeAccess != RequirementPriority.off,
          maxGradientPercent: profile.maxGradientPercent,
          includeUnverified: profile.includeUnverifiedRoutes,
        );
        if (outcome.primaryRoute != null) {
          travelMinutes = outcome.primaryRoute!.totalDurationMinutes;
          cachedDirs = outcome.primaryRoute!.toReadableDirections();
        } else {
          travelMinutes = 15;
          cachedDirs = outcome.noConfirmedRouteMessage;
        }
      }
    }

    final stop = TripStop(
      id: 'stop_${DateTime.now().microsecondsSinceEpoch}',
      tripId: tripId,
      placeId: place.id,
      orderIndex: trip.stops.length,
      plannedDate: trip.startDate,
      timeLabel: timeLabel,
      notes: notes,
      travelMinutesFromPrev: travelMinutes,
      bufferMinutes: trip.stops.isEmpty ? 0 : trip.defaultBufferMinutes,
      cachedDirections: cachedDirs,
    );

    final updated = trip.copyWith(
      stops: [...trip.stops, stop],
      savedOfflineAt: DateTime.now(),
    );
    await _tripRepo.upsertTrip(updated);
    _trips = await _tripRepo.getAllTrips();
    notifyListeners();
  }

  Future<void> removeStop(
    String tripId,
    String stopId,
    AccessibilityProfile profile,
    Map<String, Place> placesById,
  ) async {
    final trip = getTripById(tripId);
    if (trip == null) return;
    final remaining = trip.stops.where((s) => s.id != stopId).toList();
    final recomputed = _recalculateLegTimes(remaining, profile, placesById);
    await _tripRepo.upsertTrip(
      trip.copyWith(stops: recomputed, savedOfflineAt: DateTime.now()),
    );
    _trips = await _tripRepo.getAllTrips();
    notifyListeners();
  }

  Future<void> reorderStops(
    String tripId,
    int oldIndex,
    int newIndex,
    AccessibilityProfile profile,
    Map<String, Place> placesById,
  ) async {
    final trip = getTripById(tripId);
    if (trip == null) return;
    final stops = [...trip.stops];
    final moved = stops.removeAt(oldIndex);
    final clampedIndex = newIndex.clamp(0, stops.length);
    stops.insert(clampedIndex, moved);
    final recomputed = _recalculateLegTimes(stops, profile, placesById);
    await _tripRepo.upsertTrip(
      trip.copyWith(stops: recomputed, savedOfflineAt: DateTime.now()),
    );
    _trips = await _tripRepo.getAllTrips();
    notifyListeners();
  }

  Future<void> updateStopDetails(
    String tripId,
    TripStop updatedStop,
  ) async {
    final trip = getTripById(tripId);
    if (trip == null) return;
    final stops = trip.stops
        .map((s) => s.id == updatedStop.id ? updatedStop : s)
        .toList();
    await _tripRepo.upsertTrip(
      trip.copyWith(stops: stops, savedOfflineAt: DateTime.now()),
    );
    _trips = await _tripRepo.getAllTrips();
    notifyListeners();
  }

  Future<void> refreshOfflineSnapshot(String tripId) async {
    final trip = getTripById(tripId);
    if (trip == null) return;
    await _tripRepo.upsertTrip(trip.copyWith(savedOfflineAt: DateTime.now()));
    _trips = await _tripRepo.getAllTrips();
    notifyListeners();
  }

  List<TripStop> _recalculateLegTimes(
    List<TripStop> ordered,
    AccessibilityProfile profile,
    Map<String, Place> placesById,
  ) {
    final result = <TripStop>[];
    for (var i = 0; i < ordered.length; i++) {
      final cur = ordered[i];
      if (i == 0) {
        result.add(
          cur.copyWith(
            orderIndex: 0,
            travelMinutesFromPrev: 0,
            bufferMinutes: 0,
            cachedDirections: '',
          ),
        );
        continue;
      }
      final prevPlace = placesById[ordered[i - 1].placeId];
      final curPlace = placesById[cur.placeId];
      var mins = cur.travelMinutesFromPrev;
      var dirs = cur.cachedDirections;
      if (prevPlace != null && curPlace != null) {
        final out = _routingService.planRoute(
          fromNodeId: prevPlace.routeNodeId,
          toNodeId: curPlace.routeNodeId,
          nodes: _nodes,
          segments: _segments,
          stepFreeOnly: profile.stepFreeAccess != RequirementPriority.off,
          maxGradientPercent: profile.maxGradientPercent,
          includeUnverified: profile.includeUnverifiedRoutes,
        );
        if (out.primaryRoute != null) {
          mins = out.primaryRoute!.totalDurationMinutes;
          dirs = out.primaryRoute!.toReadableDirections();
        } else {
          mins = 15;
          dirs = out.noConfirmedRouteMessage;
        }
      }
      result.add(
        cur.copyWith(
          orderIndex: i,
          travelMinutesFromPrev: mins,
          bufferMinutes:
              cur.bufferMinutes == 0 ? profile.travelBufferMinutes : cur.bufferMinutes,
          cachedDirections: dirs,
        ),
      );
    }
    return result;
  }

  RoutingOutcome computeRoute({
    required String fromNodeId,
    required String toNodeId,
    required bool stepFreeOnly,
    required double maxGradientPercent,
    required bool includeUnverified,
  }) {
    final outcome = _routingService.planRoute(
      fromNodeId: fromNodeId,
      toNodeId: toNodeId,
      nodes: _nodes,
      segments: _segments,
      stepFreeOnly: stepFreeOnly,
      maxGradientPercent: maxGradientPercent,
      includeUnverified: includeUnverified,
    );
    _lastRoutingOutcome = outcome;
    notifyListeners();
    return outcome;
  }

  Future<void> saveRoute(RoutePlan plan) async {
    await _routeRepo.saveRoutePlan(plan);
    _savedRoutes = await _routeRepo.getSavedRoutes();
    notifyListeners();
  }
}
