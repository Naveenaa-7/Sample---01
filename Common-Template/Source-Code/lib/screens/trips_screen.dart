import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../app/accessibility_tokens.dart';
import '../state/settings_controller.dart';
import '../state/trip_controller.dart';
import '../widgets/accessible_empty_state.dart';
import '../widgets/demo_banner.dart';
import '../widgets/status_badge.dart';
import 'route_planner_screen.dart';
import 'trip_detail_screen.dart';

class TripsScreen extends StatelessWidget {
  const TripsScreen({super.key});

  static final DateFormat _fmt = DateFormat('d MMM yyyy');

  Future<void> _showCreateTripDialog(BuildContext context) async {
    final titleCtrl = TextEditingController();
    final destCtrl = TextEditingController(text: 'Harbourview District (Demo)');
    final notesCtrl = TextEditingController();
    final defaultBuffer =
        context.read<SettingsController>().profile.travelBufferMinutes;

    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New trip itinerary'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Trip title',
                  hintText: 'e.g. Weekend Harbour Visit',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: destCtrl,
                decoration: const InputDecoration(labelText: 'Destination'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: notesCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Notes (optional)',
                ),
              ),
            ],
          ),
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
            child: const Text('Create'),
          ),
        ],
      ),
    );

    if (created == true && context.mounted) {
      final now = DateTime.now();
      final trip = await context.read<TripController>().createTrip(
            title: titleCtrl.text,
            destination: destCtrl.text,
            startDate: now,
            endDate: now.add(const Duration(days: 1)),
            defaultBufferMinutes: defaultBuffer,
            notes: notesCtrl.text,
          );
      if (!context.mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => TripDetailScreen(tripId: trip.id),
        ),
      );
    }

    titleCtrl.dispose();
    destCtrl.dispose();
    notesCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tripCtrl = context.watch<TripController>();
    final settings = context.watch<SettingsController>();
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Trips & Routes'),
        actions: [
          IconButton(
            tooltip: 'Open step-free route planner',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const RoutePlannerScreen(),
              ),
            ),
            icon: const Icon(Icons.alt_route),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCreateTripDialog(context),
        icon: const Icon(Icons.add),
        label: const Text('New trip'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          DemoDataBanner(
            offline: settings.display.offlineModeSimulated,
            message:
                'Saved itineraries, stop notes, and cached text directions are stored locally for offline use.',
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const RoutePlannerScreen(),
              ),
            ),
            icon: const Icon(Icons.alt_route),
            label: const Text('Plan a step-free route'),
          ),
          const SizedBox(height: 18),
          Text(
            'Saved itineraries (${tripCtrl.trips.length})',
            style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          if (tripCtrl.trips.isEmpty)
            AccessibleEmptyState(
              icon: Icons.luggage_outlined,
              title: 'No saved trips yet',
              message:
                  'Create a trip to add accommodation, transport, and attractions with travel buffers.',
              actionLabel: 'Create first trip',
              onAction: () => _showCreateTripDialog(context),
            )
          else
            for (final trip in tripCtrl.trips) ...[
              Card(
                child: InkWell(
                  borderRadius:
                      BorderRadius.circular(AccessibilityTokens.cardRadius),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => TripDetailScreen(tripId: trip.id),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                trip.title,
                                style: textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const Icon(Icons.chevron_right),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${trip.destination} • ${_fmt.format(trip.startDate)} – ${_fmt.format(trip.endDate)}',
                          style: textTheme.bodySmall,
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            StatusBadge(
                              label: '${trip.stops.length} stops',
                              icon: Icons.place_outlined,
                              tone: BadgeTone.neutral,
                            ),
                            StatusBadge(
                              label:
                                  '~${trip.totalEstimatedMinutes} min incl. buffers',
                              icon: Icons.schedule,
                              tone: BadgeTone.reported,
                            ),
                            StatusBadge(
                              label: trip.isOfflineCacheStale
                                  ? 'Cache stale'
                                  : 'Offline cached',
                              icon: Icons.offline_pin_outlined,
                              tone: trip.isOfflineCacheStale
                                  ? BadgeTone.warning
                                  : BadgeTone.verified,
                            ),
                            if (trip.isDemo) StatusBadge.demoTag(),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
          if (tripCtrl.savedRoutes.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              'Saved step-free routes (${tripCtrl.savedRoutes.length})',
              style:
                  textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            for (final route in tripCtrl.savedRoutes) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (route['label'] as String?) ?? 'Saved route',
                        style: textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        (route['directions_text'] as String?) ?? '',
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ],
        ],
      ),
    );
  }
}
