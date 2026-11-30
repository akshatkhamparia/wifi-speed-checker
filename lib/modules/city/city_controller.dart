import 'package:get/get.dart';

import '../../core/utils/load_state.dart';
import '../../data/models/enums.dart';
import '../../data/models/summaries.dart';
import '../../data/repositories/discovery_repository.dart';
import '../../services/demo_settings_service.dart';

class CityController extends GetxController {
  CityController(this.cityId, this._repo, this._demo);

  final String cityId;
  final DiscoveryRepository _repo;
  final DemoSettingsService _demo;

  final state = LoadState<CityDetail>();
  final filter = CategoryFilter.all.obs;

  @override
  void onInit() {
    super.onInit();
    load();
    ever(_demo.showSampleData, (_) => load());
  }

  Future<void> load() => state.run(() => _repo.getCity(cityId));

  List<VenueSummary> get filteredVenues =>
      state.data.value?.venues.where((v) => filter.value.matches(v.venue.category)).toList() ?? const [];
}
