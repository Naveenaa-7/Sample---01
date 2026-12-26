import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../app/accessibility_tokens.dart';
import '../models/accessibility_evidence.dart';
import '../models/review.dart';
import '../services/metadata_stripper_service.dart';
import '../state/explore_controller.dart';
import '../state/review_controller.dart';
import '../widgets/accessible_empty_state.dart';
import '../widgets/demo_banner.dart';
import '../widgets/status_badge.dart';

class ReviewsScreen extends StatefulWidget {
  const ReviewsScreen({super.key, this.initialPlaceId});

  final String? initialPlaceId;

  @override
  State<ReviewsScreen> createState() => _ReviewsScreenState();
}

class _ReviewsScreenState extends State<ReviewsScreen> {
  static final DateFormat _fmt = DateFormat('d MMM yyyy');
  final MetadataStripperService _stripper = const MetadataStripperService();

  Future<void> _openSubmitReviewSheet(BuildContext context) async {
    final explore = context.read<ExploreController>();
    final reviewCtrl = context.read<ReviewController>();
    if (explore.allPlaces.isEmpty) return;

    var selectedPlaceId = widget.initialPlaceId ?? explore.allPlaces.first.id;
    var feature = AccessibilityFeature.stepFreeEntrance;
    var status = EvidenceStatus.reportedAvailable;
    var rating = 4;
    var isFirsthand = true;
    var photoConsent = false;
    var metadataStripped = false;
    String? photoName;
    String? photoStatusNote;
    Uint8List? strippedBytes;

    final authorCtrl = TextEditingController();
    final commentCtrl = TextEditingController();
    final visitDate = DateTime.now();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          Future<void> pickAndStripPhoto() async {
            try {
              final picker = ImagePicker();
              final picked = await picker.pickImage(
                source: ImageSource.gallery,
                imageQuality: 85,
              );
              if (picked == null) return;
              final raw = await picked.readAsBytes();
              final res = _stripper.stripMetadata(raw);
              setSheetState(() {
                photoName = picked.name;
                metadataStripped = res.success;
                strippedBytes = res.success ? res.bytes : null;
                photoStatusNote = res.success
                    ? '${res.message} (${(res.strippedSizeBytes / 1024).toStringAsFixed(1)} KB clean JPEG)'
                    : res.message;
              });
            } catch (_) {
              setSheetState(() {
                photoStatusNote =
                    'Could not open gallery on this platform. You can still submit a text report.';
              });
            }
          }

          return SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                0,
                16,
                MediaQuery.viewInsetsOf(ctx).bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Add firsthand report (Local Demo)',
                      style: Theme.of(ctx)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Do not include personal disability details or home address. Reports stay local until an authenticated backend is connected.',
                      style: Theme.of(ctx).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: selectedPlaceId,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Place'),
                      items: explore.allPlaces
                          .map((p) => DropdownMenuItem(
                                value: p.id,
                                child: Text(
                                  p.name,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setSheetState(() => selectedPlaceId = v);
                      },
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<AccessibilityFeature>(
                      initialValue: feature,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Accessibility feature observed',
                      ),
                      items: AccessibilityFeature.values
                          .map((f) => DropdownMenuItem(
                                value: f,
                                child: Text(f.label),
                              ))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setSheetState(() => feature = v);
                      },
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<EvidenceStatus>(
                      initialValue: status,
                      isExpanded: true,
                      decoration:
                          const InputDecoration(labelText: 'Observed status'),
                      items: const [
                        EvidenceStatus.reportedAvailable,
                        EvidenceStatus.partial,
                        EvidenceStatus.reportedAbsent,
                        EvidenceStatus.unknown,
                      ]
                          .map((s) => DropdownMenuItem(
                                value: s,
                                child: Text(s.label),
                              ))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setSheetState(() => status = v);
                      },
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: authorCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Display name (optional alias)',
                        hintText: 'Leave blank to post anonymously',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: commentCtrl,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Describe what you observed',
                        hintText:
                            'e.g. Ramp slope, doorway clearance, lift working on visit date...',
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        const Expanded(child: Text('Feature rating (1–5)')),
                        Text(
                          '$rating / 5',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                    Slider(
                      value: rating.toDouble(),
                      min: 1,
                      max: 5,
                      divisions: 4,
                      onChanged: (v) => setSheetState(() => rating = v.round()),
                    ),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('This is my firsthand observation'),
                      value: isFirsthand,
                      onChanged: (v) =>
                          setSheetState(() => isFirsthand = v ?? true),
                    ),
                    OutlinedButton.icon(
                      onPressed: pickAndStripPhoto,
                      icon: const Icon(Icons.photo_camera_outlined),
                      label: Text(
                        photoName == null
                            ? 'Attach optional photo (strips EXIF/GPS)'
                            : 'Photo selected: $photoName',
                      ),
                    ),
                    if (photoStatusNote != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        photoStatusNote!,
                        style: Theme.of(ctx).textTheme.bodySmall,
                      ),
                    ],
                    if (photoName != null) ...[
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'I confirm permission to share this photo and understand metadata is stripped.',
                        ),
                        value: photoConsent,
                        onChanged: (v) =>
                            setSheetState(() => photoConsent = v ?? false),
                      ),
                    ],
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () async {
                          final place = explore.placesById[selectedPlaceId];
                          final err = await reviewCtrl.submitReview(
                            placeId: selectedPlaceId,
                            placeName: place?.name ?? 'Place',
                            authorDisplayName: authorCtrl.text,
                            feature: feature,
                            observedStatus: status,
                            rating: rating,
                            visitDate: visitDate,
                            comment: commentCtrl.text,
                            isFirsthandReport: isFirsthand,
                            hasPhoto: strippedBytes != null || photoName != null,
                            photoConsentGiven: photoConsent,
                            metadataStripped: metadataStripped,
                            photoPath: photoName,
                          );
                          if (!ctx.mounted) return;
                          if (err != null) {
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              SnackBar(content: Text(err)),
                            );
                            return;
                          }
                          Navigator.of(ctx).pop();
                          if (mounted) {
                            ScaffoldMessenger.of(this.context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Report saved locally (demo mode).',
                                ),
                              ),
                            );
                          }
                        },
                        child: const Text('Submit local report'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );

    authorCtrl.dispose();
    commentCtrl.dispose();
  }

  Future<void> _reportReview(BuildContext context, CommunityReview rev) async {
    final reasons = [
      'Contains personal or medical information',
      'Outdated or inaccurate observation',
      'Abusive or spam content',
    ];
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Report review for moderation'),
        children: [
          for (final r in reasons)
            SimpleDialogOption(
              onPressed: () => Navigator.of(ctx).pop(r),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(r),
              ),
            ),
        ],
      ),
    );
    if (reason == null || !context.mounted) return;
    await context.read<ReviewController>().reportReview(rev.id, reason);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Review moved to the local moderation queue.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reviewCtrl = context.watch<ReviewController>();
    final visible = widget.initialPlaceId == null
        ? reviewCtrl.visibleReviews
        : reviewCtrl.reviewsForPlace(widget.initialPlaceId!);
    final queue = reviewCtrl.moderationQueue;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Community Reviews'),
          bottom: TabBar(
            tabs: [
              Tab(text: 'Reports (${visible.length})'),
              Tab(text: 'Moderation (${queue.length})'),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _openSubmitReviewSheet(context),
          icon: const Icon(Icons.add_comment_outlined),
          label: const Text('Add report'),
        ),
        body: TabBarView(
          children: [
            _ReviewsListTab(
              reviews: visible,
              dateFmt: _fmt,
              onReport: (r) => _reportReview(context, r),
              emptyTitle: 'No community reports',
              emptyMessage:
                  'Share a firsthand accessibility observation without disclosing personal health details.',
            ),
            _ModerationQueueTab(
              queue: queue,
              dateFmt: _fmt,
              onApprove: (r) =>
                  reviewCtrl.moderateReview(r.id, ModerationStatus.approved),
              onRemove: (r) => reviewCtrl.removeReview(r.id),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReviewsListTab extends StatelessWidget {
  const _ReviewsListTab({
    required this.reviews,
    required this.dateFmt,
    required this.onReport,
    required this.emptyTitle,
    required this.emptyMessage,
  });

  final List<CommunityReview> reviews;
  final DateFormat dateFmt;
  final ValueChanged<CommunityReview> onReport;
  final String emptyTitle;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      children: [
        const DemoDataBanner(
          message:
              'Local demonstration mode: No authenticated shared backend is connected. Reviews are stored privately on this device and demo entries are labelled DEMO.',
        ),
        const SizedBox(height: 12),
        if (reviews.isEmpty)
          AccessibleEmptyState(
            icon: Icons.rate_review_outlined,
            title: emptyTitle,
            message: emptyMessage,
          )
        else
          for (final rev in reviews) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      rev.placeName,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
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
                        if (rev.isDemo) StatusBadge.demoTag(),
                        if (rev.isOutdated) StatusBadge.outdated(),
                        if (rev.photoPath != null && rev.metadataStripped)
                          const StatusBadge(
                            label: 'Photo metadata stripped',
                            icon: Icons.verified_user_outlined,
                            tone: BadgeTone.verified,
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(rev.comment, style: textTheme.bodyMedium),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${rev.authorDisplayName} • Visited ${dateFmt.format(rev.visitDate)} • ${rev.rating}/5',
                            style: textTheme.labelSmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () => onReport(rev),
                          icon: const Icon(Icons.flag_outlined, size: 18),
                          label: const Text('Report'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
      ],
    );
  }
}

class _ModerationQueueTab extends StatelessWidget {
  const _ModerationQueueTab({
    required this.queue,
    required this.dateFmt,
    required this.onApprove,
    required this.onRemove,
  });

  final List<CommunityReview> queue;
  final DateFormat dateFmt;
  final ValueChanged<CommunityReview> onApprove;
  final ValueChanged<CommunityReview> onRemove;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      children: [
        const DemoDataBanner(
          message:
              'Local moderation queue prototype. Production shared reviews require an authenticated backend with role-based moderator controls.',
        ),
        const SizedBox(height: 12),
        if (queue.isEmpty)
          const AccessibleEmptyState(
            icon: Icons.shield_outlined,
            title: 'Moderation queue is clear',
            message:
                'Flagged reviews appear here so they can be restored or permanently removed.',
          )
        else
          for (final rev in queue) ...[
            Card(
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
                          label: '${rev.moderationStatus.label} (${rev.reportCount})',
                          icon: Icons.flag_outlined,
                          tone: BadgeTone.danger,
                        ),
                        StatusBadge(
                          label: rev.placeName,
                          icon: Icons.place_outlined,
                          tone: BadgeTone.neutral,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(rev.comment),
                    const SizedBox(height: 8),
                    Text(
                      '${rev.authorDisplayName} • ${dateFmt.format(rev.visitDate)}',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () => onApprove(rev),
                          icon: const Icon(Icons.check),
                          label: const Text('Restore'),
                        ),
                        FilledButton.icon(
                          onPressed: () => onRemove(rev),
                          icon: const Icon(Icons.delete_outline),
                          label: const Text('Remove permanently'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
      ],
    );
  }
}
