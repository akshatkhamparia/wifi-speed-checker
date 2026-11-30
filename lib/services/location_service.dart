import 'package:get/get.dart';

/// The user's current city.
///
/// The static build has no GPS: the city is chosen manually and defaults to
/// Mumbai. A Geolocator-based implementation (with permission handling) will
/// set [selectedCityId] from the device location and [hasGpsFix] to true.
class LocationService extends GetxService {
  final selectedCityId = 'mumbai'.obs;
  final hasGpsFix = false.obs;

  void selectCity(String cityId) => selectedCityId.value = cityId;
}
