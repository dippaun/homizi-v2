import 'package:material_ui/material_ui.dart';
import 'package:homizi/config/app_config.dart';
import 'package:homizi/theme/homizi_colors.dart';
import 'package:homizi/theme/homizi_theme.dart';
import 'package:homizi/ui/cards.dart';
import 'package:homizi/ui/chrome.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final store = HomiziScope.of(context);
      Future<void>.delayed(store.splashDelay, () {
        if (mounted) store.finishSplash();
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return const PhoneFrame(
      child: ColoredBox(
        key: Key('splash'),
        color: HomiziColors.ink,
        child: Center(
          child: Text(
            'HOMIZI',
            style: TextStyle(
              fontFamily: 'PlusJakartaSans',
              fontWeight: FontWeight.w800,
              fontSize: 42,
              color: HomiziColors.orange,
              letterSpacing: 1.5,
            ),
          ),
        ),
      ),
    );
  }
}

class RegisterPage extends StatelessWidget {
  const RegisterPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = HomiziScope.of(context);
    return HomiziPage(
      title: 'Registration',
      action: 'Send code',
      children: [
        const Text(
          'Mail, phone, profile photo and full name. Nothing else.',
          style: TextStyle(color: HomiziColors.inkSoft),
        ),
        const SizedBox(height: 12),
        const FormError(),
        InkField(
          fieldKey: 'reg-name',
          label: 'Full name',
          initial: store.pendingName,
          onChanged: (value) => store.editRegister(name: value),
        ),
        InkField(
          fieldKey: 'reg-email',
          label: 'Email',
          initial: store.pendingEmail,
          keyboard: TextInputType.emailAddress,
          onChanged: (value) => store.editRegister(email: value),
        ),
        InkField(
          fieldKey: 'reg-phone',
          label: 'Phone',
          prefix: '+91 ',
          initial: store.pendingPhone,
          keyboard: TextInputType.phone,
          onChanged: (value) => store.editRegister(phone: value),
        ),
        const SectionLabel('Profile photo'),
        Row(
          children: [
            AvatarBadge(name: store.pendingName, photo: store.pendingPhoto),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton(
                key: const Key('photo-sample'),
                onPressed: () => store.editRegister(photo: 'sample:face'),
                child: const Text(
                  'Use a sample photo',
                  style: TextStyle(
                    color: HomiziColors.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class OtpPage extends StatelessWidget {
  const OtpPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = HomiziScope.of(context);
    final test = store.pendingPhoneE164 == testPhoneE164;
    return HomiziPage(
      title: 'Enter the code',
      action: 'Verify',
      children: [
        Text(
          'Code sent to ${store.pendingPhoneE164 ?? ''}. The code expires in 5 minutes.',
          key: const Key('otp-expiry-hint'),
          style: const TextStyle(color: HomiziColors.inkSoft),
        ),
        if (test) ...[
          const SizedBox(height: 8),
          const Text(
            testOtpHint,
            key: Key('otp-test-hint'),
            style: TextStyle(
              color: HomiziColors.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
        const SizedBox(height: 12),
        const FormError(),
        InkField(
          fieldKey: 'otp-field',
          label: '6-digit code',
          keyboard: TextInputType.number,
          onChanged: store.editOtp,
        ),
      ],
    );
  }
}

class ConfirmPage extends StatelessWidget {
  const ConfirmPage({
    required this.heading,
    required this.body,
    required this.action,
    super.key,
  });

  final String heading;
  final String body;
  final String action;

  @override
  Widget build(BuildContext context) {
    return HomiziPage(
      title: heading,
      action: action,
      children: [
        const FormError(),
        Text(heading, key: const Key('confirmation-title'), style: homiziTitle),
        const SizedBox(height: 8),
        Text(body, style: const TextStyle(color: HomiziColors.inkSoft)),
      ],
    );
  }
}

class BeforeRolePage extends StatelessWidget {
  const BeforeRolePage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = HomiziScope.of(context);
    final profile = store.tab == 1;
    return HomiziPage(
      title: 'HOMIZI',
      footer: const RoleTabs(),
      children: [
        if (!profile) ...[
          const Text('Homes for you in', style: homiziLabel),
          const Text('Ahmedabad', style: homiziTitle),
          const SizedBox(height: 12),
          const SoftCard(
            child: Text(
              'Find a flat, find a flatemate, or list a home. Every card shows a match score.',
              style: TextStyle(color: HomiziColors.inkSoft, height: 1.4),
            ),
          ),
          const SectionLabel('Before selecting role'),
          _RoleTile(
            buttonKey: 'role-tenant',
            title: 'Tenent',
            subtitle: 'Looking for flats or a flatemate',
            onTap: store.chooseTenant,
          ),
          _RoleTile(
            buttonKey: 'role-owner',
            title: 'Owner',
            subtitle: 'Shared room, full flat, rowhouse, bungalow',
            onTap: store.chooseOwner,
          ),
          _RoleTile(
            buttonKey: 'role-broker',
            title: 'Broker',
            subtitle: 'List on behalf of owners, with brokerage',
            onTap: store.chooseBroker,
          ),
          _RoleTile(
            buttonKey: 'role-pg',
            title: 'PG owner',
            subtitle: 'Single, double or triple sharing',
            onTap: store.choosePg,
          ),
        ] else
          const AccountCard(visitor: false),
      ],
    );
  }
}

class TenantChoicePage extends StatelessWidget {
  const TenantChoicePage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = HomiziScope.of(context);
    return HomiziPage(
      title: 'Tenent',
      children: [
        _RoleTile(
          buttonKey: 'path-flats',
          title: 'Tenent flats',
          subtitle: 'Looking for Flats',
          onTap: store.chooseFlats,
        ),
        _RoleTile(
          buttonKey: 'path-mate',
          title: 'Tenent + flatemate',
          subtitle: 'Looking for a flatmate',
          onTap: store.chooseMate,
        ),
      ],
    );
  }
}

class _RoleTile extends StatelessWidget {
  const _RoleTile({
    required this.buttonKey,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String buttonKey;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: HomiziColors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          key: Key(buttonKey),
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: HomiziColors.line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: homiziTitle.copyWith(fontSize: 18)),
                const SizedBox(height: 4),
                Text(subtitle, style: const TextStyle(color: HomiziColors.muted)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AccountCard extends StatelessWidget {
  const AccountCard({required this.visitor, super.key});

  final bool visitor;

  @override
  Widget build(BuildContext context) {
    if (visitor) return const SizedBox.shrink();
    final store = HomiziScope.of(context);
    final user = store.user;
    if (user == null) {
      return const Text('Sign in to see your account.');
    }
    return SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Account · only you see this', style: homiziLabel),
          const SizedBox(height: 8),
          Text('Email  ${maskEmail(user.email)}'),
          Text('Phone  ${maskPhone(user.phone)}'),
          const SizedBox(height: 8),
          TextButton(
            key: const Key('switch-role'),
            onPressed: store.switchRole,
            child: const Text(
              'Switch role',
              style: TextStyle(color: HomiziColors.ink, fontWeight: FontWeight.w700),
            ),
          ),
          TextButton(
            key: const Key('privacy'),
            onPressed: () => store.setAutoPost(!(store.myFlats?.autoPost ?? store.myMate?.autoPost ?? true)),
            child: const Text(
              'Privacy · who sees my profile',
              style: TextStyle(color: HomiziColors.ink, fontWeight: FontWeight.w700),
            ),
          ),
          TextButton(
            key: const Key('logout'),
            onPressed: store.logout,
            child: const Text(
              'Log out',
              style: TextStyle(color: HomiziColors.danger, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

String maskEmail(String email) {
  final at = email.indexOf('@');
  if (at <= 1) return email;
  return '${email[0]}•••${email.substring(at)}';
}

String maskPhone(String phone) {
  if (phone.length < 6) return phone;
  return '${phone.substring(0, 4)} •• ••• ••${phone.substring(phone.length - 2)}';
}
