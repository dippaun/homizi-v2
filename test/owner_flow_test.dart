import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  testWidgets('owner full flat with accurate matching ends on the owner page', (
    tester,
  ) async {
    await launch(tester);
    await registerAnanya(tester);
    await tapKey(tester, 'role-owner');
    await tapKey(tester, 'chip-kind-full_flat', scroll: true);
    await tapKey(tester, 'step-continue');
    await tapKey(tester, 'chip-building-Sai Residency', scroll: true);
    expect(find.textContaining('380009'), findsOneWidget);
    expect(find.text('June 2026'), findsOneWidget);
    await tapKey(tester, 'chip-possession-2026-06-01', scroll: true);
    await tapKey(tester, 'step-continue');
    await tapKey(tester, 'chip-bhk-2', scroll: true);
    await tapKey(tester, 'step-continue');
    expect(find.text('Rent, deposit & maintenance'), findsWidgets);
    await enter(tester, 'rent-field', '14000');
    await enter(tester, 'deposit-field', '40000');
    await enter(tester, 'maintenance-field', '1500');
    await tapKey(tester, 'step-continue');
    await tapKey(tester, 'chip-furniture-Bed', scroll: true);
    await tapKey(tester, 'step-continue');
    await tapKey(tester, 'chip-amenity-Lift', scroll: true);
    await tapKey(tester, 'step-continue');
    await tapKey(tester, 'chip-parking-bike', scroll: true);
    await tapKey(tester, 'step-continue');
    await tapKey(tester, 'photo-add', scroll: true);
    await tapKey(tester, 'photo-add', scroll: true);
    await tapKey(tester, 'photo-add', scroll: true);
    await tapKey(tester, 'step-continue');
    expect(find.text('Consent'), findsWidgets);
    await tapKey(tester, 'consent-check', scroll: true);
    await tapKey(tester, 'step-continue');
    await enter(tester, 'title-field', '2 BHK, Sai Residency, Navrangpura');
    await tapKey(tester, 'step-continue');
    expect(find.text('Accurate matching?'), findsWidgets);
    await tapKey(tester, 'accurate-yes', scroll: true);
    await tapKey(tester, 'chip-looking-bachelor', scroll: true);
    await tapKey(tester, 'chip-smoker-allowed-no', scroll: true);
    await tapKey(tester, 'chip-drinker-allowed-no', scroll: true);
    await tapKey(tester, 'chip-late-allowed-no', scroll: true);
    await tapKey(tester, 'step-continue');
    await tapKey(tester, 'step-continue');
    expect(find.text('Published'), findsWidgets);
    await tapKey(tester, 'step-continue');
    expect(find.byKey(const Key('tab-My Listings')), findsOneWidget);
    expect(find.byKey(const Key('tab-Matches')), findsOneWidget);
    expect(find.byKey(const Key('tab-Chats')), findsOneWidget);
    expect(find.text('Published'), findsWidgets);
    await tapKey(tester, 'tab-Matches');
    expect(find.textContaining('Jay Mehta'), findsOneWidget);
    expect(find.textContaining('100%'), findsOneWidget);
    expectNoBroker(tester);
  });

  testWidgets('row house skips rent and consent and a no returns home', (
    tester,
  ) async {
    await launch(tester);
    await registerAnanya(tester);
    await tapKey(tester, 'role-owner');
    await tapKey(tester, 'chip-kind-rowhouse', scroll: true);
    await tapKey(tester, 'step-continue');
    await tapKey(tester, 'chip-society-Shree Bungalows', scroll: true);
    expect(find.textContaining('380007'), findsOneWidget);
    await tapKey(tester, 'step-continue');
    expect(find.text('Rent, deposit & maintenance'), findsNothing);
    await tapKey(tester, 'chip-bhk-3', scroll: true);
    await tapKey(tester, 'step-continue');
    expect(find.text('Furniture'), findsWidgets);
    await tapKey(tester, 'step-continue');
    await tapKey(tester, 'step-continue');
    await tapKey(tester, 'chip-parking-car', scroll: true);
    await tapKey(tester, 'step-continue');
    await tapKey(tester, 'photo-add', scroll: true);
    await tapKey(tester, 'photo-add', scroll: true);
    await tapKey(tester, 'photo-add', scroll: true);
    await tapKey(tester, 'step-continue');
    expect(find.text('Consent'), findsNothing);
    expect(find.text('Preview'), findsWidgets);
    await enter(tester, 'title-field', 'Row house, Shree Bungalows, Paldi');
    await tapKey(tester, 'step-continue');
    await tapKey(tester, 'accurate-no', scroll: true);
    expect(find.text('Published'), findsWidgets);
    await tapKey(tester, 'step-continue');
    expect(find.byKey(const Key('role-owner')), findsOneWidget);
    expect(find.text('Published'), findsWidgets);
    expect(find.byKey(const Key('tab-Matches')), findsNothing);
    expectNoBroker(tester);
  });
}
