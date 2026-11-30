import 'dart:math' as math;

import '../../core/utils/ist.dart';
import '../models/enums.dart';
import '../models/geography.dart';
import '../models/ratings.dart';
import '../models/summaries.dart';
import '../models/venue.dart';
import '../models/wifi_test.dart';
import 'sample_rating_engine.dart';
import 'sample_seed.dart';

/// In-memory dataset built from [sample_seed.dart].
///
/// With [includeMeasurements] = false the geography and venue listings exist
/// but no tests do — this is exactly what the app looks like before real data
/// is collected, and every score shows "Not enough data".
class SampleDataset {
  SampleDataset({required this.includeMeasurements, DateTime? now}) : now = (now ?? DateTime.now()).toUtc() {
    _build();
  }

  final bool includeMeasurements;
  final DateTime now;

  final cities = sampleCities;
  final areas = sampleAreas;
  late final Map<String, City> cityById = {for (final c in cities) c.id: c};
  late final Map<String, Area> areaById = {for (final a in areas) a.id: a};

  final List<Venue> venues = [];
  final Map<String, List<WifiTest>> testsByVenue = {};
  final Map<String, VenueRating> venueRatings = {};
  final Map<String, AggregateRating> areaRatings = {};
  final Map<String, AggregateRating> cityRatings = {};

  late final Map<String, Venue> venueById = {for (final v in venues) v.id: v};

  // ------------------------------------------------------------------ queries

  VenueSummary venueSummary(Venue v) => VenueSummary(
    venue: v,
    rating: venueRatings[v.id]!,
    areaName: areaById[v.areaId]!.name,
    cityName: cityById[v.cityId]!.name,
  );

  CitySummary citySummary(City c) =>
      CitySummary(city: c, rating: cityRatings[c.id]!, venueCount: venues.where((v) => v.cityId == c.id).length);

  AreaSummary areaSummary(Area a) =>
      AreaSummary(area: a, rating: areaRatings[a.id]!, venueCount: venues.where((v) => v.areaId == a.id).length);

  List<WifiTest> testsForCity(String cityId) => [
    for (final v in venues.where((v) => v.cityId == cityId)) ...testsByVenue[v.id]!,
  ];

  // -------------------------------------------------------------------- build

  void _build() {
    for (var i = 0; i < sampleVenueSeeds.length; i++) {
      final seed = sampleVenueSeeds[i];
      final area = areaById[seed.areaId]!;
      final rnd = math.Random(7919 * (i + 1));
      final id = _slug(seed.name);
      final tests = includeMeasurements ? _generateTests(id, seed, rnd) : <WifiTest>[];
      final rating = SampleRatingEngine.rateVenue(tests, now: now, isSample: includeMeasurements);
      final hasWifiEvidence = tests.any((t) => t.countsTowardVenueRating);

      venues.add(
        Venue(
          id: id,
          cityId: area.cityId,
          areaId: area.id,
          name: seed.name,
          category: seed.category,
          address:
              'Sample listing, ${area.name}, ${cityById[area.cityId]!.name}'
              '${area.pinCode != null ? ' ${area.pinCode}' : ''}',
          latitude: area.latitude + (rnd.nextDouble() - 0.5) * 0.008,
          longitude: area.longitude + (rnd.nextDouble() - 0.5) * 0.008,
          wifiAvailable: hasWifiEvidence ? true : null,
          wifiAccessType: hasWifiEvidence ? seed.access : WifiAccessType.unknown,
          verificationStatus: _verificationFor(rating),
          isSample: true,
        ),
      );
      testsByVenue[id] = tests;
      venueRatings[id] = rating;
    }

    for (final a in areas) {
      areaRatings[a.id] = SampleRatingEngine.aggregate(
        venues.where((v) => v.areaId == a.id).map((v) => (v, venueRatings[v.id]!)),
        isSample: includeMeasurements,
      );
    }
    for (final c in cities) {
      cityRatings[c.id] = SampleRatingEngine.aggregate(
        venues.where((v) => v.cityId == c.id).map((v) => (v, venueRatings[v.id]!)),
        isSample: includeMeasurements,
      );
    }
  }

