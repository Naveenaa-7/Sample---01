enum AlertSeverity {
  critical('Critical'),
  advisory('Advisory'),
  reminder('Trip reminder');

  const AlertSeverity(this.label);
  final String label;

  static AlertSeverity fromKey(String? key) {
    return AlertSeverity.values.firstWhere(
      (e) => e.name == key,
      orElse: () => AlertSeverity.advisory,
    );
  }
}

class AccessChangeAlert {
  const AccessChangeAlert({
    required this.id,
    required this.title,
    required this.message,
    required this.severity,
    required this.sourceName,
    required this.reportedAt,
    required this.lastCheckedAt,
    this.placeId,
    this.isLive = false,
    this.isDemo = true,
    this.isRead = false,
  });

  final String id;
  final String? placeId;
  final String title;
  final String message;
  final AlertSeverity severity;
  final String sourceName;
  final DateTime reportedAt;
  final DateTime lastCheckedAt;
  final bool isLive;
  final bool isDemo;
  final bool isRead;

  AccessChangeAlert copyWith({bool? isRead, DateTime? lastCheckedAt}) {
    return AccessChangeAlert(
      id: id,
      placeId: placeId,
      title: title,
      message: message,
      severity: severity,
      sourceName: sourceName,
      reportedAt: reportedAt,
      lastCheckedAt: lastCheckedAt ?? this.lastCheckedAt,
      isLive: isLive,
      isDemo: isDemo,
      isRead: isRead ?? this.isRead,
    );
  }

  Map<String, Object?> toDbMap() => {
        'id': id,
        'place_id': placeId,
        'title': title,
        'message': message,
        'severity': severity.name,
        'source_name': sourceName,
        'reported_at': reportedAt.toIso8601String(),
        'last_checked_at': lastCheckedAt.toIso8601String(),
        'is_live': isLive ? 1 : 0,
        'is_demo': isDemo ? 1 : 0,
        'is_read': isRead ? 1 : 0,
      };

  factory AccessChangeAlert.fromDbMap(Map<String, Object?> map) {
    return AccessChangeAlert(
      id: map['id'] as String,
      placeId: map['place_id'] as String?,
      title: map['title'] as String,
      message: map['message'] as String,
      severity: AlertSeverity.fromKey(map['severity'] as String?),
      sourceName: (map['source_name'] as String?) ?? 'Demo alert feed',
      reportedAt: DateTime.tryParse((map['reported_at'] as String?) ?? '') ??
          DateTime(2026, 1, 1),
      lastCheckedAt:
          DateTime.tryParse((map['last_checked_at'] as String?) ?? '') ??
              DateTime(2026, 1, 1),
      isLive: ((map['is_live'] as num?)?.toInt() ?? 0) == 1,
      isDemo: ((map['is_demo'] as num?)?.toInt() ?? 1) == 1,
      isRead: ((map['is_read'] as num?)?.toInt() ?? 0) == 1,
    );
  }
}
