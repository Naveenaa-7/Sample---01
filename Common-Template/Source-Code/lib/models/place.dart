import 'accessibility_evidence.dart';

enum PlaceCategory {
  hotel('Hotel'),
  transport('Transport'),
  attraction('Attraction');

  const PlaceCategory(this.label);
  final String label;

  static PlaceCategory fromKey(String? key) {
    return PlaceCategory.values.firstWhere(
      (e) => e.name == key,
      orElse: () => PlaceCategory.attraction,
    );
  }
}

enum BudgetTier {
  free('Free', 0),
  budget('Budget', 1),
  moderate('Moderate', 2),
  premium('Premium', 3);

  const BudgetTier(this.label, this.rank);
  final String label;
  final int rank;

  static BudgetTier fromKey(String? key) {
    return BudgetTier.values.firstWhere(
      (e) => e.name == key,
      orElse: () => BudgetTier.moderate,
    );
  }
}

enum VerificationLabel {
  verified('Verified'),
  reported('Reported'),
  unknown('Unknown'),
  demo('Demo');

  const VerificationLabel(this.label);
  final String label;

  static VerificationLabel fromKey(String? key) {
    return VerificationLabel.values.firstWhere(
      (e) => e.name == key,
      orElse: () => VerificationLabel.unknown,
    );
  }
}

enum LiveFeedStatus {
  scheduledOnly('Scheduled info only'),
  liveAvailable('Live status connected'),
  unavailable('Live feed unavailable');

  const LiveFeedStatus(this.label);
  final String label;

  static LiveFeedStatus fromKey(String? key) {
    return LiveFeedStatus.values.firstWhere(
      (e) => e.name == key,
      orElse: () => LiveFeedStatus.scheduledOnly,
    );
  }
}

/// Transport-specific accessibility metadata (used when category == transport).
class TransportDetails {
  const TransportDetails({
    required this.boardingType,
    required this.liftStatus,
    required this.assistanceOptions,
    required this.transferNotes,
    required this.operatorName,
    required this.operatorContact,
    required this.feedStatus,
    this.lastCheckedAt,
  });

  final String boardingType;
  final String liftStatus;
  final String assistanceOptions;
  final String transferNotes;
  final String operatorName;
  final String operatorContact;
  final LiveFeedStatus feedStatus;
  final DateTime? lastCheckedAt;

  Map<String, Object?> toJsonMap() => {
        'boarding_type': boardingType,
        'lift_status': liftStatus,
        'assistance_options': assistanceOptions,
        'transfer_notes': transferNotes,
        'operator_name': operatorName,
        'operator_contact': operatorContact,
        'feed_status': feedStatus.name,
        'last_checked_at': lastCheckedAt?.toIso8601String(),
      };

  factory TransportDetails.fromJsonMap(Map<String, Object?> map) {
    return TransportDetails(
      boardingType: (map['boarding_type'] as String?) ?? 'Unknown',
      liftStatus: (map['lift_status'] as String?) ?? 'Status unknown',
      assistanceOptions: (map['assistance_options'] as String?) ?? 'Check with operator',
      transferNotes: (map['transfer_notes'] as String?) ?? 'Unknown transfer requirements',
      operatorName: (map['operator_name'] as String?) ?? 'Unknown operator',
      operatorContact: (map['operator_contact'] as String?) ?? 'Not available',
      feedStatus: LiveFeedStatus.fromKey(map['feed_status'] as String?),
      lastCheckedAt: map['last_checked_at'] != null
          ? DateTime.tryParse(map['last_checked_at'] as String)
          : null,
    );
  }
}

class Place {
  const Place({
    required this.id,
    required this.name,
    required this.category,
    required this.destination,
    required this.address,
    required this.description,
    required this.latitude,
    required this.longitude,
    required this.distanceKm,
    required this.budgetTier,
    required this.estimatedCostLabel,
    required this.verificationLabel,
    required this.sourceName,
    required this.lastUpdatedAt,
    required this.routeNodeId,
    this.phone,
    this.isDemo = true,
    this.evidence = const [],
    this.transportDetails,
  });

