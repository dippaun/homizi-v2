import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  testWidgets('tenent flats ends on search of homes', (tester) async {
    await launch(tester);
    await registerAnanya(tester);
    await tapKey(tester, 'role-tenant');
    await tapKey(tester, 'path-flats', scroll: true);
    await tapKey(tester, 'chip-dob-1998-01-01', scroll: true);
    await tapKey(tester, 'chip-language-Gujarati', scroll: true);
    await tapKey(tester, 'chip-area-Navrangpura', scroll: true);
    await tapKey(tester, 'chip-type-full_flat', scroll: true);
    await tapKey(tester, 'chip-bhk-2', scroll: true);
    await tapKey(tester, 'chip-furnishing-furnished', scroll: true);
    await tapKey(tester, 'chip-amenity-Lift', scroll: true);
    await enter(tester, 'budget-field', '15000');
    await tapKey(tester, 'chip-move-2026-06', scroll: true);
    await enter(tester, 'office-field', 'Navrangpura, Ahmedabad');
    await tapKey(tester, 'chip-food-veg', scroll: true);
    await tapKey(tester, 'chip-smoke-non_smoker', scroll: true);
    await tapKey(tester, 'chip-drink-non_drinker', scroll: true);
    await tapKey(tester, 'chip-wake-early_awake', scroll: true);
    await tapKey(tester, 'chip-pets-no', scroll: true);
    await tapKey(tester, 'chip-cook-yes', scroll: true);
    await tapKey(tester, 'chip-tenant-bachelor', scroll: true);
    await tapKey(tester, 'step-continue');
    expect(find.text('Office commute'), findsWidgets);
    await tapKey(tester, 'chip-commute-30', scroll: true);
    await tapKey(tester, 'step-continue');
    expect(find.text('Preference of Room Sharer'), findsWidgets);
    expect(find.text('A later month is still shown.'), findsOneWidget);
    await tapKey(tester, 'chip-occupancy-full_flat', scroll: true);
    await tapKey(tester, 'chip-parking-bike', scroll: true);
    await tapKey(tester, 'step-continue');
    expect(find.text('Add for scoring'), findsWidgets);
    await tapKey(tester, 'step-continue');
    expect(find.text('Profile posted'), findsWidgets);
    await tapKey(tester, 'step-continue');
    expect(find.byKey(const Key('tab-Home')), findsOneWidget);
    expect(find.byKey(const Key('tab-Search')), findsOneWidget);
    expect(find.byKey(const Key('tab-Chats')), findsOneWidget);
    expect(find.byKey(const Key('tab-Profile')), findsOneWidget);
    expect(find.byKey(const Key('tab-Saved')), findsNothing);
    expect(find.text('Profile posted'), findsNothing);
    await tapKey(tester, 'tab-Search');
    expect(find.text('100% match'), findsOneWidget);
    await tapKey(tester, 'property-card-demo-sai');
    expect(find.text('Amenities'), findsOneWidget);
    expect(find.textContaining('Parking'), findsWidgets);
    expect(find.text('HOMIZI fits'), findsOneWidget);
    await tapKey(tester, 'open-fits', scroll: true);
    expect(find.byKey(const Key('fits-score')), findsOneWidget);
    expect(find.text('100%'), findsOneWidget);
    await tapKey(tester, 'back-button');
    await tapKey(tester, 'detail-interested', scroll: true);
    expect(
      find.textContaining('I am interested. Is it still available?'),
      findsOneWidget,
    );
    await tapKey(tester, 'send-message');
    expect(find.text('Message sent'), findsWidgets);
    expect(find.textContaining('Hello Suresh'), findsOneWidget);
    expectNoBroker(tester);
  });
}
