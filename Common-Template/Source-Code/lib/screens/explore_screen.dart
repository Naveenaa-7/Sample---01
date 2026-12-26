import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../app/accessibility_tokens.dart';
import '../models/place.dart';
import '../state/explore_controller.dart';
import '../state/settings_controller.dart';
import '../widgets/accessible_empty_state.dart';
import '../widgets/place_map_view.dart';
import '../widgets/status_badge.dart';
import 'alerts_screen.dart';
import 'home_dashboard_screen.dart';
import 'place_detail_screen.dart';
import 'preferences_screen.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({
    super.key,
    required this.onGoToTrips,
    required this.onGoToReviews,
  });

  final VoidCallback onGoToTrips;
  final VoidCallback onGoToReviews;

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final TextEditingController _searchController = TextEditingController();
  static final DateFormat _fmt = DateFormat('d MMM yyyy');

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openPlace(Place place) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PlaceDetailScreen(placeId: place.id),
      ),
    );
  }

  void _showFiltersSheet(BuildContext context) {
    final explore = context.read<ExploreController>();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Filter places',
                        style: Theme.of(ctx)
                            .textTheme
                            .titleLarge
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Maximum distance from hub',
                        style: Theme.of(ctx).textTheme.titleSmall,
                      ),
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final d in <double?>[null, 0.5, 1.0, 2.0])
                            ChoiceChip(
                              label: Text(d == null ? 'Any' : '≤ $d km'),
                              selected: explore.maxDistanceKm == d,
                              onSelected: (_) {
                                explore.setMaxDistance(d);
                                setSheetState(() {});
                              },
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Budget',
                        style: Theme.of(ctx).textTheme.titleSmall,
                      ),
                      Wrap(
                        spacing: 8,
                        children: [
                          ChoiceChip(
                            label: const Text('Any'),
                            selected: explore.maxBudgetTier == null,
                            onSelected: (_) {
                              explore.setMaxBudget(null);
                              setSheetState(() {});
                            },
                          ),
                          for (final b in BudgetTier.values)
                            ChoiceChip(
                              label: Text(b.label),
                              selected: explore.maxBudgetTier == b,
                              onSelected: (_) {
                                explore.setMaxBudget(b);
                                setSheetState(() {});
                              },
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Verified records only'),
                        subtitle: const Text(
                          'Hides reported/unknown entries.',
                        ),
                        value: explore.verifiedOnly,
                        onChanged: (val) {
                          explore.setVerifiedOnly(val);
                          setSheetState(() {});
                        },
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () {
                                explore.clearFilters();
                                _searchController.clear();
                                setSheetState(() {});
                              },
                              child: const Text('Clear all'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: FilledButton(
                              onPressed: () => Navigator.of(ctx).pop(),
                              child: const Text('Apply'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final explore = context.watch<ExploreController>();
    final settings = context.watch<SettingsController>();
    final textOnly = settings.display.preferTextOnlyExplore;
    final showMap = explore.showMap && !textOnly;

    return Scaffold(
      appBar: AppBar(
        title: const Text('AccessTrip'),
        actions: [
          IconButton(
            tooltip: 'Access change alerts',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const AlertsScreen()),
            ),
            icon: const Icon(Icons.notifications_outlined),
          ),
          IconButton(
            tooltip: 'Accessibility preferences',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const PreferencesScreen(),
              ),
            ),
            icon: const Icon(Icons.tune),
          ),
        ],
      ),
      body: showMap
          ? PlaceMapView(
              places: explore.filteredPlaces,
              onPlaceSelected: _openPlace,
              offlineMode: settings.display.offlineModeSimulated,
              onSwitchToList: () => explore.setShowMap(false),
            )
          : CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        HomeDashboardCard(
                          onGoToExplore: () {},
                          onGoToTrips: widget.onGoToTrips,
                          onGoToReviews: widget.onGoToReviews,
                        ),
                        const SizedBox(height: 18),
                        Text(
                          'Discover places',
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _searchController,
                          onChanged: explore.setQuery,
                          textInputAction: TextInputAction.search,
                          decoration: InputDecoration(
                            labelText: 'Search hotels, transport, attractions',
                            hintText: 'e.g. station, museum, quiet, hotel',
                            prefixIcon: const Icon(Icons.search),
                            suffixIcon: _searchController.text.isNotEmpty
                                ? IconButton(
                                    tooltip: 'Clear search',
                                    onPressed: () {
                                      _searchController.clear();
                                      explore.setQuery('', immediate: true);
                                    },
                                    icon: const Icon(Icons.clear),
                                  )
                                : null,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            ChoiceChip(
                              label: const Text('All'),
                              selected: explore.selectedCategory == null,
                              onSelected: (_) => explore.setCategory(null),
                            ),
                            for (final cat in PlaceCategory.values)
                              ChoiceChip(
                                label: Text(cat.label),
                                selected: explore.selectedCategory == cat,
                                onSelected: (_) => explore.setCategory(cat),
                              ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () => _showFiltersSheet(context),
                              icon: const Icon(Icons.filter_list),
                              label: Text(
                                explore.currentFilter.hasActiveFilters
                                    ? 'Filters (active)'
                                    : 'Filters',
                              ),
                            ),
                            if (!textOnly)
                              OutlinedButton.icon(
                                onPressed: () => explore.setShowMap(true),
                                icon: const Icon(Icons.map_outlined),
                                label: const Text('Map view'),
                              ),
                            OutlinedButton.icon(
                              onPressed: explore.requestingLocation
                                  ? null
                                  : explore.requestLocationOnce,
                              icon: const Icon(Icons.my_location_outlined),
                              label: Text(
                                explore.requestingLocation
                                    ? 'Checking...'
                                    : 'Use location once',
                              ),
                            ),
                          ],
                        ),
                        if (explore.lastLocationOutcome != null) ...[
                          const SizedBox(height: 8),
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(10),
                              child: Row(
                                children: [
                                  Icon(
                                    explore.lastLocationOutcome!.isSuccess
                                        ? Icons.check_circle_outline
                                        : Icons.info_outline,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      explore.lastLocationOutcome!.message ?? '',
                                      style: Theme.of(context).textTheme.bodySmall,
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Dismiss location notice',
                                    onPressed: explore.clearLocationState,
                                    icon: const Icon(Icons.close, size: 18),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 10),
                        Text(
                          '${explore.filteredPlaces.length} place(s) • Source: Harbourview Demo Catalogue',
                          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                        ),
                        const SizedBox(height: 10),
                      ],
                    ),
                  ),
                ),
                if (explore.loading)
                  const SliverFillRemaining(
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (explore.errorMessage != null)
                  SliverFillRemaining(
                    child: AccessibleEmptyState(
                      icon: Icons.error_outline,
                      title: 'Could not load places',
                      message: explore.errorMessage!,
                      actionLabel: 'Retry',
                      onAction: () =>
                          explore.loadPlaces(settings.profile),
                    ),
                  )
                else if (explore.filteredPlaces.isEmpty)
                  SliverToBoxAdapter(
                    child: AccessibleEmptyState(
                      icon: Icons.search_off,
                      title: 'No matching places',
                      message:
                          'Try clearing search or relaxing distance/budget/verified filters.',
                      actionLabel: 'Clear filters',
                      onAction: () {
                        _searchController.clear();
                        explore.clearFilters();
                      },
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    sliver: SliverList.separated(
                      itemCount: explore.filteredPlaces.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final place = explore.filteredPlaces[index];
                        final match = explore.matchFor(place.id);
                        return _PlaceCard(
                          place: place,
                          matchScore: match?.scorePercent,
                          matchLabel: match?.overallLabel,
                          dateFmt: _fmt,
                          onTap: () => _openPlace(place),
                        );
                      },
                    ),
                  ),
              ],
            ),
    );
  }
}

