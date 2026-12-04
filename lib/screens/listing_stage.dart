import 'package:material_ui/material_ui.dart';
import 'package:homizi/data/places.dart';
import 'package:homizi/data/rule_seed.dart';
import 'package:homizi/format.dart';
import 'package:homizi/models/records.dart';
import 'package:homizi/theme/homizi_colors.dart';
import 'package:homizi/ui/chrome.dart';

class ListKindPage extends StatelessWidget {
  const ListKindPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = HomiziScope.of(context);
    final draft = store.listingDraft;
    return HomiziPage(
      title: 'What do you want to list?',
      action: 'Continue',
      children: [
        const FormError(),
        ChoiceWrap(
          group: 'kind',
          options: const ['shared_room', 'full_flat', 'rowhouse', 'bungalow'],
          label: typeLabel,
          selected: draft.listingType == null ? const [] : [draft.listingType!],
          onTap: (value) {
            draft.listingType = value;
            store.touch();
          },
        ),
      ],
    );
  }
}

class SharedQuestionPage extends StatelessWidget {
  const SharedQuestionPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = HomiziScope.of(context);
    final draft = store.listingDraft;
    final broker = store.user?.role == 'broker';
    return HomiziPage(
      title: broker ? 'Shared room' : 'Are you living there?',
      action: 'Continue',
      children: [
        const FormError(),
        if (!broker) ...[
          const Text('Yes, or no, I am the owner.'),
          const SizedBox(height: 8),
          ChoiceWrap(
            group: 'living',
            options: const ['yes', 'no'],
            label: (value) => value == 'yes' ? 'Yes' : 'No, I am the owner',
            selected: draft.livingThere == null
                ? const []
                : [draft.livingThere! ? 'yes' : 'no'],
            onTap: (value) {
              draft.livingThere = value == 'yes';
              store.touch();
            },
          ),
        ] else ...[
          const Text('If someone is leaving there?'),
          const SizedBox(height: 8),
          ChoiceWrap(
            group: 'leaving',
            options: const ['yes', 'no'],
            label: (value) => value == 'yes' ? 'Yes' : 'No',
            selected: draft.someoneLeaving == null
                ? const []
                : [draft.someoneLeaving! ? 'yes' : 'no'],
            onTap: (value) {
              draft.someoneLeaving = value == 'yes';
              store.touch();
            },
          ),
          if (draft.someoneLeaving == true) ...[
            const SectionLabel('Persons leaving'),
            ChoiceWrap(
              group: 'leaving-count',
              options: const ['1', '2', '3', '4'],
              selected: draft.personsLeaving == null
                  ? const []
                  : ['${draft.personsLeaving}'],
              onTap: (value) {
                draft.personsLeaving = int.parse(value);
                store.touch();
              },
            ),
          ],
          const SectionLabel('How many persons required'),
          ChoiceWrap(
            group: 'required',
            options: const ['1', '2', '3', '4'],
            selected: draft.personsRequired == null
                ? const []
                : ['${draft.personsRequired}'],
            onTap: (value) {
              draft.personsRequired = int.parse(value);
              store.touch();
            },
          ),
        ],
      ],
    );
  }
}

class PlacePage extends StatelessWidget {
  const PlacePage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = HomiziScope.of(context);
    final draft = store.listingDraft;
    final row = draft.isRow;
    return HomiziPage(
      title: row ? 'Area / society' : 'Building name',
      action: 'Continue',
      children: [
        const FormError(),
        if (row)
          ChoiceWrap(
            group: 'society',
            options: societyDirectory.keys.toList(),
            selected: draft.society.isEmpty ? const [] : [draft.society],
            onTap: store.applySociety,
          )
        else
          ChoiceWrap(
            group: 'building',
            options: buildingDirectory.keys.toList(),
            selected: draft.building.isEmpty ? const [] : [draft.building],
            onTap: store.applyBuilding,
          ),
        const SizedBox(height: 12),
        Text('Area · ${draft.area.isEmpty ? '—' : draft.area}'),
        Text('Landmark · ${draft.landmark.isEmpty ? '—' : draft.landmark}'),
        Text('Pincode · ${draft.pincode.isEmpty ? '—' : draft.pincode}'),
        if (!row) ...[
          const SectionLabel('Possession'),
          ChoiceWrap(
            group: 'possession',
            options: const ['2026-06-01', '2026-07-01', '2026-08-01'],
            label: (value) {
              final parts = value.split('-');
              return monthLabel(
                DateTime(int.parse(parts[0]), int.parse(parts[1])),
              );
            },
            selected: draft.possession == null
                ? const []
                : [isoDate(draft.possession!)],
            onTap: (value) {
              final parts = value.split('-');
              draft.possession = DateTime(
                int.parse(parts[0]),
                int.parse(parts[1]),
                int.parse(parts[2]),
              );
              store.touch();
            },
          ),
        ],
      ],
    );
  }
}

