import 'enums.dart';

/// One raw speed-test record. Ratings are always derived from these, never stored on them.
class WifiTest {
  const WifiTest({
    required this.id,
    required this.venueId,
    required this.contributorId,
    required this.connectionType,
    required this.status,
    required this.testedAt,
    required this.testServer,
    this.downloadMbps,
    this.uploadMbps,
    this.latencyMs,
    this.jitterMs,
    this.packetLossPct,
    this.stabilityScore,
  });

  final String id;
  final String venueId;
  final String contributorId;
  final ConnectionType connectionType;
  final TestStatus status;

  /// Stored in UTC.
  final DateTime testedAt;
  final String testServer;

  final double? downloadMbps;
  final double? uploadMbps;
  final double? latencyMs;
  final double? jitterMs;
  final double? packetLossPct;

  /// Estimated stability (0–100) from repeated probes during the test.
  final double? stabilityScore;

  bool get countsTowardVenueRating => status == TestStatus.valid && connectionType == ConnectionType.wifi;
}
