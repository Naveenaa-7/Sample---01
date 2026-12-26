enum AccessibilityFeature {
  stepFreeEntrance('Step-free entrance'),
  ramp('Ramp access'),
  lift('Lift / elevator'),
  doorWidth('Doorway width'),
  accessibleToilet('Accessible toilet'),
  accessibleRoom('Accessible room'),
  wheelchairBoarding('Wheelchair boarding'),
  stationAccess('Station step-free path'),
  quietSpace('Quiet / low-sensory space'),
  hearingAssistance('Hearing assistance'),
  visualAssistance('Visual assistance'),
  seating('Rest seating');

  const AccessibilityFeature(this.label);
  final String label;

  static AccessibilityFeature fromKey(String? key) {
    return AccessibilityFeature.values.firstWhere(
      (e) => e.name == key,
      orElse: () => AccessibilityFeature.stepFreeEntrance,
    );
  }
}

/// Explicitly distinguishes confirmed presence, confirmed absence, and missing/unknown data.
enum EvidenceStatus {
  verifiedAvailable('Verified available'),
  reportedAvailable('Reported available'),
  confirmedAbsent('Confirmed absent'),
  reportedAbsent('Reported absent'),
  unknown('Unknown / unverified'),
  partial('Partial access');

  const EvidenceStatus(this.label);
  final String label;

  bool get isAvailable =>
      this == verifiedAvailable || this == reportedAvailable;

  bool get isAbsent => this == confirmedAbsent || this == reportedAbsent;

  bool get isUnknown => this == unknown;

  static EvidenceStatus fromKey(String? key) {
    return EvidenceStatus.values.firstWhere(
      (e) => e.name == key,
      orElse: () => EvidenceStatus.unknown,
    );
  }
}

enum EvidenceSourceType {
  operatorConfirmation('Operator confirmation'),
  communityObservation('Community observation'),
  officialSurvey('Official audit'),
  demoCatalogue('Demo catalogue');

  const EvidenceSourceType(this.label);
  final String label;

  bool get isOfficial =>
      this == operatorConfirmation || this == officialSurvey;

  static EvidenceSourceType fromKey(String? key) {
    return EvidenceSourceType.values.firstWhere(
      (e) => e.name == key,
      orElse: () => EvidenceSourceType.demoCatalogue,
    );
  }
}

class AccessibilityEvidence {
  const AccessibilityEvidence({
    required this.id,
    required this.placeId,
    required this.feature,
    required this.status,
    required this.sourceType,
    required this.sourceName,
    required this.verifiedAt,
    this.measurement,
    this.numericValueCm,
    this.notes,
    this.isDemo = true,
  });

  final String id;
  final String placeId;
  final AccessibilityFeature feature;
  final EvidenceStatus status;
  final EvidenceSourceType sourceType;
  final String sourceName;
  final DateTime verifiedAt;
  final String? measurement;
  final int? numericValueCm;
  final String? notes;
  final bool isDemo;

  /// Records older than 90 days are flagged as outdated.
  bool isOutdated({DateTime? referenceDate, int maxAgeDays = 90}) {
    final now = referenceDate ?? DateTime.now();
    return now.difference(verifiedAt).inDays > maxAgeDays;
  }

  int ageInDays({DateTime? referenceDate}) {
    final now = referenceDate ?? DateTime.now();
    return now.difference(verifiedAt).inDays.clamp(0, 99999);
  }

  Map<String, Object?> toDbMap() => {
        'id': id,
        'place_id': placeId,
        'feature': feature.name,
        'status': status.name,
        'source_type': sourceType.name,
        'source_name': sourceName,
        'verified_at': verifiedAt.toIso8601String(),
        'measurement': measurement,
        'numeric_value_cm': numericValueCm,
        'notes': notes,
        'is_demo': isDemo ? 1 : 0,
      };

  factory AccessibilityEvidence.fromDbMap(Map<String, Object?> map) {
    return AccessibilityEvidence(
      id: map['id'] as String,
      placeId: map['place_id'] as String,
      feature: AccessibilityFeature.fromKey(map['feature'] as String?),
      status: EvidenceStatus.fromKey(map['status'] as String?),
      sourceType: EvidenceSourceType.fromKey(map['source_type'] as String?),
      sourceName: (map['source_name'] as String?) ?? 'Unknown source',
      verifiedAt: DateTime.tryParse((map['verified_at'] as String?) ?? '') ??
          DateTime(2026, 1, 1),
      measurement: map['measurement'] as String?,
      numericValueCm: (map['numeric_value_cm'] as num?)?.toInt(),
      notes: map['notes'] as String?,
      isDemo: ((map['is_demo'] as num?)?.toInt() ?? 1) == 1,
    );
  }
}

/// Summary of evidence for one feature, keeping operator & community records separate
/// and explicitly detecting conflicts between them.
class FeatureEvidenceGroup {
  const FeatureEvidenceGroup({
    required this.feature,
    required this.operatorRecords,
    required this.communityRecords,
  });

  final AccessibilityFeature feature;
  final List<AccessibilityEvidence> operatorRecords;
  final List<AccessibilityEvidence> communityRecords;

  List<AccessibilityEvidence> get allRecords =>
      [...operatorRecords, ...communityRecords];

  bool get hasConflict {
    if (allRecords.length < 2) return false;
    final hasAvail = allRecords.any((e) => e.status.isAvailable);
    final hasAbsent = allRecords.any((e) => e.status.isAbsent);
    return hasAvail && hasAbsent;
  }

  bool get isOutdated {
    if (allRecords.isEmpty) return true;
    final newest = allRecords
        .map((e) => e.verifiedAt)
        .reduce((a, b) => a.isAfter(b) ? a : b);
    return DateTime.now().difference(newest).inDays > 90;
  }

  AccessibilityEvidence? get primaryRecord {
    if (operatorRecords.isNotEmpty) {
      final sorted = [...operatorRecords]
        ..sort((a, b) => b.verifiedAt.compareTo(a.verifiedAt));
      return sorted.first;
    }
    if (communityRecords.isNotEmpty) {
      final sorted = [...communityRecords]
        ..sort((a, b) => b.verifiedAt.compareTo(a.verifiedAt));
      return sorted.first;
    }
    return null;
  }

  EvidenceStatus get effectiveStatus {
    final record = primaryRecord;
    return record?.status ?? EvidenceStatus.unknown;
  }
}
