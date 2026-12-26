import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app/accessibility_tokens.dart';
import '../models/accessibility_profile.dart';
import '../models/route_models.dart';
import '../state/settings_controller.dart';
import '../state/trip_controller.dart';
import '../widgets/demo_banner.dart';
import '../widgets/route_segment_tile.dart';
import '../widgets/status_badge.dart';

class RoutePlannerScreen extends StatefulWidget {
  const RoutePlannerScreen({
    super.key,
    this.initialFromNodeId,
    this.initialToNodeId,
  });

  final String? initialFromNodeId;
  final String? initialToNodeId;

  @override
  State<RoutePlannerScreen> createState() => _RoutePlannerScreenState();
}

class _RoutePlannerScreenState extends State<RoutePlannerScreen> {
  String? _fromNodeId;
  String? _toNodeId;
  bool _stepFreeOnly = true;
  bool _includeUnverified = false;
  RoutingOutcome? _outcome;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final tripCtrl = context.read<TripController>();
      final profile = context.read<SettingsController>().profile;
      if (tripCtrl.nodes.isEmpty) return;
      setState(() {
        _fromNodeId = widget.initialFromNodeId ?? tripCtrl.nodes.first.id;
        _toNodeId = widget.initialToNodeId ??
            (tripCtrl.nodes.length > 4
                ? tripCtrl.nodes[4].id
                : tripCtrl.nodes.last.id);
        _stepFreeOnly = profile.stepFreeAccess != RequirementPriority.off;
        _includeUnverified = profile.includeUnverifiedRoutes;
      });
      _compute();
    });
  }

  void _compute() {
    if (_fromNodeId == null || _toNodeId == null) return;
    final profile = context.read<SettingsController>().profile;
    final out = context.read<TripController>().computeRoute(
          fromNodeId: _fromNodeId!,
          toNodeId: _toNodeId!,
          stepFreeOnly: _stepFreeOnly,
          maxGradientPercent: profile.maxGradientPercent,
          includeUnverified: _includeUnverified,
        );
    setState(() => _outcome = out);
  }

  Future<void> _saveRoute(RoutePlan plan) async {
    await context.read<TripController>().saveRoute(plan);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Route saved locally for offline reference.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tripCtrl = context.watch<TripController>();
    final profile = context.watch<SettingsController>().profile;
    final settings = context.watch<SettingsController>();
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Step-Free Route Planner'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AccessibilityTokens.pagePadding),
        children: [
          DemoDataBanner(
            offline: settings.display.offlineModeSimulated,
            message:
                'Using Harbourview local demonstration route graph. No live routing API is called. Always confirm lift status and kerb access before travelling.',
          ),
          const SizedBox(height: 14),
          if (tripCtrl.nodes.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('Loading route graph...'),
              ),
            )
          else ...[
            DropdownButtonFormField<String>(
              initialValue: _fromNodeId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Starting point'),
              items: tripCtrl.nodes
                  .map((n) => DropdownMenuItem(
                        value: n.id,
                        child: Text(n.name, overflow: TextOverflow.ellipsis),
                      ))
                  .toList(),
              onChanged: (val) => setState(() => _fromNodeId = val),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _toNodeId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Destination'),
              items: tripCtrl.nodes
                  .map((n) => DropdownMenuItem(
                        value: n.id,
                        child: Text(n.name, overflow: TextOverflow.ellipsis),
                      ))
                  .toList(),
              onChanged: (val) => setState(() => _toNodeId = val),
            ),
            const SizedBox(height: 10),
            Card(
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('Step-free search only'),
                    subtitle: Text(
                      'Excludes stairs, missing dropped kerbs, out-of-service lifts, and slopes >${profile.maxGradientPercent.toStringAsFixed(1)}%.',
                    ),
                    value: _stepFreeOnly,
                    onChanged: (val) => setState(() => _stepFreeOnly = val),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    title: const Text('Allow unverified fallback segments'),
                    subtitle: const Text(
                      'If enabled, unverified paths are shown only with warnings.',
                    ),
                    value: _includeUnverified,
                    onChanged: (val) =>
                        setState(() => _includeUnverified = val),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _compute,
              icon: const Icon(Icons.alt_route),
              label: const Text('Find route'),
            ),
          ],
          if (_outcome != null) ...[
            const SizedBox(height: 18),
            if (_outcome!.noConfirmedRouteMessage != null)
              Card(
                color: scheme.errorContainer,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        color: scheme.onErrorContainer,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _outcome!.noConfirmedRouteMessage!,
                          style: textTheme.bodyMedium?.copyWith(
                            color: scheme.onErrorContainer,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (_outcome!.primaryRoute != null) ...[
              const SizedBox(height: 12),
              _RouteSummaryCard(
                plan: _outcome!.primaryRoute!,
                onSave: () => _saveRoute(_outcome!.primaryRoute!),
              ),
              const SizedBox(height: 10),
              Text(
                'Text Directions (${_outcome!.primaryRoute!.segments.length} step(s))',
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              for (var i = 0; i < _outcome!.primaryRoute!.segments.length; i++) ...[
                RouteSegmentTile(
                  stepNumber: i + 1,
                  segment: _outcome!.primaryRoute!.segments[i],
                  maxGradientPercent: profile.maxGradientPercent,
                ),
                const SizedBox(height: 8),
              ],
            ],
            if (_outcome!.alternatives.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                'Alternatives & Comparison',
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              for (final alt in _outcome!.alternatives) ...[
                _RouteSummaryCard(
                  plan: alt,
                  onSave: () => _saveRoute(alt),
                ),
                const SizedBox(height: 8),
              ],
            ],
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _RouteSummaryCard extends StatelessWidget {
  const _RouteSummaryCard({required this.plan, required this.onSave});

  final RoutePlan plan;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                StatusBadge(
                  label: plan.isStepFreeConfirmed
                      ? 'Confirmed step-free'
                      : 'Warnings / unverified',
                  icon: plan.isStepFreeConfirmed
                      ? Icons.accessible
                      : Icons.warning_amber_rounded,
                  tone: plan.isStepFreeConfirmed
                      ? BadgeTone.verified
                      : BadgeTone.danger,
                ),
                if (plan.isDemo) StatusBadge.demoTag(),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              plan.label,
              style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              '${plan.formattedDistance} • ~${plan.totalDurationMinutes} min • Provider: ${plan.providerLabel}',
              style: textTheme.bodySmall,
            ),
            if (plan.warnings.isNotEmpty) ...[
              const SizedBox(height: 8),
              for (final w in plan.warnings)
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Text('• $w', style: textTheme.bodySmall),
                ),
            ],
            if (plan.excludedBarrierSummary.isNotEmpty) ...[
              const SizedBox(height: 8),
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text(
                  'Excluded barriers in district (${plan.excludedBarrierSummary.length})',
                  style: textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                children: [
                  for (final b in plan.excludedBarrierSummary)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text('• $b', style: textTheme.bodySmall),
                      ),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: onSave,
              icon: const Icon(Icons.bookmark_add_outlined),
              label: const Text('Save route offline'),
            ),
          ],
        ),
      ),
    );
  }
}
