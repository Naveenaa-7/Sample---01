import 'package:sqflite/sqflite.dart';

import '../data/database_helper.dart';
import '../data/demo_seed_data.dart';
import '../models/review.dart';

class ReviewRepository {
  ReviewRepository({DatabaseHelper? dbHelper})
      : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  final DatabaseHelper _dbHelper;
  List<CommunityReview>? _webReviews;
  final List<ReviewReport> _webReports = [];

  Future<List<CommunityReview>> getAllReviews({
    bool includeRemoved = false,
  }) async {
    final db = await _dbHelper.database;
    if (db == null) {
      _webReviews ??= DemoSeedData.reviews();
      return _webReviews!
          .where((r) =>
              includeRemoved || r.moderationStatus != ModerationStatus.removed)
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }
    final rows = await db.query(
      'community_reviews',
      where: includeRemoved ? null : 'moderation_status != ?',
      whereArgs: includeRemoved ? null : [ModerationStatus.removed.name],
      orderBy: 'created_at DESC',
    );
    return rows.map(CommunityReview.fromDbMap).toList();
  }

  Future<void> addReview(CommunityReview review) async {
    final db = await _dbHelper.database;
    if (db == null) {
      (_webReviews ??= DemoSeedData.reviews()).insert(0, review);
      return;
    }
    await db.insert(
      'community_reviews',
      review.toDbMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> reportReview(String reviewId, String reason) async {
    final report = ReviewReport(
      id: 'rep_${DateTime.now().microsecondsSinceEpoch}',
      reviewId: reviewId,
      reason: reason,
      createdAt: DateTime.now(),
    );
    final db = await _dbHelper.database;
    if (db == null) {
      _webReports.add(report);
      final list = _webReviews ??= DemoSeedData.reviews();
      final idx = list.indexWhere((r) => r.id == reviewId);
      if (idx != -1) {
        final cur = list[idx];
        list[idx] = cur.copyWith(
          reportCount: cur.reportCount + 1,
          moderationStatus: ModerationStatus.flagged,
        );
      }
      return;
    }
    await db.transaction((txn) async {
      await txn.insert('review_reports', report.toDbMap());
      await txn.rawUpdate(
        'UPDATE community_reviews SET report_count = report_count + 1, moderation_status = ? WHERE id = ?',
        [ModerationStatus.flagged.name, reviewId],
      );
    });
  }

  Future<void> moderateReview(
    String reviewId,
    ModerationStatus newStatus,
  ) async {
    final db = await _dbHelper.database;
    if (db == null) {
      final list = _webReviews ??= DemoSeedData.reviews();
      final idx = list.indexWhere((r) => r.id == reviewId);
      if (idx != -1) {
        list[idx] = list[idx].copyWith(moderationStatus: newStatus);
      }
      return;
    }
    await db.update(
      'community_reviews',
      {'moderation_status': newStatus.name},
      where: 'id = ?',
      whereArgs: [reviewId],
    );
  }

  Future<void> deleteReviewPermanently(String reviewId) async {
    final db = await _dbHelper.database;
    if (db == null) {
      _webReviews?.removeWhere((r) => r.id == reviewId);
      return;
    }
    await db
        .delete('community_reviews', where: 'id = ?', whereArgs: [reviewId]);
  }
}
