import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../app/accessibility_tokens.dart';
import '../models/access_alert.dart';
import '../state/alert_controller.dart';
import '../state/settings_controller.dart';
import '../widgets/demo_banner.dart';
import '../widgets/status_badge.dart';

class AlertsScreen extends StatelessWidget {
  const AlertsScreen({super.key});

  static final DateFormat _dtFmt = DateFormat('d MMM yyyy, HH:mm');

  Future<void> _addReminderDialog(BuildContext context) async {
    final titleCtrl = TextEditingController();
    final msgCtrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add trip reminder'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(
                labelText: 'Reminder title',
                hintText: 'e.g. Call hotel for roll-in shower confirmation',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: msgCtrl,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Details'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (titleCtrl.text.trim().isEmpty) return;
              Navigator.of(ctx).pop(true);
            },
            child: const Text('Save reminder'),
          ),
        ],
      ),
    );

    if (ok == true && context.mounted) {
      await context.read<AlertController>().addLocalReminder(
            title: titleCtrl.text,
            message: msgCtrl.text.isEmpty
                ? 'Personal trip reminder'
                : msgCtrl.text,
          );
    }

    titleCtrl.dispose();
    msgCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final alertCtrl = context.watch<AlertController>();
    final settings = context.watch<SettingsController>();
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Access Alerts & Reminders'),
        actions: [
          IconButton(
            tooltip: 'Check feed timestamp',
            onPressed: () => alertCtrl.refreshFeed(
              offlineSimulated: settings.display.offlineModeSimulated,
            ),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addReminderDialog(context),
        icon: const Icon(Icons.add_alert_outlined),
        label: const Text('Add reminder'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          DemoDataBanner(
            offline: settings.display.offlineModeSimulated,
            message:
                'No live operator outage API is connected. Alerts below are local reminders and simulated demo advisories. Last checked: ${_dtFmt.format(alertCtrl.lastCheckedAt)}.',
          ),
          if (alertCtrl.statusMessage != null) ...[
            const SizedBox(height: 10),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  alertCtrl.statusMessage!,
                  style: textTheme.bodySmall,
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          for (final alert in alertCtrl.alerts) ...[
            Card(
              child: InkWell(
                borderRadius:
                    BorderRadius.circular(AccessibilityTokens.cardRadius),
                onTap: () => alertCtrl.markRead(alert.id),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          StatusBadge(
                            label: alert.severity.label,
                            icon: switch (alert.severity) {
                              AlertSeverity.critical =>
                                Icons.warning_amber_rounded,
                              AlertSeverity.advisory => Icons.info_outline,
                              AlertSeverity.reminder => Icons.alarm,
                            },
                            tone: switch (alert.severity) {
                              AlertSeverity.critical => BadgeTone.danger,
                              AlertSeverity.advisory => BadgeTone.warning,
                              AlertSeverity.reminder => BadgeTone.reported,
                            },
                          ),
                          if (alert.isDemo) StatusBadge.demoTag(),
                          if (!alert.isLive)
                            const StatusBadge(
                              label: 'Not live feed',
                              icon: Icons.sensors_off_outlined,
                              tone: BadgeTone.unknown,
                            ),
                          if (!alert.isRead)
                            const StatusBadge(
                              label: 'Unread',
                              icon: Icons.mark_email_unread_outlined,
                              tone: BadgeTone.verified,
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        alert.title,
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(alert.message, style: textTheme.bodySmall),
                      const SizedBox(height: 6),
                      Text(
                        '${alert.sourceName} • Reported ${_dtFmt.format(alert.reportedAt)}',
                        style: textTheme.labelSmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}
