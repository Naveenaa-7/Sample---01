enum SurfaceType {
  smoothPaved('Smooth paved'),
  tactilePaved('Tactile paved'),
  cobblestone('Cobblestone'),
  gravel('Loose gravel'),
  indoorTile('Indoor smooth tile');

  const SurfaceType(this.label);
  final String label;

  bool get isMobilityFriendly =>
      this == smoothPaved || this == tactilePaved || this == indoorTile;

  static SurfaceType fromKey(String? key) {
    return SurfaceType.values.firstWhere(
      (e) => e.name == key,
      orElse: () => SurfaceType.smoothPaved,
    );
  }
}

enum SegmentVerification {
  verified('Verified'),
  communityReported('Reported'),
  unverified('Unverified');

  const SegmentVerification(this.label);
  final String label;

  static SegmentVerification fromKey(String? key) {
    return SegmentVerification.values.firstWhere(
      (e) => e.name == key,
      orElse: () => SegmentVerification.unverified,
    );
  }
}

class RouteNode {
  const RouteNode({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
  });

  final String id;
  final String name;
  final double latitude;
  final double longitude;

  Map<String, Object?> toDbMap() => {
        'id': id,
        'name': name,
        'latitude': latitude,
        'longitude': longitude,
      };

  factory RouteNode.fromDbMap(Map<String, Object?> map) {
    return RouteNode(
      id: map['id'] as String,
      name: map['name'] as String,
      latitude: (map['latitude'] as num).toDouble(),
      longitude: (map['longitude'] as num).toDouble(),
    );
  }
}

class RouteSegment {
  const RouteSegment({
    required this.id,
    required this.fromNodeId,
    required this.toNodeId,
    required this.name,
    required this.instruction,
    required this.distanceMeters,
    required this.durationMinutes,
    required this.hasStairs,
    required this.stairCount,
    required this.hasStepFreeKerb,
    required this.gradientPercent,
    required this.surface,
    required this.hasLift,
    required this.liftOperational,
    required this.hasAccessibleCrossing,
    required this.verification,
    required this.sourceName,
    required this.verifiedAt,
    this.isDemo = true,
    this.warningNote,
  });

  final String id;
  final String fromNodeId;
  final String toNodeId;
  final String name;
  final String instruction;
  final int distanceMeters;
  final int durationMinutes;
  final bool hasStairs;
  final int stairCount;
  final bool hasStepFreeKerb;
  final double gradientPercent;
  final SurfaceType surface;
  final bool hasLift;
  final bool liftOperational;
  final bool hasAccessibleCrossing;
  final SegmentVerification verification;
  final String sourceName;
  final DateTime verifiedAt;
  final bool isDemo;
  final String? warningNote;

  bool get isOutdated =>
      DateTime.now().difference(verifiedAt).inDays > 90;

  List<String> barriers({required double maxGradientPercent}) {
    final list = <String>[];
    if (hasStairs) {
      list.add(stairCount > 0 ? 'Stairs ($stairCount steps)' : 'Stairs');
    }
    if (!hasStepFreeKerb) {
      list.add('High kerb / no dropped kerb');
    }
    if (gradientPercent > maxGradientPercent) {
      list.add('Steep gradient (${gradientPercent.toStringAsFixed(1)}%)');
    }
    if (hasLift && !liftOperational) {
      list.add('Lift out of service');
    }
    if (!hasAccessibleCrossing) {
      list.add('No tactile/accessible crossing');
    }
    if (!surface.isMobilityFriendly) {
      list.add('Uneven surface (${surface.label})');
    }
    return list;
  }

  Map<String, Object?> toDbMap() => {
        'id': id,
        'from_node_id': fromNodeId,
        'to_node_id': toNodeId,
        'name': name,
        'instruction': instruction,
        'distance_meters': distanceMeters,
        'duration_minutes': durationMinutes,
        'has_stairs': hasStairs ? 1 : 0,
        'stair_count': stairCount,
        'has_step_free_kerb': hasStepFreeKerb ? 1 : 0,
        'gradient_percent': gradientPercent,
        'surface': surface.name,
        'has_lift': hasLift ? 1 : 0,
        'lift_operational': liftOperational ? 1 : 0,
        'has_accessible_crossing': hasAccessibleCrossing ? 1 : 0,
        'verification': verification.name,
        'source_name': sourceName,
        'verified_at': verifiedAt.toIso8601String(),
        'is_demo': isDemo ? 1 : 0,
        'warning_note': warningNote,
      };

