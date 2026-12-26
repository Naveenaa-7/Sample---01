import '../models/route_models.dart';

/// Step-free graph routing engine (Dijkstra shortest path over modelled segments).
/// - Excludes stairs, non-step-free kerbs, steep gradients, out-of-service lifts,
///   and mobility-unfriendly surfaces when [stepFreeOnly] is true.
/// - Flags unverified and outdated segments rather than assuming accessibility.
/// - Returns an honest warning and fallback alternative when no confirmed route exists.
class RoutingService {
  const RoutingService();

  RoutingOutcome planRoute({
    required String fromNodeId,
    required String toNodeId,
    required List<RouteNode> nodes,
    required List<RouteSegment> segments,
    required bool stepFreeOnly,
    required double maxGradientPercent,
    required bool includeUnverified,
    String providerLabel = 'Harbourview Local Graph (Demo)',
  }) {
    final nodeMap = {for (final n in nodes) n.id: n};

    if (!nodeMap.containsKey(fromNodeId) || !nodeMap.containsKey(toNodeId)) {
      return RoutingOutcome(
        primaryRoute: null,
        alternatives: const [],
        noConfirmedRouteMessage:
            'Start or destination node is missing from the local route graph.',
        providerLabel: providerLabel,
        isDemo: true,
      );
    }

    if (fromNodeId == toNodeId) {
      final node = nodeMap[fromNodeId]!;
      return RoutingOutcome(
        primaryRoute: RoutePlan(
          id: 'route_same_${DateTime.now().microsecondsSinceEpoch}',
          label: 'Already at destination',
          fromNodeId: fromNodeId,
          toNodeId: toNodeId,
          segments: const [],
          nodes: [node],
          totalDistanceMeters: 0,
          totalDurationMinutes: 0,
          isStepFreeConfirmed: true,
          warnings: const [],
          excludedBarrierSummary: const [],
          providerLabel: providerLabel,
          computedAt: DateTime.now(),
        ),
        alternatives: const [],
        noConfirmedRouteMessage: null,
        providerLabel: providerLabel,
        isDemo: true,
      );
    }

    // Track barriers excluded across the graph for transparent reporting.
    final excludedBarriers = <String>{};
    for (final seg in segments) {
      final b = seg.barriers(maxGradientPercent: maxGradientPercent);
      if (b.isNotEmpty) {
        excludedBarriers.add('${seg.name}: ${b.join(", ")}');
      }
    }

    // 1. Strict confirmed step-free search (no barriers, no unverified segments).
    final confirmedPlan = _findShortestPath(
      fromNodeId: fromNodeId,
      toNodeId: toNodeId,
      nodeMap: nodeMap,
      segments: segments,
      allowBarriers: false,
      allowUnverified: false,
      maxGradientPercent: maxGradientPercent,
      label: 'Confirmed step-free route',
      excludedBarriers: excludedBarriers.toList(),
      providerLabel: providerLabel,
    );

    // 2. Step-free search allowing unverified segments (flagged clearly).
    final withUnverifiedPlan = _findShortestPath(
      fromNodeId: fromNodeId,
      toNodeId: toNodeId,
      nodeMap: nodeMap,
      segments: segments,
      allowBarriers: false,
      allowUnverified: true,
      maxGradientPercent: maxGradientPercent,
      label: 'Route with unverified segments',
      excludedBarriers: excludedBarriers.toList(),
      providerLabel: providerLabel,
    );

    // 3. Unrestricted route (for comparison / alternative only).
    final unrestrictedPlan = _findShortestPath(
      fromNodeId: fromNodeId,
      toNodeId: toNodeId,
      nodeMap: nodeMap,
      segments: segments,
      allowBarriers: true,
      allowUnverified: true,
      maxGradientPercent: maxGradientPercent,
      label: 'Shortest route (may contain barriers)',
      excludedBarriers: const [],
      providerLabel: providerLabel,
    );

    final alternatives = <RoutePlan>[];

    if (stepFreeOnly) {
      if (confirmedPlan != null) {
        if (unrestrictedPlan != null &&
            unrestrictedPlan.totalDistanceMeters <
                confirmedPlan.totalDistanceMeters) {
          alternatives.add(RoutePlan(
            id: unrestrictedPlan.id,
            label: 'Comparison: direct route (excluded barriers)',
            fromNodeId: unrestrictedPlan.fromNodeId,
            toNodeId: unrestrictedPlan.toNodeId,
            segments: unrestrictedPlan.segments,
            nodes: unrestrictedPlan.nodes,
            totalDistanceMeters: unrestrictedPlan.totalDistanceMeters,
            totalDurationMinutes: unrestrictedPlan.totalDurationMinutes,
            isStepFreeConfirmed: false,
            warnings: [
              ...unrestrictedPlan.warnings,
              'Contains barriers excluded from your step-free search.',
            ],
            excludedBarrierSummary: const [],
            providerLabel: providerLabel,
            computedAt: DateTime.now(),
          ));
        }
        return RoutingOutcome(
          primaryRoute: confirmedPlan,
          alternatives: alternatives,
          noConfirmedRouteMessage: null,
          providerLabel: providerLabel,
          isDemo: true,
        );
      }

      if (includeUnverified && withUnverifiedPlan != null) {
        return RoutingOutcome(
          primaryRoute: withUnverifiedPlan,
          alternatives: [
            if (unrestrictedPlan != null &&
                !_sameSegments(withUnverifiedPlan, unrestrictedPlan))
              unrestrictedPlan,
          ],
          noConfirmedRouteMessage:
              'No fully verified step-free route found. Showing a route with unverified segments — do not assume accessibility.',
          providerLabel: providerLabel,
          isDemo: true,
        );
      }

      // Honest failure: no confirmed step-free route exists.
      if (withUnverifiedPlan != null) {
        alternatives.add(withUnverifiedPlan);
      }
      if (unrestrictedPlan != null &&
          (withUnverifiedPlan == null ||
              !_sameSegments(withUnverifiedPlan, unrestrictedPlan))) {
        alternatives.add(unrestrictedPlan);
      }

      return RoutingOutcome(
        primaryRoute: null,
        alternatives: alternatives,
        noConfirmedRouteMessage:
            'No confirmed step-free route is available between these points with your current settings (max gradient ${maxGradientPercent.toStringAsFixed(1)}%). Review warnings below or contact the operator/venue for accessible transport.',
        providerLabel: providerLabel,
        isDemo: true,
      );
    }

    // Standard (non-strict) routing prefers unrestricted shortest path.
    final primary = unrestrictedPlan ?? withUnverifiedPlan ?? confirmedPlan;
    if (confirmedPlan != null &&
        primary != null &&
        !_sameSegments(confirmedPlan, primary)) {
      alternatives.add(confirmedPlan);
    }
    return RoutingOutcome(
      primaryRoute: primary,
      alternatives: alternatives,
      noConfirmedRouteMessage: primary == null
          ? 'No connected path exists between these locations in the local demo graph.'
          : null,
      providerLabel: providerLabel,
      isDemo: true,
    );
  }

