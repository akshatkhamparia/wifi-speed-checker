import '../../data/models/enums.dart';

/// Single source of truth for rating thresholds and weights used by the app.
///
/// The production rating engine will live in the backend (scoring_service.py).
/// The app only needs the *display* thresholds (marker colours, suitability),
/// plus these weights so the sample-data generator mirrors the backend formula.
/// Keep this file in sync with the backend configuration.
abstract final class RatingConfig {
  // ---- Score bands (map marker colours) -----------------------------------
  static const int goodMin = 80;
  static const int fairMin = 60;

  static ScoreBand bandFor(int? score) {
    if (score == null) return ScoreBand.insufficient;
    if (score >= goodMin) return ScoreBand.good;
    if (score >= fairMin) return ScoreBand.fair;
    return ScoreBand.poor;
  }

  // ---- Venue metric weights (sum = 1.0) -----------------------------------
  static const double downloadWeight = 0.20;
  static const double uploadWeight = 0.15;
  static const double latencyWeight = 0.20;
  static const double jitterWeight = 0.15;
  static const double packetLossWeight = 0.15;
  static const double stabilityWeight = 0.15;

  // ---- Normalisation targets ----------------------------------------------
  /// Speeds at or above these score 100 (log-scaled below).
  static const double downloadExcellentMbps = 100;
  static const double uploadExcellentMbps = 50;

  /// Latency: ≤ excellent → 100, ≥ worst → 0, linear between.
  static const double latencyExcellentMs = 20;
  static const double latencyWorstMs = 300;
  static const double jitterExcellentMs = 5;
  static const double jitterWorstMs = 60;
  static const double packetLossExcellentPct = 0;
  static const double packetLossWorstPct = 5;

  // ---- City aggregation ----------------------------------------------------
  static const Map<CategoryGroup, double> categoryGroupWeights = {
    CategoryGroup.hotels: 0.35,
    CategoryGroup.cafesRestaurants: 0.35,
    CategoryGroup.coworking: 0.20,
    CategoryGroup.publicWifi: 0.10,
  };

  // ---- Minimum samples & recency -------------------------------------------
  /// A venue needs at least this many recent valid WiFi tests to get a score.
  static const int minValidTestsPerVenue = 3;

  /// Only tests from the last N days count as "recent".
  static const int recentWindowDays = 90;

  /// Recency weighting: a test's weight halves every N days.
  static const double recencyHalfLifeDays = 30;

  /// A time-of-day / history bucket needs this many tests to be charted.
  static const int minTestsPerTrendBucket = 3;

  // ---- Confidence thresholds -----------------------------------------------
  /// Venue level: valid tests / unique contributors.
  static const int venueHighTests = 20;
  static const int venueHighContributors = 5;
  static const int venueMediumTests = 8;

  /// City/area level: recent valid tests across rated venues.
  static const int aggregateHighTests = 100;
  static const int aggregateHighVenues = 5;
  static const int aggregateMediumTests = 30;

  // ---- Suitability (based on venue median metrics) -------------------------
  static const videoCall = SuitabilityThreshold(
    minDownload: 10,
    minUpload: 5,
    maxLatency: 100,
    maxJitter: 30,
    maxPacketLoss: 1,
  );
  static const remoteWork = SuitabilityThreshold(
    minDownload: 20,
    minUpload: 10,
    maxLatency: 80,
    maxJitter: 25,
    maxPacketLoss: 1,
  );
  static const streaming = SuitabilityThreshold(
    minDownload: 25,
    minUpload: 1,
    maxLatency: 200,
    maxJitter: 60,
    maxPacketLoss: 2,
  );
  static const browsing = SuitabilityThreshold(
    minDownload: 3,
    minUpload: 1,
    maxLatency: 250,
    maxJitter: 100,
    maxPacketLoss: 3,
  );
}

class SuitabilityThreshold {
  const SuitabilityThreshold({
    required this.minDownload,
    required this.minUpload,
    required this.maxLatency,
    required this.maxJitter,
    required this.maxPacketLoss,
  });

  final double minDownload;
  final double minUpload;
  final double maxLatency;
  final double maxJitter;
  final double maxPacketLoss;
}
