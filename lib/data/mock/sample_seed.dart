import '../models/enums.dart';
import '../models/geography.dart';

/// Seed geography (real states, cities, localities) and FICTIONAL sample venues.
///
/// Geography is reference data and may ship to production. Venues here are
/// invented for UI development; their names do not refer to real businesses
/// and every one is flagged `isSample` in the UI.

const sampleStates = <IndianState>[
  IndianState(id: 'mh', name: 'Maharashtra', code: 'MH'),
  IndianState(id: 'ka', name: 'Karnataka', code: 'KA'),
  IndianState(id: 'dl', name: 'Delhi', code: 'DL'),
  IndianState(id: 'tg', name: 'Telangana', code: 'TG'),
  IndianState(id: 'tn', name: 'Tamil Nadu', code: 'TN'),
  IndianState(id: 'wb', name: 'West Bengal', code: 'WB'),
  IndianState(id: 'rj', name: 'Rajasthan', code: 'RJ'),
  IndianState(id: 'gj', name: 'Gujarat', code: 'GJ'),
  IndianState(id: 'ga', name: 'Goa', code: 'GA'),
];

/// Display order = "popular cities" order on Home.
const sampleCities = <City>[
  City(
    id: 'mumbai',
    stateId: 'mh',
    stateName: 'Maharashtra',
    name: 'Mumbai',
    latitude: 19.0760,
    longitude: 72.8777,
    isLaunchCity: true,
  ),
  City(
    id: 'bengaluru',
    stateId: 'ka',
    stateName: 'Karnataka',
    name: 'Bengaluru',
    latitude: 12.9716,
    longitude: 77.5946,
    isLaunchCity: true,
  ),
  City(
    id: 'pune',
    stateId: 'mh',
    stateName: 'Maharashtra',
    name: 'Pune',
    latitude: 18.5204,
    longitude: 73.8567,
    isLaunchCity: true,
  ),
  City(
    id: 'delhi',
    stateId: 'dl',
    stateName: 'Delhi',
    name: 'Delhi',
    latitude: 28.6139,
    longitude: 77.2090,
    isLaunchCity: true,
  ),
  City(
    id: 'hyderabad',
    stateId: 'tg',
    stateName: 'Telangana',
    name: 'Hyderabad',
    latitude: 17.3850,
    longitude: 78.4867,
    isLaunchCity: true,
  ),
  City(id: 'chennai', stateId: 'tn', stateName: 'Tamil Nadu', name: 'Chennai', latitude: 13.0827, longitude: 80.2707),
  City(id: 'kolkata', stateId: 'wb', stateName: 'West Bengal', name: 'Kolkata', latitude: 22.5726, longitude: 88.3639),
  City(id: 'jaipur', stateId: 'rj', stateName: 'Rajasthan', name: 'Jaipur', latitude: 26.9124, longitude: 75.7873),
  City(id: 'ahmedabad', stateId: 'gj', stateName: 'Gujarat', name: 'Ahmedabad', latitude: 23.0225, longitude: 72.5714),
  City(id: 'goa', stateId: 'ga', stateName: 'Goa', name: 'Goa', latitude: 15.4909, longitude: 73.8278),
];

