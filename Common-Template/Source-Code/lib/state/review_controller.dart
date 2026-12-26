import 'package:flutter/foundation.dart';

import '../models/accessibility_evidence.dart';
import '../models/review.dart';
import '../repositories/review_repository.dart';

class ReviewController extends ChangeNotifier {
  ReviewController({ReviewRepository? repository})
      : _repo = repository ?? ReviewRepository();

  final ReviewRepository _repo;

  List<CommunityReview> _reviews = [];
  bool _loading = false;

  List<CommunityReview> get reviews => _reviews;
  bool get loading => _loading;

  List<CommunityReview> get visibleReviews => _reviews
      .where((r) => r.moderationStatus == ModerationStatus.approved)
      .toList();

  List<CommunityReview> get moderationQueue => _reviews
      .where((r) =>
          r.moderationStatus == ModerationStatus.flagged ||
          r.moderationStatus == ModerationStatus.pendingReview)
      .toList();

  List<CommunityReview> get userSubmittedReviews =>
      _reviews.where((r) => !r.isDemo).toList();

  List<CommunityReview> reviewsForPlace(String placeId) =>
      visibleReviews.where((r) => r.placeId == placeId).toList();

  Future<void> loadReviews() async {
    _loading = true;
    notifyListeners();
    try {
      _reviews = await _repo.getAllReviews(includeRemoved: false);
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  /// Validates and saves a local community review.
  /// Returns an error message if validation fails, or null on success.
  Future<String?> submitReview({
    required String placeId,
    required String placeName,
    required String authorDisplayName,
    required AccessibilityFeature feature,
    required EvidenceStatus observedStatus,
    required int rating,
    required DateTime visitDate,
    required String comment,
    required bool isFirsthandReport,
    required bool hasPhoto,
    required bool photoConsentGiven,
    required bool metadataStripped,
    String? photoPath,
  }) async {
    if (comment.trim().length < 10) {
      return 'Please write at least 10 characters describing the accessibility feature you observed.';
    }
    if (rating < 1 || rating > 5) {
      return 'Rating must be between 1 and 5.';
    }
    if (hasPhoto && !photoConsentGiven) {
      return 'Photo consent is required before attaching a photo.';
    }
    if (visitDate.isAfter(DateTime.now().add(const Duration(days: 1)))) {
      return 'Visit date cannot be in the future.';
    }

    final safeAuthor = authorDisplayName.trim().isEmpty
        ? 'Anonymous traveller'
        : authorDisplayName.trim();

    final review = CommunityReview(
      id: 'rev_${DateTime.now().microsecondsSinceEpoch}',
      placeId: placeId,
      placeName: placeName,
      authorDisplayName: safeAuthor,
      feature: feature,
      observedStatus: observedStatus,
      rating: rating,
      visitDate: visitDate,
      createdAt: DateTime.now(),
      comment: comment.trim(),
      isFirsthandReport: isFirsthandReport,
      photoConsentGiven: hasPhoto && photoConsentGiven,
      metadataStripped: !hasPhoto || metadataStripped,
      // Local prototype reviews are immediately visible unless flagged.
      moderationStatus: ModerationStatus.approved,
      photoPath: hasPhoto ? photoPath : null,
      isDemo: false,
      reportCount: 0,
    );

    await _repo.addReview(review);
    await loadReviews();
    return null;
  }

  Future<void> reportReview(String reviewId, String reason) async {
    await _repo.reportReview(reviewId, reason);
    await loadReviews();
  }

  Future<void> moderateReview(String reviewId, ModerationStatus status) async {
    await _repo.moderateReview(reviewId, status);
    await loadReviews();
  }

  Future<void> removeReview(String reviewId) async {
    await _repo.deleteReviewPermanently(reviewId);
    await loadReviews();
  }
}