  bool _sameSegments(RoutePlan a, RoutePlan b) {
    if (a.segments.length != b.segments.length) return false;
    for (var i = 0; i < a.segments.length; i++) {
      if (a.segments[i].id != b.segments[i].id) return false;
    }
    return true;
  }

  RoutePlan? _findShortestPath({
    required String fromNodeId,
    required String toNodeId,
    required Map<String, RouteNode> nodeMap,
    required List<RouteSegment> segments,
    required bool allowBarriers,
    required bool allowUnverified,
    required double maxGradientPercent,
    required String label,
    required List<String> excludedBarriers,
    required String providerLabel,
  }) {
    // Build undirected adjacency list (reversing instructions when traversed backwards).
    final adj = <String, List<_DirectedEdge>>{};
    for (final seg in segments) {
      final barriers = seg.barriers(maxGradientPercent: maxGradientPercent);
      if (!allowBarriers && barriers.isNotEmpty) continue;
      if (!allowUnverified &&
          seg.verification == SegmentVerification.unverified) {
        continue;
      }
      adj.putIfAbsent(seg.fromNodeId, () => []).add(
            _DirectedEdge(toNodeId: seg.toNodeId, segment: seg),
          );
      adj.putIfAbsent(seg.toNodeId, () => []).add(
            _DirectedEdge(
              toNodeId: seg.fromNodeId,
              segment: _reverseSegment(seg, nodeMap),
            ),
          );
    }

    final dist = <String, int>{fromNodeId: 0};
    final prevNode = <String, String>{};
    final prevEdge = <String, RouteSegment>{};
    final unvisited = <String>{...nodeMap.keys};

    while (unvisited.isNotEmpty) {
      String? current;
      var best = 1 << 30;
      for (final n in unvisited) {
        final d = dist[n] ?? (1 << 30);
        if (d < best) {
          best = d;
          current = n;
        }
      }
      if (current == null || best == (1 << 30)) break;
      if (current == toNodeId) break;
      unvisited.remove(current);

      for (final edge in adj[current] ?? const <_DirectedEdge>[]) {
        if (!unvisited.contains(edge.toNodeId)) continue;
        final alt = best + edge.segment.distanceMeters;
        if (alt < (dist[edge.toNodeId] ?? (1 << 30))) {
          dist[edge.toNodeId] = alt;
          prevNode[edge.toNodeId] = current;
          prevEdge[edge.toNodeId] = edge.segment;
        }
      }
    }

    if (!dist.containsKey(toNodeId)) return null;

    final pathSegs = <RouteSegment>[];
    final pathNodes = <RouteNode>[];
    var cursor = toNodeId;
    pathNodes.add(nodeMap[cursor]!);
    while (cursor != fromNodeId) {
      final seg = prevEdge[cursor]!;
      pathSegs.add(seg);
      cursor = prevNode[cursor]!;
      pathNodes.add(nodeMap[cursor]!);
    }

    final orderedSegs = pathSegs.reversed.toList();
    final orderedNodes = pathNodes.reversed.toList();

    final warnings = <String>[];
    var confirmed = true;
    var totalDist = 0;
    var totalDur = 0;

    for (final s in orderedSegs) {
      totalDist += s.distanceMeters;
      totalDur += s.durationMinutes;
      final b = s.barriers(maxGradientPercent: maxGradientPercent);
      if (b.isNotEmpty) {
        confirmed = false;
        warnings.add('${s.name}: ${b.join(", ")}');
      }
      if (s.verification == SegmentVerification.unverified) {
        confirmed = false;
        warnings.add('${s.name}: Unverified segment — confirm on arrival.');
      } else if (s.verification == SegmentVerification.communityReported) {
        warnings.add(
          '${s.name}: Community-reported only (not officially audited).',
        );
      }
      if (s.isOutdated) {
        warnings.add('${s.name}: Verification data is older than 90 days.');
      }
      if (s.warningNote != null && s.warningNote!.isNotEmpty) {
        warnings.add('${s.name}: ${s.warningNote}');
      }
    }

    return RoutePlan(
      id: 'route_${fromNodeId}_${toNodeId}_${DateTime.now().microsecondsSinceEpoch}',
      label: label,
      fromNodeId: fromNodeId,
      toNodeId: toNodeId,
      segments: orderedSegs,
      nodes: orderedNodes,
      totalDistanceMeters: totalDist,
      totalDurationMinutes: totalDur,
      isStepFreeConfirmed: confirmed,
      warnings: warnings.toSet().toList(),
      excludedBarrierSummary: excludedBarriers,
      providerLabel: providerLabel,
      computedAt: DateTime.now(),
    );
  }

