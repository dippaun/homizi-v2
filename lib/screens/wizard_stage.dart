import 'package:material_ui/material_ui.dart';
import 'package:homizi/data/rule_seed.dart';
import 'package:homizi/engine/matching.dart';
import 'package:homizi/format.dart';
import 'package:homizi/theme/homizi_colors.dart';
import 'package:homizi/ui/chrome.dart';

class FlatsDetailsPage extends StatelessWidget {
  const FlatsDetailsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = HomiziScope.of(context);
    final draft = store.flatsDraft;
    return HomiziPage(
      title: 'About you',
      action: 'Continue',
      children: [
        const FormError(),
        const SectionLabel('About you'),
        const Text(
          'City · Ahmedabad',
          style: TextStyle(color: HomiziColors.inkSoft),
        ),
        const SectionLabel('Date of birth'),
        ChoiceWrap(
          group: 'dob',
          options: const ['1998-01-01', '2000-06-01'],
          label: (value) => value == '1998-01-01' ? '1 Jan 1998' : '1 Jun 2000',
          selected: draft.dob == null ? const [] : [isoDate(draft.dob!)],
          onTap: (value) {
            final parts = value.split('-');
            draft.dob = DateTime(
              int.parse(parts[0]),
              int.parse(parts[1]),
              int.parse(parts[2]),
            );
            store.touch();
          },
        ),
        const SectionLabel('Languages'),
        ChoiceWrap(
          group: 'language',
          options: languageChoices,
          selected: draft.languages,
          onTap: (value) {
            draft.toggle(draft.languages, value);
            store.touch();
          },
        ),
        const SectionLabel('Looking for · areas'),
        ChoiceWrap(
          group: 'area',
          options: const [
            'Navrangpura',
            'Satellite',
            'Bodakdev',
            'Paldi',
            'Vastrapur',
          ],
          selected: draft.areas,
          onTap: (value) {
            draft.toggle(draft.areas, value);
            store.touch();
          },
        ),
        const SectionLabel('Looking for · home'),
        ChoiceWrap(
          group: 'type',
          options: const [
            'full_flat',
            'shared_room',
            'pg',
            'rowhouse',
            'bungalow',
          ],
          label: typeLabel,
          selected: draft.types,
          onTap: (value) {
            draft.toggle(draft.types, value);
            store.touch();
          },
        ),
        const SectionLabel('BHK'),
        ChoiceWrap(
          group: 'bhk',
          options: const ['1', '2', '3', '4', '4+'],
          selected: draft.bhks,
          onTap: (value) {
            draft.toggle(draft.bhks, value);
            store.touch();
          },
        ),
        const SectionLabel('Furnishing'),
        ChoiceWrap(
          group: 'furnishing',
          options: const ['furnished', 'semi_furnished', 'unfurnished'],
          label: furnishingLabel,
          selected: draft.furnishing == null ? const [] : [draft.furnishing!],
          onTap: (value) {
            draft.furnishing = value;
            store.touch();
          },
        ),
        const SectionLabel('Amenities'),
        ChoiceWrap(
          group: 'amenity',
          options: amenityChoices,
          selected: draft.amenities,
          onTap: (value) {
            draft.toggle(draft.amenities, value);
            store.touch();
          },
        ),
        const SectionLabel('Budget · maximum rent'),
        InkField(
          fieldKey: 'budget-field',
          label: 'Maximum rent ₹ / month',
          keyboard: TextInputType.number,
          onChanged: (value) => draft.maxBudget = parseInr(value),
        ),
        const SectionLabel('Move in'),
        ChoiceWrap(
          group: 'move',
          options: const ['2026-06', '2026-07', '2026-08'],
          label: (value) => value == '2026-06'
              ? 'June 2026'
              : value == '2026-07'
              ? 'July 2026'
              : 'August 2026',
          selected: draft.moveIn == null
              ? const []
              : ['${draft.moveIn!.year}-${draft.moveIn!.month.toString().padLeft(2, '0')}'],
          onTap: (value) {
            final parts = value.split('-');
            draft.moveIn = DateTime(
              int.parse(parts[0]),
              int.parse(parts[1]),
              1,
            );
            store.touch();
          },
        ),
        const SectionLabel('Office / college / business'),
        InkField(
          fieldKey: 'office-field',
          label: 'Address in Ahmedabad',
          onChanged: (value) => draft.office = value,
        ),
        const SectionLabel('Preference'),
        ChoiceWrap(
          group: 'food',
          options: const ['veg', 'eggetarian', 'nonveg'],
          label: foodLabel,
          selected: draft.food == null ? const [] : [draft.food!],
          onTap: (value) {
            draft.food = value;
            store.touch();
          },
        ),
        const SizedBox(height: 8),
        ChoiceWrap(
          group: 'smoke',
          options: const ['smoker', 'non_smoker'],
          label: (value) => value == 'smoker' ? 'Smoker' : 'Non-smoker',
          selected: draft.smoker == null
              ? const []
              : [draft.smoker! ? 'smoker' : 'non_smoker'],
          onTap: (value) {
            draft.smoker = value == 'smoker';
            store.touch();
          },
        ),
        const SizedBox(height: 8),
        ChoiceWrap(
          group: 'drink',
          options: const ['drinker', 'non_drinker'],
          label: (value) => value == 'drinker' ? 'Drinker' : 'Non drinker',
          selected: draft.drinker == null
              ? const []
              : [draft.drinker! ? 'drinker' : 'non_drinker'],
          onTap: (value) {
            draft.drinker = value == 'drinker';
            store.touch();
          },
        ),
        const SizedBox(height: 8),
        ChoiceWrap(
          group: 'wake',
          options: const ['early_awake', 'night_owl'],
          label: wakeLabel,
          selected: draft.wake == null ? const [] : [draft.wake!],
          onTap: (value) {
            draft.wake = value;
            store.touch();
          },
        ),
        const SizedBox(height: 8),
        ChoiceWrap(
          group: 'pets',
          options: const ['yes', 'no'],
          label: (value) => value == 'yes' ? 'Pets' : 'No pets',
          selected: draft.pets == null
              ? const []
              : [draft.pets! ? 'yes' : 'no'],
          onTap: (value) {
            draft.pets = value == 'yes';
            store.touch();
          },
        ),
        const SizedBox(height: 8),
        ChoiceWrap(
          group: 'cook',
          options: const ['yes', 'no'],
          label: (value) => value == 'yes' ? 'I cook' : 'I do not cook',
          selected: draft.cooking == null
              ? const []
              : [draft.cooking! ? 'yes' : 'no'],
          onTap: (value) {
            draft.cooking = value == 'yes';
            store.touch();
          },
        ),
        const SectionLabel('Family or bachelor'),
        ChoiceWrap(
          group: 'tenant',
          options: const ['family', 'bachelor'],
          label: (value) => value == 'family' ? 'Family' : 'Bachelor',
          selected: draft.tenantType == null ? const [] : [draft.tenantType!],
          onTap: (value) {
            draft.tenantType = value;
            store.touch();
          },
        ),
      ],
    );
  }
}

