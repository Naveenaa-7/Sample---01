import '../../models/access_alert.dart';
import '../../models/place.dart';
import '../../models/route_models.dart';

/// Provider interface for authorised place catalogues (future live integration).
abstract class PlaceCatalogueProvider {
  String get providerName;
  bool get isLive;
  Future<List<Place>> fetchPlaces();
}

/// Provider interface for authorised step-free routing APIs (future live integration).
abstract class RoutingProviderInfo {
  String get providerName;
  bool get isLive;
  bool get requiresApiKey;
}

/// Provider interface for authorised lift-outage / access-change feeds.
abstract class AccessAlertFeedProvider {
  String get providerName;
  bool get isLive;
  Future<List<AccessChangeAlert>> fetchAlerts();
}

/// Honest local demonstration provider indicator.
class DemoProviderConfig implements RoutingProviderInfo {
  const DemoProviderConfig();

  @override
  String get providerName => 'Harbourview Local Graph (Demo)';

  @override
  bool get isLive => false;

  @override
  bool get requiresApiKey => false;
}

/// Placeholder describing an optional unconfigured live feed.
/// Never fakes real-time connectivity.
class UnconfiguredLiveAlertFeed implements AccessAlertFeedProvider {
  const UnconfiguredLiveAlertFeed();

  @override
  String get providerName => 'No authorised live alert feed connected';

  @override
  bool get isLive => false;

  @override
  Future<List<AccessChangeAlert>> fetchAlerts() async {
    throw StateError(
      'No live alert feed credentials are configured. Showing cached/demo records only.',
    );
  }
}

/// Helper verifying that routing requests are transparent about data source.
class ProviderDisclosure {
  static String statusText({required bool isLive, required bool isDemo}) {
    if (isLive) return 'Authorised live data feed connected';
    if (isDemo) return 'Demonstration data (local, offline-ready)';
    return 'Cached local records (live feed not connected)';
  }

  static String routeSourceText(RoutePlan plan) =>
      '${plan.providerLabel}${plan.isDemo ? " — Demonstration route graph" : ""}';
}