  RouteSegment _reverseSegment(
    RouteSegment seg,
    Map<String, RouteNode> nodeMap,
  ) {
    final destName = nodeMap[seg.fromNodeId]?.name ?? seg.fromNodeId;
    return RouteSegment(
      id: '${seg.id}_rev',
      fromNodeId: seg.toNodeId,
      toNodeId: seg.fromNodeId,
      name: seg.name,
      instruction: 'Follow ${seg.name} toward $destName. (${seg.surface.label}, ${seg.gradientPercent.toStringAsFixed(1)}% gradient)',
      distanceMeters: seg.distanceMeters,
      durationMinutes: seg.durationMinutes,
      hasStairs: seg.hasStairs,
      stairCount: seg.stairCount,
      hasStepFreeKerb: seg.hasStepFreeKerb,
      gradientPercent: seg.gradientPercent,
      surface: seg.surface,
      hasLift: seg.hasLift,
      liftOperational: seg.liftOperational,
      hasAccessibleCrossing: seg.hasAccessibleCrossing,
      verification: seg.verification,
      sourceName: seg.sourceName,
      verifiedAt: seg.verifiedAt,
      isDemo: seg.isDemo,
      warningNote: seg.warningNote,
    );
  }
}

class _DirectedEdge {
  const _DirectedEdge({required this.toNodeId, required this.segment});
  final String toNodeId;
  final RouteSegment segment;
}
