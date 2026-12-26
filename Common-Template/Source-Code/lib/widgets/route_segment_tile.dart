import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../app/accessibility_tokens.dart';
import '../models/route_models.dart';
import 'status_badge.dart';

class RouteSegmentTile extends StatelessWidget {
  const RouteSegmentTile({
    super.key,
    required this.stepNumber,
    required this.segment,
    required this.maxGradientPercent,
  });

  final int stepNumber;
  final RouteSegment segment;
  final double maxGradientPercent;

  static final DateFormat _fmt = DateFormat('d MMM yyyy');

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final barriers = segment.barriers(maxGradientPercent: maxGradientPercent);

    final verificationBadge = switch (segment.verification) {
      SegmentVerification.verified => const StatusBadge(
          label: 'Verified',
          icon: Icons.verified_outlined,
          tone: BadgeTone.verified,
        ),
      SegmentVerification.communityReported => const StatusBadge(
          label: 'Reported',
          icon: Icons.record_voice_over_outlined,
          tone: BadgeTone.reported,
        ),
      SegmentVerification.unverified => const StatusBadge(
          label: 'Unverified',
          icon: Icons.help_outline,
          tone: BadgeTone.warning,
        ),
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: scheme.primaryContainer,
                  foregroundColor: scheme.onPrimaryContainer,
                  child: Text(
                    '$stepNumber',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        segment.name,
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(segment.instruction, style: textTheme.bodyMedium),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                verificationBadge,
                if (segment.isDemo) StatusBadge.demoTag(),
                if (segment.isOutdated) StatusBadge.outdated(),
                StatusBadge(
                  label: '${segment.distanceMeters} m • ~${segment.durationMinutes} min',
                  icon: Icons.straighten,
                  tone: BadgeTone.neutral,
                ),
                StatusBadge(
                  label: 'Gradient ${segment.gradientPercent.toStringAsFixed(1)}%',
                  icon: Icons.trending_up,
                  tone: segment.gradientPercent > maxGradientPercent
                      ? BadgeTone.danger
                      : BadgeTone.neutral,
                ),
                StatusBadge(
                  label: segment.surface.label,
                  icon: Icons.layers_outlined,
                  tone: segment.surface.isMobilityFriendly
                      ? BadgeTone.neutral
                      : BadgeTone.warning,
                ),
                if (segment.hasLift)
                  StatusBadge(
                    label: segment.liftOperational
                        ? 'Lift operational (scheduled)'
                        : 'Lift out of service',
                    icon: Icons.elevator_outlined,
                    tone: segment.liftOperational
                        ? BadgeTone.verified
                        : BadgeTone.danger,
                  ),
                StatusBadge(
                  label: segment.hasAccessibleCrossing
                      ? 'Accessible crossing'
                      : 'Crossing unconfirmed/absent',
                  icon: Icons.directions_walk,
                  tone: segment.hasAccessibleCrossing
                      ? BadgeTone.neutral
                      : BadgeTone.warning,
                ),
              ],
            ),
            if (barriers.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Barriers detected: ${barriers.join(" • ")}',
                style: textTheme.bodySmall?.copyWith(
                  color: scheme.error,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            if (segment.warningNote != null &&
                segment.warningNote!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                segment.warningNote!,
                style: textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 6),
            Text(
              'Source: ${segment.sourceName} • Verified ${_fmt.format(segment.verifiedAt)}',
              style: textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