const sampleAreas = <Area>[
  // Mumbai
  Area(id: 'mumbai-bandra', cityId: 'mumbai', name: 'Bandra', latitude: 19.0596, longitude: 72.8295, pinCode: '400050'),
  Area(
    id: 'mumbai-andheri',
    cityId: 'mumbai',
    name: 'Andheri',
    latitude: 19.1136,
    longitude: 72.8697,
    pinCode: '400069',
  ),
  Area(id: 'mumbai-powai', cityId: 'mumbai', name: 'Powai', latitude: 19.1176, longitude: 72.9060, pinCode: '400076'),
  Area(
    id: 'mumbai-lower-parel',
    cityId: 'mumbai',
    name: 'Lower Parel',
    latitude: 18.9953,
    longitude: 72.8302,
    pinCode: '400013',
  ),
  Area(id: 'mumbai-bkc', cityId: 'mumbai', name: 'BKC', latitude: 19.0660, longitude: 72.8656, pinCode: '400051'),
  Area(id: 'mumbai-colaba', cityId: 'mumbai', name: 'Colaba', latitude: 18.9067, longitude: 72.8147, pinCode: '400005'),
  Area(id: 'mumbai-dadar', cityId: 'mumbai', name: 'Dadar', latitude: 19.0178, longitude: 72.8478, pinCode: '400014'),
  // Bengaluru
  Area(
    id: 'blr-koramangala',
    cityId: 'bengaluru',
    name: 'Koramangala',
    latitude: 12.9352,
    longitude: 77.6245,
    pinCode: '560034',
  ),
  Area(
    id: 'blr-indiranagar',
    cityId: 'bengaluru',
    name: 'Indiranagar',
    latitude: 12.9719,
    longitude: 77.6412,
    pinCode: '560038',
  ),
  Area(
    id: 'blr-hsr',
    cityId: 'bengaluru',
    name: 'HSR Layout',
    latitude: 12.9116,
    longitude: 77.6474,
    pinCode: '560102',
  ),
  Area(
    id: 'blr-whitefield',
    cityId: 'bengaluru',
    name: 'Whitefield',
    latitude: 12.9698,
    longitude: 77.7500,
    pinCode: '560066',
  ),
  Area(
    id: 'blr-mg-road',
    cityId: 'bengaluru',
    name: 'MG Road',
    latitude: 12.9756,
    longitude: 77.6067,
    pinCode: '560001',
  ),
  // Pune
  Area(
    id: 'pune-koregaon-park',
    cityId: 'pune',
    name: 'Koregaon Park',
    latitude: 18.5362,
    longitude: 73.8940,
    pinCode: '411001',
  ),
  Area(id: 'pune-baner', cityId: 'pune', name: 'Baner', latitude: 18.5590, longitude: 73.7868, pinCode: '411045'),
  Area(
    id: 'pune-viman-nagar',
    cityId: 'pune',
    name: 'Viman Nagar',
    latitude: 18.5679,
    longitude: 73.9143,
    pinCode: '411014',
  ),
  Area(
    id: 'pune-hinjewadi',
    cityId: 'pune',
    name: 'Hinjewadi',
    latitude: 18.5913,
    longitude: 73.7389,
    pinCode: '411057',
  ),
  Area(id: 'pune-kothrud', cityId: 'pune', name: 'Kothrud', latitude: 18.5074, longitude: 73.8077, pinCode: '411038'),
  // Delhi
  Area(
    id: 'delhi-cp',
    cityId: 'delhi',
    name: 'Connaught Place',
    latitude: 28.6315,
    longitude: 77.2167,
    pinCode: '110001',
  ),
  Area(
    id: 'delhi-hauz-khas',
    cityId: 'delhi',
    name: 'Hauz Khas',
    latitude: 28.5494,
    longitude: 77.2001,
    pinCode: '110016',
  ),
  Area(id: 'delhi-saket', cityId: 'delhi', name: 'Saket', latitude: 28.5245, longitude: 77.2066, pinCode: '110017'),
  Area(
    id: 'delhi-karol-bagh',
    cityId: 'delhi',
    name: 'Karol Bagh',
    latitude: 28.6519,
    longitude: 77.1909,
    pinCode: '110005',
  ),
  Area(
    id: 'delhi-aerocity',
    cityId: 'delhi',
    name: 'Aerocity',
    latitude: 28.5487,
    longitude: 77.1203,
    pinCode: '110037',
  ),
  // Hyderabad
  Area(
    id: 'hyd-hitec-city',
    cityId: 'hyderabad',
    name: 'HITEC City',
    latitude: 17.4435,
    longitude: 78.3772,
    pinCode: '500081',
  ),
  Area(
    id: 'hyd-gachibowli',
    cityId: 'hyderabad',
    name: 'Gachibowli',
    latitude: 17.4401,
    longitude: 78.3489,
    pinCode: '500032',
  ),
  Area(
    id: 'hyd-banjara-hills',
    cityId: 'hyderabad',
    name: 'Banjara Hills',
    latitude: 17.4156,
    longitude: 78.4347,
    pinCode: '500034',
  ),
  Area(
    id: 'hyd-jubilee-hills',
    cityId: 'hyderabad',
    name: 'Jubilee Hills',
    latitude: 17.4326,
    longitude: 78.4071,
    pinCode: '500033',
  ),
  // Expansion cities (no venues yet)
  Area(
    id: 'chennai-t-nagar',
    cityId: 'chennai',
    name: 'T. Nagar',
    latitude: 13.0418,
    longitude: 80.2341,
    pinCode: '600017',
  ),
  Area(id: 'chennai-adyar', cityId: 'chennai', name: 'Adyar', latitude: 13.0012, longitude: 80.2565, pinCode: '600020'),
  Area(
    id: 'kolkata-park-street',
    cityId: 'kolkata',
    name: 'Park Street',
    latitude: 22.5535,
    longitude: 88.3525,
    pinCode: '700016',
  ),
  Area(
    id: 'kolkata-salt-lake',
    cityId: 'kolkata',
    name: 'Salt Lake',
    latitude: 22.5867,
    longitude: 88.4171,
    pinCode: '700091',
  ),
  Area(
    id: 'jaipur-c-scheme',
    cityId: 'jaipur',
    name: 'C-Scheme',
    latitude: 26.9060,
    longitude: 75.8040,
    pinCode: '302001',
  ),
  Area(
    id: 'jaipur-malviya-nagar',
    cityId: 'jaipur',
    name: 'Malviya Nagar',
    latitude: 26.8549,
    longitude: 75.8243,
    pinCode: '302017',
  ),
  Area(
    id: 'ahmedabad-navrangpura',
    cityId: 'ahmedabad',
    name: 'Navrangpura',
    latitude: 23.0365,
    longitude: 72.5611,
    pinCode: '380009',
  ),
  Area(
    id: 'ahmedabad-prahlad-nagar',
    cityId: 'ahmedabad',
    name: 'Prahlad Nagar',
    latitude: 23.0120,
    longitude: 72.5108,
    pinCode: '380015',
  ),
  Area(id: 'goa-panaji', cityId: 'goa', name: 'Panaji', latitude: 15.4989, longitude: 73.8278, pinCode: '403001'),
  Area(id: 'goa-calangute', cityId: 'goa', name: 'Calangute', latitude: 15.5439, longitude: 73.7553, pinCode: '403516'),
];

