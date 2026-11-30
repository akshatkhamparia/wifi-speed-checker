import 'package:get/get.dart';

abstract final class Routes {
  static const shell = '/';
  static const city = '/city';
  static const area = '/area';
  static const venue = '/venue';
  static const search = '/search';
  static const signIn = '/sign-in';
}

/// Typed navigation helpers. Route arguments are entity ids.
abstract final class AppNav {
  static Future<void>? city(String cityId) => Get.toNamed(Routes.city, arguments: cityId, preventDuplicates: false);
  static Future<void>? area(String areaId) => Get.toNamed(Routes.area, arguments: areaId, preventDuplicates: false);
  static Future<void>? venue(String venueId) => Get.toNamed(Routes.venue, arguments: venueId, preventDuplicates: false);
  static Future<void>? search() => Get.toNamed(Routes.search);
  static Future<void>? signIn() => Get.toNamed(Routes.signIn);
}
