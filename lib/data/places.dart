import 'dart:math' as math;

class Place {
  const Place({
    required this.area,
    required this.landmark,
    required this.pincode,
    required this.lat,
    required this.lng,
  });

  final String area;
  final String landmark;
  final String pincode;
  final double lat;
  final double lng;
}

const ahmedabadAreas = <String, Place>{
  'Navrangpura': Place(
    area: 'Navrangpura',
    landmark: 'Near Law Garden',
    pincode: '380009',
    lat: 23.036,
    lng: 72.561,
  ),
  'Ellisbridge': Place(
    area: 'Ellisbridge',
    landmark: 'Near Ellisbridge town hall',
    pincode: '380006',
    lat: 23.022,
    lng: 72.571,
  ),
  'Paldi': Place(
    area: 'Paldi',
    landmark: 'Off Paldi cross road',
    pincode: '380007',
    lat: 23.011,
    lng: 72.563,
  ),
  'Ambawadi': Place(
    area: 'Ambawadi',
    landmark: 'Near Ambawadi circle',
    pincode: '380006',
    lat: 23.022,
    lng: 72.547,
  ),
  'Satellite': Place(
    area: 'Satellite',
    landmark: 'Opposite Jodhpur cross road',
    pincode: '380015',
    lat: 23.030,
    lng: 72.517,
  ),
  'Vastrapur': Place(
    area: 'Vastrapur',
    landmark: 'Near Vastrapur lake',
    pincode: '380015',
    lat: 23.039,
    lng: 72.529,
  ),
  'Bodakdev': Place(
    area: 'Bodakdev',
    landmark: 'Near Taj Skyline',
    pincode: '380054',
    lat: 23.046,
    lng: 72.516,
  ),
  'Thaltej': Place(
    area: 'Thaltej',
    landmark: 'Near Thaltej cross road',
    pincode: '380059',
    lat: 23.050,
    lng: 72.496,
  ),
  'Prahlad Nagar': Place(
    area: 'Prahlad Nagar',
    landmark: 'Near Prahlad Nagar garden',
    pincode: '380015',
    lat: 23.012,
    lng: 72.512,
  ),
  'Bopal': Place(
    area: 'Bopal',
    landmark: 'Near Bopal gam',
    pincode: '380058',
    lat: 23.033,
    lng: 72.465,
  ),
  'Gota': Place(
    area: 'Gota',
    landmark: 'Near Gota cross road',
    pincode: '382481',
    lat: 23.107,
    lng: 72.548,
  ),
  'Chandkheda': Place(
    area: 'Chandkheda',
    landmark: 'Near ONGC colony',
    pincode: '382424',
    lat: 23.112,
    lng: 72.572,
  ),
  'Naranpura': Place(
    area: 'Naranpura',
    landmark: 'Near Naranpura gam',
    pincode: '380013',
    lat: 23.056,
    lng: 72.562,
  ),
  'Nikol': Place(
    area: 'Nikol',
    landmark: 'Near Nikol canal',
    pincode: '382350',
    lat: 23.046,
    lng: 72.650,
  ),
  'Maninagar': Place(
    area: 'Maninagar',
    landmark: 'Near Maninagar railway station',
    pincode: '380008',
    lat: 23.000,
    lng: 72.602,
  ),
  'CG Road': Place(
    area: 'CG Road',
    landmark: 'Near Municipal market',
    pincode: '380009',
    lat: 23.031,
    lng: 72.557,
  ),
  'Law Garden': Place(
    area: 'Law Garden',
    landmark: 'Beside Law Garden',
    pincode: '380006',
    lat: 23.027,
    lng: 72.560,
  ),
  'Gurukul': Place(
    area: 'Gurukul',
    landmark: 'Near Gurukul road',
    pincode: '380052',
    lat: 23.048,
    lng: 72.528,
  ),
  'Shivranjani': Place(
    area: 'Shivranjani',
    landmark: 'Near Shivranjani cross road',
    pincode: '380015',
    lat: 23.031,
    lng: 72.528,
  ),
  'Ashram Road': Place(
    area: 'Ashram Road',
    landmark: 'Near Income Tax circle',
    pincode: '380009',
    lat: 23.041,
    lng: 72.571,
  ),
};

const buildingDirectory = <String, String>{
  'Sai Residency': 'Navrangpura',
  'Shantam Heights': 'Satellite',
  'Orchid Plaza': 'Bodakdev',
  'Rajvi Towers': 'Vastrapur',
};

const societyDirectory = <String, String>{
  'Shree Bungalows': 'Paldi',
  'Bopal Greens': 'Bopal',
};

