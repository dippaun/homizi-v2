import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  testWidgets('broker listing ends on the broker homepage', (tester) async {
    await launch(tester);
    await registerAnanya(tester);
    await tapKey(tester, 'role-broker');
    await tapKey(tester, 'chip-kind-shared_room', scroll: true);
    await tapKey(tester, 'step-continue');
    await tapKey(tester, 'chip-leaving-yes', scroll: true);
    await tapKey(tester, 'chip-leaving-count-1', scroll: true);
    await tapKey(tester, 'chip-required-1', scroll: true);
    await tapKey(tester, 'step-continue');
    await tapKey(tester, 'chip-building-Shantam Heights', scroll: true);
    await tapKey(tester, 'chip-possession-2026-06-01', scroll: true);
    await tapKey(tester, 'step-continue');
    await tapKey(tester, 'chip-bhk-3', scroll: true);
    await tapKey(tester, 'step-continue');
    await enter(tester, 'rent-field', '9000');
    await enter(tester, 'deposit-field', '18000');
    await enter(tester, 'maintenance-field', '500');
    await enter(tester, 'brokerage-field', '9000');
    await tapKey(tester, 'chip-per-person-person', scroll: true);
    await tapKey(tester, 'step-continue');
    await tapKey(tester, 'step-continue');
    await tapKey(tester, 'step-continue');
    await tapKey(tester, 'chip-parking-bike', scroll: true);
    await tapKey(tester, 'step-continue');
    await tapKey(tester, 'photo-add', scroll: true);
    await tapKey(tester, 'photo-add', scroll: true);
    await tapKey(tester, 'photo-add', scroll: true);
    await tapKey(tester, 'step-continue');
    await tapKey(tester, 'consent-check', scroll: true);
    await tapKey(tester, 'step-continue');
    await enter(tester, 'title-field', 'Shared room, Shantam Heights, Satellite');
    await tapKey(tester, 'step-continue');
    expect(find.text('Accurate matching?'), findsNothing);
    expect(find.text('Published'), findsWidgets);
    await tapKey(tester, 'step-continue');
    expect(find.byKey(const Key('tab-Listings')), findsOneWidget);
    expect(find.byKey(const Key('tab-Leads')), findsOneWidget);
    expect(find.byKey(const Key('tab-Chats')), findsOneWidget);
    expect(find.byKey(const Key('tab-Profile')), findsOneWidget);
    await tapKey(tester, 'tab-Leads');
    expect(find.byKey(const Key('leads-empty')), findsOneWidget);
    expectNoBroker(tester);
  });
}
