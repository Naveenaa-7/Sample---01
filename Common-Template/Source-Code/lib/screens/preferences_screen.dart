import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app/accessibility_tokens.dart';
import '../models/accessibility_profile.dart';
import '../state/explore_controller.dart';
import '../state/settings_controller.dart';

/// Optional, private accessibility preferences editor.
/// Never asks for or records a medical diagnosis.
class PreferencesScreen extends StatefulWidget {
  const PreferencesScreen({super.key});

  @override
  State<PreferencesScreen> createState() => _PreferencesScreenState();
}

class _PreferencesScreenState extends State<PreferencesScreen> {
  late AccessibilityProfile _draft;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _draft = context.read<SettingsController>().profile;
      _initialized = true;
    }
  }

  Future<void> _save() async {
    final settings = context.read<SettingsController>();
    final explore = context.read<ExploreController>();
    await settings.updateProfile(_draft);
    explore.recomputeForProfile(_draft);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Accessibility preferences saved locally on this device.'),
      ),
    );
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Accessibility Preferences'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AccessibilityTokens.pagePadding),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.lock_outline, color: scheme.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Optional and private. These settings stay on your device and never ask for a medical diagnosis. They are omitted when you share an itinerary unless you opt in.',
                      style: textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Mobility aid (optional)',
            style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<MobilityAidType>(
            initialValue: _draft.mobilityAid,
            decoration: const InputDecoration(
              labelText: 'Select mobility aid if helpful',
            ),
            items: MobilityAidType.values
                .map((m) => DropdownMenuItem(value: m, child: Text(m.label)))
                .toList(),
            onChanged: (val) {
              if (val != null) setState(() => _draft = _draft.copyWith(mobilityAid: val));
            },
          ),
          const SizedBox(height: 16),
          _SliderRow(
            label: 'Minimum doorway width',
            valueLabel: '${_draft.minDoorWidthCm} cm',
            value: _draft.minDoorWidthCm.toDouble(),
            min: 70,
            max: 110,
            divisions: 8,
            onChanged: (v) => setState(
              () => _draft = _draft.copyWith(minDoorWidthCm: v.round()),
            ),
          ),
          const SizedBox(height: 8),
          _SliderRow(
            label: 'Maximum comfortable route gradient',
            valueLabel: '${_draft.maxGradientPercent.toStringAsFixed(1)}%',
            value: _draft.maxGradientPercent,
            min: 3.0,
            max: 12.0,
            divisions: 18,
            onChanged: (v) => setState(
              () => _draft = _draft.copyWith(maxGradientPercent: v),
            ),
          ),
          const SizedBox(height: 8),
          _SliderRow(
            label: 'Default extra travel buffer',
            valueLabel: '${_draft.travelBufferMinutes} min',
            value: _draft.travelBufferMinutes.toDouble(),
            min: 0,
            max: 45,
            divisions: 9,
            onChanged: (v) => setState(
              () => _draft = _draft.copyWith(travelBufferMinutes: v.round()),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Feature priorities',
            style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            'Choose Off, Preferred, or Must-have for each feature.',
            style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 10),
          _PrioritySelector(
            label: 'Step-free access',
            value: _draft.stepFreeAccess,
            onChanged: (v) => setState(() => _draft = _draft.copyWith(stepFreeAccess: v)),
          ),
          _PrioritySelector(
            label: 'Lift / elevator access',
            value: _draft.liftRequired,
            onChanged: (v) => setState(() => _draft = _draft.copyWith(liftRequired: v)),
          ),
          _PrioritySelector(
            label: 'Accessible toilet',
            value: _draft.accessibleToilet,
            onChanged: (v) => setState(() => _draft = _draft.copyWith(accessibleToilet: v)),
          ),
          _PrioritySelector(
            label: 'Accessible hotel room',
            value: _draft.accessibleRoom,
            onChanged: (v) => setState(() => _draft = _draft.copyWith(accessibleRoom: v)),
          ),
          _PrioritySelector(
            label: 'Quiet / low-sensory spaces',
            value: _draft.quietSpaces,
            onChanged: (v) => setState(() => _draft = _draft.copyWith(quietSpaces: v)),
          ),
          _PrioritySelector(
            label: 'Hearing assistance',
            value: _draft.hearingAssistance,
            onChanged: (v) => setState(() => _draft = _draft.copyWith(hearingAssistance: v)),
          ),
          _PrioritySelector(
            label: 'Visual assistance',
            value: _draft.visualAssistance,
            onChanged: (v) => setState(() => _draft = _draft.copyWith(visualAssistance: v)),
          ),
          _PrioritySelector(
            label: 'Frequent rest seating',
            value: _draft.frequentSeating,
            onChanged: (v) => setState(() => _draft = _draft.copyWith(frequentSeating: v)),
          ),
          const SizedBox(height: 8),
          Card(
            child: SwitchListTile(
              title: const Text('Show unverified route segments if needed'),
              subtitle: const Text(
                'Off by default. When enabled, unverified paths are still clearly flagged and never assumed step-free.',
              ),
              value: _draft.includeUnverifiedRoutes,
              onChanged: (v) => setState(
                () => _draft = _draft.copyWith(includeUnverifiedRoutes: v),
              ),
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.save_outlined),
            label: const Text('Save preferences'),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () {
              setState(() => _draft = const AccessibilityProfile());
            },
            child: const Text('Reset to defaults'),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.label,
    required this.valueLabel,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.onChanged,
  });

  final String label;
  final String valueLabel;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                Text(
                  valueLabel,
                  style: Theme.of(context)
                      .textTheme
                      .titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ],
            ),
            Slider(
              value: value.clamp(min, max),
              min: min,
              max: max,
              divisions: divisions,
              label: valueLabel,
              onChanged: onChanged,
            ),
          ],
        ),
      ),
    );
  }
}

class _PrioritySelector extends StatelessWidget {
  const _PrioritySelector({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final RequirementPriority value;
  final ValueChanged<RequirementPriority> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: RequirementPriority.values.map((priority) {
                  final selected = priority == value;
                  return ChoiceChip(
                    label: Text(priority.label),
                    selected: selected,
                    onSelected: (_) => onChanged(priority),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