class CommutePage extends StatelessWidget {
  const CommutePage({
    required this.office,
    required this.onOffice,
    required this.max,
    required this.onMax,
    super.key,
  });

  final String office;
  final ValueChanged<String> onOffice;
  final int? max;
  final ValueChanged<int> onMax;

  @override
  Widget build(BuildContext context) {
    return HomiziPage(
      title: 'Office commute',
      action: 'Continue',
      children: [
        const FormError(),
        const Text(
          'How long can you travel from your office, college or business?',
          style: TextStyle(color: HomiziColors.inkSoft),
        ),
        const SizedBox(height: 12),
        InkField(
          fieldKey: 'commute-office',
          label: 'Office / college address',
          initial: office,
          onChanged: onOffice,
        ),
        ChoiceWrap(
          group: 'commute',
          options: const ['15', '30', '45', '60'],
          label: (value) => '$value min',
          selected: max == null ? const [] : ['$max'],
          onTap: (value) => onMax(int.parse(value)),
        ),
      ],
    );
  }
}

class FlatsPrefsPage extends StatelessWidget {
  const FlatsPrefsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = HomiziScope.of(context);
    final draft = store.flatsDraft;
    return HomiziPage(
      title: 'Preference of Room Sharer',
      action: 'Continue',
      children: [
        const FormError(),
        const SectionLabel('Budget'),
        Text(
          draft.maxBudget == null
              ? 'Not set'
              : '${inr(draft.maxBudget!)} maximum',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        const SectionLabel('Occupancy type'),
        ChoiceWrap(
          group: 'occupancy',
          options: const ['single', 'double', 'triple', 'full_flat'],
          label: occupancyLabel,
          selected: draft.occupancy == null ? const [] : [draft.occupancy!],
          onTap: (value) {
            draft.occupancy = value;
            store.touch();
          },
        ),
        const SectionLabel('Location & commute'),
        Text(
          draft.areas.join(', '),
          style: const TextStyle(color: HomiziColors.inkSoft),
        ),
        Text(
          draft.maxCommute == null
              ? 'Commute not set'
              : 'Up to ${draft.maxCommute} min from ${draft.office}',
        ),
        const SectionLabel('Move in month'),
        Text(draft.moveIn == null ? 'Not set' : monthLabel(draft.moveIn!)),
        const Text(
          'A later month is still shown.',
          style: TextStyle(color: HomiziColors.muted),
        ),
        const SectionLabel('Lifestyle & habits'),
        Text('Smoker · ${draft.smoker == true ? 'Yes' : 'No'}'),
        Text('Drinker · ${draft.drinker == true ? 'Yes' : 'No'}'),
        Text(wakeLabel(draft.wake)),
        Text('Food · ${foodLabel(draft.food)}'),
        Text('Pets · ${draft.pets == true ? 'Yes' : 'No'}'),
        Text('Cooking · ${draft.cooking == true ? 'Yes' : 'No'}'),
        const SectionLabel('Parking'),
        ChoiceWrap(
          group: 'parking',
          options: const ['none', 'bike', 'car', 'both'],
          label: parkingLabel,
          selected: draft.parking == null ? const [] : [draft.parking!],
          onTap: (value) {
            draft.parking = value;
            store.touch();
          },
        ),
      ],
    );
  }
}

