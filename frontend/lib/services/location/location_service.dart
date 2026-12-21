import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import '../../core/errors/app_exception.dart';

class GeoPointResult {
  const GeoPointResult({required this.latitude, required this.longitude});

  final double latitude;
  final double longitude;
}

class LocationService {
  Future<GeoPointResult> getCurrentLocation() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw const AppException(
        message: 'Location services are disabled. Please enable GPS and retry.',
        errorCode: 'LOCATION_DISABLED',
      );
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw const AppException(
        message: 'Location permission denied. Please grant permission to capture GPS.',
        errorCode: 'PERMISSION_DENIED',
      );
    }
    if (permission == LocationPermission.deniedForever) {
      throw const AppException(
        message: 'Location permission is permanently denied. Enable it in settings.',
        errorCode: 'PERMISSION_DENIED_FOREVER',
      );
    }

    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      ),
    );

    return GeoPointResult(
      latitude: position.latitude,
      longitude: position.longitude,
    );
  }
}

final locationServiceProvider = Provider<LocationService>(
  (ref) => LocationService(),
);