class BhkPage extends StatelessWidget {
  const BhkPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = HomiziScope.of(context);
    final draft = store.listingDraft;
    return HomiziPage(
      title: 'BHK',
      action: 'Continue',
      children: [
        const FormError(),
        ChoiceWrap(
          group: 'bhk',
          options: const ['1', '2', '3', '4', '4+'],
          label: (value) => '$value BHK',
          selected: draft.bhk == null ? const [] : [draft.bhk!],
          onTap: (value) {
            draft.bhk = value;
            store.touch();
          },
        ),
      ],
    );
  }
}

class PricePage extends StatelessWidget {
  const PricePage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = HomiziScope.of(context);
    final draft = store.listingDraft;
    final broker = store.user?.role == 'broker';
    return HomiziPage(
      title: 'Rent, deposit & maintenance',
      action: 'Continue',
      children: [
        const FormError(),
        InkField(
          fieldKey: 'rent-field',
          label: 'Rent ₹ / month',
          keyboard: TextInputType.number,
          onChanged: (value) => draft.rent = parseInr(value),
        ),
        InkField(
          fieldKey: 'deposit-field',
          label: 'Deposit ₹',
          keyboard: TextInputType.number,
          onChanged: (value) => draft.deposit = parseInr(value),
        ),
        InkField(
          fieldKey: 'maintenance-field',
          label: 'Maintenance ₹',
          keyboard: TextInputType.number,
          onChanged: (value) => draft.maintenance = parseInr(value),
        ),
        if (broker) ...[
          InkField(
            fieldKey: 'brokerage-field',
            label: 'Brokerage ₹',
            keyboard: TextInputType.number,
            onChanged: (value) => draft.brokerage = parseInr(value),
          ),
          ChoiceWrap(
            group: 'per-person',
            options: const ['flat', 'person'],
            label: (value) => value == 'person' ? 'Per person' : 'For the home',
            selected: draft.perPerson == null
                ? const []
                : [draft.perPerson! ? 'person' : 'flat'],
            onTap: (value) {
              draft.perPerson = value == 'person';
              store.touch();
            },
          ),
        ],
      ],
    );
  }
}

class FurniturePage extends StatelessWidget {
  const FurniturePage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = HomiziScope.of(context);
    return HomiziPage(
      title: 'Furniture',
      action: 'Continue',
      children: [
        ChoiceWrap(
          group: 'furniture',
          options: furnitureChoices,
          selected: store.listingDraft.furniture,
          onTap: (value) {
            store.listingDraft.toggle(store.listingDraft.furniture, value);
            store.touch();
          },
        ),
      ],
    );
  }
}

class AmenitiesPage extends StatelessWidget {
  const AmenitiesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = HomiziScope.of(context);
    return HomiziPage(
      title: 'Amenities',
      action: 'Continue',
      children: [
        ChoiceWrap(
          group: 'amenity',
          options: amenityChoices,
          selected: store.listingDraft.amenities,
          onTap: (value) {
            store.listingDraft.toggle(store.listingDraft.amenities, value);
            store.touch();
          },
        ),
      ],
    );
  }
}

