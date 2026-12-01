import 'package:geolocator/geolocator.dart';
import 'package:meet_my_app_buyer/core/bd_districts.dart';

/// Result of trying to detect the buyer's district.
class DistrictDetection {
  final District? district;

  /// Why detection failed, for the user; null on success.
  final String? problem;

  const DistrictDetection.found(District this.district) : problem = null;
  const DistrictDetection.failed(String this.problem) : district = null;
}

/// Finds the buyer's district from an approximate location. The position is
/// turned into a district on the device and then discarded; only the
/// district name is ever sent to the server.
class LocationService {
  Future<DistrictDetection> detectDistrict() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return const DistrictDetection.failed('Location is turned off on this device. Choose your district instead.');
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        return const DistrictDetection.failed('Location permission was not given. Choose your district instead.');
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 20),
        ),
      );
      final district = nearestDistrict(position.latitude, position.longitude);
      if (district == null) {
        return const DistrictDetection.failed('Your location seems to be outside Bangladesh. Choose your district instead.');
      }
      return DistrictDetection.found(district);
    } catch (_) {
      return const DistrictDetection.failed('Could not get your location. Choose your district instead.');
    }
  }
}
