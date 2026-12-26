import 'dart:typed_data';

import 'package:accesstrip/data/database_helper.dart';
import 'package:accesstrip/data/demo_seed_data.dart';
import 'package:accesstrip/data/migrations.dart';
import 'package:accesstrip/models/accessibility_evidence.dart';
import 'package:accesstrip/models/accessibility_profile.dart';
import 'package:accesstrip/models/trip.dart';
import 'package:accesstrip/repositories/place_repository.dart';
import 'package:accesstrip/repositories/review_repository.dart';
import 'package:accesstrip/repositories/trip_repository.dart';
import 'package:accesstrip/services/export_service.dart';
import 'package:accesstrip/services/metadata_stripper_service.dart';
import 'package:accesstrip/state/review_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  group('SQLite persistence & migrations', () {
    test('seeds demo records and persists trip updates', () async {
      final db = await databaseFactoryFfi.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(
          version: DatabaseMigrations.currentVersion,
          onCreate: DatabaseMigrations.onCreate,
          onUpgrade: DatabaseMigrations.onUpgrade,
        ),
      );
      final helper = await DatabaseHelper.openForTest(db);
      final placeRepo = PlaceRepository(dbHelper: helper);
      final tripRepo = TripRepository(dbHelper: helper);

      final places = await placeRepo.getAllPlaces();
      expect(places.length, DemoSeedData.places().length);
      expect(places.every((p) => p.isDemo), isTrue);

      final customTrip = Trip(
        id: 'trip_test_1',
        title: 'Test Accessible Trip',
        destination: 'Harbourview District (Demo)',
        startDate: DateTime(2026, 12, 24),
        endDate: DateTime(2026, 12, 25),
        defaultBufferMinutes: 20,
        savedOfflineAt: DateTime(2026, 12, 23),
        stops: [
          TripStop(
            id: 's1',
            tripId: 'trip_test_1',
            placeId: 'place_central_station',
            orderIndex: 0,
            plannedDate: DateTime(2026, 12, 24),
          ),
          TripStop(
            id: 's2',
            tripId: 'trip_test_1',
            placeId: 'place_museum',
            orderIndex: 1,
            plannedDate: DateTime(2026, 12, 24),
            travelMinutesFromPrev: 12,
            bufferMinutes: 20,
          ),
        ],
      );
      await tripRepo.upsertTrip(customTrip);
      final loaded = await tripRepo.getAllTrips();
      final match = loaded.firstWhere((t) => t.id == 'trip_test_1');
      expect(match.stops.length, 2);
      expect(match.totalTravelMinutes, 12);
      expect(match.totalBufferMinutes, 20);
      expect(match.totalEstimatedMinutes, 32);

      await db.close();
    });
  });

  group('Privacy-safe export', () {
    test('omits sensitive preferences by default and includes only on opt-in',
        () {
      final placesById = {for (final p in DemoSeedData.places()) p.id: p};
      final trip = DemoSeedData.trips().first;
      const profile = AccessibilityProfile(
        mobilityAid: MobilityAidType.powerWheelchair,
        minDoorWidthCm: 90,
      );

      final defaultExport = ExportService.formatItineraryText(
        trip: trip,
        placesById: placesById,
        profile: profile,
      );
      expect(defaultExport, contains('preferences omitted'));
      expect(defaultExport, isNot(contains('Power wheelchair')));

      final optInExport = ExportService.formatItineraryText(
        trip: trip,
        placesById: placesById,
        profile: profile,
        includePreferences: true,
      );
      expect(optInExport, contains('Power wheelchair'));
      expect(optInExport, contains('90 cm'));
    });
  });

  group('Review validation & metadata stripping', () {
    test('rejects short comment, missing photo consent, and future visit date',
        () async {
      final db = await databaseFactoryFfi.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(
          version: DatabaseMigrations.currentVersion,
          onCreate: DatabaseMigrations.onCreate,
        ),
      );
      final helper = await DatabaseHelper.openForTest(db);
      final ctrl =
          ReviewController(repository: ReviewRepository(dbHelper: helper));

      final shortErr = await ctrl.submitReview(
        placeId: 'place_museum',
        placeName: 'Maritime Science Gallery',
        authorDisplayName: 'Test',
        feature: AccessibilityFeature.lift,
        observedStatus: EvidenceStatus.reportedAvailable,
        rating: 4,
        visitDate: DateTime(2026, 12, 20),
        comment: 'Too short',
        isFirsthandReport: true,
        hasPhoto: false,
        photoConsentGiven: false,
        metadataStripped: true,
      );
      expect(shortErr, isNotNull);

      final consentErr = await ctrl.submitReview(
        placeId: 'place_museum',
        placeName: 'Maritime Science Gallery',
        authorDisplayName: 'Test',
        feature: AccessibilityFeature.lift,
        observedStatus: EvidenceStatus.reportedAvailable,
        rating: 4,
        visitDate: DateTime(2026, 12, 20),
        comment: 'Wide lift with working audio announcements.',
        isFirsthandReport: true,
        hasPhoto: true,
        photoConsentGiven: false,
        metadataStripped: true,
      );
      expect(consentErr, contains('consent'));

      final futureErr = await ctrl.submitReview(
        placeId: 'place_museum',
        placeName: 'Maritime Science Gallery',
        authorDisplayName: 'Test',
        feature: AccessibilityFeature.lift,
        observedStatus: EvidenceStatus.reportedAvailable,
        rating: 4,
        visitDate: DateTime.now().add(const Duration(days: 5)),
        comment: 'Wide lift with working audio announcements.',
        isFirsthandReport: true,
        hasPhoto: false,
        photoConsentGiven: false,
        metadataStripped: true,
      );
      expect(futureErr, contains('future'));

      final okErr = await ctrl.submitReview(
        placeId: 'place_museum',
        placeName: 'Maritime Science Gallery',
        authorDisplayName: '',
        feature: AccessibilityFeature.lift,
        observedStatus: EvidenceStatus.reportedAvailable,
        rating: 5,
        visitDate: DateTime.now().subtract(const Duration(days: 1)),
        comment: 'Wide lift with clear floor announcement and buttons.',
        isFirsthandReport: true,
        hasPhoto: false,
        photoConsentGiven: false,
        metadataStripped: true,
      );
      expect(okErr, isNull);
      expect(ctrl.userSubmittedReviews.length, 1);

      await db.close();
    });

    test('strips metadata by re-encoding image to clean JPEG', () {
      const stripper = MetadataStripperService();
      final sourceImg = img.Image(width: 24, height: 24);
      img.fill(sourceImg, color: img.ColorRgb8(11, 110, 105));
      final rawBytes = Uint8List.fromList(img.encodePng(sourceImg));

      final result = stripper.stripMetadata(rawBytes);
      expect(result.success, isTrue);
      expect(result.strippedSizeBytes, greaterThan(0));
      final decoded = img.decodeJpg(result.bytes);
      expect(decoded, isNotNull);
      expect(decoded!.exif.isEmpty, isTrue);
    });
  });
}
