import 'dart:async';
import 'dart:math' as math;

import '../data/models/enums.dart';

enum SpeedTestPhase {
  preparing('Connecting to test server'),
  latency('Measuring latency'),
  download('Testing download'),
  upload('Testing upload'),
  packetLoss('Checking packet loss & stability');

  const SpeedTestPhase(this.label);
  final String label;
}

class SpeedTestProgress {
  const SpeedTestProgress({required this.phase, required this.overall, this.liveValue, this.result});

  final SpeedTestPhase phase;

  /// 0–1 across the whole test.
  final double overall;

  /// Current reading for the phase: Mbps (download/upload) or ms (latency).
  final double? liveValue;

  /// Set on the final event.
  final SpeedTestResult? result;
}

class SpeedTestResult {
  const SpeedTestResult({
    required this.downloadMbps,
    required this.uploadMbps,
    required this.latencyMs,
    required this.jitterMs,
    required this.packetLossPct,
    required this.stabilityScore,
    required this.connectionType,
    required this.testServer,
    required this.testedAt,
    required this.isSimulated,
  });

  final double downloadMbps;
  final double uploadMbps;
  final double latencyMs;
  final double jitterMs;
  final double packetLossPct;
  final double stabilityScore;
  final ConnectionType connectionType;
  final String testServer;
  final DateTime testedAt;
  final bool isSimulated;
}

/// Runs a speed test and streams progress.
///
/// The real implementation (Phase 4) will open a server-issued test session
/// (`POST /api/v1/wifi-tests/start`), download/upload against controlled
/// endpoints, and compute latency (median RTT), jitter (mean absolute
/// difference of successive RTTs) and packet loss (sequence probes).
abstract interface class SpeedTestService {
  Stream<SpeedTestProgress> run({required ConnectionType connection});
}

/// SIMULATED speed test — produces plausible random numbers. Not a measurement.
class SimulatedSpeedTestService implements SpeedTestService {
  SimulatedSpeedTestService({this.tick = const Duration(milliseconds: 80), math.Random? random})
    : _rnd = random ?? math.Random();

  final Duration tick;
  final math.Random _rnd;

  static const _ticksPerPhase = {
    SpeedTestPhase.preparing: 8,
    SpeedTestPhase.latency: 16,
    SpeedTestPhase.download: 40,
    SpeedTestPhase.upload: 34,
    SpeedTestPhase.packetLoss: 16,
  };

  @override
  Stream<SpeedTestProgress> run({required ConnectionType connection}) async* {
    final wifi = connection == ConnectionType.wifi;
    double pick(double min, double max) => min + _rnd.nextDouble() * (max - min);
    final target = (
      down: wifi ? pick(25, 160) : pick(8, 45),
      up: wifi ? pick(10, 90) : pick(3, 18),
      lat: wifi ? pick(8, 45) : pick(35, 90),
    );
    final rtts = <double>[];
    final total = _ticksPerPhase.values.reduce((a, b) => a + b);
    var done = 0;

    for (final phase in SpeedTestPhase.values) {
      final n = _ticksPerPhase[phase]!;
      for (var i = 0; i < n; i++) {
        await Future<void>.delayed(tick);
        done++;
        final ramp = math.min(1.0, (i + 1) / (n * 0.4));
        final live = switch (phase) {
          SpeedTestPhase.latency => () {
            final rtt = target.lat * pick(0.8, 1.35);
            rtts.add(rtt);
            return rtt;
          }(),
          SpeedTestPhase.download => target.down * ramp * pick(0.9, 1.08),
          SpeedTestPhase.upload => target.up * ramp * pick(0.9, 1.08),
          _ => null,
        };
        yield SpeedTestProgress(phase: phase, overall: done / total, liveValue: live);
      }
    }

    rtts.sort();
    final median = rtts[rtts.length ~/ 2];
    var diffSum = 0.0;
    for (var i = 1; i < rtts.length; i++) {
      diffSum += (rtts[i] - rtts[i - 1]).abs();
    }
    double r1(double v) => (v * 10).round() / 10;

    yield SpeedTestProgress(
      phase: SpeedTestPhase.packetLoss,
      overall: 1,
      result: SpeedTestResult(
        downloadMbps: r1(target.down),
        uploadMbps: r1(target.up),
        latencyMs: r1(median),
        jitterMs: r1(diffSum / (rtts.length - 1)),
        packetLossPct: r1(_rnd.nextDouble() < 0.7 ? 0 : pick(0.1, wifi ? 1.2 : 2.5)),
        stabilityScore: r1(wifi ? pick(78, 99) : pick(60, 90)),
        connectionType: connection,
        testServer: 'Simulated (no test server)',
        testedAt: DateTime.now().toUtc(),
        isSimulated: true,
      ),
    );
  }
}
