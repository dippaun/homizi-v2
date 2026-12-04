import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  testWidgets('tenent flatemate ends on the roommate page', (tester) async {
    await launch(tester);
    await registerAnanya(tester);
    await tapKey(tester, 'role-tenant');
    await tapKey(tester, 'path-mate', scroll: true);
    await tapKey(tester, 'chip-gender-female', scroll: true);
    await tapKey(tester, 'chip-food-veg', scroll: true);
    await tapKey(tester, 'chip-smoking-non_smoker', scroll: true);
    await tapKey(tester, 'chip-drinking-occasional', scroll: true);
    await tapKey(tester, 'chip-clean-mandatory', scroll: true);
    await tapKey(tester, 'chip-cooking-should_cook', scroll: true);
    await tapKey(tester, 'chip-pets-no', scroll: true);
    await tapKey(tester, 'step-continue');
    await enter(tester, 'commute-office', 'Navrangpura, Ahmedabad');
    await tapKey(tester, 'chip-commute-45', scroll: true);
    await tapKey(tester, 'step-continue');
    expect(find.text('Roommate finder'), findsWidgets);
    expect(find.text('Move in flexibility'), findsOneWidget);
    await tapKey(tester, 'chip-flex-fixed', scroll: true);
    await tapKey(tester, 'step-continue');
    expect(find.text('Add for scoring'), findsWidgets);
    await tapKey(tester, 'step-continue');
    expect(find.text('Profile posted'), findsWidgets);
    await tapKey(tester, 'step-continue');
    expect(find.byKey(const Key('tab-Home')), findsOneWidget);
    expect(find.byKey(const Key('tab-Search')), findsOneWidget);
    expect(find.byKey(const Key('tab-Roommates')), findsOneWidget);
    expect(find.byKey(const Key('tab-Chats')), findsOneWidget);
    expect(find.byKey(const Key('tab-Profile')), findsOneWidget);
    await tapKey(tester, 'tab-Roommates');
    expect(find.textContaining('% match'), findsWidgets);
    await tapKey(tester, 'like-button');
    expect(find.text('Liked (saved)'), findsOneWidget);
    expectNoBroker(tester);
  });
}
