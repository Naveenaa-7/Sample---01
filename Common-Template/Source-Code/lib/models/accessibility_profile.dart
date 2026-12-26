enum MobilityAidType {
  none('None specified'),
  manualWheelchair('Manual wheelchair'),
  powerWheelchair('Power wheelchair'),
  walker('Walker / rollator'),
  cane('Cane / crutches'),
  stroller('Stroller / buggy');

  const MobilityAidType(this.label);
  final String label;

  static MobilityAidType fromKey(String? key) {
    return MobilityAidType.values.firstWhere(
      (e) => e.name == key,
      orElse: () => MobilityAidType.none,
    );
  }
}

enum RequirementPriority {
  off('Off'),
  optional('Preferred'),
  mustHave('Must-have');

  const RequirementPriority(this.label);
  final String label;

  static RequirementPriority fromKey(String? key) {
    return RequirementPriority.values.firstWhere(
      (e) => e.name == key,
      orElse: () => RequirementPriority.off,
    );
  }
}

/// Optional, private accessibility preferences.
/// Never asks for or stores a medical diagnosis.
class AccessibilityProfile {
  const AccessibilityProfile({
    this.stepFreeAccess = RequirementPriority.mustHave,
    this.mobilityAid = MobilityAidType.none,
    this.minDoorWidthCm = 85,
    this.maxGradientPercent = 8.0,
    this.accessibleToilet = RequirementPriority.optional,
    this.liftRequired = RequirementPriority.optional,
    this.accessibleRoom = RequirementPriority.off,
    this.quietSpaces = RequirementPriority.off,
    this.hearingAssistance = RequirementPriority.off,
    this.visualAssistance = RequirementPriority.off,
    this.frequentSeating = RequirementPriority.off,
    this.travelBufferMinutes = 15,
    this.includeUnverifiedRoutes = false,
  });

  final RequirementPriority stepFreeAccess;
  final MobilityAidType mobilityAid;
  final int minDoorWidthCm;
  final double maxGradientPercent;
  final RequirementPriority accessibleToilet;
  final RequirementPriority liftRequired;
  final RequirementPriority accessibleRoom;
  final RequirementPriority quietSpaces;
  final RequirementPriority hearingAssistance;
  final RequirementPriority visualAssistance;
  final RequirementPriority frequentSeating;
  final int travelBufferMinutes;
  final bool includeUnverifiedRoutes;

  bool get hasAnyActiveRequirement =>
      stepFreeAccess != RequirementPriority.off ||
      accessibleToilet != RequirementPriority.off ||
      liftRequired != RequirementPriority.off ||
      accessibleRoom != RequirementPriority.off ||
      quietSpaces != RequirementPriority.off ||
      hearingAssistance != RequirementPriority.off ||
      visualAssistance != RequirementPriority.off ||
      frequentSeating != RequirementPriority.off;

  AccessibilityProfile copyWith({
    RequirementPriority? stepFreeAccess,
    MobilityAidType? mobilityAid,
    int? minDoorWidthCm,
    double? maxGradientPercent,
    RequirementPriority? accessibleToilet,
    RequirementPriority? liftRequired,
    RequirementPriority? accessibleRoom,
    RequirementPriority? quietSpaces,
    RequirementPriority? hearingAssistance,
    RequirementPriority? visualAssistance,
    RequirementPriority? frequentSeating,
    int? travelBufferMinutes,
    bool? includeUnverifiedRoutes,
  }) {
    return AccessibilityProfile(
      stepFreeAccess: stepFreeAccess ?? this.stepFreeAccess,
      mobilityAid: mobilityAid ?? this.mobilityAid,
      minDoorWidthCm: minDoorWidthCm ?? this.minDoorWidthCm,
      maxGradientPercent: maxGradientPercent ?? this.maxGradientPercent,
      accessibleToilet: accessibleToilet ?? this.accessibleToilet,
      liftRequired: liftRequired ?? this.liftRequired,
      accessibleRoom: accessibleRoom ?? this.accessibleRoom,
      quietSpaces: quietSpaces ?? this.quietSpaces,
      hearingAssistance: hearingAssistance ?? this.hearingAssistance,
      visualAssistance: visualAssistance ?? this.visualAssistance,
      frequentSeating: frequentSeating ?? this.frequentSeating,
      travelBufferMinutes: travelBufferMinutes ?? this.travelBufferMinutes,
      includeUnverifiedRoutes:
          includeUnverifiedRoutes ?? this.includeUnverifiedRoutes,
    );
  }

  Map<String, Object?> toDbMap() => {
        'id': 1,
        'step_free_access': stepFreeAccess.name,
        'mobility_aid': mobilityAid.name,
        'min_door_width_cm': minDoorWidthCm,
        'max_gradient_percent': maxGradientPercent,
        'accessible_toilet': accessibleToilet.name,
        'lift_required': liftRequired.name,
        'accessible_room': accessibleRoom.name,
        'quiet_spaces': quietSpaces.name,
        'hearing_assistance': hearingAssistance.name,
        'visual_assistance': visualAssistance.name,
        'frequent_seating': frequentSeating.name,
        'travel_buffer_minutes': travelBufferMinutes,
        'include_unverified_routes': includeUnverifiedRoutes ? 1 : 0,
      };

  factory AccessibilityProfile.fromDbMap(Map<String, Object?> map) {
    return AccessibilityProfile(
      stepFreeAccess:
          RequirementPriority.fromKey(map['step_free_access'] as String?),
      mobilityAid: MobilityAidType.fromKey(map['mobility_aid'] as String?),
      minDoorWidthCm: (map['min_door_width_cm'] as num?)?.toInt() ?? 85,
      maxGradientPercent:
          (map['max_gradient_percent'] as num?)?.toDouble() ?? 8.0,
      accessibleToilet:
          RequirementPriority.fromKey(map['accessible_toilet'] as String?),
      liftRequired: RequirementPriority.fromKey(map['lift_required'] as String?),
      accessibleRoom:
          RequirementPriority.fromKey(map['accessible_room'] as String?),
      quietSpaces: RequirementPriority.fromKey(map['quiet_spaces'] as String?),
      hearingAssistance:
          RequirementPriority.fromKey(map['hearing_assistance'] as String?),
      visualAssistance:
          RequirementPriority.fromKey(map['visual_assistance'] as String?),
      frequentSeating:
          RequirementPriority.fromKey(map['frequent_seating'] as String?),
      travelBufferMinutes:
          (map['travel_buffer_minutes'] as num?)?.toInt() ?? 15,
      includeUnverifiedRoutes:
          ((map['include_unverified_routes'] as num?)?.toInt() ?? 0) == 1,
    );
  }
}
