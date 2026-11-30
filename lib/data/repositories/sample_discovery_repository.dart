import '../mock/sample_dataset.dart';
import '../mock/sample_rating_engine.dart';
import '../models/enums.dart';
import '../models/summaries.dart';
import 'discovery_repository.dart';

/// [DiscoveryRepository] backed by the bundled sample dataset.
///
/// Simulates network latency, and optionally failures, so loading / error /
/// retry states can be exercised before the backend exists.
class SampleDiscoveryRepository implements DiscoveryRepository {
  SampleDiscoveryRepository({
    required this.showSampleData,
    bool Function()? simulateErrors,
    this.latency = const Duration(milliseconds: 450),
    this.now,
  }) : simulateErrors = simulateErrors ?? (() => false);

  final bool Function() showSampleData;
  final bool Function() simulateErrors;
  final Duration latency;

  /// Fixed clock for deterministic tests; defaults to the current time.
  final DateTime? now;

  SampleDataset? _withData;
  SampleDataset? _withoutData;

  SampleDataset get _data => showSampleData()
      ? (_withData ??= SampleDataset(includeMeasurements: true, now: now))
      : (_withoutData ??= SampleDataset(includeMeasurements: false, now: now));

  Future<T> _respond<T>(T Function(SampleDataset d) body) async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    if (simulateErrors()) {
      throw const RepositoryException('Could not reach WiFi India servers. Check your connection.');
    }
    return body(_data);
  }

  @override
  Future<List<CitySummary>> getCities() => _respond((d) => d.cities.map(d.citySummary).toList());

  @override
  Future<CityDetail> getCity(String cityId) => _respond((d) {
    final city = d.cityById[cityId] ?? (throw const NotFoundException('City not found'));
    final areas = d.areas.where((a) => a.cityId == cityId).map(d.areaSummary).toList()
      ..sort(_byScore((a) => a.rating.score));
    return CityDetail(
      summary: d.citySummary(city),
      areas: areas,
      venues: _sorted(d.venues.where((v) => v.cityId == cityId).map(d.venueSummary)),
      timeOfDay: SampleRatingEngine.timeOfDay(d.testsForCity(cityId)),
    );
  });

  @override
  Future<AreaDetail> getArea(String areaId) => _respond((d) {
    final area = d.areaById[areaId] ?? (throw const NotFoundException('Area not found'));
    return AreaDetail(
      summary: d.areaSummary(area),
      cityName: d.cityById[area.cityId]!.name,
      venues: _sorted(d.venues.where((v) => v.areaId == areaId).map(d.venueSummary)),
    );
  });

  @override
  Future<List<VenueSummary>> getVenues({
    String? cityId,
    String? areaId,
    CategoryFilter filter = CategoryFilter.all,
    int? minScore,
  }) => _respond(
    (d) => _sorted(
      d.venues
          .where(
            (v) =>
                (cityId == null || v.cityId == cityId) &&
                (areaId == null || v.areaId == areaId) &&
                filter.matches(v.category),
          )
          .map(d.venueSummary)
          .where((s) => minScore == null || (s.rating.score ?? -1) >= minScore),
    ),
  );

  @override
  Future<VenueDetail> getVenue(String venueId) => _respond((d) {
    final venue = d.venueById[venueId] ?? (throw const NotFoundException('Venue not found'));
    final tests = d.testsByVenue[venueId]!;
    return VenueDetail(
      summary: d.venueSummary(venue),
      history: VenueHistory(
        daily: SampleRatingEngine.daily(tests, d.now),
        weekly: SampleRatingEngine.weekly(tests, d.now),
        timeOfDay: SampleRatingEngine.timeOfDay(tests),
      ),
    );
  });

  @override
  Future<SearchResults> search(String query) => _respond((d) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const SearchResults();
    bool has(String s) => s.toLowerCase().contains(q);
    return SearchResults(
      cities: d.cities.where((c) => has(c.name) || has(c.stateName)).map(d.citySummary).toList(),
      areas: d.areas
          .where((a) => has(a.name) || (a.pinCode?.startsWith(q) ?? false))
          .map((a) => (d.areaSummary(a), d.cityById[a.cityId]!.name))
          .toList(),
      venues: _sorted(d.venues.where((v) => has(v.name) || has(v.category.label)).map(d.venueSummary)),
    );
  });

  static List<VenueSummary> _sorted(Iterable<VenueSummary> items) =>
      items.toList()..sort(_byScore((v) => v.rating.score));

  static int Function(T, T) _byScore<T>(int? Function(T) score) => (a, b) {
    final sa = score(a), sb = score(b);
    if (sa == null && sb == null) return 0;
    if (sa == null) return 1;
    if (sb == null) return -1;
    return sb.compareTo(sa);
  };
}