class ScoringPage extends StatelessWidget {
  const ScoringPage({required this.ruleSet, required this.action, super.key});

  final String ruleSet;
  final String action;

  @override
  Widget build(BuildContext context) {
    final rules = rulesFor(HomiziScope.of(context).rules, ruleSet);
    return HomiziPage(
      title: 'Add for scoring',
      action: action,
      children: [
        const FormError(),
        const Text(
          'These weights come from matching_rules. They add up to 100.',
          style: TextStyle(color: HomiziColors.inkSoft),
        ),
        const SizedBox(height: 8),
        for (final rule in rules)
          SoftCard(
            child: Row(
              children: [
                Expanded(
                  child: Text(fitLabels[rule.prefColumn] ?? rule.prefColumn),
                ),
                Text(
                  '${rule.weight}',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class MateChoicesPage extends StatelessWidget {
  const MateChoicesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = HomiziScope.of(context);
    final draft = store.mateDraft;
    return HomiziPage(
      title: 'Roommate choices',
      action: 'Continue',
      children: [
        const FormError(),
        const Text(
          'Your profile is posted for roommate seekers.',
          style: TextStyle(color: HomiziColors.inkSoft),
        ),
        const SectionLabel('Gender'),
        ChoiceWrap(
          group: 'gender',
          options: const ['male', 'female', 'prefer_not_to_say'],
          label: genderLabel,
          selected: draft.gender == null ? const [] : [draft.gender!],
          onTap: (value) {
            draft.gender = value;
            store.touch();
          },
        ),
        const SectionLabel('Their food'),
        ChoiceWrap(
          group: 'food',
          options: const ['veg', 'eggetarian', 'nonveg'],
          label: foodLabel,
          selected: draft.food == null ? const [] : [draft.food!],
          onTap: (value) {
            draft.food = value;
            store.touch();
          },
        ),
        const SectionLabel('Smoking preference'),
        ChoiceWrap(
          group: 'smoking',
          options: const ['smoker', 'non_smoker', 'occasional'],
          label: smokingLabel,
          selected: draft.smoking == null ? const [] : [draft.smoking!],
          onTap: (value) {
            draft.smoking = value;
            store.touch();
          },
        ),
        const SectionLabel('Drinking'),
        ChoiceWrap(
          group: 'drinking',
          options: const ['drinker', 'non_drinker', 'occasional'],
          label: drinkingLabel,
          selected: draft.drinking == null ? const [] : [draft.drinking!],
          onTap: (value) {
            draft.drinking = value;
            store.touch();
          },
        ),
        const SectionLabel('Cleanliness'),
        ChoiceWrap(
          group: 'clean',
          options: const ['mandatory', 'allowed_if_messy'],
          label: cleanLabel,
          selected: draft.cleanliness == null ? const [] : [draft.cleanliness!],
          onTap: (value) {
            draft.cleanliness = value;
            store.touch();
          },
        ),
        const SectionLabel('Cooking'),
        ChoiceWrap(
          group: 'cooking',
          options: const ['should_cook', 'ok_hire_cook'],
          label: cookLabel,
          selected: draft.cooking == null ? const [] : [draft.cooking!],
          onTap: (value) {
            draft.cooking = value;
            store.touch();
          },
        ),
        const SectionLabel('Pets'),
        ChoiceWrap(
          group: 'pets',
          options: const ['yes', 'no'],
          label: (value) => value == 'yes' ? 'Pets' : 'No pets',
          selected: draft.pets == null
              ? const []
              : [draft.pets! ? 'yes' : 'no'],
          onTap: (value) {
            draft.pets = value == 'yes';
            store.touch();
          },
        ),
      ],
    );
  }
}

class MatePrefsPage extends StatelessWidget {
  const MatePrefsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = HomiziScope.of(context);
    final draft = store.mateDraft;
    return HomiziPage(
      title: 'Roommate finder',
      action: 'Continue',
      children: [
        const FormError(),
        const SectionLabel('Food habits'),
        Text(foodLabel(draft.prefFood)),
        const SectionLabel('Smoker'),
        Text(smokingLabel(draft.prefSmoking)),
        const SectionLabel('Drinker'),
        Text(drinkingLabel(draft.prefDrinking)),
        const SectionLabel('Cleanliness'),
        Text(cleanLabel(draft.prefCleanliness)),
        const SectionLabel('Pets'),
        Text(draft.prefPets == true ? 'Pets' : 'No pets'),
        const SectionLabel('Cooking'),
        Text(cookLabel(draft.prefCooking)),
        const SectionLabel('Move in flexibility'),
        ChoiceWrap(
          group: 'flex',
          options: const ['flexible', 'fixed'],
          label: (value) => value == 'flexible' ? 'Flexible' : 'Fixed month',
          selected: draft.moveFlexible == null
              ? const []
              : [draft.moveFlexible! ? 'flexible' : 'fixed'],
          onTap: (value) {
            draft.moveFlexible = value == 'flexible';
            store.touch();
          },
        ),
      ],
    );
  }
}
