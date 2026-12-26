import 'accessibility_evidence.dart';
import 'accessibility_profile.dart';

enum MatchOutcome {
  met('Met'),
  reportedMet('Reported met'),
  partial('Partial'),
  unknown('Unknown'),
  notMet('Not met'),
  conflict('Conflicting');

  const MatchOutcome(this.label);
  final String label;
}

class RequirementEvaluation {
  const RequirementEvaluation({
    required this.feature,
    required this.priority,
    required this.outcome,
    required this.explanation,
    this.isOutdated = false,
  });

  final AccessibilityFeature feature;
  final RequirementPriority priority;
  final MatchOutcome outcome;
  final String explanation;
  final bool isOutdated;

  bool get isMustHave => priority == RequirementPriority.mustHave;
}

class MatchResult {
  const MatchResult({
    required this.placeId,
    required this.evaluations,
    required this.scorePercent,
    required this.overallLabel,
    required this.disclaimer,
  });

  final String placeId;
  final List<RequirementEvaluation> evaluations;
  final int scorePercent;
  final String overallLabel;
  final String disclaimer;

  List<RequirementEvaluation> get mustHaveIssues => evaluations
      .where((e) =>
          e.isMustHave &&
          (e.outcome == MatchOutcome.notMet ||
              e.outcome == MatchOutcome.unknown ||
              e.outcome == MatchOutcome.conflict))
      .toList();

  List<RequirementEvaluation> get unknownItems =>
      evaluations.where((e) => e.outcome == MatchOutcome.unknown).toList();

  List<RequirementEvaluation> get conflictItems =>
      evaluations.where((e) => e.outcome == MatchOutcome.conflict).toList();

  List<RequirementEvaluation> get outdatedItems =>
      evaluations.where((e) => e.isOutdated).toList();

  bool get hasUnmetMustHave => evaluations.any(
        (e) => e.isMustHave && e.outcome == MatchOutcome.notMet,
      );

  bool get hasUnknownMustHave => evaluations.any(
        (e) => e.isMustHave && e.outcome == MatchOutcome.unknown,
      );
}
