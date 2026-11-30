import 'enums.dart';

/// Median metrics for a venue (or a single test). Any field may be missing.
class WifiMetrics {
  const WifiMetrics({
    this.downloadMbps,
    this.uploadMbps,
    this.latencyMs,
    this.jitterMs,
    this.packetLossPct,
    this.stabilityScore,
  });

  static const empty = WifiMetrics();

  final double? downloadMbps;
  final double? uploadMbps;
  final double? latencyMs;
  final double? jitterMs;
  final double? packetLossPct;
  final double? stabilityScore;

  bool get isEmpty =>
      downloadMbps == null &&
      uploadMbps == null &&
      latencyMs == null &&
      jitterMs == null &&
      packetLossPct == null &&
      stabilityScore == null;
}

class VenueRating {
  const VenueRating({
    required this.score,
    required this.metrics,
    required this.confidence,
    required this.validTestCount,
    required this.uniqueContributorCount,
    required this.excludedTestCount,
    this.lastTestedAt,
    this.isSample = false,
  });

  const VenueRating.insufficient()
    : score = null,
      metrics = WifiMetrics.empty,
      confidence = ConfidenceLevel.insufficient,
      validTestCount = 0,
      uniqueContributorCount = 0,
      excludedTestCount = 0,
      lastTestedAt = null,
      isSample = false;

  /// 0–100, or `null` when there is not enough valid data.
  final int? score;
  final WifiMetrics metrics;
  final ConfidenceLevel confidence;
  final int validTestCount;
  final int uniqueContributorCount;

  /// Mobile-data or failed tests that were recorded but not counted.
  final int excludedTestCount;
  final DateTime? lastTestedAt;
  final bool isSample;

  bool get hasScore => score != null;
}

/// Rating for a city or area, aggregated from venue-level scores.
class AggregateRating {
  const AggregateRating({
    required this.score,
    required this.confidence,
    required this.ratedVenueCount,
    required this.validTestCount,
    this.groupScores = const {},
    this.lastUpdatedAt,
    this.isSample = false,
  });

  const AggregateRating.insufficient()
    : score = null,
      confidence = ConfidenceLevel.insufficient,
      ratedVenueCount = 0,
      validTestCount = 0,
      groupScores = const {},
      lastUpdatedAt = null,
      isSample = false;

  final int? score;
  final ConfidenceLevel confidence;

  /// Venues with enough valid tests to be scored.
  final int ratedVenueCount;
  final int validTestCount;

  /// Category coverage. A missing key means no rated venues in that group.
  final Map<CategoryGroup, int> groupScores;
  final DateTime? lastUpdatedAt;
  final bool isSample;

  bool get hasScore => score != null;
}

/// One bar in a history / time-of-day chart.
class TrendPoint {
  const TrendPoint({required this.label, required this.score, required this.sampleCount});

  final String label;

  /// `null` when [sampleCount] is below the minimum for this bucket.
  final int? score;
  final int sampleCount;
}
