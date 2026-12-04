import 'package:flutter_test/flutter_test.dart';
import 'package:homizi/config/app_config.dart';
import 'package:homizi/services/gateway.dart';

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
