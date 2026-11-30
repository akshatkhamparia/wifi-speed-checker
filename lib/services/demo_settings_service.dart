import 'package:get/get.dart';

/// Development-only switches for the static build.
///
/// * [showSampleData] — when off, the app shows its true empty state (no
///   measurements anywhere), which is what launch day looks like.
/// * [simulateErrors] — makes every data request fail, to review error/retry UI.
class DemoSettingsService extends GetxService {
  final showSampleData = true.obs;
  final simulateErrors = false.obs;
}
