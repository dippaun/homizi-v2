import 'package:homizi/data/places.dart';
import 'package:homizi/data/rule_seed.dart';
import 'package:homizi/format.dart';
import 'package:homizi/models/records.dart';

const fitLabels = <String, String>{
  'pref_areas': 'Area',
  'pref_bhk': 'BHK',
  'pref_max_budget': 'Budget',
  'pref_listing_type': 'Type',
  'pref_furnishing': 'Furnishing',
  'pref_amenities': 'Amenities',
  'pref_occupancy_type': 'Occupancy',
  'pref_parking': 'Parking',
  'pref_max_commute_min': 'Commute',
  'pref_roommate_gender': 'Gender',
  'pref_food': 'Food',
  'pref_smoking': 'Smoking',
  'pref_drinking': 'Drinking',
  'pref_cleanliness': 'Cleanliness',
  'pref_cooking': 'Cooking',
  'pref_pets': 'Pets',
  'pref_looking_for': 'Looking for',
  'pref_smoker_allowed': 'Smoker',
  'pref_drinker_allowed': 'Drinker',
  'pref_late_coming_allowed': 'Late coming',
};

int scoreOf(List<FitRow> rows) {
  final total = rows.fold<int>(0, (sum, row) => sum + row.weight);
  final earned = rows.fold<int>(
    0,
    (sum, row) => sum + (row.ok ? row.weight : 0),
  );
  if (total <= 0) {
    return 0;
  }
  if (total == 100) {
    return earned.clamp(0, 100);
  }
  return ((earned * 100) / total).round().clamp(0, 100);
}

List<FitRow> _ordered(List<FitRow> rows) {
  final yes = rows.where((row) => row.ok).toList();
  final no = rows.where((row) => !row.ok).toList();
  return [...yes, ...no];
}

Scored _pack({
  required String matchedUserId,
  required String matchedName,
  required String matchType,
  required List<FitRow> rows,
  String? listingId,
  String? listingKind,
}) {
  final ordered = _ordered(rows);
  return Scored(
    matchedUserId: matchedUserId,
    matchedName: matchedName,
    listingId: listingId,
    listingKind: listingKind,
    matchType: matchType,
    score: scoreOf(ordered),
    matchedOn: [
      for (final row in ordered)
        if (row.ok) row.column,
    ],
    fits: ordered,
  );
}

List<Rule> rulesFor(List<Rule> rules, String set) {
  return [
    for (final rule in rules)
      if (rule.ruleSet == set) rule,
  ];
}

/// A later possession is still returned. Move-in is not a scored rule.
List<Scored> scoreListings({
  required List<Rule> rules,
  required FlatsWish pref,
  required String seekerId,
  String city = 'Ahmedabad',
  required List<HomeListing> listings,
}) {
  final set = rulesFor(rules, 'tenant_flats_pref_to_listings');
  final scored = <Scored>[];
  final wantCity = city.trim().toLowerCase();
  for (final listing in listings) {
    if (listing.userId == seekerId || listing.status != 'published') {
      continue;
    }
    if (listing.city.trim().toLowerCase() != wantCity) {
      continue;
    }
    final rows = <FitRow>[
      for (final rule in set) ?_listingRow(rule, pref, listing),
    ];
    scored.add(
      _pack(
        matchedUserId: listing.userId,
        matchedName: listing.ownerName,
        matchType: 'flat',
        rows: rows,
        listingId: listing.id,
        listingKind: listing.kind,
      ),
    );
  }
  scored.sort((a, b) => b.score.compareTo(a.score));
  return scored;
}

FitRow? _listingRow(Rule rule, FlatsWish pref, HomeListing listing) {
  if (_listingUnanswered(rule.prefColumn, pref)) {
    return null;
  }
  final label = fitLabels[rule.prefColumn] ?? rule.prefColumn;
  final (ok, detail) = switch (rule.prefColumn) {
    'pref_areas' => _area(pref, listing),
    'pref_bhk' => _bhk(pref, listing),
    'pref_max_budget' => _budget(pref, listing),
    'pref_listing_type' => _type(pref, listing),
    'pref_furnishing' => _furnishing(pref, listing),
    'pref_amenities' => _amenities(pref, listing),
    'pref_occupancy_type' => _occupancy(pref, listing),
    'pref_parking' => _parking(pref, listing),
    'pref_max_commute_min' => _commute(pref, listing),
    _ => (false, label),
  };
  return FitRow(
    column: rule.prefColumn,
    label: label,
    ok: ok,
    weight: rule.weight,
    detail: detail,
  );
}

