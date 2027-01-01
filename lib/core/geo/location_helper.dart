import 'package:geolocator/geolocator.dart';

import 'geo_point.dart';

/// Reason why a location lookup could not complete.
enum LocationFailureReason {
  permissionDenied,
  permissionDeniedForever,
  serviceDisabled,
  unavailable,
}

/// Result of requesting the device's current GPS position.
class LocationRequestResult {
  final GeoPoint? point;
  final LocationFailureReason? failure;

  const LocationRequestResult._({this.point, this.failure});

  const LocationRequestResult.success(GeoPoint point) : this._(point: point);
  const LocationRequestResult.failed(LocationFailureReason reason)
      : this._(failure: reason);
}

/// Ensures runtime location permission is granted, prompting the OS dialog
/// when possible and opening App Settings when permanently denied.
Future<LocationFailureReason?> ensureLocationPermission() async {
  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  if (permission == LocationPermission.deniedForever) {
    await Geolocator.openAppSettings();
    return LocationFailureReason.permissionDeniedForever;
  }
  if (permission == LocationPermission.denied) {
    return LocationFailureReason.permissionDenied;
  }
  return null;
}

/// Requests the current GPS coordinate while allowing `geolocator_android` to
/// trigger Google Play Services' native "Turn on device location" dialog when
/// GPS is off. Falls back to opening system Location Settings if needed.
Future<LocationRequestResult> requestCurrentLocation() async {
  final permissionFailure = await ensureLocationPermission();
  if (permissionFailure != null) {
    return LocationRequestResult.failed(permissionFailure);
  }

  try {
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      ),
    );
    return LocationRequestResult.success(
      GeoPoint(position.latitude, position.longitude),
    );
  } on LocationServiceDisabledException {
    await Geolocator.openLocationSettings();
    return const LocationRequestResult.failed(
      LocationFailureReason.serviceDisabled,
    );
  } on PermissionDeniedException {
    return const LocationRequestResult.failed(
      LocationFailureReason.permissionDenied,
    );
  } catch (_) {
    return const LocationRequestResult.failed(
      LocationFailureReason.unavailable,
    );
  }
}

/// Localized, actionable error message for a [LocationFailureReason].
String locationFailureMessage(
  LocationFailureReason reason, {
  required bool isBn,
}) {
  switch (reason) {
    case LocationFailureReason.permissionDenied:
      return isBn
          ? 'লোকেশন অনুমতি দেওয়া হয়নি'
          : 'Location permission was denied';
    case LocationFailureReason.permissionDeniedForever:
      return isBn
          ? 'সেটিংস থেকে লোকেশন অনুমতি চালু করুন'
          : 'Enable location permission in app settings';
    case LocationFailureReason.serviceDisabled:
      return isBn
          ? 'সেটিংস থেকে ডিভাইসের লোকেশন (GPS) চালু করুন'
          : 'Turn on device location in Settings';
    case LocationFailureReason.unavailable:
      return isBn
          ? 'বর্তমান অবস্থান পাওয়া যায়নি'
          : 'Could not get current location';
  }
}
