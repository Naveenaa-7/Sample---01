import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../app/accessibility_tokens.dart';
import '../models/accessibility_evidence.dart';
import '../models/place.dart';
import '../state/explore_controller.dart';
import '../state/review_controller.dart';
import '../state/settings_controller.dart';
import '../state/trip_controller.dart';
import '../widgets/evidence_card.dart';
import '../widgets/match_summary_card.dart';
import '../widgets/status_badge.dart';
import 'reviews_screen.dart';
import 'route_planner_screen.dart';

class PlaceDetailScreen extends StatelessWidget {
  const PlaceDetailScreen({super.key, required this.placeId});

  final String placeId;
  static final DateFormat _fmt = DateFormat('d MMM yyyy');

  Future<void> _addToTrip(BuildContext context, Place place) async {
    final tripCtrl = context.read<TripController>();
    final settings = context.read<SettingsController>();
    final explore = context.read<ExploreController>();

    if (tripCtrl.trips.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Create a trip in the Trips tab first.'),
        ),
      );
      return;
    }

    final selectedTripId = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Add stop to itinerary'),
        children: [
          for (final t in tripCtrl.trips)
            SimpleDialogOption(
              onPressed: () => Navigator.of(ctx).pop(t.id),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text('${t.title} (${t.stops.length} stops)'),
              ),
            ),
        ],
      ),
    );
    if (selectedTripId == null || !context.mounted) return;

    await tripCtrl.addPlaceToTrip(
      tripId: selectedTripId,
      place: place,
      profile: settings.profile,
      placesById: explore.placesById,
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Added "${place.name}" to your itinerary.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final explore = context.watch<ExploreController>();
    final reviews = context.watch<ReviewController>().reviewsForPlace(placeId);
    final place = explore.placesById[placeId];

    if (place == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Place details')),
        body: const Center(child: Text('Place not found in local catalogue.')),
      );
    }

    final match = explore.matchFor(place.id);
    final groups = place.groupedEvidence;
    final recordedFeatures = groups.map((g) => g.feature).toSet();
    final keyFeatures = <AccessibilityFeature>[
      AccessibilityFeature.stepFreeEntrance,
      AccessibilityFeature.ramp,
      AccessibilityFeature.lift,
      AccessibilityFeature.doorWidth,
      AccessibilityFeature.accessibleToilet,
      if (place.category == PlaceCategory.hotel)
        AccessibilityFeature.accessibleRoom,
      if (place.category == PlaceCategory.transport)
        AccessibilityFeature.wheelchairBoarding,
    ];
    final missingKeyFeatures =
        keyFeatures.where((f) => !recordedFeatures.contains(f)).toList();

    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(place.name)),
      body: ListView(
        padding: const EdgeInsets.all(AccessibilityTokens.pagePadding),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              StatusBadge(
                label: place.category.label,
                icon: Icons.place_outlined,
                tone: BadgeTone.neutral,
              ),
              StatusBadge.fromVerification(place.verificationLabel),
              if (place.isDemo) StatusBadge.demoTag(),
              if (place.hasConflictingEvidence) StatusBadge.conflict(),
              if (place.isOutdated) StatusBadge.outdated(),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            place.address,
            style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(
            '${place.estimatedCostLabel} • ${place.distanceKm.toStringAsFixed(1)} km • Updated ${_fmt.format(place.lastUpdatedAt)}',
            style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
          if (place.phone != null) ...[
            const SizedBox(height: 4),
            Text(
              'Contact: ${place.phone}',
              style: textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
            ),
          ],
          const SizedBox(height: 10),
          Text(place.description, style: textTheme.bodyMedium),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton.icon(
                onPressed: () => _addToTrip(context, place),
                icon: const Icon(Icons.add_location_alt_outlined),
                label: const Text('Add to trip'),
              ),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => RoutePlannerScreen(
                      initialToNodeId: place.routeNodeId,
                    ),
                  ),
                ),
                icon: const Icon(Icons.alt_route),
                label: const Text('Step-free route here'),
              ),
            ],
          ),
          if (match != null) ...[
            const SizedBox(height: 16),
            MatchSummaryCard(match: match, expanded: true),
          ],
          if (place.transportDetails != null) ...[
            const SizedBox(height: 16),
            _TransportDetailsCard(details: place.transportDetails!),
          ],
          const SizedBox(height: 18),
          Text(
            'Accessibility Evidence',
            style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            'Operator confirmations and community observations are kept separate. Missing information means unverified — not confirmed absent.',
            style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 10),
          for (final g in groups) ...[
            EvidenceGroupCard(group: g),
            const SizedBox(height: 10),
          ],
          if (missingKeyFeatures.isNotEmpty) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.help_outline, color: scheme.secondary),
                        const SizedBox(width: 8),
                        Text(
                          'Missing / unrecorded details',
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'No evidence has been recorded for these items yet. Do not assume they are absent or available — confirm with the venue:',
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final f in missingKeyFeatures)
                          StatusBadge(
                            label: '${f.label}: Unknown',
                            icon: Icons.help_outline,
                            tone: BadgeTone.unknown,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Community reports (${reviews.length})',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ReviewsScreen(
                      initialPlaceId: place.id,
                    ),
                  ),
                ),
                icon: const Icon(Icons.rate_review_outlined),
                label: const Text('Add / View'),
              ),
            ],
          ),
          if (reviews.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(14),
                child: Text(
                  'No firsthand community reports recorded for this place yet.',
                ),
              ),
            )
          else
            for (final rev in reviews.take(3)) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          StatusBadge(
                            label: rev.feature.label,
                            icon: Icons.accessibility,
                            tone: BadgeTone.neutral,
                          ),
                          StatusBadge.fromEvidenceStatus(rev.observedStatus),
                          if (rev.isFirsthandReport)
                            const StatusBadge(
                              label: 'Firsthand report',
                              icon: Icons.person_outline,
                              tone: BadgeTone.reported,
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(rev.comment, style: textTheme.bodySmall),
                      const SizedBox(height: 4),
                      Text(
                        '${rev.authorDisplayName} • Visited ${_fmt.format(rev.visitDate)}${rev.isDemo ? " • Demo" : ""}',
                        style: textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _TransportDetailsCard extends StatelessWidget {
  const _TransportDetailsCard({required this.details});

  final TransportDetails details;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final feedTone = switch (details.feedStatus) {
      LiveFeedStatus.liveAvailable => BadgeTone.verified,
      LiveFeedStatus.scheduledOnly => BadgeTone.reported,
      LiveFeedStatus.unavailable => BadgeTone.warning,
    };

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
                  'Transport Boarding & Assistance',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                StatusBadge(
                  label: details.feedStatus.label,
                  icon: Icons.sensors_off_outlined,
                  tone: feedTone,
                ),
              ],
            ),
            const SizedBox(height: 10),
            _InfoRow(label: 'Boarding', value: details.boardingType),
            _InfoRow(label: 'Lift status', value: details.liftStatus),
            _InfoRow(label: 'Assistance', value: details.assistanceOptions),
            _InfoRow(label: 'Transfers', value: details.transferNotes),
            _InfoRow(
              label: 'Operator',
              value: '${details.operatorName}\n${details.operatorContact}',
            ),
            if (details.lastCheckedAt != null)
              Text(
                'Schedule last checked: ${DateFormat('d MMM yyyy').format(details.lastCheckedAt!)} (not live telemetry).',
                style: textTheme.labelSmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 92,
            child: Text(
              label,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          Expanded(
            child: Text(value, style: Theme.of(context).textTheme.bodySmall),
          ),
        ],
      ),
    );
  }
}
