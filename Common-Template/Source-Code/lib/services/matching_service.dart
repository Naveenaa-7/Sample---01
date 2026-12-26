import '../models/accessibility_evidence.dart';
import '../models/accessibility_profile.dart';
import '../models/match_result.dart';
import '../models/place.dart';

/// Deterministic, rule-based accessibility matcher.
/// - Separates must-have vs optional preferences.
/// - Never treats missing/unknown evidence as met.
/// - Surfaces conflicting and outdated (>90 day) evidence.
/// - Never guarantees a place is accessible for every traveller.
class MatchingService {
  static const String standardDisclaimer =
      'Planning aid only — not a guarantee of accessibility. Confirm critical details directly with the venue or transport operator before travelling.';

  MatchResult evaluatePlace(
    Place place,
    AccessibilityProfile profile, {
    DateTime? referenceDate,
  }) {
    final now = referenceDate ?? DateTime.now();
    final evaluations = <RequirementEvaluation>[];

    void addCheck(
      AccessibilityFeature feature,
      RequirementPriority priority,
    ) {
      if (priority == RequirementPriority.off) return;
      evaluations.add(_evaluateFeature(place, feature, priority, now));
    }

    addCheck(AccessibilityFeature.stepFreeEntrance, profile.stepFreeAccess);
    addCheck(AccessibilityFeature.accessibleToilet, profile.accessibleToilet);
    addCheck(AccessibilityFeature.lift, profile.liftRequired);

    // Only evaluate accessible room requirement for hotels.
    if (place.category == PlaceCategory.hotel &&
        profile.accessibleRoom != RequirementPriority.off) {
      addCheck(AccessibilityFeature.accessibleRoom, profile.accessibleRoom);
    }

    addCheck(AccessibilityFeature.quietSpace, profile.quietSpaces);
    addCheck(AccessibilityFeature.hearingAssistance, profile.hearingAssistance);
    addCheck(AccessibilityFeature.visualAssistance, profile.visualAssistance);
    addCheck(AccessibilityFeature.seating, profile.frequentSeating);

    // Door width check whenever a mobility aid is specified (except none).
    if (profile.mobilityAid != MobilityAidType.none) {
      evaluations.add(_evaluateDoorWidth(place, profile, now));
    }

    if (evaluations.isEmpty) {
      return MatchResult(
        placeId: place.id,
        evaluations: const [],
        scorePercent: 0,
        overallLabel: 'No preferences selected',
        disclaimer: standardDisclaimer,
      );
    }

    // Weighted score: must-have counts 2x, optional counts 1x.
    var totalWeight = 0.0;
    var earned = 0.0;
    var hasUnmetMustHave = false;
    var hasUnknownMustHave = false;
    var hasConflictMustHave = false;

    for (final ev in evaluations) {
      final weight = ev.isMustHave ? 2.0 : 1.0;
      totalWeight += weight;
      switch (ev.outcome) {
        case MatchOutcome.met:
          earned += weight;
        case MatchOutcome.reportedMet:
          earned += weight * 0.8;
        case MatchOutcome.partial:
          earned += weight * 0.45;
        case MatchOutcome.unknown:
          if (ev.isMustHave) hasUnknownMustHave = true;
        case MatchOutcome.conflict:
          if (ev.isMustHave) hasConflictMustHave = true;
        case MatchOutcome.notMet:
          if (ev.isMustHave) hasUnmetMustHave = true;
      }
    }

    final score =
        totalWeight == 0 ? 0 : ((earned / totalWeight) * 100).round();

    String overall;
    if (hasUnmetMustHave) {
      overall = 'Missing must-have requirement';
    } else if (hasConflictMustHave) {
      overall = 'Conflicting records — verify';
    } else if (hasUnknownMustHave) {
      overall = 'Unconfirmed must-have details';
    } else if (score >= 85) {
      overall = 'Strong evidence match';
    } else if (score >= 55) {
      overall = 'Partial evidence match';
    } else {
      overall = 'Limited evidence match';
    }

    return MatchResult(
      placeId: place.id,
      evaluations: evaluations,
      scorePercent: score,
      overallLabel: overall,
      disclaimer: standardDisclaimer,
    );
  }

