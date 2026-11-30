import 'dart:math' as math;

import '../../core/constants/rating_config.dart';
import '../../core/utils/ist.dart';
import '../models/enums.dart';
import '../models/ratings.dart';
import '../models/venue.dart';
import '../models/wifi_test.dart';

/// SAMPLE-DATA ONLY.
///
/// Mirrors the blueprint's scoring model so the bundled sample dataset is
/// internally consistent (scores agree with the metrics shown). In production
/// ratings are computed by the backend; the app must never compute ratings for
/// real measurements on-device.
abstract final class SampleRatingEngine {
  // ---------------------------------------------------------------- normalise

  /// Log-scaled so the first Mbps matter most; ≥ target → 100.
  static double? normalizeSpeed(double? mbps, double target) {
    if (mbps == null) return null;
    if (mbps <= 0) return 0;
    final s = math.log(1 + mbps) / math.log(1 + target) * 100;
    return s.clamp(0, 100).toDouble();
  }

  /// Lower is better: ≤ best → 100, ≥ worst → 0, linear between.
  static double? normalizeInverse(double? value, double best, double worst) {
    if (value == null) return null;
    if (value <= best) return 100;
    if (value >= worst) return 0;
    return (1 - (value - best) / (worst - best)) * 100;
  }

  /// Weighted score for one set of metrics. Missing metrics are excluded and
  /// the remaining weights renormalised — never treated as perfect. Returns
  /// `null` if download or latency is missing (too little to score).
  static double? scoreMetrics(WifiMetrics m) {
    if (m.downloadMbps == null || m.latencyMs == null) return null;
    final parts = <(double?, double)>[
      (normalizeSpeed(m.downloadMbps, RatingConfig.downloadExcellentMbps), RatingConfig.downloadWeight),
      (normalizeSpeed(m.uploadMbps, RatingConfig.uploadExcellentMbps), RatingConfig.uploadWeight),
      (
        normalizeInverse(m.latencyMs, RatingConfig.latencyExcellentMs, RatingConfig.latencyWorstMs),
        RatingConfig.latencyWeight,
      ),
      (
        normalizeInverse(m.jitterMs, RatingConfig.jitterExcellentMs, RatingConfig.jitterWorstMs),
        RatingConfig.jitterWeight,
      ),
      (
        normalizeInverse(m.packetLossPct, RatingConfig.packetLossExcellentPct, RatingConfig.packetLossWorstPct),
        RatingConfig.packetLossWeight,
      ),
      (m.stabilityScore?.clamp(0, 100).toDouble(), RatingConfig.stabilityWeight),
    ];
    var total = 0.0;
    var weight = 0.0;
    for (final (value, w) in parts) {
      if (value == null) continue;
      total += value * w;
      weight += w;
    }
    return weight == 0 ? null : total / weight;
  }

  static WifiMetrics metricsOf(WifiTest t) => WifiMetrics(
    downloadMbps: t.downloadMbps,
    uploadMbps: t.uploadMbps,
    latencyMs: t.latencyMs,
    jitterMs: t.jitterMs,
    packetLossPct: t.packetLossPct,
    stabilityScore: t.stabilityScore,
  );

  static double recencyWeight(DateTime testedAt, DateTime now) {
    final ageDays = now.difference(testedAt).inMinutes / (60 * 24);
    return math.pow(0.5, math.max(0, ageDays) / RatingConfig.recencyHalfLifeDays).toDouble();
  }

  // -------------------------------------------------------------------- venue

  static VenueRating rateVenue(List<WifiTest> tests, {required DateTime now, bool isSample = false}) {
    final cutoff = now.subtract(const Duration(days: RatingConfig.recentWindowDays));
    final valid = tests.where((t) => t.countsTowardVenueRating && t.testedAt.isAfter(cutoff)).toList();
    final excluded = tests.length - tests.where((t) => t.countsTowardVenueRating).length;
    final lastTested = tests.isEmpty ? null : tests.map((t) => t.testedAt).reduce((a, b) => a.isAfter(b) ? a : b);
    final contributors = valid.map((t) => t.contributorId).toSet().length;

    final metrics = WifiMetrics(
      downloadMbps: _median(valid.map((t) => t.downloadMbps)),
      uploadMbps: _median(valid.map((t) => t.uploadMbps)),
      latencyMs: _median(valid.map((t) => t.latencyMs)),
      jitterMs: _median(valid.map((t) => t.jitterMs)),
      packetLossPct: _median(valid.map((t) => t.packetLossPct)),
      stabilityScore: _median(valid.map((t) => t.stabilityScore)),
    );

    int? score;
    if (valid.length >= RatingConfig.minValidTestsPerVenue) {
      var total = 0.0;
      var weight = 0.0;
      for (final t in valid) {
        final s = scoreMetrics(metricsOf(t));
        if (s == null) continue;
        final w = recencyWeight(t.testedAt, now);
        total += s * w;
        weight += w;
      }
      if (weight > 0) score = (total / weight).round();
    }

    final ConfidenceLevel confidence;
    if (score == null) {
      confidence = ConfidenceLevel.insufficient;
    } else if (valid.length >= RatingConfig.venueHighTests && contributors >= RatingConfig.venueHighContributors) {
      confidence = ConfidenceLevel.high;
    } else if (valid.length >= RatingConfig.venueMediumTests) {
      confidence = ConfidenceLevel.medium;
    } else {
      confidence = ConfidenceLevel.low;
    }

    return VenueRating(
      score: score,
      metrics: metrics,
      confidence: confidence,
      validTestCount: valid.length,
      uniqueContributorCount: contributors,
      excludedTestCount: excluded,
      lastTestedAt: lastTested,
      isSample: isSample,
    );
  }

