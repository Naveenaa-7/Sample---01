import 'accessibility_evidence.dart';

enum ModerationStatus {
  approved('Visible'),
  pendingReview('Pending moderation'),
  flagged('Flagged for review'),
  removed('Removed');

  const ModerationStatus(this.label);
  final String label;

  static ModerationStatus fromKey(String? key) {
    return ModerationStatus.values.firstWhere(
      (e) => e.name == key,
      orElse: () => ModerationStatus.approved,
    );
  }
}

/// Community review focused on observable accessibility features.
/// Intentionally has no field for disability diagnosis or home address/location.
class CommunityReview {
  const CommunityReview({
    required this.id,
    required this.placeId,
    required this.placeName,
    required this.authorDisplayName,
    required this.feature,
    required this.observedStatus,
    required this.rating,
    required this.visitDate,
    required this.createdAt,
    required this.comment,
    required this.isFirsthandReport,
    required this.photoConsentGiven,
    required this.metadataStripped,
    required this.moderationStatus,
    this.photoPath,
    this.isDemo = true,
    this.reportCount = 0,
  });

  final String id;
  final String placeId;
  final String placeName;
  final String authorDisplayName;
  final AccessibilityFeature feature;
  final EvidenceStatus observedStatus;
  final int rating;
  final DateTime visitDate;
  final DateTime createdAt;
  final String comment;
  final bool isFirsthandReport;
  final bool photoConsentGiven;
  final bool metadataStripped;
  final ModerationStatus moderationStatus;
  final String? photoPath;
  final bool isDemo;
  final int reportCount;

  bool get isOutdated => DateTime.now().difference(visitDate).inDays > 90;

  CommunityReview copyWith({
    ModerationStatus? moderationStatus,
    int? reportCount,
  }) {
    return CommunityReview(
      id: id,
      placeId: placeId,
      placeName: placeName,
      authorDisplayName: authorDisplayName,
      feature: feature,
      observedStatus: observedStatus,
      rating: rating,
      visitDate: visitDate,
      createdAt: createdAt,
      comment: comment,
      isFirsthandReport: isFirsthandReport,
      photoConsentGiven: photoConsentGiven,
      metadataStripped: metadataStripped,
      moderationStatus: moderationStatus ?? this.moderationStatus,
      photoPath: photoPath,
      isDemo: isDemo,
      reportCount: reportCount ?? this.reportCount,
    );
  }

  Map<String, Object?> toDbMap() => {
        'id': id,
        'place_id': placeId,
        'place_name': placeName,
        'author_display_name': authorDisplayName,
        'feature': feature.name,
        'observed_status': observedStatus.name,
        'rating': rating,
        'visit_date': visitDate.toIso8601String(),
        'created_at': createdAt.toIso8601String(),
        'comment': comment,
        'is_firsthand_report': isFirsthandReport ? 1 : 0,
        'photo_consent_given': photoConsentGiven ? 1 : 0,
        'metadata_stripped': metadataStripped ? 1 : 0,
        'moderation_status': moderationStatus.name,
        'photo_path': photoPath,
        'is_demo': isDemo ? 1 : 0,
        'report_count': reportCount,
      };

  factory CommunityReview.fromDbMap(Map<String, Object?> map) {
    return CommunityReview(
      id: map['id'] as String,
      placeId: map['place_id'] as String,
      placeName: (map['place_name'] as String?) ?? 'Place',
      authorDisplayName: (map['author_display_name'] as String?) ?? 'Traveller',
      feature: AccessibilityFeature.fromKey(map['feature'] as String?),
      observedStatus:
          EvidenceStatus.fromKey(map['observed_status'] as String?),
      rating: (map['rating'] as num?)?.toInt() ?? 3,
      visitDate: DateTime.tryParse((map['visit_date'] as String?) ?? '') ??
          DateTime(2026, 1, 1),
      createdAt: DateTime.tryParse((map['created_at'] as String?) ?? '') ??
          DateTime(2026, 1, 1),
      comment: (map['comment'] as String?) ?? '',
      isFirsthandReport:
          ((map['is_firsthand_report'] as num?)?.toInt() ?? 1) == 1,
      photoConsentGiven:
          ((map['photo_consent_given'] as num?)?.toInt() ?? 0) == 1,
      metadataStripped:
          ((map['metadata_stripped'] as num?)?.toInt() ?? 1) == 1,
      moderationStatus:
          ModerationStatus.fromKey(map['moderation_status'] as String?),
      photoPath: map['photo_path'] as String?,
      isDemo: ((map['is_demo'] as num?)?.toInt() ?? 1) == 1,
      reportCount: (map['report_count'] as num?)?.toInt() ?? 0,
    );
  }
}

class ReviewReport {
  const ReviewReport({
    required this.id,
    required this.reviewId,
    required this.reason,
    required this.createdAt,
  });

  final String id;
  final String reviewId;
  final String reason;
  final DateTime createdAt;

  Map<String, Object?> toDbMap() => {
        'id': id,
        'review_id': reviewId,
        'reason': reason,
        'created_at': createdAt.toIso8601String(),
      };
}
