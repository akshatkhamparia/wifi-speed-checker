import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../speed_test/speed_test_controller.dart';

enum AppTab { home, explore, test, saved, profile }

class ShellController extends GetxController {
  final current = AppTab.home.obs;

  /// Tabs are built on first visit (and then kept alive).
  final visited = <AppTab>{AppTab.home}.obs;

  void select(AppTab tab) {
    visited.add(tab);
    current.value = tab;
  }

  /// Returns to the shell and opens the Test tab, optionally preselecting a venue.
  void openSpeedTest({String? venueId}) {
    Get.until((route) => route.settings.name == Routes.shell);
    select(AppTab.test);
    if (venueId != null) Get.find<SpeedTestController>().selectVenueById(venueId);
  }
}
