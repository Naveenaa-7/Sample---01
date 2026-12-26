class TripStop {
  const TripStop({
    required this.id,
    required this.tripId,
    required this.placeId,
    required this.orderIndex,
    required this.plannedDate,
    this.timeLabel = '',
    this.notes = '',
    this.travelMinutesFromPrev = 0,
    this.bufferMinutes = 15,
    this.cachedDirections,
  });

  final String id;
  final String tripId;
  final String placeId;
  final int orderIndex;
  final DateTime plannedDate;
  final String timeLabel;
  final String notes;
  final int travelMinutesFromPrev;
  final int bufferMinutes;
  final String? cachedDirections;

  TripStop copyWith({
    int? orderIndex,
    DateTime? plannedDate,
    String? timeLabel,
    String? notes,
    int? travelMinutesFromPrev,
    int? bufferMinutes,
    String? cachedDirections,
  }) {
    return TripStop(
      id: id,
      tripId: tripId,
      placeId: placeId,
      orderIndex: orderIndex ?? this.orderIndex,
      plannedDate: plannedDate ?? this.plannedDate,
      timeLabel: timeLabel ?? this.timeLabel,
      notes: notes ?? this.notes,
      travelMinutesFromPrev:
          travelMinutesFromPrev ?? this.travelMinutesFromPrev,
      bufferMinutes: bufferMinutes ?? this.bufferMinutes,
      cachedDirections: cachedDirections ?? this.cachedDirections,
    );
  }

  Map<String, Object?> toDbMap() => {
        'id': id,
        'trip_id': tripId,
        'place_id': placeId,
        'order_index': orderIndex,
        'planned_date': plannedDate.toIso8601String(),
        'time_label': timeLabel,
        'notes': notes,
        'travel_minutes_from_prev': travelMinutesFromPrev,
        'buffer_minutes': bufferMinutes,
        'cached_directions': cachedDirections,
      };

  factory TripStop.fromDbMap(Map<String, Object?> map) {
    return TripStop(
      id: map['id'] as String,
      tripId: map['trip_id'] as String,
      placeId: map['place_id'] as String,
      orderIndex: (map['order_index'] as num).toInt(),
      plannedDate: DateTime.tryParse((map['planned_date'] as String?) ?? '') ??
          DateTime.now(),
      timeLabel: (map['time_label'] as String?) ?? '',
      notes: (map['notes'] as String?) ?? '',
      travelMinutesFromPrev:
          (map['travel_minutes_from_prev'] as num?)?.toInt() ?? 0,
      bufferMinutes: (map['buffer_minutes'] as num?)?.toInt() ?? 15,
      cachedDirections: map['cached_directions'] as String?,
    );
  }
}

class Trip {
  const Trip({
    required this.id,
    required this.title,
    required this.destination,
    required this.startDate,
    required this.endDate,
    required this.defaultBufferMinutes,
    required this.savedOfflineAt,
    this.notes = '',
    this.isDemo = false,
    this.stops = const [],
  });

  final String id;
  final String title;
  final String destination;
  final DateTime startDate;
  final DateTime endDate;
  final int defaultBufferMinutes;
  final DateTime savedOfflineAt;
  final String notes;
  final bool isDemo;
  final List<TripStop> stops;

  int get totalTravelMinutes =>
      stops.fold(0, (sum, s) => sum + s.travelMinutesFromPrev);

  int get totalBufferMinutes => stops.length <= 1
      ? 0
      : stops.skip(1).fold(0, (sum, s) => sum + s.bufferMinutes);

  int get totalEstimatedMinutes => totalTravelMinutes + totalBufferMinutes;

  bool get isOfflineCacheStale =>
      DateTime.now().difference(savedOfflineAt).inDays > 7;

  Trip copyWith({
    String? title,
    String? destination,
    DateTime? startDate,
    DateTime? endDate,
    int? defaultBufferMinutes,
    DateTime? savedOfflineAt,
    String? notes,
    List<TripStop>? stops,
  }) {
    return Trip(
      id: id,
      title: title ?? this.title,
      destination: destination ?? this.destination,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      defaultBufferMinutes: defaultBufferMinutes ?? this.defaultBufferMinutes,
      savedOfflineAt: savedOfflineAt ?? this.savedOfflineAt,
      notes: notes ?? this.notes,
      isDemo: isDemo,
      stops: stops ?? this.stops,
    );
  }

  Map<String, Object?> toDbMap() => {
        'id': id,
        'title': title,
        'destination': destination,
        'start_date': startDate.toIso8601String(),
        'end_date': endDate.toIso8601String(),
        'default_buffer_minutes': defaultBufferMinutes,
        'saved_offline_at': savedOfflineAt.toIso8601String(),
        'notes': notes,
        'is_demo': isDemo ? 1 : 0,
      };

  factory Trip.fromDbMap(
    Map<String, Object?> map, {
    List<TripStop> stops = const [],
  }) {
    return Trip(
      id: map['id'] as String,
      title: map['title'] as String,
      destination: map['destination'] as String,
      startDate: DateTime.tryParse((map['start_date'] as String?) ?? '') ??
          DateTime.now(),
      endDate: DateTime.tryParse((map['end_date'] as String?) ?? '') ??
          DateTime.now(),
      defaultBufferMinutes:
          (map['default_buffer_minutes'] as num?)?.toInt() ?? 15,
      savedOfflineAt:
          DateTime.tryParse((map['saved_offline_at'] as String?) ?? '') ??
              DateTime.now(),
      notes: (map['notes'] as String?) ?? '',
      isDemo: ((map['is_demo'] as num?)?.toInt() ?? 0) == 1,
      stops: stops,
    );
  }
}
