import 'geography.dart';
import 'ratings.dart';
import 'venue.dart';

class CitySummary {
  const CitySummary({required this.city, required this.rating, required this.venueCount});

  final City city;
  final AggregateRating rating;

  /// All listed venues, tested or not.
  final int venueCount;
}

class AreaSummary {
  const AreaSummary({required this.area, required this.rating, required this.venueCount});

  final Area area;
  final AggregateRating rating;
  final int venueCount;
}

class VenueSummary {
  const VenueSummary({required this.venue, required this.rating, required this.areaName, required this.cityName});

  final Venue venue;
  final VenueRating rating;
  final String areaName;
  final String cityName;

  String get locationLabel => '$areaName, $cityName';
}

class CityDetail {
  const CityDetail({required this.summary, required this.areas, required this.venues, required this.timeOfDay});

  final CitySummary summary;
  final List<AreaSummary> areas;
  final List<VenueSummary> venues;
  final List<TrendPoint> timeOfDay;
}

class AreaDetail {
  const AreaDetail({required this.summary, required this.cityName, required this.venues});

  final AreaSummary summary;
  final String cityName;
  final List<VenueSummary> venues;
}

class VenueHistory {
  const VenueHistory({required this.daily, required this.weekly, required this.timeOfDay});

  static const empty = VenueHistory(daily: [], weekly: [], timeOfDay: []);

  final List<TrendPoint> daily;
  final List<TrendPoint> weekly;
  final List<TrendPoint> timeOfDay;
}

class VenueDetail {
  const VenueDetail({required this.summary, required this.history});

  final VenueSummary summary;
  final VenueHistory history;
}

class SearchResults {
  const SearchResults({this.cities = const [], this.areas = const [], this.venues = const []});

  final List<CitySummary> cities;
  final List<(AreaSummary, String)> areas;
  final List<VenueSummary> venues;

  bool get isEmpty => cities.isEmpty && areas.isEmpty && venues.isEmpty;
}