class _PlaceCard extends StatelessWidget {
  const _PlaceCard({
    required this.place,
    required this.matchScore,
    required this.matchLabel,
    required this.dateFmt,
    required this.onTap,
  });

  final Place place;
  final int? matchScore;
  final String? matchLabel;
  final DateFormat dateFmt;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final icon = switch (place.category) {
      PlaceCategory.hotel => Icons.hotel_outlined,
      PlaceCategory.transport => Icons.train_outlined,
      PlaceCategory.attraction => Icons.museum_outlined,
    };

    return Semantics(
      button: true,
      label:
          '${place.name}, ${place.category.label}, ${place.verificationLabel.label}, ${matchScore != null ? "match $matchScore percent" : ""}',
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(AccessibilityTokens.cardRadius),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(icon, color: scheme.primary, size: 28),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            place.name,
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            '${place.category.label} • ${place.distanceKm.toStringAsFixed(1)} km • ${place.estimatedCostLabel}',
                            style: textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (matchScore != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.primaryContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '$matchScore%',
                          style: textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: scheme.onPrimaryContainer,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    StatusBadge.fromVerification(place.verificationLabel),
                    if (place.isDemo) StatusBadge.demoTag(),
                    if (place.hasConflictingEvidence) StatusBadge.conflict(),
                    if (place.isOutdated) StatusBadge.outdated(),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  place.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall,
                ),
                if (matchLabel != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Match: $matchLabel',
                    style: textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: 6),
                Text(
                  'Source: ${place.sourceName} • Updated ${dateFmt.format(place.lastUpdatedAt)}',
                  style: textTheme.labelSmall?.copyWith(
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
