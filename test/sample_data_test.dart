import 'package:flutter_test/flutter_test.dart';
import 'package:wifi_india/core/constants/rating_config.dart';
import 'package:wifi_india/data/mock/sample_dataset.dart';
import 'package:wifi_india/data/models/enums.dart';
import 'package:wifi_india/data/repositories/discovery_repository.dart';
import 'package:wifi_india/data/repositories/sample_discovery_repository.dart';

final _now = DateTime.utc(2026, 11, 27, 12);

void main() {
  group('SampleDataset without measurements (launch state)', () {
    final d = SampleDataset(includeMeasurements: false, now: _now);

    test('has geography and venues but no scores anywhere', () {
      expect(d.cities, hasLength(10));
      expect(d.venues, isNotEmpty);
      expect(d.venueRatings.values.every((r) => r.score == null), isTrue);
      expect(d.areaRatings.values.every((r) => r.score == null), isTrue);
      expect(d.cityRatings.values.every((r) => r.score == null), isTrue);
      expect(d.cityRatings.values.every((r) => r.confidence == ConfidenceLevel.insufficient), isTrue);
    });

    test('does not claim WiFi or verification without evidence', () {
      expect(d.venues.every((v) => v.wifiAvailable == null), isTrue);
      expect(d.venues.every((v) => v.wifiAccessType == WifiAccessType.unknown), isTrue);
      expect(d.venues.every((v) => v.verificationStatus == VerificationStatus.unverified), isTrue);
    });
  });

  group('SampleDataset with measurements', () {
    final d = SampleDataset(includeMeasurements: true, now: _now);

    test('is deterministic for a fixed clock', () {
      final again = SampleDataset(includeMeasurements: true, now: _now);
      for (final c in d.cities) {
        expect(again.cityRatings[c.id]!.score, d.cityRatings[c.id]!.score);
      }
    });

    test('every venue and rating is flagged as sample', () {
      expect(d.venues.every((v) => v.isSample), isTrue);
      expect(d.venueRatings.values.where((r) => r.hasScore).every((r) => r.isSample), isTrue);
    });

    test('venue ids are unique', () {
      expect(d.venues.map((v) => v.id).toSet(), hasLength(d.venues.length));
    });

    test('scored venues meet the minimum valid-test rule', () {
      for (final r in d.venueRatings.values.where((r) => r.hasScore)) {
        expect(r.validTestCount, greaterThanOrEqualTo(RatingConfig.minValidTestsPerVenue));
      }
    });

    test('expansion cities without venues show insufficient data', () {
      for (final id in ['chennai', 'kolkata', 'jaipur', 'ahmedabad', 'goa']) {
        expect(d.cityRatings[id]!.score, isNull, reason: id);
      }
    });

    test('launch cities cover a range of confidence levels', () {
      final levels = [
        'mumbai',
        'bengaluru',
        'pune',
        'delhi',
        'hyderabad',
      ].map((id) => d.cityRatings[id]!.confidence).toSet();
      expect(levels.length, greaterThan(1));
      expect(d.cityRatings['mumbai']!.hasScore, isTrue);
    });

    test('includes mobile-data/failed tests that are excluded from ratings', () {
      expect(d.venueRatings.values.any((r) => r.excludedTestCount > 0), isTrue);
    });
  });

  group('SampleDiscoveryRepository', () {
    var sample = true;
    var fail = false;
    final repo = SampleDiscoveryRepository(
      showSampleData: () => sample,
      simulateErrors: () => fail,
      latency: Duration.zero,
      now: _now,
    );

    setUp(() {
      sample = true;
      fail = false;
    });

    test('venues are sorted with rated first, highest score first', () async {
      final venues = await repo.getVenues(cityId: 'mumbai');
      final scores = venues.map((v) => v.rating.score).toList();
      final firstUnrated = scores.indexOf(null);
      final rated = firstUnrated == -1 ? scores : scores.sublist(0, firstUnrated);
      expect(rated, isNotEmpty);
      for (var i = 1; i < rated.length; i++) {
        expect(rated[i]!, lessThanOrEqualTo(rated[i - 1]!));
      }
      if (firstUnrated != -1) expect(scores.sublist(firstUnrated).every((s) => s == null), isTrue);
    });

    test('filters by category and minimum score', () async {
      final cafes = await repo.getVenues(filter: CategoryFilter.cafes);
      expect(cafes.every((v) => v.venue.category == VenueCategory.cafe), isTrue);
      final good = await repo.getVenues(minScore: 80);
      expect(good.every((v) => v.rating.score! >= 80), isTrue);
    });

    test('search matches localities, PIN codes and venues', () async {
      expect((await repo.search('bandra')).areas.map((a) => a.$1.area.name), contains('Bandra'));
      expect((await repo.search('400050')).areas.map((a) => a.$1.area.name), contains('Bandra'));
      expect((await repo.search('cowork')).venues, isNotEmpty);
      expect((await repo.search('   ')).isEmpty, isTrue);
    });

    test('unknown ids throw NotFoundException', () {
      expect(repo.getCity('atlantis'), throwsA(isA<NotFoundException>()));
      expect(repo.getVenue('nope'), throwsA(isA<NotFoundException>()));
    });

    test('simulated errors surface as RepositoryException', () {
      fail = true;
      expect(repo.getCities(), throwsA(isA<RepositoryException>()));
    });

    test('switching off sample data returns the empty launch state', () async {
      sample = false;
      final cities = await repo.getCities();
      expect(cities.every((c) => !c.rating.hasScore), isTrue);
    });
  });
}
