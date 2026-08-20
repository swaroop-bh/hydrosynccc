import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';

// ============================================================
// LOCATION SERVICE
// ============================================================

/// Custom exception thrown when location services (GPS) are disabled.
class LocationDisabledException implements Exception {
  final String message;
  LocationDisabledException(this.message);
  @override
  String toString() => message;
}

/// Custom exception thrown when location permissions are denied.
class LocationPermissionException implements Exception {
  final String message;
  LocationPermissionException(this.message);
  @override
  String toString() => message;
}

/// Service for handling GPS position capture, permission checks, and reverse geocoding.
class LocationService {
  LocationService._();

  /// Shared instance of [LocationService].
  static final LocationService instance = LocationService._();

  /// Captures current high-accuracy GPS position.
  /// Throws [LocationDisabledException] or [LocationPermissionException] on failure.
  Future<Position> getCurrentPosition() async {
    final bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw LocationDisabledException(
        'Location services (GPS) are disabled. Please turn on GPS in your device settings.',
      );
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied) {
      throw LocationPermissionException(
        'Location permission denied. Please grant location access to report issue location.',
      );
    }

    if (permission == LocationPermission.deniedForever) {
      throw LocationPermissionException(
        'Location permissions are permanently denied. Please enable location in system app settings.',
      );
    }

    return await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      ),
    );
  }

  /// Converts latitude and longitude coordinates into a human-readable street address.
  /// Returns null if reverse geocoding is unavailable or fails.
  Future<String?> getAddressFromCoordinates(double latitude, double longitude) async {
    try {
      final List<Placemark> placemarks = await placemarkFromCoordinates(
        latitude,
        longitude,
      );

      if (placemarks.isNotEmpty) {
        final Placemark place = placemarks.first;
        final List<String> addressParts = [];

        if (place.name != null && place.name!.isNotEmpty && place.name != place.street) {
          addressParts.add(place.name!);
        }
        if (place.street != null && place.street!.isNotEmpty) {
          addressParts.add(place.street!);
        }
        if (place.subLocality != null && place.subLocality!.isNotEmpty) {
          addressParts.add(place.subLocality!);
        }
        if (place.locality != null && place.locality!.isNotEmpty) {
          addressParts.add(place.locality!);
        }
        if (place.administrativeArea != null && place.administrativeArea!.isNotEmpty) {
          addressParts.add(place.administrativeArea!);
        }
        if (place.postalCode != null && place.postalCode!.isNotEmpty) {
          addressParts.add(place.postalCode!);
        }

        if (addressParts.isNotEmpty) {
          return addressParts.join(', ');
        }
      }
    } catch (_) {
      // Gracefully handle network/geocoding unavailability without crashing
    }
    return null;
  }
}