  // ---------------------------------------------------------------- aggregate

  /// City/area rating from venue-level scores.
  ///
  /// * Each rated venue counts once (a venue with many tests cannot dominate).
  /// * Venues → category-group means → weighted by [RatingConfig.categoryGroupWeights].
  /// * Groups with no rated venues are left out and the weights renormalised.
  /// * Untested venues are ignored, never counted as zero.
  static AggregateRating aggregate(Iterable<(Venue, VenueRating)> venues, {bool isSample = false}) {
    final rated = venues.where((e) => e.$2.score != null).toList();
    if (rated.isEmpty) return const AggregateRating.insufficient();

    final byGroup = <CategoryGroup, List<int>>{};
    for (final (venue, rating) in rated) {
      byGroup.putIfAbsent(venue.category.group, () => []).add(rating.score!);
    }
    final groupScores = {
      for (final e in byGroup.entries) e.key: (e.value.reduce((a, b) => a + b) / e.value.length).round(),
    };

    var total = 0.0;
    var weight = 0.0;
    groupScores.forEach((group, s) {
      final w = RatingConfig.categoryGroupWeights[group] ?? 0;
      total += s * w;
      weight += w;
    });

    final tests = rated.fold<int>(0, (sum, e) => sum + e.$2.validTestCount);
    final last = rated
        .map((e) => e.$2.lastTestedAt)
        .whereType<DateTime>()
        .fold<DateTime?>(null, (a, b) => a == null || b.isAfter(a) ? b : a);

    final ConfidenceLevel confidence;
    if (tests >= RatingConfig.aggregateHighTests && rated.length >= RatingConfig.aggregateHighVenues) {
      confidence = ConfidenceLevel.high;
    } else if (tests >= RatingConfig.aggregateMediumTests) {
      confidence = ConfidenceLevel.medium;
    } else {
      confidence = ConfidenceLevel.low;
    }

    return AggregateRating(
      score: weight == 0 ? null : (total / weight).round(),
      confidence: confidence,
      ratedVenueCount: rated.length,
      validTestCount: tests,
      groupScores: groupScores,
      lastUpdatedAt: last,
      isSample: isSample,
    );
  }

  // ------------------------------------------------------------------- trends

  static List<TrendPoint> timeOfDay(Iterable<WifiTest> tests) {
    final buckets = {for (final b in TimeOfDayBucket.values) b: <double>[]};
    for (final t in tests.where((t) => t.countsTowardVenueRating)) {
      final s = scoreMetrics(metricsOf(t));
      if (s != null) buckets[TimeOfDayBucket.forIstHour(toIst(t.testedAt).hour)]!.add(s);
    }
    return [for (final b in TimeOfDayBucket.values) _point(b.label, buckets[b]!)];
  }

  /// Last [days] calendar days in IST, oldest first.
  static List<TrendPoint> daily(Iterable<WifiTest> tests, DateTime now, {int days = 7}) {
    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final today = _istDay(now);
    final buckets = List.generate(days, (_) => <double>[]);
    for (final t in tests.where((t) => t.countsTowardVenueRating)) {
      final diff = today.difference(_istDay(t.testedAt)).inDays;
      if (diff < 0 || diff >= days) continue;
      final s = scoreMetrics(metricsOf(t));
      if (s != null) buckets[days - 1 - diff].add(s);
    }
    return [
      for (var i = 0; i < days; i++)
        _point(i == days - 1 ? 'Today' : names[today.subtract(Duration(days: days - 1 - i)).weekday - 1], buckets[i]),
    ];
  }

  /// Last [weeks] rolling 7-day windows, oldest first.
  static List<TrendPoint> weekly(Iterable<WifiTest> tests, DateTime now, {int weeks = 4}) {
    final buckets = List.generate(weeks, (_) => <double>[]);
    for (final t in tests.where((t) => t.countsTowardVenueRating)) {
      final idx = now.difference(t.testedAt).inDays ~/ 7;
      if (idx < 0 || idx >= weeks) continue;
      final s = scoreMetrics(metricsOf(t));
      if (s != null) buckets[weeks - 1 - idx].add(s);
    }
    return [
      for (var i = 0; i < weeks; i++)
        _point(switch (weeks - 1 - i) {
          0 => 'This wk',
          1 => 'Last wk',
          final n => '$n wk ago',
        }, buckets[i]),
    ];
  }

  // ------------------------------------------------------------------ helpers

  static TrendPoint _point(String label, List<double> scores) => TrendPoint(
    label: label,
    sampleCount: scores.length,
    score: scores.length < RatingConfig.minTestsPerTrendBucket
        ? null
        : (scores.reduce((a, b) => a + b) / scores.length).round(),
  );

  static DateTime _istDay(DateTime moment) {
    final ist = toIst(moment);
    return DateTime.utc(ist.year, ist.month, ist.day);
  }

  static double? _median(Iterable<double?> values) {
    final list = values.whereType<double>().toList()..sort();
    if (list.isEmpty) return null;
    final mid = list.length ~/ 2;
    return list.length.isOdd ? list[mid] : (list[mid - 1] + list[mid]) / 2;
  }
}
