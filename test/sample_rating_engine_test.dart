import 'package:flutter_test/flutter_test.dart';
import 'package:wifi_india/core/constants/rating_config.dart';
import 'package:wifi_india/data/mock/sample_rating_engine.dart';
import 'package:wifi_india/data/models/enums.dart';
import 'package:wifi_india/data/models/ratings.dart';
import 'package:wifi_india/data/models/venue.dart';
import 'package:wifi_india/data/models/wifi_test.dart';

final _now = DateTime.utc(2026, 11, 27, 12);

WifiTest _test({
  String venue = 'v1',
  String contributor = 'u1',
  ConnectionType connection = ConnectionType.wifi,
  TestStatus status = TestStatus.valid,
  Duration age = const Duration(days: 1),
  double? down = 60,
  double? up = 30,
  double? lat = 20,
  double? jitter = 5,
  double? loss = 0,
  double? stability = 90,
}) => WifiTest(
  id: '$venue-${age.inMinutes}-$contributor',
  venueId: venue,
  contributorId: contributor,
  connectionType: connection,
  status: status,
  testedAt: _now.subtract(age),
  testServer: 'test',
  downloadMbps: down,
  uploadMbps: up,
  latencyMs: lat,
  jitterMs: jitter,
  packetLossPct: loss,
  stabilityScore: stability,
);

Venue _venue(String id, VenueCategory category) =>
    Venue(id: id, cityId: 'c', areaId: 'a', name: id, category: category, address: '', latitude: 0, longitude: 0);

VenueRating _rated(int score, {int tests = 5}) => VenueRating(
  score: score,
  metrics: WifiMetrics.empty,
  confidence: ConfidenceLevel.low,
  validTestCount: tests,
  uniqueContributorCount: 1,
  excludedTestCount: 0,
  lastTestedAt: _now,
);

