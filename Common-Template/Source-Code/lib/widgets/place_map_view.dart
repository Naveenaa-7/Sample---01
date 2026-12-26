import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../app/accessibility_tokens.dart';
import '../models/place.dart';

/// Optional OpenStreetMap view using flutter_map (free, no API key).
/// Gracefully handles offline mode by showing an honest notice and always
/// keeping the accessible text list view one tap away.
class PlaceMapView extends StatelessWidget {
  const PlaceMapView({
    super.key,
    required this.places,
    required this.onPlaceSelected,
    required this.offlineMode,
    required this.onSwitchToList,
  });

  final List<Place> places;
  final ValueChanged<Place> onPlaceSelected;
  final bool offlineMode;
  final VoidCallback onSwitchToList;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final center = places.isEmpty
        ? const LatLng(51.5040, -0.1145)
        : LatLng(places.first.latitude, places.first.longitude);

    if (offlineMode) {
      return Card(
        margin: const EdgeInsets.all(AccessibilityTokens.pagePadding),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_off_outlined, size: 44, color: scheme.primary),
              const SizedBox(height: 12),
              Text(
                'Map tiles unavailable offline',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 6),
              const Text(
                'All places, accessibility evidence, and saved text directions remain available in List view.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: onSwitchToList,
                icon: const Icon(Icons.list_alt),
                label: const Text('Switch to accessible list'),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        Expanded(
          child: Semantics(
            label:
                'Interactive OpenStreetMap showing ${places.length} places. Switch to List view for full screen-reader navigation.',
            child: FlutterMap(
              options: MapOptions(
                initialCenter: center,
                initialZoom: 15.0,
                maxZoom: 18.0,
                minZoom: 12.0,
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.example.accesstrip',
                  errorTileCallback: (tile, error, stackTrace) {
                    // Fail silently per tile; offline notice below explains fallback.
                  },
                ),
                MarkerLayer(
                  markers: places.map((place) {
                    final icon = switch (place.category) {
                      PlaceCategory.hotel => Icons.hotel,
                      PlaceCategory.transport => Icons.train,
                      PlaceCategory.attraction => Icons.museum,
                    };
                    return Marker(
                      point: LatLng(place.latitude, place.longitude),
                      width: 48,
                      height: 48,
                      child: Semantics(
                        button: true,
                        label:
                            '${place.name}, ${place.category.label}, ${place.verificationLabel.label}',
                        child: IconButton.filled(
                          tooltip: place.name,
                          onPressed: () => onPlaceSelected(place),
                          icon: Icon(icon, size: 22),
                          style: IconButton.styleFrom(
                            backgroundColor: scheme.primary,
                            foregroundColor: scheme.onPrimary,
                            side: const BorderSide(color: Colors.white, width: 2),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          color: scheme.surfaceContainerHighest,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Map: © OpenStreetMap contributors • Positions are demonstration coordinates.',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
              TextButton.icon(
                onPressed: onSwitchToList,
                icon: const Icon(Icons.list),
                label: const Text('List view'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