/// Performance profile used to generate sample measurements.
enum SampleTier { excellent, good, fair, poor }

class SampleVenueSeed {
  const SampleVenueSeed(
    this.name,
    this.category,
    this.areaId,
    this.tier,
    this.testCount, [
    this.access = WifiAccessType.unknown,
  ]);

  final String name;
  final VenueCategory category;
  final String areaId;
  final SampleTier tier;

  /// Number of generated tests (some become mobile-data / failed and are excluded).
  final int testCount;
  final WifiAccessType access;
}

const _free = WifiAccessType.free;
const _paid = WifiAccessType.paid;
const _cond = WifiAccessType.complimentaryWithConditions;

const sampleVenueSeeds = <SampleVenueSeed>[
  // Mumbai
  SampleVenueSeed(
    'Harbourline Business Hotel',
    VenueCategory.luxuryHotel,
    'mumbai-lower-parel',
    SampleTier.excellent,
    28,
    _cond,
  ),
  SampleVenueSeed('Chai Circuit Café', VenueCategory.cafe, 'mumbai-bandra', SampleTier.good, 18, _free),
  SampleVenueSeed('Bandwidth Bistro', VenueCategory.restaurant, 'mumbai-bandra', SampleTier.fair, 9, _free),
  SampleVenueSeed('Monsoon Workspace', VenueCategory.coworking, 'mumbai-bkc', SampleTier.excellent, 32, _paid),
  SampleVenueSeed('Seaface Stay Inn', VenueCategory.budgetHotel, 'mumbai-colaba', SampleTier.poor, 7, _free),
  SampleVenueSeed('Lakeside Loft Cowork', VenueCategory.coworking, 'mumbai-powai', SampleTier.good, 15, _paid),
  SampleVenueSeed('Filter Kaapi House', VenueCategory.cafe, 'mumbai-dadar', SampleTier.fair, 6, _free),
  SampleVenueSeed('Transit Suites Andheri', VenueCategory.hotel, 'mumbai-andheri', SampleTier.good, 12, _cond),
  SampleVenueSeed('Bombay Bytes Café', VenueCategory.cafe, 'mumbai-andheri', SampleTier.good, 10, _free),
  SampleVenueSeed('Gateway Reading Room', VenueCategory.library, 'mumbai-colaba', SampleTier.fair, 4),
  SampleVenueSeed('Promenade WiFi Zone', VenueCategory.publicWifi, 'mumbai-bandra', SampleTier.poor, 5, _free),
  SampleVenueSeed('Parel Pantry', VenueCategory.restaurant, 'mumbai-lower-parel', SampleTier.good, 2),
  SampleVenueSeed('Powai Pod Hotel', VenueCategory.budgetHotel, 'mumbai-powai', SampleTier.fair, 0),
  // Bengaluru
  SampleVenueSeed('Byte Brew Roasters', VenueCategory.cafe, 'blr-koramangala', SampleTier.excellent, 22, _free),
  SampleVenueSeed('Sprint Desk Cowork', VenueCategory.coworking, 'blr-koramangala', SampleTier.excellent, 26, _paid),
  SampleVenueSeed('Indiranagar Social Table', VenueCategory.restaurant, 'blr-indiranagar', SampleTier.good, 11, _free),
  SampleVenueSeed('Garden City Residency', VenueCategory.hotel, 'blr-indiranagar', SampleTier.good, 14, _cond),
  SampleVenueSeed('HSR Hub Cowork', VenueCategory.coworking, 'blr-hsr', SampleTier.good, 12, _paid),
  SampleVenueSeed('Ragi & Roast Café', VenueCategory.cafe, 'blr-hsr', SampleTier.fair, 8, _free),
  SampleVenueSeed(
    'Whitefield Tech Suites',
    VenueCategory.luxuryHotel,
    'blr-whitefield',
    SampleTier.excellent,
    16,
    _cond,
  ),
  SampleVenueSeed('Whitefield Metro WiFi Point', VenueCategory.publicWifi, 'blr-whitefield', SampleTier.fair, 4, _free),
  SampleVenueSeed('Brigade Book Café', VenueCategory.cafe, 'blr-mg-road', SampleTier.fair, 6, _free),
  SampleVenueSeed('MG Road Budget Inn', VenueCategory.budgetHotel, 'blr-mg-road', SampleTier.poor, 5, _free),
  SampleVenueSeed('Cubbon Reading Hall', VenueCategory.library, 'blr-mg-road', SampleTier.good, 1),
  // Pune
  SampleVenueSeed('Koregaon Courtyard Hotel', VenueCategory.hotel, 'pune-koregaon-park', SampleTier.good, 10, _cond),
  SampleVenueSeed('Lane Seven Café', VenueCategory.cafe, 'pune-koregaon-park', SampleTier.good, 9, _free),
  SampleVenueSeed('Baner Bandwidth Cowork', VenueCategory.coworking, 'pune-baner', SampleTier.excellent, 12, _paid),
  SampleVenueSeed('Hill View Kitchen', VenueCategory.restaurant, 'pune-baner', SampleTier.fair, 5),
  SampleVenueSeed('Airport Road Inn', VenueCategory.budgetHotel, 'pune-viman-nagar', SampleTier.fair, 6, _free),
  SampleVenueSeed('Phase One Desk Hub', VenueCategory.coworking, 'pune-hinjewadi', SampleTier.good, 8, _paid),
  SampleVenueSeed('Kothrud Chai Adda', VenueCategory.cafe, 'pune-kothrud', SampleTier.fair, 2),
  // Delhi
  SampleVenueSeed('Connaught Circle Hotel', VenueCategory.hotel, 'delhi-cp', SampleTier.good, 9, _cond),
  SampleVenueSeed('Inner Circle Café', VenueCategory.cafe, 'delhi-cp', SampleTier.fair, 7, _free),
  SampleVenueSeed('Deer Park Café', VenueCategory.cafe, 'delhi-hauz-khas', SampleTier.good, 8, _free),
  SampleVenueSeed('Hauz Khas Studio Cowork', VenueCategory.coworking, 'delhi-hauz-khas', SampleTier.good, 7, _paid),
  SampleVenueSeed(
    'Aerocity Transit Hotel',
    VenueCategory.luxuryHotel,
    'delhi-aerocity',
    SampleTier.excellent,
    9,
    _cond,
  ),
  SampleVenueSeed('Saket Select Diner', VenueCategory.restaurant, 'delhi-saket', SampleTier.poor, 5),
  SampleVenueSeed('Karol Bagh Guest House', VenueCategory.budgetHotel, 'delhi-karol-bagh', SampleTier.fair, 0),
  // Hyderabad
  SampleVenueSeed('Cyber Towers Cowork', VenueCategory.coworking, 'hyd-hitec-city', SampleTier.good, 4, _paid),
  SampleVenueSeed('Gachibowli Grind Café', VenueCategory.cafe, 'hyd-gachibowli', SampleTier.fair, 3, _free),
  SampleVenueSeed('Banjara Heritage Hotel', VenueCategory.hotel, 'hyd-banjara-hills', SampleTier.good, 2),
  SampleVenueSeed('Jubilee Bites', VenueCategory.restaurant, 'hyd-jubilee-hills', SampleTier.fair, 1),
  SampleVenueSeed('HITEC Business Inn', VenueCategory.hotel, 'hyd-hitec-city', SampleTier.good, 0),
];