  factory RouteSegment.fromDbMap(Map<String, Object?> map) {
    return RouteSegment(
      id: map['id'] as String,
      fromNodeId: map['from_node_id'] as String,
      toNodeId: map['to_node_id'] as String,
      name: map['name'] as String,
      instruction: map['instruction'] as String,
      distanceMeters: (map['distance_meters'] as num).toInt(),
      durationMinutes: (map['duration_minutes'] as num).toInt(),
      hasStairs: ((map['has_stairs'] as num?)?.toInt() ?? 0) == 1,
      stairCount: (map['stair_count'] as num?)?.toInt() ?? 0,
      hasStepFreeKerb:
          ((map['has_step_free_kerb'] as num?)?.toInt() ?? 1) == 1,
      gradientPercent: (map['gradient_percent'] as num?)?.toDouble() ?? 0.0,
      surface: SurfaceType.fromKey(map['surface'] as String?),
      hasLift: ((map['has_lift'] as num?)?.toInt() ?? 0) == 1,
      liftOperational:
          ((map['lift_operational'] as num?)?.toInt() ?? 1) == 1,
      hasAccessibleCrossing:
          ((map['has_accessible_crossing'] as num?)?.toInt() ?? 1) == 1,
      verification:
          SegmentVerification.fromKey(map['verification'] as String?),
      sourceName: (map['source_name'] as String?) ?? 'Demo route graph',
      verifiedAt: DateTime.tryParse((map['verified_at'] as String?) ?? '') ??
          DateTime(2026, 1, 1),
      isDemo: ((map['is_demo'] as num?)?.toInt() ?? 1) == 1,
      warningNote: map['warning_note'] as String?,
    );
  }
}

class RoutePlan {
  const RoutePlan({
    required this.id,
    required this.label,
    required this.fromNodeId,
    required this.toNodeId,
    required this.segments,
    required this.nodes,
    required this.totalDistanceMeters,
    required this.totalDurationMinutes,
    required this.isStepFreeConfirmed,
    required this.warnings,
    required this.excludedBarrierSummary,
    required this.providerLabel,
    required this.computedAt,
    this.isDemo = true,
  });

  final String id;
  final String label;
  final String fromNodeId;
  final String toNodeId;
  final List<RouteSegment> segments;
  final List<RouteNode> nodes;
  final int totalDistanceMeters;
  final int totalDurationMinutes;
  final bool isStepFreeConfirmed;
  final List<String> warnings;
  final List<String> excludedBarrierSummary;
  final String providerLabel;
  final DateTime computedAt;
  final bool isDemo;

  bool get hasUnverifiedSegment =>
      segments.any((s) => s.verification == SegmentVerification.unverified);

  bool get hasOutdatedSegment => segments.any((s) => s.isOutdated);

  String get formattedDistance {
    if (totalDistanceMeters >= 1000) {
      return '${(totalDistanceMeters / 1000).toStringAsFixed(2)} km';
    }
    return '$totalDistanceMeters m';
  }

  String toReadableDirections() {
    final buf = StringBuffer()
      ..writeln('$label ($formattedDistance, ~$totalDurationMinutes min)')
      ..writeln('Provider: $providerLabel${isDemo ? " [DEMO]" : ""}');
    if (!isStepFreeConfirmed) {
      buf.writeln('WARNING: Route contains unverified or barrier segments.');
    }
    for (var i = 0; i < segments.length; i++) {
      final seg = segments[i];
      buf.writeln(
        '${i + 1}. ${seg.instruction} (${seg.distanceMeters} m, ~${seg.durationMinutes} min, ${seg.surface.label}, gradient ${seg.gradientPercent.toStringAsFixed(1)}%, ${seg.verification.label})',
      );
    }
    return buf.toString();
  }
}

class RoutingOutcome {
  const RoutingOutcome({
    required this.primaryRoute,
    required this.alternatives,
    required this.noConfirmedRouteMessage,
    required this.providerLabel,
    required this.isDemo,
  });

  final RoutePlan? primaryRoute;
  final List<RoutePlan> alternatives;
  final String? noConfirmedRouteMessage;
  final String providerLabel;
  final bool isDemo;
}
