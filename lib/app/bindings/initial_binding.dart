import 'package:get/get.dart';

import '../../data/repositories/discovery_repository.dart';
import '../../data/repositories/sample_discovery_repository.dart';
import '../../services/auth_service.dart';
import '../../services/connectivity_service.dart';
import '../../services/demo_settings_service.dart';
import '../../services/favorites_service.dart';
import '../../services/location_service.dart';
import '../../services/speed_test_service.dart';

/// Registers app-wide services. Tests pass fakes via the optional parameters.
void registerDependencies({DiscoveryRepository? repository, SpeedTestService? speedTestService}) {
  final demo = Get.put(DemoSettingsService(), permanent: true);
  final auth = Get.put(AuthService(), permanent: true);
  Get.put(FavoritesService(auth), permanent: true);
  Get.put(LocationService(), permanent: true);
  Get.put(ConnectivityService(), permanent: true);

  // Swap for the API-backed repository once the backend exists (AppConfig.hasBackend).
  Get.put<DiscoveryRepository>(
    repository ??
        SampleDiscoveryRepository(
          showSampleData: () => demo.showSampleData.value,
          simulateErrors: () => demo.simulateErrors.value,
        ),
    permanent: true,
  );
  Get.put<SpeedTestService>(speedTestService ?? SimulatedSpeedTestService(), permanent: true);
}
