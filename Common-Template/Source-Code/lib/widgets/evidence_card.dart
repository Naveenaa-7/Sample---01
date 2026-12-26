import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../app/accessibility_tokens.dart';
import '../models/accessibility_evidence.dart';
import 'status_badge.dart';

/// Displays one accessibility feature group with operator confirmations
/// and community observations kept clearly separated.
class EvidenceGroupCard extends StatelessWidget {
  const EvidenceGroupCard({super.key, required this.group});

  final FeatureEvidenceGroup group;

  static final DateFormat _fmt = DateFormat('d MMM yyyy');

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  group.feature.label,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                StatusBadge.fromEvidenceStatus(group.effectiveStatus),
                if (group.hasConflict) StatusBadge.conflict(),
                if (group.isOutdated) StatusBadge.outdated(),
              ],
            ),
            if (group.hasConflict) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: scheme.errorContainer.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: scheme.error),
                ),
                child: Text(
                  'Conflicting records: Operator confirmation and community observations disagree. Confirm directly with the venue.',
                  style: textTheme.bodySmall?.copyWith(
                    color: scheme.onErrorContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            if (group.operatorRecords.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'Operator / Official Records',
                style: textTheme.labelMedium?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              for (final rec in group.operatorRecords) ...[
                _EvidenceRecordTile(record: rec, dateFmt: _fmt),
                const SizedBox(height: 6),
              ],
            ],
            if (group.communityRecords.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Community / Catalogue Observations',
                style: textTheme.labelMedium?.copyWith(
                  color: scheme.secondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              for (final rec in group.communityRecords) ...[
                _EvidenceRecordTile(record: rec, dateFmt: _fmt),
                const SizedBox(height: 6),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _EvidenceRecordTile extends StatelessWidget {
  const _EvidenceRecordTile({required this.record, required this.dateFmt});

  final AccessibilityEvidence record;
  final DateFormat dateFmt;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AccessibilityTokens.badgeRadius),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              StatusBadge.fromEvidenceStatus(record.status),
              if (record.isDemo) StatusBadge.demoTag(),
              if (record.isOutdated()) StatusBadge.outdated(),
            ],
          ),
          if (record.measurement != null && record.measurement!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              record.measurement!,
              style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
          ],
          if (record.notes != null && record.notes!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(record.notes!, style: textTheme.bodySmall),
          ],
          const SizedBox(height: 6),
          Text(
            '${record.sourceType.label}: ${record.sourceName} • Verified ${dateFmt.format(record.verifiedAt)}',
            style: textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
