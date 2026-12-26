import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app/accessibility_tokens.dart';
import '../models/accessibility_evidence.dart';
import '../models/place.dart';
import '../state/settings_controller.dart';

/// Accessible badge that NEVER relies on colour or icons alone.
/// Always combines text label + icon + high-contrast border + Semantics label.
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    required this.icon,
    required this.tone,
    this.semanticsLabel,
  });

  final String label;
  final IconData icon;
  final BadgeTone tone;
  final String? semanticsLabel;

  factory StatusBadge.fromVerification(VerificationLabel verification) {
    return switch (verification) {
      VerificationLabel.verified => const StatusBadge(
          label: 'Verified',
          icon: Icons.verified_outlined,
          tone: BadgeTone.verified,
          semanticsLabel: 'Verification status: Verified',
        ),
      VerificationLabel.reported => const StatusBadge(
          label: 'Reported',
          icon: Icons.record_voice_over_outlined,
          tone: BadgeTone.reported,
          semanticsLabel: 'Verification status: Community reported',
        ),
      VerificationLabel.unknown => const StatusBadge(
          label: 'Unknown',
          icon: Icons.help_outline,
          tone: BadgeTone.unknown,
          semanticsLabel: 'Verification status: Unknown or unverified',
        ),
      VerificationLabel.demo => const StatusBadge(
          label: 'Demo',
          icon: Icons.science_outlined,
          tone: BadgeTone.demo,
          semanticsLabel: 'Demonstration data record',
        ),
    };
  }

  factory StatusBadge.fromEvidenceStatus(EvidenceStatus status) {
    return switch (status) {
      EvidenceStatus.verifiedAvailable => const StatusBadge(
          label: 'Verified available',
          icon: Icons.check_circle_outline,
          tone: BadgeTone.verified,
        ),
      EvidenceStatus.reportedAvailable => const StatusBadge(
          label: 'Reported available',
          icon: Icons.info_outline,
          tone: BadgeTone.reported,
        ),
      EvidenceStatus.partial => const StatusBadge(
          label: 'Partial',
          icon: Icons.adjust_outlined,
          tone: BadgeTone.warning,
        ),
      EvidenceStatus.confirmedAbsent => const StatusBadge(
          label: 'Confirmed absent',
          icon: Icons.block_outlined,
          tone: BadgeTone.danger,
        ),
      EvidenceStatus.reportedAbsent => const StatusBadge(
          label: 'Reported absent',
          icon: Icons.report_problem_outlined,
          tone: BadgeTone.danger,
        ),
      EvidenceStatus.unknown => const StatusBadge(
          label: 'Unknown',
          icon: Icons.help_outline,
          tone: BadgeTone.unknown,
        ),
    };
  }

  factory StatusBadge.demoTag() => const StatusBadge(
        label: 'DEMO',
        icon: Icons.science_outlined,
        tone: BadgeTone.demo,
        semanticsLabel: 'Demonstration sample data',
      );

  factory StatusBadge.outdated() => const StatusBadge(
        label: 'Outdated (>90d)',
        icon: Icons.schedule_outlined,
        tone: BadgeTone.warning,
        semanticsLabel: 'Record is older than 90 days and may be outdated',
      );

  factory StatusBadge.conflict() => const StatusBadge(
        label: 'Conflict',
        icon: Icons.warning_amber_rounded,
        tone: BadgeTone.danger,
        semanticsLabel: 'Conflicting operator and community reports',
      );

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final highContrast = context.select<SettingsController, bool>(
      (s) => s.display.highContrast,
    );
    final palette = TonePalette.resolve(
      tone,
      brightness: brightness,
      highContrast: highContrast,
    );

    return Semantics(
      label: semanticsLabel ?? label,
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: palette.background,
          borderRadius: BorderRadius.circular(AccessibilityTokens.badgeRadius),
          border: Border.all(
            color: palette.border,
            width: highContrast ? 1.8 : 1.0,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: palette.foreground),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: palette.foreground,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