bool _listingUnanswered(String column, FlatsWish pref) {
  return switch (column) {
    'pref_areas' => pref.areas.isEmpty,
    'pref_bhk' => pref.bhks.isEmpty,
    'pref_max_budget' => pref.maxBudget == null,
    'pref_listing_type' => pref.types.isEmpty,
    'pref_furnishing' => pref.furnishing == null,
    'pref_amenities' => pref.amenities.isEmpty,
    'pref_occupancy_type' => pref.occupancy == null,
    'pref_parking' => pref.parking == null,
    'pref_max_commute_min' => pref.maxCommute == null,
    _ => true,
  };
}

(bool, String) _area(FlatsWish pref, HomeListing listing) {
  final ok = pref.areas.any(
    (area) => area.toLowerCase() == listing.area.toLowerCase(),
  );
  return (ok, 'Area ${listing.area}');
}

(bool, String) _bhk(FlatsWish pref, HomeListing listing) {
  final bhk = listing.bhk;
  final ok = bhk != null && pref.bhks.contains(bhk);
  return (ok, bhk == null ? 'BHK not listed' : bhkLabel(bhk));
}

(bool, String) _budget(FlatsWish pref, HomeListing listing) {
  final rent = listing.rentFor(pref.occupancy);
  final cap = pref.maxBudget;
  if (rent == null || cap == null) {
    return (false, 'Rent not listed');
  }
  return (cap >= rent, 'Budget ${inr(rent)} ≤ ${inr(cap)}');
}

(bool, String) _type(FlatsWish pref, HomeListing listing) {
  final ok = pref.types.contains(listing.listingType);
  return (ok, typeLabel(listing.listingType));
}

(bool, String) _furnishing(FlatsWish pref, HomeListing listing) {
  final need = furnishingNeeds[pref.furnishing];
  if (need == null) {
    return (false, 'Furnishing not set');
  }
  final have = listing.furniture.map((item) => item.toLowerCase()).toSet();
  final ok = need.every((item) => have.contains(item.toLowerCase()));
  return (ok, furnishingLabel(pref.furnishing));
}

(bool, String) _amenities(FlatsWish pref, HomeListing listing) {
  if (pref.amenities.isEmpty) {
    return (false, 'No amenities chosen');
  }
  final have = listing.amenities.map((item) => item.toLowerCase()).toSet();
  final ok = pref.amenities.every((item) => have.contains(item.toLowerCase()));
  return (ok, pref.amenities.join(', '));
}

(bool, String) _occupancy(FlatsWish pref, HomeListing listing) {
  final want = pref.occupancy;
  if (want == null) {
    return (false, 'Occupancy not set');
  }
  final ok = switch (want) {
    'full_flat' =>
      listing.listingType == 'full_flat' ||
          listing.listingType == 'rowhouse' ||
          listing.listingType == 'bungalow',
    'single' =>
      (listing.listingType == 'pg' && listing.shareSingle) ||
          listing.listingType == 'shared_room',
    'double' =>
      (listing.listingType == 'pg' && listing.shareDouble) ||
          (listing.listingType == 'shared_room' &&
              (listing.personsRequired ?? 0) >= 2),
    'triple' =>
      (listing.listingType == 'pg' && listing.shareTriple) ||
          (listing.listingType == 'shared_room' &&
              (listing.personsRequired ?? 0) >= 3),
    _ => false,
  };
  return (ok, occupancyLabel(want));
}

(bool, String) _parking(FlatsWish pref, HomeListing listing) {
  final ok =
      pref.parking != null &&
      listing.parking != null &&
      pref.parking == listing.parking;
  return (ok, 'Parking: ${parkingLabel(listing.parking)}');
}

(bool, String) _commute(FlatsWish pref, HomeListing listing) {
  final limit = pref.maxCommute;
  final minutes = commuteMinutes(pref.commuteFrom, listing.area);
  if (limit == null || minutes == null) {
    return (false, 'Commute not known');
  }
  return (minutes <= limit, 'Commute $minutes min');
}

