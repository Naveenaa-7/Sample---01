import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app/accessibility_tokens.dart';
import '../models/accessibility_profile.dart';
import '../state/alert_controller.dart';
import '../state/explore_controller.dart';
import '../state/settings_controller.dart';
import '../state/trip_controller.dart';
import '../widgets/demo_banner.dart';
import '../widgets/status_badge.dart';
import 'alerts_screen.dart';
import 'preferences_screen.dart';
import 'route_planner_screen.dart';

/// Accessible home dashboard summarising preferences, alerts, trips, and quick actions.
class HomeDashboardCard extends StatelessWidget {
  const HomeDashboardCard({
    super.key,
    required this.onGoToExplore,
    required this.onGoToTrips,
    required this.onGoToReviews,
  });

  final VoidCallback onGoToExplore;
  final VoidCallback onGoToTrips;
  final VoidCallback onGoToReviews;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();
    final explore = context.watch<ExploreController>();
    final trips = context.watch<TripController>();
    final alerts = context.watch<AlertController>();
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final profile = settings.profile;

    final mustHaves = <String>[
      if (profile.stepFreeAccess == RequirementPriority.mustHave) 'Step-free',
      if (profile.accessibleToilet == RequirementPriority.mustHave) 'Toilet',
      if (profile.liftRequired == RequirementPriority.mustHave) 'Lift',
      if (profile.accessibleRoom == RequirementPriority.mustHave) 'Room',
      if (profile.quietSpaces == RequirementPriority.mustHave) 'Quiet space',
      if (profile.hearingAssistance == RequirementPriority.mustHave) 'Hearing',
      if (profile.visualAssistance == RequirementPriority.mustHave) 'Visual',
      if (profile.frequentSeating == RequirementPriority.mustHave) 'Seating',
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DemoDataBanner(offline: settings.display.offlineModeSimulated),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.accessibility_new, color: scheme.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Your private access profile',
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const PreferencesScreen(),
                        ),
                      ),
                      child: const Text('Edit'),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (profile.mobilityAid != MobilityAidType.none)
                      StatusBadge(
                        label: profile.mobilityAid.label,
                        icon: Icons.accessible,
                        tone: BadgeTone.reported,
                      ),
                    StatusBadge(
                      label: 'Door ≥${profile.minDoorWidthCm} cm',
                      icon: Icons.door_front_door_outlined,
                      tone: BadgeTone.neutral,
                    ),
                    StatusBadge(
                      label: 'Max slope ${profile.maxGradientPercent.toStringAsFixed(1)}%',
                      icon: Icons.trending_up,
                      tone: BadgeTone.neutral,
                    ),
                    for (final m in mustHaves)
                      StatusBadge(
                        label: 'Must: $m',
                        icon: Icons.priority_high,
                        tone: BadgeTone.verified,
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'No diagnosis required. Preferences stay on this device.',
                  style: textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _QuickActionTile(
              icon: Icons.alt_route,
              label: 'Plan step-free route',
              subtitle: 'Check barriers & text steps',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const RoutePlannerScreen(),
                ),
              ),
            ),
            _QuickActionTile(
              icon: Icons.notifications_outlined,
              label: 'Access alerts (${alerts.unreadCount} new)',
              subtitle: 'Outages & reminders',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const AlertsScreen(),
                ),
              ),
            ),
            _QuickActionTile(
              icon: Icons.luggage_outlined,
              label: 'Saved trips (${trips.trips.length})',
              subtitle: 'Offline itineraries',
              onTap: onGoToTrips,
            ),
            _QuickActionTile(
              icon: Icons.rate_review_outlined,
              label: 'Places (${explore.allPlaces.length})',
              subtitle: 'Share firsthand reports',
              onTap: onGoToReviews,
            ),
          ],
        ),
      ],
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final width = (MediaQuery.sizeOf(context).width - 42) / 2;
    return SizedBox(
      width: width.clamp(140, 320),
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(AccessibilityTokens.cardRadius),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: scheme.primary, size: 24),
                const SizedBox(height: 8),
                Text(
                  label,
                  style: Theme.of(context)
                      .textTheme
                      .labelLarge
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