class ParkingPage extends StatelessWidget {
  const ParkingPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = HomiziScope.of(context);
    final draft = store.listingDraft;
    return HomiziPage(
      title: 'Parking',
      action: 'Continue',
      children: [
        const FormError(),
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

class PhotosPage extends StatelessWidget {
  const PhotosPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = HomiziScope.of(context);
    final photos = store.listingDraft.photos;
    final next = photoSequence.cast<String?>().firstWhere(
      (label) => !photos.contains(label),
      orElse: () => null,
    );
    return HomiziPage(
      title: 'Photos',
      action: 'Continue',
      children: [
        const FormError(),
        const Text(
          'Room, then Kitchen, then WC. Hall, balcony and the building come after.',
          style: TextStyle(color: HomiziColors.inkSoft),
        ),
        const SizedBox(height: 8),
        Text(photos.isEmpty ? 'No photos yet.' : photos.join(' · ')),
        const SizedBox(height: 12),
        if (next != null)
          PrimaryButton(
            label: 'Add $next photo',
            buttonKey: 'photo-add',
            onPressed: store.addNextPhoto,
          ),
      ],
    );
  }
}

class ConsentPage extends StatelessWidget {
  const ConsentPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = HomiziScope.of(context);
    final draft = store.listingDraft;
    return HomiziPage(
      title: 'Consent',
      action: 'Continue',
      children: [
        const FormError(),
        const Text(
          'I confirm this listing is mine to post, the rent is in rupees, and I accept HOMIZI terms. No payment is taken here.',
          key: Key('terms-copy'),
        ),
        CheckboxListTile(
          key: const Key('consent-check'),
          value: draft.consent,
          contentPadding: EdgeInsets.zero,
          activeColor: HomiziColors.orange,
          title: const Text(
            'I accept the terms',
            style: TextStyle(
              color: HomiziColors.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
          onChanged: (value) {
            draft.consent = value ?? false;
            store.touch();
          },
        ),
      ],
    );
  }
}

class PreviewPage extends StatelessWidget {
  const PreviewPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = HomiziScope.of(context);
    final draft = store.listingDraft;
    final pg = store.user?.role == 'pg_owner';
    return HomiziPage(
      title: pg ? 'Preview' : 'Preview',
      action: 'Post',
      children: [
        const FormError(),
        SoftCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                pg
                    ? draft.pgName
                    : draft.title.isEmpty
                    ? 'Untitled'
                    : draft.title,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                ),
              ),
              Text('${draft.area} · ${draft.landmark} · ${draft.pincode}'),
              if (!pg && draft.bhk != null) Text(bhkLabel(draft.bhk)),
              if (!pg && !draft.isRow && draft.rent != null)
                Text('${inr(draft.rent!)} / month'),
              if (draft.isRow)
                const Text('Rent not asked for a row house or bungalow.'),
              if (pg) Text(_pgRents(draft)),
              Text('Parking · ${parkingLabel(draft.parking)}'),
              Text(draft.furniture.join(', ')),
              Text(draft.photos.join(' · ')),
            ],
          ),
        ),
        if (!pg)
          InkField(
            fieldKey: 'title-field',
            label: 'Title',
            onChanged: (value) => draft.title = value,
          ),
      ],
    );
  }

  String _pgRents(ListingDraft draft) {
    final parts = <String>[];
    if (draft.sharings.contains('single') && draft.singleRent != null) {
      parts.add('Single ${inr(draft.singleRent!)}');
    }
    if (draft.sharings.contains('double') && draft.doubleRent != null) {
      parts.add('Double ${inr(draft.doubleRent!)}');
    }
    if (draft.sharings.contains('triple') && draft.tripleRent != null) {
      parts.add('Triple ${inr(draft.tripleRent!)}');
    }
    return parts.join(' · ');
  }
}

class AccuratePage extends StatelessWidget {
  const AccuratePage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = HomiziScope.of(context);
    return HomiziPage(
      title: 'Accurate matching?',
      children: [
        const FormError(),
        const Text('Ask them for accurate matching?'),
        const SizedBox(height: 16),
        PrimaryButton(
          label: 'Yes',
          buttonKey: 'accurate-yes',
          onPressed: () => store.accurateAnswer(true),
        ),
        const SizedBox(height: 8),
        PrimaryButton(
          label: 'No',
          buttonKey: 'accurate-no',
          onPressed: () => store.accurateAnswer(false),
        ),
      ],
    );
  }
}

