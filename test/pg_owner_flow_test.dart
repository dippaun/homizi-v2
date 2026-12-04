import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  testWidgets('PG owner listing ends on the PG homepage without consent', (
    tester,
  ) async {
    await launch(tester);
    await registerAnanya(tester);
    await tapKey(tester, 'role-pg');
    await enter(tester, 'pg-name', 'Ananya PG, Navrangpura');
    await tapKey(tester, 'step-continue');
    await tapKey(tester, 'chip-pg-area-Navrangpura', scroll: true);
    expect(find.textContaining('380009'), findsOneWidget);
    await tapKey(tester, 'step-continue');
    await tapKey(tester, 'chip-sharing-single', scroll: true);
    await tapKey(tester, 'chip-sharing-double', scroll: true);
    await tapKey(tester, 'step-continue');
    await enter(tester, 'single-rent', '14000');
    await enter(tester, 'double-rent', '9000');
    await tapKey(tester, 'step-continue');
    await tapKey(tester, 'step-continue');
    await tapKey(tester, 'chip-amenity-Wi-Fi', scroll: true);
    await tapKey(tester, 'step-continue');
    await tapKey(tester, 'chip-parking-both', scroll: true);
    await tapKey(tester, 'step-continue');
    await tapKey(tester, 'photo-add', scroll: true);
    await tapKey(tester, 'photo-add', scroll: true);
    await tapKey(tester, 'photo-add', scroll: true);
    await tapKey(tester, 'step-continue');
    expect(find.text('Consent'), findsNothing);
    expect(find.textContaining('Ananya PG'), findsWidgets);
    await tapKey(tester, 'step-continue');
    expect(find.text('Published'), findsWidgets);
    await tapKey(tester, 'step-continue');
    expect(find.byKey(const Key('tab-My PG')), findsOneWidget);
    expect(find.byKey(const Key('tab-Enquiries')), findsOneWidget);
    expect(find.byKey(const Key('tab-Chats')), findsOneWidget);
    expect(find.byKey(const Key('tab-Profile')), findsOneWidget);
    expectNoBroker(tester);
  });
}
