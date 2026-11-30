import '../models/enums.dart';
import '../models/summaries.dart';

/// Read-only discovery data (cities, areas, venues, ratings).
///
/// Screens depend only on this interface. Today it is implemented by
/// [SampleDiscoveryRepository]; the backend implementation (Dio → FastAPI
/// `/api/v1`) will implement the same contract.
abstract interface class DiscoveryRepository {
  Future<List<CitySummary>> getCities();

  Future<CityDetail> getCity(String cityId);

  Future<AreaDetail> getArea(String areaId);

  /// Rated venues first (highest score first), then venues without enough data.
  Future<List<VenueSummary>> getVenues({
    String? cityId,
    String? areaId,
    CategoryFilter filter = CategoryFilter.all,
    int? minScore,
  });

  Future<VenueDetail> getVenue(String venueId);

  Future<SearchResults> search(String query);
}

class RepositoryException implements Exception {
  const RepositoryException(this.message);

  final String message;

  @override
  String toString() => message;
}

class NotFoundException extends RepositoryException {
  const NotFoundException(super.message);
}
