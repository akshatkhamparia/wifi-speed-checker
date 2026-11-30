import 'package:get/get.dart';

import '../../core/utils/load_state.dart';
import '../../data/models/summaries.dart';
import '../../data/repositories/discovery_repository.dart';
import '../../services/demo_settings_service.dart';

class AreaController extends GetxController {
  AreaController(this.areaId, this._repo, this._demo);

  final String areaId;
  final DiscoveryRepository _repo;
  final DemoSettingsService _demo;

  final state = LoadState<AreaDetail>();

  @override
  void onInit() {
    super.onInit();
    load();
    ever(_demo.showSampleData, (_) => load());
  }

  Future<void> load() => state.run(() => _repo.getArea(areaId));
}
