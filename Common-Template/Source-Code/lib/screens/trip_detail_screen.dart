import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../app/accessibility_tokens.dart';
import '../models/place.dart';
import '../models/trip.dart';
import '../services/export_service.dart';
import '../state/explore_controller.dart';
import '../state/settings_controller.dart';
import '../state/trip_controller.dart';
import '../widgets/status_badge.dart';
import 'place_detail_screen.dart';
import 'route_planner_screen.dart';

class TripDetailScreen extends StatefulWidget {
  const TripDetailScreen({super.key, required this.tripId});

  final String tripId;

  @override
  State<TripDetailScreen> createState() => _TripDetailScreenState();
}

class _TripDetailScreenState extends State<TripDetailScreen> {
  static final DateFormat _fmt = DateFormat('d MMM yyyy');

  Future<void> _addStopDialog(BuildContext context, Trip trip) async {
    final explore = context.read<ExploreController>();
    final settings = context.read<SettingsController>();
    final tripCtrl = context.read<TripController>();

    final chosen = await showDialog<Place>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Add a stop'),
        children: [
          for (final place in explore.allPlaces)
            SimpleDialogOption(
              onPressed: () => Navigator.of(ctx).pop(place),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text('${place.name} (${place.category.label})'),
              ),
            ),
        ],
      ),
    );
    if (chosen == null || !mounted) return;
    await tripCtrl.addPlaceToTrip(
      tripId: trip.id,
      place: chosen,
      profile: settings.profile,
      placesById: explore.placesById,
    );
  }

  Future<void> _editStopDialog(
    BuildContext context,
    Trip trip,
    TripStop stop,
    Place? place,
  ) async {
    final timeCtrl = TextEditingController(text: stop.timeLabel);
    final notesCtrl = TextEditingController(text: stop.notes);
    var buffer = stop.bufferMinutes;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Edit stop: ${place?.name ?? stop.placeId}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: timeCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Time label',
                    hintText: 'e.g. 10:30',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: notesCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Notes'),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Expanded(child: Text('Travel buffer (min)')),
                    Text(
                      '$buffer min',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
                Slider(
                  value: buffer.toDouble().clamp(0, 60),
                  min: 0,
                  max: 60,
                  divisions: 12,
                  onChanged: (v) => setDialogState(() => buffer = v.round()),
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
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (saved == true && mounted) {
      await this.context.read<TripController>().updateStopDetails(
            trip.id,
            stop.copyWith(
              timeLabel: timeCtrl.text.trim(),
              notes: notesCtrl.text.trim(),
              bufferMinutes: buffer,
            ),
          );
    }

    timeCtrl.dispose();
    notesCtrl.dispose();
  }

  Future<void> _showShareDialog(BuildContext context, Trip trip) async {
    final explore = context.read<ExploreController>();
    final profile = context.read<SettingsController>().profile;
    var includePreferences = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final text = ExportService.formatItineraryText(
            trip: trip,
            placesById: explore.placesById,
            profile: profile,
            includePreferences: includePreferences,
          );
          return AlertDialog(
            title: const Text('Share / Print Itinerary'),
            content: SizedBox(
              width: double.maxFinite,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Include personal accessibility profile'),
                      subtitle: const Text(
                        'Off by default for privacy. Keep off unless you intentionally want to share your preferences.',
                      ),
                      value: includePreferences,
                      onChanged: (v) =>
                          setDialogState(() => includePreferences = v),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: Theme.of(ctx).colorScheme.outlineVariant,
                        ),
                      ),
                      child: SelectableText(
                        text,
                        style: Theme.of(ctx).textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: text));
                  Navigator.of(ctx).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Itinerary copied to clipboard.'),
                    ),
                  );
                },
                child: const Text('Copy text'),
              ),
              FilledButton.icon(
                onPressed: () async {
                  Navigator.of(ctx).pop();
                  await SharePlus.instance.share(
                    ShareParams(text: text, subject: trip.title),
                  );
                },
                icon: const Icon(Icons.share_outlined),
                label: const Text('Share'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tripCtrl = context.watch<TripController>();
    final explore = context.watch<ExploreController>();
    final settings = context.watch<SettingsController>();
    final trip = tripCtrl.getTripById(widget.tripId);

    if (trip == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Trip')),
        body: const Center(child: Text('Trip not found.')),
      );
    }

    final placesById = explore.placesById;
    final missingWarnings = <String>[];
    for (final stop in trip.stops) {
      final place = placesById[stop.placeId];
      if (place == null) {
        missingWarnings.add('Missing place data for stop ${stop.orderIndex + 1}.');
        continue;
      }
      final match = explore.matchFor(place.id);
      if (match != null &&
          (match.hasUnknownMustHave ||
              match.hasUnmetMustHave ||
              match.conflictItems.isNotEmpty)) {
        missingWarnings.add('${place.name}: ${match.overallLabel}');
      }
      if (place.isOutdated) {
        missingWarnings.add('${place.name}: Evidence older than 90 days.');
      }
    }

    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(trip.title),
        actions: [
          IconButton(
            tooltip: 'Share or print itinerary',
            onPressed: () => _showShareDialog(context, trip),
            icon: const Icon(Icons.share_outlined),
          ),
          IconButton(
            tooltip: 'Delete trip',
            onPressed: () async {
              await tripCtrl.deleteTrip(trip.id);
              if (context.mounted) Navigator.of(context).pop();
            },
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addStopDialog(context, trip),
        icon: const Icon(Icons.add_location_alt_outlined),
        label: const Text('Add stop'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${trip.destination} • ${_fmt.format(trip.startDate)} – ${_fmt.format(trip.endDate)}',
                    style: textTheme.bodyMedium
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Travel: ~${trip.totalTravelMinutes} min + Buffers: ${trip.totalBufferMinutes} min = ${trip.totalEstimatedMinutes} min total',
                    style: textTheme.bodySmall,
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      StatusBadge(
                        label:
                            'Offline cache: ${_fmt.format(trip.savedOfflineAt)}',
                        icon: Icons.offline_pin_outlined,
                        tone: trip.isOfflineCacheStale
                            ? BadgeTone.warning
                            : BadgeTone.verified,
                      ),
                      if (trip.isDemo) StatusBadge.demoTag(),
                    ],
                  ),
                  if (trip.notes.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(trip.notes, style: textTheme.bodySmall),
                  ],
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => tripCtrl.refreshOfflineSnapshot(trip.id),
                        icon: const Icon(Icons.sync),
                        label: const Text('Refresh offline cache'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => _showShareDialog(context, trip),
                        icon: const Icon(Icons.print_outlined),
                        label: const Text('Print / Share'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (missingWarnings.isNotEmpty) ...[
            const SizedBox(height: 12),
            Card(
              color: scheme.errorContainer.withValues(alpha: 0.75),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          color: scheme.onErrorContainer,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Pre-departure access check (${missingWarnings.length})',
                            style: textTheme.titleSmall?.copyWith(
                              color: scheme.onErrorContainer,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    for (final w in missingWarnings)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Text(
                          '• $w',
                          style: textTheme.bodySmall?.copyWith(
                            color: scheme.onErrorContainer,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          Text(
            'Ordered stops (use arrows or drag to reorder)',
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          if (trip.stops.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('No stops yet. Tap "Add stop" to build your day.'),
              ),
            )
          else
            ReorderableListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: trip.stops.length,
              onReorderItem: (oldIdx, newIdx) => tripCtrl.reorderStops(
                trip.id,
                oldIdx,
                newIdx,
                settings.profile,
                placesById,
              ),
              itemBuilder: (context, index) {
                final stop = trip.stops[index];
                final place = placesById[stop.placeId];
                final prevPlace =
                    index > 0 ? placesById[trip.stops[index - 1].placeId] : null;
                return Padding(
                  key: ValueKey(stop.id),
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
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
                                child: Text('${index + 1}'),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      place?.name ?? stop.placeId,
                                      style: textTheme.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Text(
                                      '${place?.category.label ?? "Stop"}${stop.timeLabel.isNotEmpty ? " • ${stop.timeLabel}" : ""} • ${_fmt.format(stop.plannedDate)}',
                                      style: textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              // Accessible explicit reorder controls for screen readers
                              if (index > 0)
                                IconButton(
                                  tooltip: 'Move stop up',
                                  onPressed: () => tripCtrl.reorderStops(
                                    trip.id,
                                    index,
                                    index - 1,
                                    settings.profile,
                                    placesById,
                                  ),
                                  icon: const Icon(Icons.arrow_upward),
                                ),
                              if (index < trip.stops.length - 1)
                                IconButton(
                                  tooltip: 'Move stop down',
                                  onPressed: () => tripCtrl.reorderStops(
                                    trip.id,
                                    index,
                                    index + 1,
                                    settings.profile,
                                    placesById,
                                  ),
                                  icon: const Icon(Icons.arrow_downward),
                                ),
                            ],
                          ),
                          if (index > 0) ...[
                            const SizedBox(height: 6),
                            Text(
                              'From previous: ~${stop.travelMinutesFromPrev} min travel + ${stop.bufferMinutes} min buffer',
                              style: textTheme.labelMedium?.copyWith(
                                color: scheme.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                          if (stop.cachedDirections != null &&
                              stop.cachedDirections!.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              stop.cachedDirections!,
                              style: textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                          if (stop.notes.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text('Note: ${stop.notes}', style: textTheme.bodySmall),
                          ],
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              if (place != null)
                                OutlinedButton(
                                  onPressed: () => Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) =>
                                          PlaceDetailScreen(placeId: place.id),
                                    ),
                                  ),
                                  child: const Text('Details'),
                                ),
                              if (prevPlace != null && place != null)
                                OutlinedButton.icon(
                                  onPressed: () => Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => RoutePlannerScreen(
                                        initialFromNodeId:
                                            prevPlace.routeNodeId,
                                        initialToNodeId: place.routeNodeId,
                                      ),
                                    ),
                                  ),
                                  icon: const Icon(Icons.alt_route, size: 18),
                                  label: const Text('Route'),
                                ),
                              OutlinedButton(
                                onPressed: () =>
                                    _editStopDialog(context, trip, stop, place),
                                child: const Text('Edit'),
                              ),
                              TextButton.icon(
                                onPressed: () => tripCtrl.removeStop(
                                  trip.id,
                                  stop.id,
                                  settings.profile,
                                  placesById,
                                ),
                                icon: const Icon(Icons.close, size: 18),
                                label: const Text('Remove'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