List<Scored> scoreMates({
  required List<Rule> rules,
  required MateWish pref,
  required MatePerson seeker,
  required List<MatePerson> people,
}) {
  final set = rulesFor(rules, 'flatmate_pref_to_flatmates');
  final scored = <Scored>[];
  final wantCity = seeker.city.trim().toLowerCase();
  for (final person in people) {
    if (person.userId == seeker.userId || !person.autoPost) {
      continue;
    }
    if (person.city.trim().toLowerCase() != wantCity) {
      continue;
    }
    final rows = <FitRow>[
      for (final rule in set) ?_mateRow(rule, pref, seeker, person),
    ];
    scored.add(
      _pack(
        matchedUserId: person.userId,
        matchedName: person.name,
        matchType: 'flatmate',
        rows: rows,
      ),
    );
  }
  scored.sort((a, b) => b.score.compareTo(a.score));
  return scored;
}

FitRow? _mateRow(
  Rule rule,
  MateWish pref,
  MatePerson seeker,
  MatePerson person,
) {
  if (_mateUnanswered(rule.prefColumn, pref)) {
    return null;
  }
  final label = fitLabels[rule.prefColumn] ?? rule.prefColumn;
  final (ok, detail) = switch (rule.prefColumn) {
    'pref_roommate_gender' => _gender(pref.gender, person.gender),
    'pref_food' => _food(pref.food, person.food),
    'pref_smoking' => _eqText(pref.smoking, person.smoking, smokingLabel),
    'pref_drinking' => _eqText(pref.drinking, person.drinking, drinkingLabel),
    'pref_cleanliness' => _eqText(
      pref.cleanliness,
      person.cleanliness,
      cleanLabel,
    ),
    'pref_cooking' => _eqText(pref.cooking, person.cooking, cookLabel),
    'pref_pets' => _pets(pref.pets, person.pets),
    'pref_max_commute_min' => _bothCommute(pref, seeker, person),
    _ => (false, label),
  };
  return FitRow(
    column: rule.prefColumn,
    label: label,
    ok: ok,
    weight: rule.weight,
    detail: detail,
  );
}

bool _mateUnanswered(String column, MateWish pref) {
  return switch (column) {
    'pref_roommate_gender' => pref.gender == null,
    'pref_food' => pref.food == null,
    'pref_smoking' => pref.smoking == null,
    'pref_drinking' => pref.drinking == null,
    'pref_cleanliness' => pref.cleanliness == null,
    'pref_cooking' => pref.cooking == null,
    'pref_pets' => pref.pets == null,
    'pref_max_commute_min' => pref.maxCommute == null,
    _ => true,
  };
}

(bool, String) _gender(String? pref, String? target) {
  if (pref == null || target == null) {
    return (false, 'Gender not set');
  }
  if (pref == 'both') {
    return (
      target == 'male' || target == 'female' || target == 'prefer_not_to_say',
      'Gender ${genderLabel(target)}',
    );
  }
  if (target == 'prefer_not_to_say') {
    return (true, 'Gender ${genderLabel(target)}');
  }
  return (pref == target, 'Gender ${genderLabel(target)}');
}

(bool, String) _food(String? pref, String? target) {
  if (pref == null || target == null) {
    return (false, 'Food not set');
  }
  final ok = switch (pref) {
    'nonveg' => target == 'veg' || target == 'eggetarian' || target == 'nonveg',
    _ => pref == target,
  };
  return (ok, 'Food ${foodLabel(target)}');
}

(bool, String) _eqText(
  String? pref,
  String? target,
  String Function(String?) label,
) {
  if (pref == null || target == null) {
    return (false, label(target));
  }
  return (pref == target, label(target));
}

(bool, String) _pets(bool? pref, bool? target) {
  if (pref == null || target == null) {
    return (false, 'Pets not set');
  }
  final text = target ? 'Has pets' : 'No pets';
  return (pref == target, text);
}

(bool, String) _bothCommute(
  MateWish pref,
  MatePerson seeker,
  MatePerson person,
) {
  final limit = pref.maxCommute;
  final minutes = commuteMinutes(seeker.office, person.office);
  if (limit == null || minutes == null) {
    return (false, 'Commute not known');
  }
  return (minutes <= limit, 'Commute both under $limit min · $minutes min');
}

