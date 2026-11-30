import 'package:get/get.dart';

import '../../core/utils/load_state.dart';
import '../../data/models/summaries.dart';
import '../../data/repositories/discovery_repository.dart';
import '../../services/demo_settings_service.dart';

enum HistoryView { daily, weekly, timeOfDay }

class VenueController extends GetxController {
  VenueController(this.venueId, this._repo, this._demo);

  final String venueId;
  final DiscoveryRepository _repo;
  final DemoSettingsService _demo;

  final state = LoadState<VenueDetail>();
  final historyView = HistoryView.daily.obs;

  @override
  void onInit() {
    super.onInit();
    load();
    ever(_demo.showSampleData, (_) => load());
  }

  Future<void> load() => state.run(() => _repo.getVenue(venueId));
}