  static VerificationStatus _verificationFor(VenueRating r) {
    if (r.validTestCount >= 20 && r.uniqueContributorCount >= 5) {
      return VerificationStatus.venueAssociationVerified;
    }
    if (r.validTestCount >= 3) return VerificationStatus.wifiConfirmed;
    if (r.validTestCount > 0) return VerificationStatus.locationMatched;
    return VerificationStatus.unverified;
  }

  static const _profiles = {
    //                   down   up   lat  jit  loss stab
    SampleTier.excellent: (180.0, 120.0, 9.0, 2.0, 0.0, 97.0),
    SampleTier.good: (70.0, 35.0, 20.0, 5.0, 0.2, 91.0),
    SampleTier.fair: (28.0, 11.0, 45.0, 14.0, 0.8, 80.0),
    SampleTier.poor: (7.0, 2.5, 110.0, 35.0, 2.5, 58.0),
  };

  static const _servers = ['sample-mum-1', 'sample-blr-1', 'sample-del-1'];

  List<WifiTest> _generateTests(String venueId, SampleVenueSeed seed, math.Random rnd) {
    final (down, up, lat, jit, loss, stab) = _profiles[seed.tier]!;
    final busyEvenings = seed.category.group == CategoryGroup.cafesRestaurants;
    final tests = <WifiTest>[];
    for (var i = 0; i < seed.testCount; i++) {
      final daysAgo = i < 4 ? rnd.nextInt(6) : rnd.nextInt(45);
      final istHour = 7 + rnd.nextInt(17); // 07:00–23:59 IST
      final istNow = toIst(now);
      final day = DateTime.utc(istNow.year, istNow.month, istNow.day).subtract(Duration(days: daysAgo));
      var testedAt = istToUtc(day.year, day.month, day.day, istHour, rnd.nextInt(60));
      if (testedAt.isAfter(now)) testedAt = now.subtract(Duration(minutes: 30 + rnd.nextInt(600)));

      final evening = TimeOfDayBucket.forIstHour(toIst(testedAt).hour) == TimeOfDayBucket.evening;
      final load = busyEvenings && evening ? 0.72 : 1.0;
      double vary(double base, [double spread = 0.5]) => base * (1 - spread / 2 + rnd.nextDouble() * spread);

      final isMobile = i % 7 == 6;
      final isFailed = i % 11 == 10;
      final status = isFailed
          ? TestStatus.failed
          : isMobile
          ? TestStatus.excluded
          : TestStatus.valid;

      tests.add(
        WifiTest(
          id: '$venueId-t$i',
          venueId: venueId,
          contributorId: 'sample-user-${rnd.nextInt(24)}',
          connectionType: isMobile ? ConnectionType.mobile : ConnectionType.wifi,
          status: status,
          testedAt: testedAt,
          testServer: _servers[rnd.nextInt(_servers.length)],
          downloadMbps: isFailed ? null : _round(vary(down) * load),
          uploadMbps: isFailed ? null : _round(vary(up) * load),
          latencyMs: isFailed ? null : _round(vary(lat, 0.6) / load),
          jitterMs: isFailed ? null : _round(vary(jit, 0.8) / load),
          packetLossPct: isFailed ? null : _round(math.max(0, loss + (rnd.nextDouble() - 0.5) * loss)),
          stabilityScore: isFailed ? null : _round(math.min(100, vary(stab, 0.12))),
        ),
      );
    }
    return tests;
  }

  static double _round(double v) => (v * 10).round() / 10;

  static String _slug(String s) => s
      .toLowerCase()
      .replaceAll('é', 'e')
      .replaceAll('&', 'and')
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-|-$'), '');
}
