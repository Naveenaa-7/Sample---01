import 'package:flutter/material.dart';

import '../app/accessibility_tokens.dart';
import '../models/match_result.dart';
import 'status_badge.dart';

class MatchSummaryCard extends StatelessWidget {
  const MatchSummaryCard({
    super.key,
    required this.match,
    this.expanded = false,
  });

  final MatchResult match;
  final bool expanded;

  BadgeTone _toneForOutcome(MatchOutcome outcome) => switch (outcome) {
        MatchOutcome.met => BadgeTone.verified,
        MatchOutcome.reportedMet => BadgeTone.reported,
        MatchOutcome.partial => BadgeTone.warning,
        MatchOutcome.unknown => BadgeTone.unknown,
        MatchOutcome.notMet => BadgeTone.danger,
        MatchOutcome.conflict => BadgeTone.danger,
      };

  IconData _iconForOutcome(MatchOutcome outcome) => switch (outcome) {
        MatchOutcome.met => Icons.check_circle_outline,
        MatchOutcome.reportedMet => Icons.record_voice_over_outlined,
        MatchOutcome.partial => Icons.adjust_outlined,
        MatchOutcome.unknown => Icons.help_outline,
        MatchOutcome.notMet => Icons.cancel_outlined,
        MatchOutcome.conflict => Icons.warning_amber_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    final overallTone = match.hasUnmetMustHave || match.conflictItems.isNotEmpty
        ? BadgeTone.danger
        : match.hasUnknownMustHave
            ? BadgeTone.warning
            : match.scorePercent >= 80
                ? BadgeTone.verified
                : BadgeTone.reported;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Personalised Match',
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      StatusBadge(
                        label: match.overallLabel,
                        icon: Icons.accessibility_new,
                        tone: overallTone,
                      ),
                    ],
                  ),
                ),
                Semantics(
                  label: 'Evidence match score ${match.scorePercent} percent',
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: scheme.primary),
                    ),
                    child: Text(
                      '${match.scorePercent}%',
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: scheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (expanded && match.evaluations.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Divider(),
              const SizedBox(height: 8),
              for (final ev in match.evaluations) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            ev.feature.label,
                            style: textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          StatusBadge(
                            label: ev.isMustHave ? 'Must-have' : 'Preferred',
                            icon: ev.isMustHave
                                ? Icons.priority_high
                                : Icons.tune,
                            tone: ev.isMustHave
                                ? BadgeTone.neutral
                                : BadgeTone.reported,
                          ),
                          StatusBadge(
                            label: ev.outcome.label,
                            icon: _iconForOutcome(ev.outcome),
                            tone: _toneForOutcome(ev.outcome),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(ev.explanation, style: textTheme.bodySmall),
                    ],
                  ),
                ),
              ],
            ],
            const SizedBox(height: 8),
            Text(
              match.disclaimer,
              style: textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