const nearbyByPincode = <String, Map<String, String>>{
  '380009': {
    'metro': 'SP Stadium · 1.4 km',
    'bus': 'Navrangpura bus stop · 400 m',
    'market': 'Law Garden night market',
    'hospital': 'VS Hospital · 2.1 km',
    'school': 'CN Vidyalaya · 1.1 km',
  },
  '380015': {
    'metro': 'Gujarat University · 2.4 km',
    'bus': 'Jodhpur cross road · 500 m',
    'market': 'Satellite fruit market',
    'hospital': 'SAL Hospital · 2.8 km',
    'school': 'Anand Niketan · 1.6 km',
  },
  '380054': {
    'metro': 'Thaltej · 3.1 km',
    'bus': 'Bodakdev cross road · 350 m',
    'market': 'Iskcon circle market',
    'hospital': 'Zydus Hospital · 3.4 km',
    'school': 'Udgam School · 2.2 km',
  },
  '380007': {
    'metro': 'Old High Court · 1.8 km',
    'bus': 'Paldi bus stand · 600 m',
    'market': 'Paldi vegetable market',
    'hospital': 'NHL Medical College · 1.5 km',
    'school': 'Diwan Ballubhai · 900 m',
  },
  '380058': {
    'metro': 'APMC · 4.2 km',
    'bus': 'Bopal gam · 400 m',
    'market': 'Bopal weekly market',
    'hospital': 'Sterling Bopal · 1.9 km',
    'school': 'Mahatma Gandhi School · 1.2 km',
  },
};

const fallbackNearby = <String, String>{
  'metro': 'Nearest metro in Ahmedabad',
  'bus': 'AMTS / BRTS stop nearby',
  'market': 'Local market',
  'hospital': 'Civil hospital side of the city',
  'school': 'Municipal school nearby',
};

Map<String, String> nearbyFor(String? pincode) {
  if (pincode != null && nearbyByPincode.containsKey(pincode)) {
    return nearbyByPincode[pincode]!;
  }
  return fallbackNearby;
}

Place? placeForArea(String? area) {
  if (area == null) {
    return null;
  }
  return ahmedabadAreas[area];
}

/// Longest area name wins, so "Prahlad Nagar" beats a shorter fragment.
String? areaIn(String text) {
  final lower = text.toLowerCase();
  final names = ahmedabadAreas.keys.toList()
    ..sort((a, b) => b.length.compareTo(a.length));
  for (final name in names) {
    if (lower.contains(name.toLowerCase())) {
      return name;
    }
  }
  return null;
}

Place? autofillBuilding(String name) {
  final key = _matchKey(buildingDirectory.keys, name);
  if (key == null) {
    return null;
  }
  return ahmedabadAreas[buildingDirectory[key]];
}

Place? autofillSociety(String name) {
  final key = _matchKey(societyDirectory.keys, name);
  if (key == null) {
    return null;
  }
  return ahmedabadAreas[societyDirectory[key]];
}

String? _matchKey(Iterable<String> keys, String name) {
  final trimmed = name.trim().toLowerCase();
  if (trimmed.isEmpty) {
    return null;
  }
  for (final key in keys) {
    if (key.toLowerCase() == trimmed) {
      return key;
    }
  }
  return null;
}

/// Minutes between two addresses or area names. Same area is 12 minutes.
/// Unknown areas return null so the commute rule does not invent a match.
int? commuteMinutes(String from, String to) {
  final start = areaIn(from) ?? (ahmedabadAreas.containsKey(from) ? from : null);
  final end = areaIn(to) ?? (ahmedabadAreas.containsKey(to) ? to : null);
  if (start == null || end == null) {
    return null;
  }
  if (start == end) {
    return 12;
  }
  final a = ahmedabadAreas[start]!;
  final b = ahmedabadAreas[end]!;
  final km = _km(a.lat, a.lng, b.lat, b.lng);
  final minutes = (km / 16 * 60).round();
  if (minutes < 8) {
    return 8;
  }
  if (minutes > 90) {
    return 90;
  }
  return minutes;
}

double _km(double lat1, double lon1, double lat2, double lon2) {
  const earth = 6371.0;
  final dLat = _rad(lat2 - lat1);
  final dLon = _rad(lon2 - lon1);
  final h =
      math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(_rad(lat1)) *
          math.cos(_rad(lat2)) *
          math.sin(dLon / 2) *
          math.sin(dLon / 2);
  return 2 * earth * math.asin(math.min(1, math.sqrt(h)));
}

double _rad(double deg) => deg * math.pi / 180;
