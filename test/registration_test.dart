import 'package:flutter_test/flutter_test.dart';
import 'package:homizi/app.dart';
import 'package:homizi/config/app_config.dart';
import 'package:homizi/models/records.dart';
import 'package:homizi/services/gateway.dart';
import 'package:homizi/state/homizi_store.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  testWidgets('phone OTP registration reaches the role home', (tester) async {
    await launch(tester);
    await registerAnanya(tester);
    expect(find.byKey(const Key('database-not-connected')), findsOneWidget);
    expect(find.byKey(const Key('tab-Home')), findsOneWidget);
    expect(find.byKey(const Key('tab-Profile')), findsOneWidget);
    expect(find.byKey(const Key('tab-Search')), findsNothing);
    expectNoBroker(tester);
  });

  testWidgets('000000 is refused and a wrong code does not sign in', (
    tester,
  ) async {
    await launch(tester);
    await enter(tester, 'reg-name', 'Ananya Deshpande');
    await enter(tester, 'reg-email', 'ananya.deshpande@example.in');
    await enter(tester, 'reg-phone', '9999999999');
    await tapKey(tester, 'photo-sample', scroll: true);
    await tapKey(tester, 'step-continue');
    await enter(tester, 'otp-field', '000000');
    await tapKey(tester, 'step-continue');
    expect(find.text(devCodeRefusedMessage), findsOneWidget);
    await enter(tester, 'otp-field', '654321');
    await tapKey(tester, 'step-continue');
    expect(find.text(incorrectOtpMessage), findsOneWidget);
    expect(find.byKey(const Key('role-tenant')), findsNothing);
  });

  testWidgets('a missing photo is marked on the picker', (tester) async {
    await launch(tester);
    await enter(tester, 'reg-name', 'Ananya Deshpande');
    await enter(tester, 'reg-email', 'ananya.deshpande@example.in');
    await enter(tester, 'reg-phone', '9999999999');
    await tapKey(tester, 'step-continue');
    expect(find.byKey(const Key('photo-error')), findsOneWidget);
    expect(find.byKey(const Key('form-error')), findsNothing);
    expect(find.text(photoRequiredMessage), findsOneWidget);
  });

  test('listing ids are different uuid v4 values', () {
    final store = HomiziStore(gateway: LocalGateway());
    final first = store.nextId();
    final second = store.nextId();
    final uuid = RegExp(
      r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
    );
    expect(first, isNot(second));
    expect(uuid.hasMatch(first), isTrue);
    expect(uuid.hasMatch(second), isTrue);
  });

  testWidgets('a saved profile skips registration and opens home', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = HomiziStore(
      gateway: LocalGateway(
        restored: SessionUser(
          id: 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa1',
          name: 'Ananya Deshpande',
          email: 'ananya.deshpande@example.in',
          phone: '+919999999999',
        ),
      ),
      splashDelay: const Duration(milliseconds: 20),
    );
    await tester.pumpWidget(HomiziApp(store: store));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    expect(find.text('Registration'), findsNothing);
    expect(find.byKey(const Key('role-tenant')), findsOneWidget);
  });

  test('auth errors use the Supabase code as well as the message', () {
    expect(
      mapAuthMessage(
        'Unsupported phone provider',
        code: 'phone_provider_disabled',
      ),
      phoneProviderOffMessage,
    );
    expect(
      mapAuthMessage('Token has expired or is invalid', code: 'otp_expired'),
      contains('expired'),
    );
    expect(
      mapAuthMessage(
        'For security purposes, you can only request this after 1 seconds.',
        code: 'over_sms_send_rate_limit',
      ),
      contains('Too many'),
    );
    expect(
      mapAuthMessage('Error sending sms', code: 'sms_send_failed'),
      smsSendFailedMessage,
    );
    expect(
      mapAuthMessage('Token is invalid', code: 'otp_invalid'),
      incorrectOtpMessage,
    );
    expect(
      mapAuthMessage('something else'),
      'That did not work. Please try again.',
    );
  });
}
