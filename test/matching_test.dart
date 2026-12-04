import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:homizi/data/catalog.dart';
import 'package:homizi/data/rule_seed.dart';
import 'package:homizi/engine/matching.dart';
import 'package:homizi/format.dart';
import 'package:homizi/models/records.dart';

void main() {
  test('seed weights match the migration and add up to 100', () {
    final sql = File(
      'supabase/migrations/20261204180000_homizi_schema.sql',
    ).readAsStringSync();
    final totals = <String, int>{};
    for (final rule in matchingRuleSeed) {
      expect(sql.contains("'${rule.prefColumn}'"), isTrue);
      totals[rule.ruleSet] = (totals[rule.ruleSet] ?? 0) + rule.weight;
    }
    expect(totals.values, everyElement(100));
    expect(matchingRuleSeed, hasLength(21));
  });

  test('a fitting Navrangpura flat scores 100 and a later move-in stays', () {
    final pref = FlatsWish(
      areas: const ['Navrangpura'],
      types: const ['full_flat'],
      bhks: const ['2'],
      occupancy: 'full_flat',
      furnishing: 'furnished',
      amenities: const ['Lift'],
      maxBudget: 15000,
      moveIn: DateTime(2026, 6, 1),
      commuteFrom: 'Navrangpura, Ahmedabad',
      maxCommute: 30,
      parking: 'bike',
    );
    final scored = scoreListings(
      rules: matchingRuleSeed,
      pref: pref,
      seekerId: 'seeker',
      listings: demoListings(),
    );
    final sai = scored.firstWhere((row) => row.listingId == 'demo-sai');
    expect(sai.score, 100);
    expect(sai.plusLine, contains('+ Budget'));
    expect(sai.plusLine, contains('+ Area'));
    expect(sai.fits.first.ok, isTrue);
    expect(sai.fits.last.ok, isTrue);
    final late = demoListings().firstWhere((row) => row.id == 'demo-sai');
    expect(late.possession!.isAfter(pref.moveIn!), isTrue);
    expect(scored.any((row) => row.listingId == 'demo-sai'), isTrue);
    final costly = scored.firstWhere((row) => row.listingId == 'demo-bodakdev');
    expect(costly.score, lessThan(sai.score));
  });

  test('nonveg preference keeps veg flatmates and both genders are shown', () {
    final seeker = MatePerson(
      userId: 'me',
      name: 'Me',
      office: 'Navrangpura, Ahmedabad',
      gender: 'prefer_not_to_say',
    );
    final scored = scoreMates(
      rules: matchingRuleSeed,
      pref: MateWish(
        gender: 'both',
        food: 'nonveg',
        smoking: 'non_smoker',
        drinking: 'non_drinker',
        cleanliness: 'mandatory',
        cooking: 'should_cook',
        pets: false,
        maxCommute: 40,
      ),
      seeker: seeker,
      people: demoMates(),
    );
    expect(scored.map((row) => row.matchedName), containsAll(['Ananya Deshpande', 'Harsh Patel']));
    final ananya = scored.firstWhere((row) => row.matchedName == 'Ananya Deshpande');
    expect(ananya.fits.firstWhere((row) => row.column == 'pref_food').ok, isTrue);
    expect(ananya.fits.firstWhere((row) => row.column == 'pref_roommate_gender').ok, isTrue);
  });

  test('owner rules reject a night owl when late coming is not allowed', () {
    final scored = scoreTenants(
      rules: matchingRuleSeed,
      pref: OwnerWish(
        lookingFor: 'bachelor',
        smokerAllowed: false,
        drinkerAllowed: false,
        lateAllowed: false,
      ),
      ownerId: 'owner',
      tenants: demoSeekers(),
    );
    final jay = scored.firstWhere((row) => row.matchedName == 'Jay Mehta');
    final neel = scored.firstWhere((row) => row.matchedName == 'Neel Trivedi');
    expect(jay.score, 100);
    expect(neel.score, lessThan(40));
  });

  test('row house can publish without rent or consent, a full flat cannot', () {
    expect(
      publishBlocker(
        kind: 'owner',
        listingType: 'rowhouse',
        title: 'Row house, Paldi',
        consent: false,
      ),
      isNull,
    );
    expect(
      publishBlocker(
        kind: 'pg',
        listingType: 'pg',
        title: 'Sunita PG',
        consent: false,
        shareSingle: true,
        singleRent: 12000,
      ),
      isNull,
    );
    expect(
      publishBlocker(
        kind: 'owner',
        listingType: 'full_flat',
        title: '2 BHK',
        consent: false,
        rent: 14000,
      ),
      'Accept the terms.',
    );
  });

  test('interest message uses the spec sentence', () {
    expect(
      propertyInterestMessage(
        name: 'Suresh',
        bhk: '2',
        listingType: 'full_flat',
        area: 'Navrangpura',
        rent: inr(14000),
      ),
      'Hello Suresh, I saw your 2 BHK full flat in Navrangpura at ₹14,000 / month on HOMIZI. I am interested. Is it still available?',
    );
  });

  test('photo sequence requires room, kitchen and WC in order', () {
    expect(photoGap(const ['Room', 'Kitchen']), 'Add at least 3 photos.');
    expect(photoGap(const ['Kitchen', 'Room', 'WC']), isNotNull);
    expect(photoGap(const ['Room', 'Kitchen', 'WC']), isNull);
  });
}
