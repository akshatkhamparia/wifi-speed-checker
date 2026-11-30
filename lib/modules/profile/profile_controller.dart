import 'package:get/get.dart';

/// Local-only notification preferences until FCM + backend exist.
class ProfileController extends GetxController {
  final notifySavedPlaces = true.obs;
  final notifyNearbyVenues = false.obs;
}