List<Scored> scoreTenants({
  required List<Rule> rules,
  required OwnerWish pref,
  required String ownerId,
  String city = 'Ahmedabad',
  required List<FlatsPerson> tenants,
}) {
  final set = rulesFor(rules, 'owner_pref_to_tenant_flats');
  final scored = <Scored>[];
  final wantCity = city.trim().toLowerCase();
  for (final tenant in tenants) {
    if (tenant.userId == ownerId || !tenant.autoPost) {
      continue;
    }
    if (tenant.city.trim().toLowerCase() != wantCity) {
      continue;
    }
    final rows = <FitRow>[
      for (final rule in set) ?_ownerRow(rule, pref, tenant),
    ];
    scored.add(
      _pack(
        matchedUserId: tenant.userId,
        matchedName: tenant.name,
        matchType: 'tenant',
        rows: rows,
      ),
    );
  }
  scored.sort((a, b) => b.score.compareTo(a.score));
  return scored;
}

FitRow? _ownerRow(Rule rule, OwnerWish pref, FlatsPerson tenant) {
  if (_ownerUnanswered(rule.prefColumn, pref)) {
    return null;
  }
  final label = fitLabels[rule.prefColumn] ?? rule.prefColumn;
  final (ok, detail) = switch (rule.prefColumn) {
    'pref_looking_for' => (
      pref.lookingFor != null && pref.lookingFor == tenant.tenantType,
      'Looking for ${tenant.tenantType ?? 'not set'}',
    ),
    'pref_smoker_allowed' => _allowed(
      pref.smokerAllowed,
      tenant.smoker,
      'Smoker',
    ),
    'pref_drinker_allowed' => _allowed(
      pref.drinkerAllowed,
      tenant.drinker,
      'Drinker',
    ),
    'pref_late_coming_allowed' => _late(pref.lateAllowed, tenant.wake),
    _ => (false, label),
  };
  return FitRow(
    column: rule.prefColumn,
    label: label,
    ok: ok,
    weight: rule.weight,
    detail: detail,
  );
}

bool _ownerUnanswered(String column, OwnerWish pref) {
  return switch (column) {
    'pref_looking_for' => pref.lookingFor == null,
    'pref_smoker_allowed' => pref.smokerAllowed == null,
    'pref_drinker_allowed' => pref.drinkerAllowed == null,
    'pref_late_coming_allowed' => pref.lateAllowed == null,
    _ => true,
  };
}

(bool, String) _allowed(bool? allowed, bool? actual, String name) {
  if (allowed == null) {
    return (false, '$name not set');
  }
  if (allowed) {
    return (true, '$name allowed');
  }
  return (actual == false, actual == false ? 'Not a $name' : name);
}

(bool, String) _late(bool? allowed, String? wake) {
  if (allowed == null) {
    return (false, 'Late coming not set');
  }
  if (allowed) {
    return (true, 'Late coming allowed');
  }
  return (wake == 'early_awake', wakeLabel(wake));
}

String? photoGap(List<String> photos) {
  if (photos.length < 3) {
    return 'Add at least 3 photos.';
  }
  for (final required in const ['Room', 'Kitchen', 'WC']) {
    if (!photos.contains(required)) {
      return 'Add a $required photo.';
    }
  }
  if (photos.first != 'Room') {
    return 'The first photo must be the room.';
  }
  var last = -1;
  for (final label in photos) {
    final index = photoSequence.indexOf(label);
    if (index < 0 || index < last) {
      return 'Keep photos in sequence: Room, Kitchen, WC, Hall, Balcony, then the building exterior.';
    }
    last = index;
  }
  return null;
}

/// Mirrors the publish checks in the schema.
String? publishBlocker({
  required String kind,
  required String listingType,
  required String title,
  required bool consent,
  double? rent,
  bool shareSingle = false,
  bool shareDouble = false,
  bool shareTriple = false,
  double? singleRent,
  double? doubleRent,
  double? tripleRent,
}) {
  if (title.trim().isEmpty) {
    return 'Add a title.';
  }
  if (kind == 'pg') {
    if (!shareSingle && !shareDouble && !shareTriple) {
      return 'Choose a sharing.';
    }
    if (shareSingle && singleRent == null) {
      return 'Add the single rent.';
    }
    if (shareDouble && doubleRent == null) {
      return 'Add the double rent.';
    }
    if (shareTriple && tripleRent == null) {
      return 'Add the triple rent.';
    }
    return null;
  }
  if (listingType == 'rowhouse' || listingType == 'bungalow') {
    return null;
  }
  if (rent == null) {
    return 'Add the rent.';
  }
  if (!consent) {
    return 'Accept the terms.';
  }
  return null;
}
