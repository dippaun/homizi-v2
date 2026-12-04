import 'package:homizi/models/records.dart';

/// Same rows as the insert in supabase/migrations. Weights are the spec's.
const matchingRuleSeed = <Rule>[
  Rule(
    ruleSet: 'tenant_flats_pref_to_listings',
    prefColumn: 'pref_areas',
    targetColumn: 'area',
    operatorName: 'eq',
    weight: 20,
    note: 'listing area is one of the preferred areas',
  ),
  Rule(
    ruleSet: 'tenant_flats_pref_to_listings',
    prefColumn: 'pref_bhk',
    targetColumn: 'bhk',
    operatorName: 'eq',
    weight: 15,
  ),
  Rule(
    ruleSet: 'tenant_flats_pref_to_listings',
    prefColumn: 'pref_max_budget',
    targetColumn: 'rent',
    operatorName: 'gte',
    weight: 20,
    note: 'pref_max_budget >= rent',
  ),
  Rule(
    ruleSet: 'tenant_flats_pref_to_listings',
    prefColumn: 'pref_listing_type',
    targetColumn: 'listing_type',
    operatorName: 'eq',
    weight: 10,
  ),
  Rule(
    ruleSet: 'tenant_flats_pref_to_listings',
    prefColumn: 'pref_furnishing',
    targetColumn: 'furniture',
    operatorName: 'subset',
    weight: 5,
    note: 'furnishing preference vs furniture list',
  ),
  Rule(
    ruleSet: 'tenant_flats_pref_to_listings',
    prefColumn: 'pref_amenities',
    targetColumn: 'amenities',
    operatorName: 'subset',
    weight: 10,
    note: 'preferred amenities are a subset of listing amenities',
  ),
  Rule(
    ruleSet: 'tenant_flats_pref_to_listings',
    prefColumn: 'pref_occupancy_type',
    targetColumn: 'sharing_*',
    operatorName: 'eq',
    weight: 5,
    note: 'PG: sharing_single / sharing_double / sharing_triple',
  ),
  Rule(
    ruleSet: 'tenant_flats_pref_to_listings',
    prefColumn: 'pref_parking',
    targetColumn: 'parking',
    operatorName: 'eq',
    weight: 5,
  ),
  Rule(
    ruleSet: 'tenant_flats_pref_to_listings',
    prefColumn: 'pref_max_commute_min',
    targetColumn: 'commute(office_address, area)',
    operatorName: 'lte',
    weight: 10,
    note: 'commute minutes from office_address to listing area',
  ),
  Rule(
    ruleSet: 'flatmate_pref_to_flatmates',
    prefColumn: 'pref_roommate_gender',
    targetColumn: 'gender',
    operatorName: 'eq',
    weight: 15,
    note: 'both = male and female',
  ),
  Rule(
    ruleSet: 'flatmate_pref_to_flatmates',
    prefColumn: 'pref_food',
    targetColumn: 'food',
    operatorName: 'eq',
    weight: 15,
    note: 'nonveg preference accepts veg + nonveg',
  ),
  Rule(
    ruleSet: 'flatmate_pref_to_flatmates',
    prefColumn: 'pref_smoking',
    targetColumn: 'smoking',
    operatorName: 'eq',
    weight: 15,
  ),
  Rule(
    ruleSet: 'flatmate_pref_to_flatmates',
    prefColumn: 'pref_drinking',
    targetColumn: 'drinking',
    operatorName: 'eq',
    weight: 10,
  ),
  Rule(
    ruleSet: 'flatmate_pref_to_flatmates',
    prefColumn: 'pref_cleanliness',
    targetColumn: 'cleanliness',
    operatorName: 'eq',
    weight: 15,
  ),
  Rule(
    ruleSet: 'flatmate_pref_to_flatmates',
    prefColumn: 'pref_cooking',
    targetColumn: 'cooking',
    operatorName: 'eq',
    weight: 10,
  ),
  Rule(
    ruleSet: 'flatmate_pref_to_flatmates',
    prefColumn: 'pref_pets',
    targetColumn: 'pets',
    operatorName: 'eq',
    weight: 10,
  ),
  Rule(
    ruleSet: 'flatmate_pref_to_flatmates',
    prefColumn: 'pref_max_commute_min',
    targetColumn: 'commute(both office_address)',
    operatorName: 'lte',
    weight: 10,
    note: 'both office commutes within limit',
  ),
  Rule(
    ruleSet: 'owner_pref_to_tenant_flats',
    prefColumn: 'pref_looking_for',
    targetColumn: 'tenant_type',
    operatorName: 'eq',
    weight: 40,
    note: 'family / bachelor',
  ),
  Rule(
    ruleSet: 'owner_pref_to_tenant_flats',
    prefColumn: 'pref_smoker_allowed',
    targetColumn: 'smoker',
    operatorName: 'compatible',
    weight: 20,
  ),
  Rule(
    ruleSet: 'owner_pref_to_tenant_flats',
    prefColumn: 'pref_drinker_allowed',
    targetColumn: 'drinker',
    operatorName: 'compatible',
    weight: 20,
  ),
  Rule(
    ruleSet: 'owner_pref_to_tenant_flats',
    prefColumn: 'pref_late_coming_allowed',
    targetColumn: 'wake_type',
    operatorName: 'compatible',
    weight: 20,
    note: 'compared with wake_type = night_owl',
  ),
];

const photoSequence = <String>[
  'Room',
  'Kitchen',
  'WC',
  'Hall',
  'Balcony',
  'Building exterior',
];

const furnitureChoices = <String>[
  'Bed',
  'Wardrobe',
  'Sofa',
  'Dining table',
  'Fridge',
  'Washing machine',
  'AC',
  'Water purifier',
];

const amenityChoices = <String>[
  'Lift',
  'Power backup',
  'Security',
  'CCTV',
  'Gym',
  'Wi-Fi',
  'Housekeeping',
  'Geyser',
  'Gas pipeline',
];

const languageChoices = <String>[
  'Gujarati',
  'Hindi',
  'English',
  'Marathi',
];

const furnishingNeeds = <String, List<String>>{
  'unfurnished': <String>[],
  'semi_furnished': <String>['Bed', 'Wardrobe'],
  'furnished': <String>['Bed', 'Wardrobe', 'Sofa', 'Dining table'],
};
