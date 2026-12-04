import 'package:flutter_test/flutter_test.dart';
import 'package:homizi/config/app_config.dart';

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

  testWidgets('000000 is refused and a wrong code does not sign in', (tester) async {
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
}
