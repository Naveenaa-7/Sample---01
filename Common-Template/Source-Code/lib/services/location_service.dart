import 'package:geolocator/geolocator.dart';

enum LocationOutcomeStatus {
  success,
  serviceDisabled,
  permissionDenied,
  permissionDeniedForever,
  error,
}

class LocationOutcome {
  const LocationOutcome({
    required this.status,
    this.latitude,
    this.longitude,
    this.message,
  });

  final LocationOutcomeStatus status;
  final double? latitude;
  final double? longitude;
  final String? message;

  bool get isSuccess =>
      status == LocationOutcomeStatus.success &&
      latitude != null &&
      longitude != null;
}

/// On-demand location helper.
/// Never starts background tracking and never requests permissions automatically on launch.
class LocationService {
  const LocationService();

  Future<LocationOutcome> requestCurrentLocationOnce() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return const LocationOutcome(
          status: LocationOutcomeStatus.serviceDisabled,
          message:
              'Location services are turned off on this device. You can still search manually and pick any start point.',
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        return const LocationOutcome(
          status: LocationOutcomeStatus.permissionDenied,
          message:
              'Location permission was denied. AccessTrip works fully with manual district and stop selection.',
        );
      }

      if (permission == LocationPermission.deniedForever) {
        return const LocationOutcome(
          status: LocationOutcomeStatus.permissionDeniedForever,
          message:
              'Location permission is permanently denied in device settings. Open app settings to change it, or continue searching manually.',
        );
      }

      // Single-shot reading only — no continuous stream running in background.
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 10),
        ),
      );
      return LocationOutcome(
        status: LocationOutcomeStatus.success,
        latitude: position.latitude,
        longitude: position.longitude,
        message: 'One-time location reading captured (not stored in history).',
      );
    } catch (e) {
      return LocationOutcome(
        status: LocationOutcomeStatus.error,
        message:
            'Unable to obtain location right now. Please select a starting point manually.',
      );
    }
  }
}