class OwnerPrefsPage extends StatelessWidget {
  const OwnerPrefsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = HomiziScope.of(context);
    final draft = store.listingDraft;
    return HomiziPage(
      title: 'Preference of owner',
      action: 'Continue',
      children: [
        const FormError(),
        const SectionLabel('Looking for family / bachelor'),
        ChoiceWrap(
          group: 'looking',
          options: const ['family', 'bachelor'],
          label: (value) => value == 'family' ? 'Family' : 'Bachelor',
          selected: draft.lookingFor == null ? const [] : [draft.lookingFor!],
          onTap: (value) {
            draft.lookingFor = value;
            store.touch();
          },
        ),
        const SectionLabel('Smoker allowed?'),
        _yesNo(
          group: 'smoker-allowed',
          value: draft.smokerAllowed,
          onTap: (value) {
            draft.smokerAllowed = value;
            store.touch();
          },
        ),
        const SectionLabel('Drinker allowed?'),
        _yesNo(
          group: 'drinker-allowed',
          value: draft.drinkerAllowed,
          onTap: (value) {
            draft.drinkerAllowed = value;
            store.touch();
          },
        ),
        const SectionLabel('Late coming allowed?'),
        _yesNo(
          group: 'late-allowed',
          value: draft.lateAllowed,
          onTap: (value) {
            draft.lateAllowed = value;
            store.touch();
          },
        ),
      ],
    );
  }

  Widget _yesNo({
    required String group,
    required bool? value,
    required ValueChanged<bool> onTap,
  }) {
    return ChoiceWrap(
      group: group,
      options: const ['yes', 'no'],
      label: (option) => option == 'yes' ? 'Yes' : 'No',
      selected: value == null ? const [] : [value ? 'yes' : 'no'],
      onTap: (option) => onTap(option == 'yes'),
    );
  }
}

class PgNamePage extends StatelessWidget {
  const PgNamePage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = HomiziScope.of(context);
    return HomiziPage(
      title: 'PG name',
      action: 'Continue',
      children: [
        const FormError(),
        InkField(
          fieldKey: 'pg-name',
          label: 'Name of the PG',
          onChanged: (value) => store.listingDraft.pgName = value,
        ),
      ],
    );
  }
}

class PgAreaPage extends StatelessWidget {
  const PgAreaPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = HomiziScope.of(context);
    final draft = store.listingDraft;
    return HomiziPage(
      title: 'Area',
      action: 'Continue',
      children: [
        const FormError(),
        ChoiceWrap(
          group: 'pg-area',
          options: const ['Navrangpura', 'Satellite', 'Bodakdev', 'Paldi'],
          selected: draft.area.isEmpty ? const [] : [draft.area],
          onTap: store.applyPgArea,
        ),
        const SizedBox(height: 8),
        Text('Landmark · ${draft.landmark.isEmpty ? '—' : draft.landmark}'),
        Text('Pincode · ${draft.pincode.isEmpty ? '—' : draft.pincode}'),
      ],
    );
  }
}

class PgSharingsPage extends StatelessWidget {
  const PgSharingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = HomiziScope.of(context);
    final draft = store.listingDraft;
    return HomiziPage(
      title: 'Available sharings',
      action: 'Continue',
      children: [
        const FormError(),
        ChoiceWrap(
          group: 'sharing',
          options: const ['single', 'double', 'triple'],
          label: (value) => value[0].toUpperCase() + value.substring(1),
          selected: draft.sharings.toList(),
          onTap: (value) {
            if (draft.sharings.contains(value)) {
              draft.sharings.remove(value);
            } else {
              draft.sharings.add(value);
            }
            store.touch();
          },
        ),
      ],
    );
  }
}

class PgPricesPage extends StatelessWidget {
  const PgPricesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final draft = HomiziScope.of(context).listingDraft;
    return HomiziPage(
      title: 'Rent, deposit & maintenance',
      action: 'Continue',
      children: [
        const FormError(),
        if (draft.sharings.contains('single')) ...[
          const SectionLabel('Single'),
          InkField(
            fieldKey: 'single-rent',
            label: 'Rent ₹',
            keyboard: TextInputType.number,
            onChanged: (value) => draft.singleRent = parseInr(value),
          ),
          InkField(
            fieldKey: 'single-deposit',
            label: 'Deposit ₹',
            keyboard: TextInputType.number,
            onChanged: (value) => draft.singleDeposit = parseInr(value),
          ),
          InkField(
            fieldKey: 'single-maintenance',
            label: 'Maintenance ₹',
            keyboard: TextInputType.number,
            onChanged: (value) => draft.singleMaintenance = parseInr(value),
          ),
        ],
        if (draft.sharings.contains('double')) ...[
          const SectionLabel('Double'),
          InkField(
            fieldKey: 'double-rent',
            label: 'Rent ₹',
            keyboard: TextInputType.number,
            onChanged: (value) => draft.doubleRent = parseInr(value),
          ),
        ],
        if (draft.sharings.contains('triple')) ...[
          const SectionLabel('Triple'),
          InkField(
            fieldKey: 'triple-rent',
            label: 'Rent ₹',
            keyboard: TextInputType.number,
            onChanged: (value) => draft.tripleRent = parseInr(value),
          ),
        ],
      ],
    );
  }
}
