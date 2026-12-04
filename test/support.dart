import 'package:flutter_test/flutter_test.dart';

export 'package:material_ui/material_ui.dart' show Key;
import 'package:homizi/app.dart';
import 'package:homizi/services/gateway.dart';
import 'package:homizi/state/homizi_store.dart';
import 'package:material_ui/material_ui.dart';

Future<HomiziStore> launch(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final store = HomiziStore(
    gateway: LocalGateway(),
    splashDelay: const Duration(milliseconds: 20),
  );
  await tester.pumpWidget(HomiziApp(store: store));
  await tester.pump();
  expect(find.text('HOMIZI'), findsOneWidget);
  await tester.pump(const Duration(milliseconds: 40));
  expect(find.text('Registration'), findsOneWidget);
  expect(find.byKey(const Key('database-not-connected')), findsOneWidget);
  return store;
}

Future<void> reveal(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 12; i++) {
    if (finder.hitTestable().evaluate().isNotEmpty) {
      return;
    }
    final list = find.byKey(const Key('page-scroll'));
    if (list.evaluate().isEmpty) {
      return;
    }
    await tester.drag(list, const Offset(0, -280));
    await tester.pump();
  }
}

Future<void> tapKey(WidgetTester tester, String key, {bool scroll = false}) async {
  final finder = find.byKey(Key(key));
  expect(finder, findsOneWidget);
  if (scroll) {
    await reveal(tester, finder);
  }
  await tester.tap(finder);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 30));
}

Future<void> enter(WidgetTester tester, String key, String value) async {
  final finder = find.byKey(Key(key));
  await reveal(tester, finder);
  await tester.enterText(finder, value);
  await tester.pump();
}

Future<void> registerAnanya(WidgetTester tester) async {
  await enter(tester, 'reg-name', 'Ananya Deshpande');
  await enter(tester, 'reg-email', 'ananya.deshpande@example.in');
  await enter(tester, 'reg-phone', '9999999999');
  await tapKey(tester, 'photo-sample', scroll: true);
  await tapKey(tester, 'step-continue');
  expect(find.byKey(const Key('otp-test-hint')), findsOneWidget);
  expect(find.byKey(const Key('back-button')), findsOneWidget);
  await enter(tester, 'otp-field', '123456');
  await tapKey(tester, 'step-continue');
  expect(find.text('Phone verified'), findsWidgets);
  await tapKey(tester, 'step-continue');
  expect(find.byKey(const Key('role-tenant')), findsOneWidget);
}

void expectNoBroker(WidgetTester tester) {
  expect(find.textContaining('NoBroker'), findsNothing);
  expect(find.textContaining('nobroker'), findsNothing);
}
