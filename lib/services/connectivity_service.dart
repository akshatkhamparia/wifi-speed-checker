import 'package:get/get.dart';

import '../data/models/enums.dart';

/// Current network connection type.
///
/// SIMULATED in the static build — the type can be switched from the Test
/// screen so both the WiFi and mobile-data flows can be reviewed. Replace with
/// a platform implementation (e.g. connectivity_plus) in Phase 4.
class ConnectivityService extends GetxService {
  final current = ConnectionType.wifi.obs;

  bool get isSimulated => true;

  void simulate(ConnectionType type) => current.value = type;
}
