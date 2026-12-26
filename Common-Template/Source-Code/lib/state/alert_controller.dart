import 'package:flutter/foundation.dart';

import '../models/access_alert.dart';
import '../repositories/alert_repository.dart';

class AlertController extends ChangeNotifier {
  AlertController({AlertRepository? repository})
      : _repo = repository ?? AlertRepository();

  final AlertRepository _repo;

  List<AccessChangeAlert> _alerts = [];
  DateTime _lastCheckedAt = DateTime(2026, 12, 23, 9, 0);
  String? _statusMessage;

  List<AccessChangeAlert> get alerts => _alerts;
  DateTime get lastCheckedAt => _lastCheckedAt;
  String? get statusMessage => _statusMessage;

  int get unreadCount => _alerts.where((a) => !a.isRead).length;

  Future<void> loadAlerts() async {
    _alerts = await _repo.getAllAlerts();
    if (_alerts.isNotEmpty) {
      _lastCheckedAt = _alerts
          .map((a) => a.lastCheckedAt)
          .reduce((a, b) => a.isAfter(b) ? a : b);
    }
    notifyListeners();
  }

  Future<void> markRead(String alertId) async {
    await _repo.markRead(alertId);
    await loadAlerts();
  }

  /// Checks configured alert feed. Because no live operator feed is connected,
  /// this honestly reports that cached/demo records are shown.
  Future<void> refreshFeed({bool offlineSimulated = false}) async {
    final now = DateTime.now();
    if (offlineSimulated) {
      _statusMessage =
          'Offline mode active. Showing previously cached alerts only.';
      notifyListeners();
      return;
    }
    await _repo.updateLastChecked(now);
    _lastCheckedAt = now;
    _statusMessage =
        'Checked local demo feed. No live operator outage API is connected — confirm lift status directly before travelling.';
    await loadAlerts();
  }

  Future<void> addLocalReminder({
    required String title,
    required String message,
    String? placeId,
  }) async {
    final now = DateTime.now();
    final alert = AccessChangeAlert(
      id: 'rem_${now.microsecondsSinceEpoch}',
      placeId: placeId,
      title: title.trim(),
      message: message.trim(),
      severity: AlertSeverity.reminder,
      sourceName: 'Local Trip Reminder',
      reportedAt: now,
      lastCheckedAt: now,
      isLive: false,
      isDemo: false,
    );
    await _repo.addReminder(alert);
    await loadAlerts();
  }
}
