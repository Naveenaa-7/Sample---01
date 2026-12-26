import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../app/accessibility_tokens.dart';
import '../data/database_helper.dart';
import '../repositories/preferences_repository.dart';
import '../services/export_service.dart';
import '../state/alert_controller.dart';
import '../state/explore_controller.dart';
import '../state/review_controller.dart';
import '../state/settings_controller.dart';
import '../state/trip_controller.dart';
import 'alerts_screen.dart';
import 'preferences_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _exportData(BuildContext context) async {
    final settings = context.read<SettingsController>();
    final trips = context.read<TripController>().trips;
    final userReviews = context.read<ReviewController>().userSubmittedReviews;
    final alerts = context.read<AlertController>().alerts;

    final jsonText = ExportService.exportLocalDataJson(
      profile: settings.profile,
      trips: trips,
      userReviews: userReviews,
      alerts: alerts,
    );

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Export local data (JSON)'),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: SelectableText(
              jsonText,
              style: Theme.of(ctx).textTheme.bodySmall,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: jsonText));
              Navigator.of(ctx).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Export JSON copied to clipboard.')),
              );
            },
            child: const Text('Copy'),
          ),
          FilledButton.icon(
            onPressed: () async {
              Navigator.of(ctx).pop();
              await SharePlus.instance.share(
                ShareParams(text: jsonText, subject: 'AccessTrip Data Export'),
              );
            },
            icon: const Icon(Icons.share_outlined),
            label: const Text('Share'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDeleteUserData(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete personal data?'),
        content: const Text(
          'This removes your saved trips, custom reviews, saved routes, and resets your private accessibility profile back to defaults. Demo catalogue records remain.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete data'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;

    final settings = context.read<SettingsController>();
    final explore = context.read<ExploreController>();
    final tripCtrl = context.read<TripController>();
    final reviewCtrl = context.read<ReviewController>();

    await DatabaseHelper.instance.deleteUserData();
    await settings.resetAll();
    await explore.loadPlaces(settings.profile);
    await tripCtrl.loadAll();
    await reviewCtrl.loadReviews();

    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Personal local data deleted.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();
    final display = settings.display;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings & Privacy')),
      body: ListView(
        padding: const EdgeInsets.all(AccessibilityTokens.pagePadding),
        children: [
          Text(
            'Accessibility & Display',
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.accessibility_new),
              title: const Text('Accessibility preferences'),
              subtitle: const Text(
                'Step-free, mobility aid, door width, toilet, sensory & buffer needs',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const PreferencesScreen(),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Theme',
                    style: textTheme.bodyMedium
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: AppThemePreference.values.map((t) {
                      return ChoiceChip(
                        label: Text(t.label),
                        selected: display.themePreference == t,
                        onSelected: (_) => settings.updateDisplay(
                          display.copyWith(themePreference: t),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('High-contrast mode'),
                    subtitle: const Text(
                      'Stronger borders, black/white high-contrast palettes.',
                    ),
                    value: display.highContrast,
                    onChanged: (v) => settings.updateDisplay(
                      display.copyWith(highContrast: v),
                    ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Reduced motion'),
                    subtitle: const Text(
                      'Minimises animated transitions across the app.',
                    ),
                    value: display.reducedMotion,
                    onChanged: (v) => settings.updateDisplay(
                      display.copyWith(reducedMotion: v),
                    ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Lightweight text-only Explore mode'),
                    subtitle: const Text(
                      'Hides map rendering to save battery/bandwidth and simplify screen-reader use.',
                    ),
                    value: display.preferTextOnlyExplore,
                    onChanged: (v) => settings.updateDisplay(
                      display.copyWith(preferTextOnlyExplore: v),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Expanded(child: Text('App text scale')),
                      Text(
                        '${display.textScale.toStringAsFixed(2)}×',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                  Slider(
                    value: display.textScale,
                    min: 1.0,
                    max: 2.0,
                    divisions: 8,
                    label: '${display.textScale.toStringAsFixed(2)}×',
                    onChanged: (v) => settings.updateDisplay(
                      display.copyWith(textScale: v),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Permissions & Offline Simulation',
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Allow on-demand location checks'),
                  subtitle: const Text(
                    'Location is never tracked in the background and no location history is saved.',
                  ),
                  value: display.locationPermissionOptIn,
                  onChanged: (v) => settings.updateDisplay(
                    display.copyWith(locationPermissionOptIn: v),
                  ),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('Trip reminders'),
                  value: display.tripRemindersEnabled,
                  onChanged: (v) => settings.updateDisplay(
                    display.copyWith(tripRemindersEnabled: v),
                  ),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('Simulate offline mode'),
                  subtitle: const Text(
                    'Preview offline banners, text fallback, and cached itineraries.',
                  ),
                  value: display.offlineModeSimulated,
                  onChanged: (v) => settings.updateDisplay(
                    display.copyWith(offlineModeSimulated: v),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.notifications_outlined),
                  title: const Text('View access alerts & reminders'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const AlertsScreen(),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Data Privacy & Transparency',
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '• Accessibility preferences are stored locally only (no diagnosis fields).\n'
                    '• Android cloud backup is disabled (allowBackup="false").\n'
                    '• No API keys, credentials, or paid trackers are included.\n'
                    '• Shared itineraries omit sensitive preferences by default.\n'
                    '• Prototype community reviews stay local with photo EXIF/GPS stripping.',
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => _exportData(context),
                        icon: const Icon(Icons.download_outlined),
                        label: const Text('Export data (JSON)'),
                      ),
                      FilledButton.tonalIcon(
                        onPressed: () => _confirmDeleteUserData(context),
                        icon: const Icon(Icons.delete_forever_outlined),
                        label: const Text('Delete user data'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'About AccessTrip Prototype',
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(14),
              child: Text(
                'Version 1.0.0 (Student Prototype)\n'
                'Data source: Harbourview District Demonstration Dataset (fictional records).\n'
                'Maps: © OpenStreetMap contributors (when online).\n'
                'Important: AccessTrip is a planning aid, not a guarantee of accessibility. Confirm critical details with venues and transport operators before travelling.',
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