  final String id;
  final String name;
  final PlaceCategory category;
  final String destination;
  final String address;
  final String description;
  final double latitude;
  final double longitude;
  final double distanceKm;
  final BudgetTier budgetTier;
  final String estimatedCostLabel;
  final VerificationLabel verificationLabel;
  final String sourceName;
  final DateTime lastUpdatedAt;
  final String routeNodeId;
  final String? phone;
  final bool isDemo;
  final List<AccessibilityEvidence> evidence;
  final TransportDetails? transportDetails;

  bool get isOutdated =>
      DateTime.now().difference(lastUpdatedAt).inDays > 90;

  bool get hasConflictingEvidence => groupedEvidence.any((g) => g.hasConflict);

  List<FeatureEvidenceGroup> get groupedEvidence {
    return AccessibilityFeature.values
        .map((feature) {
          final records = evidence.where((e) => e.feature == feature).toList();
          if (records.isEmpty) return null;
          final operatorRecs =
              records.where((e) => e.sourceType.isOfficial).toList();
          final communityRecs =
              records.where((e) => !e.sourceType.isOfficial).toList();
          return FeatureEvidenceGroup(
            feature: feature,
            operatorRecords: operatorRecs,
            communityRecords: communityRecs,
          );
        })
        .whereType<FeatureEvidenceGroup>()
        .toList();
  }

  FeatureEvidenceGroup? groupFor(AccessibilityFeature feature) {
    for (final g in groupedEvidence) {
      if (g.feature == feature) return g;
    }
    return null;
  }

  Place copyWith({List<AccessibilityEvidence>? evidence}) {
    return Place(
      id: id,
      name: name,
      category: category,
      destination: destination,
      address: address,
      description: description,
      latitude: latitude,
      longitude: longitude,
      distanceKm: distanceKm,
      budgetTier: budgetTier,
      estimatedCostLabel: estimatedCostLabel,
      verificationLabel: verificationLabel,
      sourceName: sourceName,
      lastUpdatedAt: lastUpdatedAt,
      routeNodeId: routeNodeId,
      phone: phone,
      isDemo: isDemo,
      evidence: evidence ?? this.evidence,
      transportDetails: transportDetails,
    );
  }

  Map<String, Object?> toDbMap() => {
        'id': id,
        'name': name,
        'category': category.name,
        'destination': destination,
        'address': address,
        'description': description,
        'latitude': latitude,
        'longitude': longitude,
        'distance_km': distanceKm,
        'budget_tier': budgetTier.name,
        'estimated_cost_label': estimatedCostLabel,
        'verification_label': verificationLabel.name,
        'source_name': sourceName,
        'last_updated_at': lastUpdatedAt.toIso8601String(),
        'route_node_id': routeNodeId,
        'phone': phone,
        'is_demo': isDemo ? 1 : 0,
      };

  factory Place.fromDbMap(
    Map<String, Object?> map, {
    List<AccessibilityEvidence> evidence = const [],
    TransportDetails? transportDetails,
  }) {
    return Place(
      id: map['id'] as String,
      name: map['name'] as String,
      category: PlaceCategory.fromKey(map['category'] as String?),
      destination: map['destination'] as String,
      address: map['address'] as String,
      description: map['description'] as String,
      latitude: (map['latitude'] as num).toDouble(),
      longitude: (map['longitude'] as num).toDouble(),
      distanceKm: (map['distance_km'] as num).toDouble(),
      budgetTier: BudgetTier.fromKey(map['budget_tier'] as String?),
      estimatedCostLabel: (map['estimated_cost_label'] as String?) ?? 'Unknown',
      verificationLabel:
          VerificationLabel.fromKey(map['verification_label'] as String?),
      sourceName: (map['source_name'] as String?) ?? 'Unknown source',
      lastUpdatedAt:
          DateTime.tryParse((map['last_updated_at'] as String?) ?? '') ??
              DateTime(2026, 1, 1),
      routeNodeId: (map['route_node_id'] as String?) ?? 'node_hub',
      phone: map['phone'] as String?,
      isDemo: ((map['is_demo'] as num?)?.toInt() ?? 1) == 1,
      evidence: evidence,
      transportDetails: transportDetails,
    );
  }
}