  RequirementEvaluation _evaluateFeature(
    Place place,
    AccessibilityFeature feature,
    RequirementPriority priority,
    DateTime now,
  ) {
    final group = place.groupFor(feature);
    if (group == null || group.allRecords.isEmpty) {
      return RequirementEvaluation(
        feature: feature,
        priority: priority,
        outcome: MatchOutcome.unknown,
        explanation:
            'No evidence recorded for ${feature.label.toLowerCase()}. Treat as unknown — not confirmed absent or present.',
      );
    }

    final primary = group.primaryRecord!;
    final outdated = primary.isOutdated(referenceDate: now);
    final ageNote =
        outdated ? ' (Outdated: ${primary.ageInDays(referenceDate: now)} days old)' : '';

    if (group.hasConflict) {
      return RequirementEvaluation(
        feature: feature,
        priority: priority,
        outcome: MatchOutcome.conflict,
        explanation:
            'Operator confirmation and community observations conflict for ${feature.label.toLowerCase()}. Confirm directly before travelling.$ageNote',
        isOutdated: outdated,
      );
    }

    switch (primary.status) {
      case EvidenceStatus.verifiedAvailable:
        return RequirementEvaluation(
          feature: feature,
          priority: priority,
          outcome: MatchOutcome.met,
          explanation:
              '${primary.sourceType.label}: ${primary.measurement ?? "Confirmed available"}$ageNote',
          isOutdated: outdated,
        );
      case EvidenceStatus.reportedAvailable:
        return RequirementEvaluation(
          feature: feature,
          priority: priority,
          outcome: MatchOutcome.reportedMet,
          explanation:
              '${primary.sourceType.label}: ${primary.measurement ?? "Reported available (not officially verified)"}$ageNote',
          isOutdated: outdated,
        );
      case EvidenceStatus.partial:
        return RequirementEvaluation(
          feature: feature,
          priority: priority,
          outcome: MatchOutcome.partial,
          explanation:
              'Partial access: ${primary.measurement ?? primary.notes ?? "Check details carefully"}$ageNote',
          isOutdated: outdated,
        );
      case EvidenceStatus.confirmedAbsent:
      case EvidenceStatus.reportedAbsent:
        return RequirementEvaluation(
          feature: feature,
          priority: priority,
          outcome: MatchOutcome.notMet,
          explanation:
              '${primary.status.label}: ${primary.notes ?? primary.measurement ?? "Not available"}$ageNote',
          isOutdated: outdated,
        );
      case EvidenceStatus.unknown:
        return RequirementEvaluation(
          feature: feature,
          priority: priority,
          outcome: MatchOutcome.unknown,
          explanation:
              'Recorded as unknown: ${primary.notes ?? "Needs verification"}$ageNote',
          isOutdated: outdated,
        );
    }
  }

  RequirementEvaluation _evaluateDoorWidth(
    Place place,
    AccessibilityProfile profile,
    DateTime now,
  ) {
    final group = place.groupFor(AccessibilityFeature.doorWidth);
    final minCm = profile.minDoorWidthCm;
    if (group == null || group.primaryRecord == null) {
      return RequirementEvaluation(
        feature: AccessibilityFeature.doorWidth,
        priority: RequirementPriority.mustHave,
        outcome: MatchOutcome.unknown,
        explanation:
            'Doorway width not recorded (your preference: ≥$minCm cm for ${profile.mobilityAid.label}).',
      );
    }
    final rec = group.primaryRecord!;
    final outdated = rec.isOutdated(referenceDate: now);
    final widthCm = rec.numericValueCm;
    if (widthCm == null) {
      return RequirementEvaluation(
        feature: AccessibilityFeature.doorWidth,
        priority: RequirementPriority.mustHave,
        outcome: MatchOutcome.unknown,
        explanation:
            'Numeric doorway width unavailable (${rec.measurement ?? "unknown"}). Confirm ≥$minCm cm.',
        isOutdated: outdated,
      );
    }
    if (widthCm >= minCm) {
      return RequirementEvaluation(
        feature: AccessibilityFeature.doorWidth,
        priority: RequirementPriority.mustHave,
        outcome: rec.sourceType.isOfficial
            ? MatchOutcome.met
            : MatchOutcome.reportedMet,
        explanation:
            'Recorded $widthCm cm meets your ≥$minCm cm preference (${rec.sourceType.label}).',
        isOutdated: outdated,
      );
    }
    return RequirementEvaluation(
      feature: AccessibilityFeature.doorWidth,
      priority: RequirementPriority.mustHave,
      outcome: MatchOutcome.notMet,
      explanation:
          'Recorded $widthCm cm is narrower than your ≥$minCm cm preference.',
      isOutdated: outdated,
    );
  }
}
