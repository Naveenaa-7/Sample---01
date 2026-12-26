import 'package:flutter/material.dart';

import '../app/accessibility_tokens.dart';
import 'status_badge.dart';

/// Honest, clear banner reminding travellers when demonstration/offline data is shown.
class DemoDataBanner extends StatelessWidget {
  const DemoDataBanner({
    super.key,
    this.message =
        'Harbourview District demonstration dataset (fictional records). Planning aid only — confirm critical access details before travelling.',
    this.offline = false,
  });

  final String message;
  final bool offline;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      container: true,
      label: offline ? 'Offline mode notice: $message' : 'Demonstration data notice: $message',
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: offline
              ? scheme.tertiaryContainer
              : scheme.secondaryContainer.withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(AccessibilityTokens.cardRadius),
          border: Border.all(
            color: offline ? scheme.tertiary : scheme.secondary,
            width: 1.2,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                StatusBadge.demoTag(),
                if (offline)
                  const StatusBadge(
                    label: 'Offline mode',
                    icon: Icons.cloud_off_outlined,
                    tone: BadgeTone.warning,
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurface,
                    height: 1.35,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
