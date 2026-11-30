import 'dart:math' as math;

import 'package:get/get.dart';

import '../../core/constants/rating_config.dart';
import '../../core/utils/load_state.dart';
import '../../core/utils/suitability.dart';
import '../../data/models/enums.dart';
import '../../data/models/summaries.dart';
import '../../data/repositories/discovery_repository.dart';
import '../../services/demo_settings_service.dart';
import '../../services/location_service.dart';

class HomeData {
  const HomeData({
    required this.cities,
    required this.topCafes,
    required this.remoteWorkHotels,
    required this.recentlyTested,
    required this.nearby,
  });

  final List<CitySummary> cities;
  final List<VenueSummary> topCafes;
  final List<VenueSummary> remoteWorkHotels;
  final List<VenueSummary> recentlyTested;
  final List<VenueSummary> nearby;

  List<CitySummary> get ranked =>
      cities.where((c) => c.rating.hasScore).toList()..sort((a, b) => b.rating.score!.compareTo(a.rating.score!));

  List<CitySummary> get unranked => cities.where((c) => !c.rating.hasScore).toList();
}

class HomeController extends GetxController {
  HomeController(this._repo, this._location, this._demo);

  final DiscoveryRepository _repo;
  final LocationService _location;
  final DemoSettingsService _demo;

  final state = LoadState<HomeData>();
  static const _sectionSize = 8;

  @override
  void onInit() {
    super.onInit();
    load();
    ever(_demo.showSampleData, (_) => load());
    ever(_location.selectedCityId, (_) => load());
  }

  String get cityId => _location.selectedCityId.value;

  String get cityName =>
      state.data.value?.cities.firstWhereOrNull((c) => c.city.id == cityId)?.city.name ?? 'Choose city';

  void selectCity(String id) => _location.selectCity(id);

  Future<void> load() => state.run(() async {
    final results = await Future.wait([_repo.getCities(), _repo.getVenues()]);
    final cities = results[0] as List<CitySummary>;
    final venues = results[1] as List<VenueSummary>;
    final rated = venues.where((v) => v.rating.hasScore).toList();
    final city = cities.firstWhereOrNull((c) => c.city.id == cityId)?.city;

    final nearby = rated.where((v) => v.venue.cityId == cityId && v.rating.score! >= RatingConfig.fairMin).toList();
    if (city != null) {
      // Squared degrees is fine for ordering within one city.
      double dist(VenueSummary v) =>
          (math.pow(v.venue.latitude - city.latitude, 2) + math.pow(v.venue.longitude - city.longitude, 2)).toDouble();
      nearby.sort((a, b) => dist(a).compareTo(dist(b)));
    }

    return HomeData(
      cities: cities,
      topCafes: rated.where((v) => v.venue.category == VenueCategory.cafe).take(_sectionSize).toList(),
      remoteWorkHotels: rated
          .where(
            (v) =>
                v.venue.category.isHotel &&
                suitabilityFor(SuitabilityUse.remoteWork, v.rating.metrics) == Suitability.suitable,
          )
          .take(_sectionSize)
          .toList(),
      recentlyTested:
          (venues.where((v) => v.rating.lastTestedAt != null).toList()
                ..sort((a, b) => b.rating.lastTestedAt!.compareTo(a.rating.lastTestedAt!)))
              .take(_sectionSize)
              .toList(),
      nearby: nearby.take(_sectionSize).toList(),
    );
  });
}
