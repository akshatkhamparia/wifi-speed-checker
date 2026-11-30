import 'package:get/get.dart';

import '../../modules/area/area_controller.dart';
import '../../modules/area/area_view.dart';
import '../../modules/authentication/sign_in_controller.dart';
import '../../modules/authentication/sign_in_view.dart';
import '../../modules/city/city_controller.dart';
import '../../modules/city/city_view.dart';
import '../../modules/explore/explore_controller.dart';
import '../../modules/home/home_controller.dart';
import '../../modules/profile/profile_controller.dart';
import '../../modules/search/search_controller.dart';
import '../../modules/search/search_view.dart';
import '../../modules/shell/shell_controller.dart';
import '../../modules/shell/shell_view.dart';
import '../../modules/speed_test/speed_test_controller.dart';
import '../../modules/venue/venue_controller.dart';
import '../../modules/venue/venue_view.dart';
import 'app_routes.dart';

abstract final class AppPages {
  static final pages = <GetPage<dynamic>>[
    GetPage(
      name: Routes.shell,
      page: () => const ShellView(),
      binding: BindingsBuilder(() {
        Get.put(ShellController());
        Get.lazyPut(() => HomeController(Get.find(), Get.find(), Get.find()));
        Get.lazyPut(() => ExploreController(Get.find(), Get.find(), Get.find()));
        Get.lazyPut(() => SpeedTestController(Get.find(), Get.find(), Get.find(), Get.find()));
        Get.lazyPut(() => ProfileController());
      }),
    ),
    // Detail pages read their entity id from route arguments and tag the
    // controller with it, so the same page type can be stacked.
    GetPage(
      name: Routes.city,
      page: () => CityView(cityId: Get.arguments as String),
      binding: BindingsBuilder(() {
        final id = Get.arguments as String;
        Get.put(CityController(id, Get.find(), Get.find()), tag: id);
      }),
    ),
    GetPage(
      name: Routes.area,
      page: () => AreaView(areaId: Get.arguments as String),
      binding: BindingsBuilder(() {
        final id = Get.arguments as String;
        Get.put(AreaController(id, Get.find(), Get.find()), tag: id);
      }),
    ),
    GetPage(
      name: Routes.venue,
      page: () => VenueView(venueId: Get.arguments as String),
      binding: BindingsBuilder(() {
        final id = Get.arguments as String;
        Get.put(VenueController(id, Get.find(), Get.find()), tag: id);
      }),
    ),
    GetPage(
      name: Routes.search,
      page: () => const SearchView(),
      binding: BindingsBuilder(() {
        Get.put(AppSearchController(Get.find()));
      }),
    ),
    GetPage(
      name: Routes.signIn,
      page: () => const SignInView(),
      fullscreenDialog: true,
      binding: BindingsBuilder(() {
        Get.put(SignInController(Get.find()));
      }),
    ),
  ];
}
