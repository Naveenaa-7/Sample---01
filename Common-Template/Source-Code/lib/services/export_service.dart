import 'dart:convert';

import 'package:intl/intl.dart';

import '../models/access_alert.dart';
import '../models/accessibility_profile.dart';
import '../models/place.dart';
import '../models/review.dart';
import '../models/trip.dart';

/// Builds privacy-safe shareable/printable itineraries and full JSON data exports.
class ExportService {
  static final DateFormat _dateFmt = DateFormat('d MMM yyyy');

  /// Formats a trip as readable printable/shareable text.
  /// By default ([includePreferences] = false), sensitive accessibility preferences
  /// are NOT included in the shared output.
  static String formatItineraryText({
    required Trip trip,
    required Map<String, Place> placesById,
    AccessibilityProfile? profile,
    bool includePreferences = false,
  }) {
    final buf = StringBuffer()
      ..writeln('AccessTrip Itinerary: ${trip.title}')
      ..writeln('Destination: ${trip.destination}')
      ..writeln(
        'Dates: ${_dateFmt.format(trip.startDate)} – ${_dateFmt.format(trip.endDate)}',
      )
      ..writeln(
        'Estimated travel: ${trip.totalTravelMinutes} min + ${trip.totalBufferMinutes} min buffer (${trip.totalEstimatedMinutes} min total)',
      )
      ..writeln(
        'Offline cache saved: ${_dateFmt.format(trip.savedOfflineAt)}${trip.isDemo ? " [DEMONSTRATION DATA]" : ""}',
      );

    if (includePreferences && profile != null) {
      buf
        ..writeln()
        ..writeln('Included Accessibility Preferences (user opted in):')
        ..writeln('- Step-free access: ${profile.stepFreeAccess.label}')
        ..writeln('- Mobility aid: ${profile.mobilityAid.label}')
        ..writeln('- Min doorway width: ${profile.minDoorWidthCm} cm')
        ..writeln('- Max gradient: ${profile.maxGradientPercent}%')
        ..writeln('- Accessible toilet: ${profile.accessibleToilet.label}')
        ..writeln('- Quiet spaces: ${profile.quietSpaces.label}')
        ..writeln('- Hearing assistance: ${profile.hearingAssistance.label}')
        ..writeln('- Visual assistance: ${profile.visualAssistance.label}');
    } else {
      buf.writeln('Privacy: Personal accessibility preferences omitted.');
    }

    if (trip.notes.trim().isNotEmpty) {
      buf
        ..writeln()
        ..writeln('Trip notes: ${trip.notes}');
    }

    buf
      ..writeln()
      ..writeln('Ordered Stops (${trip.stops.length}):');

    for (var i = 0; i < trip.stops.length; i++) {
      final stop = trip.stops[i];
      final place = placesById[stop.placeId];
      buf.writeln(
        '${i + 1}. ${place?.name ?? stop.placeId}'
        '${stop.timeLabel.isNotEmpty ? " at ${stop.timeLabel}" : ""}'
        ' (${_dateFmt.format(stop.plannedDate)})',
      );
      if (place != null) {
        buf.writeln(
          '   ${place.category.label} • ${place.address} • Status: ${place.verificationLabel.label} (Updated ${_dateFmt.format(place.lastUpdatedAt)})',
        );
      }
      if (i > 0) {
        buf.writeln(
          '   Travel: ~${stop.travelMinutesFromPrev} min + ${stop.bufferMinutes} min buffer',
        );
      }
      if (stop.cachedDirections != null && stop.cachedDirections!.isNotEmpty) {
        buf.writeln('   Directions: ${stop.cachedDirections}');
      }
      if (stop.notes.isNotEmpty) {
        buf.writeln('   Notes: ${stop.notes}');
      }
    }

    buf
      ..writeln()
      ..writeln(
        'Reminder: AccessTrip is a planning aid, not a guarantee. Confirm critical access details with venues and operators before travelling.',
      );

    return buf.toString();
  }

  /// Exports local user data as readable JSON for portability and transparency.
  static String exportLocalDataJson({
    required AccessibilityProfile profile,
    required List<Trip> trips,
    required List<CommunityReview> userReviews,
    required List<AccessChangeAlert> alerts,
  }) {
    final payload = {
      'app': 'AccessTrip',
      'exported_at': DateTime.now().toIso8601String(),
      'notice':
          'Personal accessibility profile contains no medical diagnosis. Location history is not recorded.',
      'accessibility_profile': profile.toDbMap(),
      'trips': trips
          .map((t) => {
                ...t.toDbMap(),
                'stops': t.stops.map((s) => s.toDbMap()).toList(),
              })
          .toList(),
      'community_reviews': userReviews.map((r) => r.toDbMap()).toList(),
      'alerts_count': alerts.length,
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }
}
