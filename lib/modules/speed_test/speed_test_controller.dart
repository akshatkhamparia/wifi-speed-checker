import 'dart:async';

import 'package:get/get.dart';

import '../../core/utils/load_state.dart';
import '../../data/models/enums.dart';
import '../../data/models/summaries.dart';
import '../../data/repositories/discovery_repository.dart';
import '../../services/connectivity_service.dart';
import '../../services/location_service.dart';
import '../../services/speed_test_service.dart';

enum TestStage { setup, running, done, failed }

/// Whether a finished test could count toward the selected venue's rating.
class Eligibility {
  const Eligibility(this.counts, this.reasons);

  final bool counts;
  final List<String> reasons;
}

class SpeedTestController extends GetxController {
  SpeedTestController(this._service, this._connectivity, this._repo, this._location);

  final SpeedTestService _service;
  final ConnectivityService _connectivity;
  final DiscoveryRepository _repo;
  final LocationService _location;

  final stage = TestStage.setup.obs;
  final progress = Rxn<SpeedTestProgress>();
  final result = Rxn<SpeedTestResult>();
  final selectedVenue = Rxn<VenueSummary>();
  final locationConsent = false.obs;

  /// Final reading of each phase, shown as the test advances.
  final latencyLive = RxnDouble();
  final downloadLive = RxnDouble();
  final uploadLive = RxnDouble();

  /// Venues offered in the picker (current city).
  final venues = LoadState<List<VenueSummary>>();

  StreamSubscription<SpeedTestProgress>? _sub;

  Rx<ConnectionType> get connection => _connectivity.current;
  bool get connectionIsSimulated => _connectivity.isSimulated;

  void simulateConnection(ConnectionType type) => _connectivity.simulate(type);

  Future<void> loadVenues() =>
      venues.run(() => _repo.getVenues(cityId: _location.selectedCityId.value), isEmpty: (v) => v.isEmpty);

  Future<void> selectVenueById(String venueId) async {
    if (stage.value == TestStage.running) return;
    reset();
    try {
      selectedVenue.value = (await _repo.getVenue(venueId)).summary;
    } on RepositoryException {
      selectedVenue.value = null;
    }
  }

  void start() {
    if (connection.value == ConnectionType.none) return;
    _sub?.cancel();
    result.value = null;
    progress.value = null;
    latencyLive.value = downloadLive.value = uploadLive.value = null;
    stage.value = TestStage.running;
    _sub = _service.run(connection: connection.value).listen((p) {
      progress.value = p;
      switch (p.phase) {
        case SpeedTestPhase.latency:
          latencyLive.value = p.liveValue ?? latencyLive.value;
        case SpeedTestPhase.download:
          downloadLive.value = p.liveValue ?? downloadLive.value;
        case SpeedTestPhase.upload:
          uploadLive.value = p.liveValue ?? uploadLive.value;
        case SpeedTestPhase.preparing || SpeedTestPhase.packetLoss:
          break;
      }
      if (p.result != null) {
        result.value = p.result;
        latencyLive.value = p.result!.latencyMs;
        downloadLive.value = p.result!.downloadMbps;
        uploadLive.value = p.result!.uploadMbps;
        stage.value = TestStage.done;
      }
    }, onError: (Object _) => stage.value = TestStage.failed);
  }

  void cancel() {
    _sub?.cancel();
    _sub = null;
    stage.value = TestStage.setup;
    progress.value = null;
  }

  void reset() {
    cancel();
    result.value = null;
  }

  /// Mirrors the server-side rules; the backend makes the final decision.
  Eligibility get eligibility {
    final r = result.value;
    final reasons = <String>[];
    if (r == null) return const Eligibility(false, []);
    if (r.connectionType != ConnectionType.wifi) {
      reasons.add('Taken on mobile data — only WiFi tests count toward venue ratings.');
    }
    if (selectedVenue.value == null) {
      reasons.add('No venue selected — this is a personal test only.');
    }
    if (!locationConsent.value) {
      reasons.add('Location not attached — the test can\'t be matched to the venue.');
    }
    if (r.isSimulated) {
      reasons.add('Simulated result — this preview build has no test server.');
    }
    return Eligibility(reasons.isEmpty, reasons);
  }

  @override
  void onClose() {
    _sub?.cancel();
    super.onClose();
  }
}
