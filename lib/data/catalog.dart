import 'package:homizi/data/places.dart';
import 'package:homizi/models/records.dart';

const demoSuresh = '11111111-2222-4333-8444-555555555501';
const demoRohan = '11111111-2222-4333-8444-555555555502';
const demoSunita = '11111111-2222-4333-8444-555555555503';
const demoAnanya = '11111111-2222-4333-8444-555555555504';
const demoHarsh = '11111111-2222-4333-8444-555555555505';
const demoMeera = '11111111-2222-4333-8444-555555555506';
const demoJay = '11111111-2222-4333-8444-555555555507';
const demoNeel = '11111111-2222-4333-8444-555555555508';

HomeListing _home({
  required String id,
  required String userId,
  required String ownerName,
  required String kind,
  required String listingType,
  required String title,
  required String area,
  required List<String> furniture,
  required List<String> amenities,
  String? buildingName,
  String? societyName,
  String? bhk,
  double? rent,
  double? deposit,
  double? maintenance,
  String? parking,
  DateTime? possession,
  bool consent = true,
  bool? livingThere,
  bool? someoneLeaving,
  int? personsLeaving,
  int? personsRequired,
  double? brokerage,
  bool perPerson = false,
  String? pgName,
  String? cover,
  bool shareSingle = false,
  double? singleRent,
  double? singleDeposit,
  double? singleMaintenance,
  bool shareDouble = false,
  double? doubleRent,
  double? doubleDeposit,
  double? doubleMaintenance,
  bool shareTriple = false,
  double? tripleRent,
  double? tripleDeposit,
  double? tripleMaintenance,
}) {
  final place = ahmedabadAreas[area]!;
  return HomeListing(
    id: id,
    userId: userId,
    ownerName: ownerName,
    kind: kind,
    listingType: listingType,
    title: title,
    buildingName: buildingName,
    societyName: societyName,
    area: area,
    landmark: place.landmark,
    pincode: place.pincode,
    possession: possession,
    bhk: bhk,
    rent: rent,
    deposit: deposit,
    maintenance: maintenance,
    furniture: furniture,
    amenities: amenities,
    parking: parking,
    nearby: nearbyFor(place.pincode),
    photos: const ['Room', 'Kitchen', 'WC', 'Hall'],
    consent: consent,
    livingThere: livingThere,
    someoneLeaving: someoneLeaving,
    personsLeaving: personsLeaving,
    personsRequired: personsRequired,
    brokerage: brokerage,
    perPerson: perPerson,
    pgName: pgName,
    cover: cover,
    shareSingle: shareSingle,
    singleRent: singleRent,
    singleDeposit: singleDeposit,
    singleMaintenance: singleMaintenance,
    shareDouble: shareDouble,
    doubleRent: doubleRent,
    doubleDeposit: doubleDeposit,
    doubleMaintenance: doubleMaintenance,
    shareTriple: shareTriple,
    tripleRent: tripleRent,
    tripleDeposit: tripleDeposit,
    tripleMaintenance: tripleMaintenance,
  );
}

const _furnished = ['Bed', 'Wardrobe', 'Sofa', 'Dining table', 'Fridge', 'AC'];

List<HomeListing> demoListings() {
  return [
    _home(
      id: 'demo-sai',
      userId: demoSuresh,
      ownerName: 'Suresh Kulkarni',
      kind: 'owner',
      listingType: 'full_flat',
      title: '2 BHK at Sai Residency, a short walk from Law Garden',
      cover: 'assets/photos/living_01.jpg',
      area: 'Navrangpura',
      buildingName: 'Sai Residency',
      bhk: '2',
      rent: 14000,
      deposit: 40000,
      maintenance: 1500,
      furniture: _furnished,
      amenities: const ['Lift', 'Power backup', 'Security', 'CCTV'],
      parking: 'bike',
      possession: DateTime(2026, 7, 1),
      livingThere: false,
    ),
    _home(
      id: 'demo-bodakdev',
      userId: demoSuresh,
      ownerName: 'Suresh Kulkarni',
      kind: 'owner',
      listingType: 'full_flat',
      title: '3 BHK at Orchid Plaza, Bodakdev',
      cover: 'assets/photos/living_02.jpg',
      area: 'Bodakdev',
      buildingName: 'Orchid Plaza',
      bhk: '3',
      rent: 32000,
      deposit: 80000,
      maintenance: 2500,
      furniture: _furnished,
      amenities: const ['Lift', 'Gym', 'Power backup'],
      parking: 'car',
      possession: DateTime(2026, 8, 1),
    ),
    _home(
      id: 'demo-satellite',
      userId: demoRohan,
      ownerName: 'Rohan Dalal',
      kind: 'broker',
      listingType: 'shared_room',
      title: 'Shared room in Shantam Heights, Satellite',
      cover: 'assets/photos/bed_01.jpg',
      area: 'Satellite',
      buildingName: 'Shantam Heights',
      bhk: '3',
      rent: 9000,
      deposit: 18000,
      maintenance: 500,
      furniture: const ['Bed', 'Wardrobe'],
      amenities: const ['Lift', 'Security', 'Wi-Fi'],
      parking: 'bike',
      possession: DateTime(2026, 6, 1),
      someoneLeaving: true,
      personsLeaving: 1,
      personsRequired: 1,
      brokerage: 9000,
      perPerson: true,
    ),
    _home(
      id: 'demo-pg',
      userId: demoSunita,
      ownerName: 'Sunita Rao',
      kind: 'pg',
      listingType: 'pg',
      title: 'Sunita PG, a quiet lane off Navrangpura',
      cover: 'assets/photos/dining_01.jpg',
      area: 'Navrangpura',
      pgName: 'Sunita PG',
      furniture: const ['Bed', 'Wardrobe'],
      amenities: const ['Wi-Fi', 'Housekeeping', 'Geyser'],
      parking: 'both',
      shareSingle: true,
      singleRent: 14000,
      singleDeposit: 14000,
      singleMaintenance: 500,
      shareDouble: true,
      doubleRent: 9000,
      doubleDeposit: 9000,
      doubleMaintenance: 400,
      shareTriple: true,
      tripleRent: 7000,
      tripleDeposit: 7000,
      tripleMaintenance: 300,
    ),
    _home(
      id: 'demo-row',
      userId: demoSuresh,
      ownerName: 'Suresh Kulkarni',
      kind: 'owner',
      listingType: 'rowhouse',
      title: 'Row house in Shree Bungalows, Paldi',
      cover: 'assets/photos/exterior_01.jpg',
      area: 'Paldi',
      societyName: 'Shree Bungalows',
      bhk: '3',
      furniture: _furnished,
      amenities: const ['Parking', 'Security'],
      parking: 'car',
      consent: false,
    ),
  ];
}

