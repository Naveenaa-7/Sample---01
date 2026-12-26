import 'package:accesstrip/data/demo_seed_data.dart';
import 'package:accesstrip/models/accessibility_evidence.dart';
import 'package:accesstrip/models/accessibility_profile.dart';
import 'package:accesstrip/models/match_result.dart';
import 'package:accesstrip/models/place.dart';
import 'package:accesstrip/repositories/place_repository.dart';
import 'package:accesstrip/services/matching_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final places = DemoSeedData.places();
  final matcher = MatchingService();

  group('Place filtering', () {
    test('filters by category', () {
      final hotels = PlaceRepository.applyFilter(
        places,
        const PlaceFilter(category: PlaceCategory.hotel),
      );
      expect(hotels, isNotEmpty);
      expect(hotels.every((p) => p.category == PlaceCategory.hotel), isTrue);
    });

    test('filters by max budget tier and distance', () {
      final results = PlaceRepository.applyFilter(
        places,
        const PlaceFilter(
          maxBudgetTier: BudgetTier.free,
          maxDistanceKm: 1.0,
        ),
      );
      expect(results, isNotEmpty);
      expect(results.every((p) => p.budgetTier == BudgetTier.free), isTrue);
      expect(results.every((p) => p.distanceKm <= 1.0), isTrue);
    });

    test('verified-only filter excludes unknown and reported entries', () {
      final results = PlaceRepository.applyFilter(
        places,
        const PlaceFilter(verifiedOnly: true),
      );
      expect(results, isNotEmpty);
      expect(
        results.every((p) => p.verificationLabel == VerificationLabel.verified),
        isTrue,
      );
    });

    test('search query matches name, description, and category', () {
      final results = PlaceRepository.applyFilter(
        places,
        const PlaceFilter(query: 'quiet'),
      );
      expect(results.any((p) => p.id == 'place_museum'), isTrue);
    });
  });

  group('Accessibility evidence & outdated/conflict detection', () {
    test('detects conflicting operator vs community records', () {
      final inn = places.firstWhere((p) => p.id == 'place_garden_inn');
      final entrance = inn.groupFor(AccessibilityFeature.stepFreeEntrance);
      expect(entrance, isNotNull);
      expect(entrance!.operatorRecords, isNotEmpty);
      expect(entrance.communityRecords, isNotEmpty);
      expect(entrance.hasConflict, isTrue);
    });

    test('flags outdated records older than 90 days', () {
      final inn = places.firstWhere((p) => p.id == 'place_garden_inn');
      expect(inn.isOutdated, isTrue);
    });

    test('distinguishes confirmed absent from missing/unknown', () {
      final inn = places.firstWhere((p) => p.id == 'place_garden_inn');
      final lift = inn.groupFor(AccessibilityFeature.lift);
      final toilet = inn.groupFor(AccessibilityFeature.accessibleToilet);
      expect(lift!.effectiveStatus, EvidenceStatus.confirmedAbsent);
      expect(toilet!.effectiveStatus, EvidenceStatus.unknown);
      expect(lift.effectiveStatus.isAbsent, isTrue);
      expect(toilet.effectiveStatus.isUnknown, isTrue);
    });
  });

  group('Rule-based personalised matching', () {
    test('never marks unknown requirement as met and includes disclaimer', () {
      final park = places.firstWhere((p) => p.id == 'place_sensory_park');
      const profile = AccessibilityProfile(
        stepFreeAccess: RequirementPriority.mustHave,
        accessibleToilet: RequirementPriority.mustHave,
      );
      final result = matcher.evaluatePlace(
        park,
        profile,
        referenceDate: DateTime(2026, 12, 23),
      );
      final toiletEval = result.evaluations
          .firstWhere((e) => e.feature == AccessibilityFeature.accessibleToilet);
      expect(toiletEval.outcome, MatchOutcome.unknown);
      expect(result.hasUnknownMustHave, isTrue);
      expect(result.disclaimer, contains('not a guarantee'));
    });

    test('flags narrow doorway below mobility aid preference', () {
      final inn = places.firstWhere((p) => p.id == 'place_garden_inn');
      const profile = AccessibilityProfile(
        mobilityAid: MobilityAidType.powerWheelchair,
        minDoorWidthCm: 85,
      );
      final result = matcher.evaluatePlace(
        inn,
        profile,
        referenceDate: DateTime(2026, 12, 23),
      );
      final doorEval = result.evaluations
          .firstWhere((e) => e.feature == AccessibilityFeature.doorWidth);
      expect(doorEval.outcome, MatchOutcome.notMet);
      expect(result.hasUnmetMustHave, isTrue);
    });

    test('strong match for fully verified hotel meeting must-haves', () {
      final hotel = places.firstWhere((p) => p.id == 'place_quay_hotel');
      const profile = AccessibilityProfile(
        stepFreeAccess: RequirementPriority.mustHave,
        accessibleToilet: RequirementPriority.mustHave,
        accessibleRoom: RequirementPriority.mustHave,
        liftRequired: RequirementPriority.mustHave,
        mobilityAid: MobilityAidType.manualWheelchair,
        minDoorWidthCm: 85,
      );
      final result = matcher.evaluatePlace(
        hotel,
        profile,
        referenceDate: DateTime(2026, 12, 23),
      );
      expect(result.hasUnmetMustHave, isFalse);
      expect(result.hasUnknownMustHave, isFalse);
      expect(result.scorePercent, greaterThanOrEqualTo(90));
    });
  });
}
