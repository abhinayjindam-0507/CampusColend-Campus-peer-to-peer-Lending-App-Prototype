import 'package:geolocator/geolocator.dart';

enum GpsFetchStatus {
  success,
  serviceDisabled,
  permissionDenied,
  permissionDeniedForever,
  error,
}

class GpsLocationResult {
  final GpsFetchStatus status;
  final double? latitude;
  final double? longitude;
  final double? accuracyMeters;
  final bool isSimulated;
  final String message;

  const GpsLocationResult({
    required this.status,
    this.latitude,
    this.longitude,
    this.accuracyMeters,
    this.isSimulated = false,
    required this.message,
  });

  bool get hasCoordinates => latitude != null && longitude != null;
}

class LocationService {
  /// Fetches real device GPS coordinates using Geolocator with full permission & service checks.
  static Future<GpsLocationResult> getCurrentLocation({
    Duration timeout = const Duration(seconds: 12),
  }) async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return const GpsLocationResult(
          status: GpsFetchStatus.serviceDisabled,
          message: 'GPS location services are turned off. Please enable Location on your device.',
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return const GpsLocationResult(
            status: GpsFetchStatus.permissionDenied,
            message: 'Location permission denied. Allow Location access to verify Safe Hub proximity.',
          );
        }
      }

      if (permission == LocationPermission.deniedForever) {
        return const GpsLocationResult(
          status: GpsFetchStatus.permissionDeniedForever,
          message: 'Location permission permanently denied. Enable it in App Settings.',
        );
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: LocationAccuracy.best,
          timeLimit: timeout,
        ),
      );

      return GpsLocationResult(
        status: GpsFetchStatus.success,
        latitude: position.latitude,
        longitude: position.longitude,
        accuracyMeters: position.accuracy,
        isSimulated: false,
        message: 'Live GPS locked (±${position.accuracy.toStringAsFixed(0)}m accuracy)',
      );
    } catch (e) {
      // Fallback to last known position if fresh fix timed out
      try {
        final lastKnown = await Geolocator.getLastKnownPosition();
        if (lastKnown != null) {
          return GpsLocationResult(
            status: GpsFetchStatus.success,
            latitude: lastKnown.latitude,
            longitude: lastKnown.longitude,
            accuracyMeters: lastKnown.accuracy,
            isSimulated: false,
            message: 'Last known GPS fix (±${lastKnown.accuracy.toStringAsFixed(0)}m)',
          );
        }
      } catch (_) {
        // Ignore secondary failure and report primary error below
      }
      return GpsLocationResult(
        status: GpsFetchStatus.error,
        message: 'Unable to lock GPS right now: $e',
      );
    }
  }

  static Future<bool> openLocationSettings() => Geolocator.openLocationSettings();

  static Future<bool> openAppSettings() => Geolocator.openAppSettings();
}
