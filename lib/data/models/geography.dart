/// India → State → City → Locality (Area) → Venue.
class IndianState {
  const IndianState({required this.id, required this.name, required this.code});

  final String id;
  final String name;
  final String code;
}

class City {
  const City({
    required this.id,
    required this.stateId,
    required this.stateName,
    required this.name,
    required this.latitude,
    required this.longitude,
    this.isLaunchCity = false,
  });

  final String id;
  final String stateId;
  final String stateName;
  final String name;
  final double latitude;
  final double longitude;

  /// Part of the initial launch set (Mumbai, Bengaluru, Pune, Delhi, Hyderabad).
  final bool isLaunchCity;
}

class Area {
  const Area({
    required this.id,
    required this.cityId,
    required this.name,
    required this.latitude,
    required this.longitude,
    this.pinCode,
  });

  final String id;
  final String cityId;
  final String name;
  final double latitude;
  final double longitude;
  final String? pinCode;
}
