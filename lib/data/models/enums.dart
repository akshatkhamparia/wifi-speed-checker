import 'package:flutter/material.dart';

/// Grouping used for city-level aggregation (see RatingConfig.categoryGroupWeights).
enum CategoryGroup {
  hotels('Hotels'),
  cafesRestaurants('Cafés & restaurants'),
  coworking('Coworking & study'),
  publicWifi('Public WiFi');

  const CategoryGroup(this.label);
  final String label;
}

enum VenueCategory {
  hotel('Hotel', Icons.hotel_outlined, CategoryGroup.hotels),
  budgetHotel('Budget hotel', Icons.bed_outlined, CategoryGroup.hotels),
  luxuryHotel('Luxury hotel', Icons.apartment_outlined, CategoryGroup.hotels),
  cafe('Café', Icons.local_cafe_outlined, CategoryGroup.cafesRestaurants),
  restaurant('Restaurant', Icons.restaurant_outlined, CategoryGroup.cafesRestaurants),
  coworking('Coworking', Icons.laptop_mac_outlined, CategoryGroup.coworking),
  library('Library', Icons.local_library_outlined, CategoryGroup.coworking),
  airportLounge('Airport lounge', Icons.flight_outlined, CategoryGroup.publicWifi),
  publicWifi('Public WiFi', Icons.wifi_tethering, CategoryGroup.publicWifi);

  const VenueCategory(this.label, this.icon, this.group);
  final String label;
  final IconData icon;
  final CategoryGroup group;

  bool get isHotel => group == CategoryGroup.hotels;
}

/// Filter chips shown in City and Explore screens.
enum CategoryFilter {
  all('All', null),
  hotels('Hotels', {VenueCategory.hotel, VenueCategory.budgetHotel, VenueCategory.luxuryHotel}),
  cafes('Cafés', {VenueCategory.cafe}),
  restaurants('Restaurants', {VenueCategory.restaurant}),
  coworking('Coworking', {VenueCategory.coworking, VenueCategory.library}),
  publicWifi('Public WiFi', {VenueCategory.publicWifi, VenueCategory.airportLounge});

  const CategoryFilter(this.label, this.categories);
  final String label;

  /// `null` means every category matches.
  final Set<VenueCategory>? categories;

  bool matches(VenueCategory category) => categories?.contains(category) ?? true;
}

enum ConfidenceLevel {
  high('High confidence'),
  medium('Medium confidence'),
  low('Low confidence'),
  insufficient('Insufficient data');

  const ConfidenceLevel(this.label);
  final String label;

  String get shortLabel => switch (this) {
    high => 'High',
    medium => 'Medium',
    low => 'Low',
    insufficient => 'Insufficient',
  };
}

enum VerificationStatus {
  unverified('Unverified', 'No verified WiFi measurements for this venue yet.'),
  locationMatched('Location matched', 'Tests were taken at this venue\'s location.'),
  wifiConfirmed('WiFi connection confirmed', 'Tests were taken on WiFi at this venue\'s location.'),
  venueAssociationVerified(
    'Venue association verified',
    'Multiple independent WiFi tests have been associated with this venue.',
  ),
  independentlyMonitored('Independently monitored', 'Measured continuously by a monitoring device.');

  const VerificationStatus(this.label, this.description);
  final String label;
  final String description;
}

enum WifiAccessType {
  free('Free WiFi'),
  paid('Paid WiFi'),
  complimentaryWithConditions('Complimentary with conditions'),
  unknown('Access not verified');

  const WifiAccessType(this.label);
  final String label;
}

enum ConnectionType {
  wifi('WiFi', Icons.wifi),
  mobile('Mobile data', Icons.signal_cellular_alt),
  none('No connection', Icons.signal_wifi_off_outlined);

  const ConnectionType(this.label, this.icon);
  final String label;
  final IconData icon;
}

enum TestStatus {
  /// Valid WiFi measurement — eligible for venue ratings.
  valid,

  /// The test did not complete.
  failed,

  /// Completed, but excluded from venue ratings (e.g. taken on mobile data).
  excluded,
}

/// Time-of-day buckets in India Standard Time.
enum TimeOfDayBucket {
  morning('Morning', '6 am – 12 pm'),
  afternoon('Afternoon', '12 – 5 pm'),
  evening('Evening', '5 – 10 pm'),
  night('Night', '10 pm – 6 am');

  const TimeOfDayBucket(this.label, this.range);
  final String label;
  final String range;

  static TimeOfDayBucket forIstHour(int hour) {
    if (hour >= 6 && hour < 12) return morning;
    if (hour >= 12 && hour < 17) return afternoon;
    if (hour >= 17 && hour < 22) return evening;
    return night;
  }
}

enum ScoreBand { good, fair, poor, insufficient }
