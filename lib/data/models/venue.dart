import 'enums.dart';

class Venue {
  const Venue({
    required this.id,
    required this.cityId,
    required this.areaId,
    required this.name,
    required this.category,
    required this.address,
    required this.latitude,
    required this.longitude,
    this.wifiAvailable,
    this.wifiAccessType = WifiAccessType.unknown,
    this.verificationStatus = VerificationStatus.unverified,
    this.isSample = false,
  });

  final String id;
  final String cityId;
  final String areaId;
  final String name;
  final VenueCategory category;
  final String address;
  final double latitude;
  final double longitude;

  /// `null` = not verified either way. Never assume a venue has WiFi.
  final bool? wifiAvailable;
  final WifiAccessType wifiAccessType;
  final VerificationStatus verificationStatus;

  /// Fictional venue from the bundled sample dataset.
  final bool isSample;
}