void main() {
  group('normalisation', () {
    test('speed is 0 at 0, 100 at or above target, null when missing', () {
      expect(SampleRatingEngine.normalizeSpeed(0, 100), 0);
      expect(SampleRatingEngine.normalizeSpeed(100, 100), 100);
      expect(SampleRatingEngine.normalizeSpeed(500, 100), 100);
      expect(SampleRatingEngine.normalizeSpeed(null, 100), isNull);
      final mid = SampleRatingEngine.normalizeSpeed(25, 100)!;
      expect(mid, greaterThan(0));
      expect(mid, lessThan(100));
    });

    test('inverse metrics: lower is better, clamped to 0–100', () {
      expect(SampleRatingEngine.normalizeInverse(10, 20, 300), 100);
      expect(SampleRatingEngine.normalizeInverse(300, 20, 300), 0);
      expect(SampleRatingEngine.normalizeInverse(1000, 20, 300), 0);
      expect(SampleRatingEngine.normalizeInverse(160, 20, 300), closeTo(50, 0.001));
    });
  });

  group('scoreMetrics', () {
    test('perfect metrics score 100', () {
      const m = WifiMetrics(
        downloadMbps: 200,
        uploadMbps: 100,
        latencyMs: 5,
        jitterMs: 1,
        packetLossPct: 0,
        stabilityScore: 100,
      );
      expect(SampleRatingEngine.scoreMetrics(m), closeTo(100, 0.001));
    });

    test('returns null without download or latency', () {
      expect(SampleRatingEngine.scoreMetrics(const WifiMetrics(latencyMs: 20)), isNull);
      expect(SampleRatingEngine.scoreMetrics(const WifiMetrics(downloadMbps: 50)), isNull);
    });

    test('a missing metric is excluded, never treated as perfect', () {
      const poor = WifiMetrics(
        downloadMbps: 2,
        uploadMbps: 1,
        latencyMs: 250,
        jitterMs: 50,
        packetLossPct: 4,
        stabilityScore: 30,
      );
      const poorNoJitter = WifiMetrics(
        downloadMbps: 2,
        uploadMbps: 1,
        latencyMs: 250,
        packetLossPct: 4,
        stabilityScore: 30,
      );
      const poorPerfectJitter = WifiMetrics(
        downloadMbps: 2,
        uploadMbps: 1,
        latencyMs: 250,
        jitterMs: 0,
        packetLossPct: 4,
        stabilityScore: 30,
      );

      final missing = SampleRatingEngine.scoreMetrics(poorNoJitter)!;
      expect(missing, lessThan(SampleRatingEngine.scoreMetrics(poorPerfectJitter)!));
      expect(missing, lessThan(40));
      expect(SampleRatingEngine.scoreMetrics(poor), lessThan(40));
    });

    test('weights sum to 1', () {
      const sum =
          RatingConfig.downloadWeight +
          RatingConfig.uploadWeight +
          RatingConfig.latencyWeight +
          RatingConfig.jitterWeight +
          RatingConfig.packetLossWeight +
          RatingConfig.stabilityWeight;
      expect(sum, closeTo(1, 1e-9));
      expect(RatingConfig.categoryGroupWeights.values.reduce((a, b) => a + b), closeTo(1, 1e-9));
    });
  });

  group('rateVenue', () {
    test('is deterministic', () {
      final tests = [
        for (var i = 0; i < 6; i++)
          _test(
            age: Duration(days: i),
            down: 40.0 + i,
          ),
      ];
      final a = SampleRatingEngine.rateVenue(tests, now: _now);
      final b = SampleRatingEngine.rateVenue(tests, now: _now);
      expect(a.score, b.score);
      expect(a.metrics.downloadMbps, b.metrics.downloadMbps);
    });

    test('needs the minimum number of valid tests for a score', () {
      final few = [for (var i = 0; i < RatingConfig.minValidTestsPerVenue - 1; i++) _test(contributor: 'u$i')];
      final r = SampleRatingEngine.rateVenue(few, now: _now);
      expect(r.score, isNull);
      expect(r.confidence, ConfidenceLevel.insufficient);
      expect(r.validTestCount, few.length);
    });

    test('mobile-data, failed and stale tests are excluded', () {
      final tests = [
        _test(contributor: 'a'),
        _test(contributor: 'b'),
        _test(connection: ConnectionType.mobile, status: TestStatus.excluded),
        _test(status: TestStatus.failed, down: null, up: null, lat: null),
        _test(age: const Duration(days: RatingConfig.recentWindowDays + 5)),
      ];
      final r = SampleRatingEngine.rateVenue(tests, now: _now);
      expect(r.validTestCount, 2);
      expect(r.excludedTestCount, 2);
      expect(r.score, isNull, reason: 'only 2 recent valid WiFi tests');
    });

    test('mobile-data tests do not change the score', () {
      final wifi = [
        for (var i = 0; i < 4; i++)
          _test(
            contributor: 'u$i',
            age: Duration(hours: i + 1),
          ),
      ];
      final withMobile = [
        ...wifi,
        for (var i = 0; i < 4; i++)
          _test(connection: ConnectionType.mobile, status: TestStatus.excluded, down: 1, lat: 290),
      ];
      expect(
        SampleRatingEngine.rateVenue(withMobile, now: _now).score,
        SampleRatingEngine.rateVenue(wifi, now: _now).score,
      );
    });

    test('recent tests weigh more than old ones', () {
      final recentGood = [
        _test(age: const Duration(days: 1), down: 150, lat: 10),
        _test(age: const Duration(days: 80), down: 5, lat: 200),
        _test(age: const Duration(days: 80), down: 5, lat: 200, contributor: 'u2'),
      ];
      final recentBad = [
        _test(age: const Duration(days: 80), down: 150, lat: 10),
        _test(age: const Duration(days: 1), down: 5, lat: 200),
        _test(age: const Duration(days: 1), down: 5, lat: 200, contributor: 'u2'),
      ];
      final good = SampleRatingEngine.rateVenue(recentGood, now: _now).score!;
      final bad = SampleRatingEngine.rateVenue(recentBad, now: _now).score!;
      expect(good, greaterThan(bad));
    });

    test('confidence grows with tests and contributors', () {
      final many = [
        for (var i = 0; i < 25; i++)
          _test(
            contributor: 'u${i % 6}',
            age: Duration(hours: i + 1),
          ),
      ];
      expect(SampleRatingEngine.rateVenue(many, now: _now).confidence, ConfidenceLevel.high);
      final some = [
        for (var i = 0; i < 10; i++)
          _test(
            contributor: 'u$i',
            age: Duration(hours: i + 1),
          ),
      ];
      expect(SampleRatingEngine.rateVenue(some, now: _now).confidence, ConfidenceLevel.medium);
    });
  });

  group('aggregate', () {
    test('no rated venues → insufficient, never zero', () {
      final r = SampleRatingEngine.aggregate([(_venue('a', VenueCategory.cafe), const VenueRating.insufficient())]);
      expect(r.score, isNull);
      expect(r.confidence, ConfidenceLevel.insufficient);
    });

    test('one venue with many tests cannot dominate its category', () {
      final r = SampleRatingEngine.aggregate([
        (_venue('busy', VenueCategory.cafe), _rated(90, tests: 500)),
        (_venue('quiet', VenueCategory.cafe), _rated(50, tests: 3)),
      ]);
      expect(r.groupScores[CategoryGroup.cafesRestaurants], 70);
      expect(r.score, 70);
    });

    test('untested venues are ignored, not counted as zero', () {
      final r = SampleRatingEngine.aggregate([
        (_venue('a', VenueCategory.hotel), _rated(80)),
        (_venue('b', VenueCategory.hotel), const VenueRating.insufficient()),
      ]);
      expect(r.score, 80);
      expect(r.ratedVenueCount, 1);
    });

    test('missing categories are excluded and weights renormalised', () {
      final r = SampleRatingEngine.aggregate([
        (_venue('h', VenueCategory.hotel), _rated(80)),
        (_venue('c', VenueCategory.cafe), _rated(60)),
      ]);
      // hotels 0.35, cafés 0.35 → equal weight after renormalising.
      expect(r.score, 70);
      expect(r.groupScores.containsKey(CategoryGroup.coworking), isFalse);
    });

    test('category weights apply when groups differ', () {
      final r = SampleRatingEngine.aggregate([
        (_venue('h', VenueCategory.hotel), _rated(100)),
        (_venue('p', VenueCategory.publicWifi), _rated(0)),
      ]);
      // (100 × 0.35 + 0 × 0.10) / 0.45 ≈ 77.8
      expect(r.score, 78);
    });
  });

  group('trends', () {
    test('time-of-day buckets below the minimum sample count are null', () {
      // 06:30 UTC = 12:00 IST (afternoon).
      final at = DateTime.utc(2026, 11, 26, 6, 30);
      final tests = [
        for (var i = 0; i < 3; i++)
          WifiTest(
            id: 't$i',
            venueId: 'v',
            contributorId: 'u',
            connectionType: ConnectionType.wifi,
            status: TestStatus.valid,
            testedAt: at,
            testServer: 's',
            downloadMbps: 50,
            latencyMs: 20,
          ),
      ];
      final points = SampleRatingEngine.timeOfDay(tests);
      expect(points.map((p) => p.label), ['Morning', 'Afternoon', 'Evening', 'Night']);
      expect(points[1].score, isNotNull);
      expect(points[1].sampleCount, 3);
      expect(points[0].score, isNull);
      expect(points[2].score, isNull);
    });
  });
}
