import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/accessibility_evidence.dart';
import '../models/accessibility_profile.dart';
import '../models/match_result.dart';
import '../models/place.dart';
import '../repositories/place_repository.dart';
import '../services/location_service.dart';
import '../services/matching_service.dart';

class ExploreController extends ChangeNotifier {
  ExploreController({
    PlaceRepository? placeRepository,
    MatchingService? matchingService,
    LocationService? locationService,
  })  : _placeRepo = placeRepository ?? PlaceRepository(),
        _matcher = matchingService ?? MatchingService(),
        _locationService = locationService ?? const LocationService();

  final PlaceRepository _placeRepo;
  final MatchingService _matcher;
  final LocationService _locationService;

  List<Place> _allPlaces = [];
  List<Place> _filteredPlaces = [];
  final Map<String, MatchResult> _matchCache = {};

  bool _loading = false;
  String? _errorMessage;

  String _query = '';
  PlaceCategory? _selectedCategory;
  String? _selectedDestination;
  double? _maxDistanceKm;
  BudgetTier? _maxBudgetTier;
  bool _verifiedOnly = false;
  bool _showMap = false;

  LocationOutcome? _lastLocationOutcome;
  bool _requestingLocation = false;
  Timer? _searchDebounce;

  List<Place> get allPlaces => _allPlaces;
  List<Place> get filteredPlaces => _filteredPlaces;
  bool get loading => _loading;
  String? get errorMessage => _errorMessage;
  String get query => _query;
  PlaceCategory? get selectedCategory => _selectedCategory;
  String? get selectedDestination => _selectedDestination;
  double? get maxDistanceKm => _maxDistanceKm;
  BudgetTier? get maxBudgetTier => _maxBudgetTier;
  bool get verifiedOnly => _verifiedOnly;
  bool get showMap => _showMap;
  LocationOutcome? get lastLocationOutcome => _lastLocationOutcome;
  bool get requestingLocation => _requestingLocation;

  List<String> get availableDestinations =>
      _allPlaces.map((p) => p.destination).toSet().toList()..sort();

  Map<String, Place> get placesById => {for (final p in _allPlaces) p.id: p};

  PlaceFilter get currentFilter => PlaceFilter(
        query: _query,
        category: _selectedCategory,
        destination: _selectedDestination,
        maxDistanceKm: _maxDistanceKm,
        maxBudgetTier: _maxBudgetTier,
        verifiedOnly: _verifiedOnly,
      );

  Future<void> loadPlaces(AccessibilityProfile profile) async {
    _loading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _allPlaces = await _placeRepo.getAllPlaces();
      _recomputeMatches(profile);
      _applyCurrentFilter();
    } catch (e) {
      _errorMessage =
          'Could not load the local place catalogue. Please try again.';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  void _recomputeMatches(AccessibilityProfile profile) {
    _matchCache.clear();
    for (final place in _allPlaces) {
      _matchCache[place.id] = _matcher.evaluatePlace(place, profile);
    }
  }

  void recomputeForProfile(AccessibilityProfile profile) {
    _recomputeMatches(profile);
    notifyListeners();
  }

  MatchResult? matchFor(String placeId) => _matchCache[placeId];

  void setQuery(String value, {bool immediate = false}) {
    _query = value;
    _searchDebounce?.cancel();
    if (immediate) {
      _applyCurrentFilter();
      notifyListeners();
      return;
    }
    _searchDebounce = Timer(const Duration(milliseconds: 180), () {
      _applyCurrentFilter();
      notifyListeners();
    });
  }

  void setCategory(PlaceCategory? category) {
    _selectedCategory = category;
    _applyCurrentFilter();
    notifyListeners();
  }

  void setDestination(String? destination) {
    _selectedDestination = destination;
    _applyCurrentFilter();
    notifyListeners();
  }

  void setMaxDistance(double? km) {
    _maxDistanceKm = km;
    _applyCurrentFilter();
    notifyListeners();
  }

  void setMaxBudget(BudgetTier? tier) {
    _maxBudgetTier = tier;
    _applyCurrentFilter();
    notifyListeners();
  }

  void setVerifiedOnly(bool value) {
    _verifiedOnly = value;
    _applyCurrentFilter();
    notifyListeners();
  }

  void clearFilters() {
    _query = '';
    _selectedCategory = null;
    _selectedDestination = null;
    _maxDistanceKm = null;
    _maxBudgetTier = null;
    _verifiedOnly = false;
    _applyCurrentFilter();
    notifyListeners();
  }

  void setShowMap(bool value) {
    _showMap = value;
    notifyListeners();
  }

  void _applyCurrentFilter() {
    _filteredPlaces = PlaceRepository.applyFilter(_allPlaces, currentFilter);
  }

  Future<void> requestLocationOnce() async {
    _requestingLocation = true;
    notifyListeners();
    try {
      _lastLocationOutcome =
          await _locationService.requestCurrentLocationOnce();
    } finally {
      _requestingLocation = false;
      notifyListeners();
    }
  }

  void clearLocationState() {
    _lastLocationOutcome = null;
    notifyListeners();
  }

  Future<void> addCommunityObservation(
    AccessibilityEvidence evidence,
    AccessibilityProfile profile,
  ) async {
    await _placeRepo.addCommunityEvidence(evidence);
    await loadPlaces(profile);
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
  }
}
