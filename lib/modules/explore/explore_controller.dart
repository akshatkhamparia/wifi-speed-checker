import 'package:flutter_map/flutter_map.dart';
import 'package:get/get.dart';
import 'package:latlong2/latlong.dart';

import '../../core/constants/rating_config.dart';
import '../../core/utils/load_state.dart';
import '../../data/models/enums.dart';
import '../../data/models/geography.dart';
import '../../data/models/summaries.dart';
import '../../data/repositories/discovery_repository.dart';
import '../../services/demo_settings_service.dart';
import '../../services/location_service.dart';

enum ScoreFilter {
  any('Any score', null),
  fair('${RatingConfig.fairMin}+', RatingConfig.fairMin),
  good('${RatingConfig.goodMin}+', RatingConfig.goodMin);

  const ScoreFilter(this.label, this.minScore);
  final String label;
  final int? minScore;
}

class ExploreController extends GetxController {
  ExploreController(this._repo, this._location, this._demo);

  final DiscoveryRepository _repo;
  final LocationService _location;
  final DemoSettingsService _demo;

  final mapController = MapController();
  final cities = <City>[].obs;
  final state = LoadState<List<VenueSummary>>();

  final cityId = ''.obs;
  final category = CategoryFilter.all.obs;
  final scoreFilter = ScoreFilter.any.obs;
  final showMap = true.obs;
  final selected = Rxn<VenueSummary>();

  bool _mapReady = false;

  @override
  void onInit() {
    super.onInit();
    cityId.value = _location.selectedCityId.value;
    load();
    ever(_demo.showSampleData, (_) => load());
    everAll([category, scoreFilter], (_) => load());
  }

  City? get city => cities.firstWhereOrNull((c) => c.id == cityId.value);

  LatLng get center => city == null ? const LatLng(19.0760, 72.8777) : LatLng(city!.latitude, city!.longitude);

  Future<void> load() async {
    selected.value = null;
    await state.run(() async {
      if (cities.isEmpty) cities.assignAll((await _repo.getCities()).map((c) => c.city));
      return _repo.getVenues(cityId: cityId.value, filter: category.value, minScore: scoreFilter.value.minScore);
    }, isEmpty: (v) => v.isEmpty);
  }

  void selectCity(String id) {
    if (id == cityId.value) return;
    cityId.value = id;
    if (_mapReady) mapController.move(center, 12);
    load();
  }

  void onMapReady() => _mapReady = true;

  void selectVenue(VenueSummary? venue) {
    selected.value = venue;
    if (venue != null && _mapReady) {
      mapController.move(LatLng(venue.venue.latitude, venue.venue.longitude), mapController.camera.zoom);
    }
  }

  @override
  void onClose() {
    mapController.dispose();
    super.onClose();
  }
}
