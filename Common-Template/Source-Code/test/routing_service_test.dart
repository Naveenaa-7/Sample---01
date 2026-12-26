import 'package:accesstrip/data/demo_seed_data.dart';
import 'package:accesstrip/services/routing_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const router = RoutingService();
  final nodes = DemoSeedData.routeNodes();
  final segments = DemoSeedData.routeSegments();

  group('Step-free route engine', () {
    test('excludes stairs shortcut in step-free mode', () {
      final outcome = router.planRoute(
        fromNodeId: 'node_central',
        toNodeId: 'node_quay_hotel',
        nodes: nodes,
        segments: segments,
        stepFreeOnly: true,
        maxGradientPercent: 8.0,
        includeUnverified: false,
      );

      expect(outcome.primaryRoute, isNotNull);
      expect(outcome.primaryRoute!.isStepFreeConfirmed, isTrue);
      expect(
        outcome.primaryRoute!.segments.any((s) => s.hasStairs),
        isFalse,
      );
      expect(outcome.primaryRoute!.segments.length, greaterThanOrEqualTo(2));
      expect(outcome.alternatives, isNotEmpty);
    });

    test('returns honest warning when only barrier/outage-lift paths exist', () {
      final outcome = router.planRoute(
        fromNodeId: 'node_central',
        toNodeId: 'node_overlook',
        nodes: nodes,
        segments: segments,
        stepFreeOnly: true,
        maxGradientPercent: 8.0,
        includeUnverified: false,
      );

      expect(outcome.primaryRoute, isNull);
      expect(outcome.noConfirmedRouteMessage, isNotNull);
      expect(
        outcome.noConfirmedRouteMessage,
        contains('No confirmed step-free route'),
      );
    });

    test('strict mode excludes unverified alley to Old Quarter Garden Inn', () {
      final strict = router.planRoute(
        fromNodeId: 'node_central',
        toNodeId: 'node_garden_inn',
        nodes: nodes,
        segments: segments,
        stepFreeOnly: true,
        maxGradientPercent: 8.0,
        includeUnverified: false,
      );
      expect(strict.primaryRoute, isNull);
      expect(strict.noConfirmedRouteMessage, isNotNull);

      final withUnverified = router.planRoute(
        fromNodeId: 'node_central',
        toNodeId: 'node_garden_inn',
        nodes: nodes,
        segments: segments,
        stepFreeOnly: true,
        maxGradientPercent: 8.0,
        includeUnverified: true,
      );
      expect(withUnverified.primaryRoute, isNotNull);
      expect(withUnverified.primaryRoute!.isStepFreeConfirmed, isFalse);
      expect(withUnverified.primaryRoute!.hasUnverifiedSegment, isTrue);
    });
  });
}