List<MatePerson> demoMates() {
  return [
    MatePerson(
      userId: demoAnanya,
      name: 'Ananya Deshpande',
      photo: 'sample:ananya',
      gender: 'female',
      food: 'veg',
      smoking: 'non_smoker',
      drinking: 'occasional',
      cleanliness: 'mandatory',
      cooking: 'should_cook',
      pets: false,
      office: 'Navrangpura, Ahmedabad',
      moveIn: DateTime(2026, 7, 1),
      maxBudget: 16000,
    ),
    MatePerson(
      userId: demoHarsh,
      name: 'Harsh Patel',
      photo: 'sample:harsh',
      gender: 'male',
      food: 'nonveg',
      smoking: 'non_smoker',
      drinking: 'non_drinker',
      cleanliness: 'mandatory',
      cooking: 'should_cook',
      pets: false,
      office: 'Satellite, Ahmedabad',
      moveIn: DateTime(2026, 8, 1),
      maxBudget: 12000,
    ),
    MatePerson(
      userId: demoMeera,
      name: 'Meera Shah',
      photo: 'sample:meera',
      gender: 'female',
      food: 'veg',
      smoking: 'smoker',
      drinking: 'drinker',
      cleanliness: 'allowed_if_messy',
      cooking: 'ok_hire_cook',
      pets: true,
      office: 'Bopal, Ahmedabad',
      moveIn: DateTime(2026, 9, 1),
      maxBudget: 10000,
    ),
  ];
}

List<FlatsPerson> demoSeekers() {
  return [
    FlatsPerson(
      userId: demoJay,
      name: 'Jay Mehta',
      photo: 'sample:jay',
      dob: DateTime(1998, 1, 1),
      city: 'Ahmedabad',
      languages: const ['Gujarati', 'Hindi', 'English'],
      tenantType: 'bachelor',
      office: 'CG Road, Ahmedabad',
      smoker: false,
      drinker: false,
      wake: 'early_awake',
      food: 'veg',
      pets: false,
      cooking: true,
    ),
    FlatsPerson(
      userId: demoNeel,
      name: 'Neel Trivedi',
      photo: 'sample:neel',
      dob: DateTime(1996, 4, 1),
      city: 'Ahmedabad',
      languages: const ['Gujarati', 'English'],
      tenantType: 'family',
      office: 'Bopal, Ahmedabad',
      smoker: true,
      drinker: true,
      wake: 'night_owl',
      food: 'nonveg',
      pets: true,
      cooking: false,
    ),
  ];
}

const samplePortraits = <String, String>{
  'sample:face': 'assets/avatars/avatar_01.webp',
  'sample:ananya': 'assets/avatars/avatar_01.webp',
  'sample:harsh': 'assets/avatars/avatar_02.webp',
  'sample:meera': 'assets/avatars/avatar_03.webp',
  'sample:jay': 'assets/avatars/avatar_04.webp',
  'sample:neel': 'assets/avatars/avatar_05.webp',
  'sample:suresh': 'assets/avatars/avatar_06.webp',
};

String? portraitAsset(String? photo) {
  if (photo == null) {
    return null;
  }
  final mapped = samplePortraits[photo];
  if (mapped != null) {
    return mapped;
  }
  if (photo.startsWith('assets/')) {
    return photo;
  }
  return null;
}

String sampleInitial(String? photo, String name) {
  if (photo != null && photo.contains(':')) {
    final tail = photo.split(':').last;
    if (tail.isNotEmpty) {
      return tail[0].toUpperCase();
    }
  }
  if (name.isEmpty) {
    return 'H';
  }
  return name[0].toUpperCase();
}
