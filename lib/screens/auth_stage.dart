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
      Future<void>.delayed(store.splashDelay, () async {
        if (!mounted) return;
        await store.finishSplash();
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return const PhoneFrame(
      child: ColoredBox(
        key: Key('splash'),
        color: HomiziColors.logoOrange,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: HomiziColors.white,
                  borderRadius: BorderRadius.all(Radius.circular(22)),
                ),
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Image(
                    image: AssetImage('assets/brand/mark.png'),
                    width: 72,
                    height: 72,
                  ),
                ),
              ),
              SizedBox(height: 16),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: HomiziColors.white,
                  borderRadius: BorderRadius.all(Radius.circular(12)),
                ),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Text(
                    'HOMIZI',
                    style: TextStyle(
                      fontFamily: 'PlusJakartaSans',
                      fontWeight: FontWeight.w800,
                      fontSize: 28,
                      color: HomiziColors.ink,
                      letterSpacing: 1.4,
                    ),
                  ),
                ),
              ),
            ],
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
        const _PhotoField(),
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
          const _HomeHero(),
          const SizedBox(height: 8),
          _RoleTile(
            buttonKey: 'role-tenant',
            title: 'Tenent',
            subtitle: 'Looking for flats or a flatemate',
            image: 'assets/images/real/living.webp',
            icon: Icons.search,
            onTap: store.chooseTenant,
          ),
          _RoleTile(
            buttonKey: 'role-owner',
            title: 'Owner',
            subtitle: 'Shared room, full flat, rowhouse, bungalow',
            image: 'assets/images/real/exterior.webp',
            icon: Icons.home_work_outlined,
            onTap: store.chooseOwner,
          ),
          _RoleTile(
            buttonKey: 'role-broker',
            title: 'Broker',
            subtitle: 'List on behalf of owners, with brokerage',
            image: 'assets/images/real/apartment.webp',
            icon: Icons.apartment_outlined,
            onTap: store.chooseBroker,
          ),
          _RoleTile(
            buttonKey: 'role-pg',
            title: 'PG owner',
            subtitle: 'Single, double or triple sharing',
            image: 'assets/images/real/bedroom.webp',
            icon: Icons.bedroom_parent_outlined,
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

class _HomeHero extends StatelessWidget {
  const _HomeHero();

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(HomiziSpace.card),
      child: SizedBox(
        height: 168,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const Image(
              image: AssetImage('assets/images/real/living_b.webp'),
              fit: BoxFit.cover,
              alignment: Alignment(0.35, 0),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    HomiziColors.white,
                    HomiziColors.whiteVeil,
                    HomiziColors.whiteClear,
                  ],
                  stops: [0, 0.42, 0.92],
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 18, 120, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Homes for you in', style: homiziLabel),
                  Text('Ahmedabad', style: homiziTitle),
                  SizedBox(height: 8),
                  Text(
                    'Find a flat, find a flatemate, or list a home.',
                    style: TextStyle(color: HomiziColors.inkSoft, height: 1.35),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoleTile extends StatelessWidget {
  const _RoleTile({
    required this.buttonKey,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.image,
    this.icon = Icons.circle_outlined,
  });

  final String buttonKey;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final String? image;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: HomiziColors.glass,
        elevation: 0,
        shadowColor: HomiziColors.shadow,
        borderRadius: BorderRadius.circular(HomiziSpace.card),
        child: InkWell(
          key: Key(buttonKey),
          borderRadius: BorderRadius.circular(HomiziSpace.card),
          onTap: onTap,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(HomiziSpace.card),
              border: Border.all(color: HomiziColors.line),
              boxShadow: const [
                BoxShadow(
                  color: HomiziColors.shadowSoft,
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: SizedBox(
                    width: 72,
                    height: 72,
                    child: image == null
                        ? const ColoredBox(color: HomiziColors.orangeWash)
                        : Image(image: AssetImage(image!), fit: BoxFit.cover),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(icon, size: 16, color: HomiziColors.primary),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              title,
                              style: homiziTitle.copyWith(fontSize: 18),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: const TextStyle(color: HomiziColors.muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PhotoField extends StatefulWidget {
  const _PhotoField();

  @override
  State<_PhotoField> createState() => _PhotoFieldState();
}

class _PhotoFieldState extends State<_PhotoField> {
  final GlobalKey _anchor = GlobalKey();
  bool _scrolled = false;

  @override
  Widget build(BuildContext context) {
    final store = HomiziScope.of(context);
    final missing = store.error == photoRequiredMessage;
    if (missing && !_scrolled) {
      _scrolled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final target = _anchor.currentContext;
        if (target != null) {
          Scrollable.ensureVisible(
            target,
            alignment: 0.2,
            duration: const Duration(milliseconds: 250),
          );
        }
      });
    }
    if (!missing) {
      _scrolled = false;
    }
    return Container(
      key: _anchor,
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: missing ? HomiziColors.dangerWash : HomiziColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: missing ? HomiziColors.danger : HomiziColors.line,
          width: missing ? 2 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Profile photo', style: homiziTitle.copyWith(fontSize: 16)),
          const SizedBox(height: 10),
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
          if (missing) ...[
            const SizedBox(height: 8),
            const Text(
              photoRequiredMessage,
              key: Key('photo-error'),
              style: TextStyle(
                color: HomiziColors.danger,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ],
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
              style: TextStyle(
                color: HomiziColors.ink,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          TextButton(
            key: const Key('privacy'),
            onPressed: () => store.setAutoPost(
              !(store.myFlats?.autoPost ?? store.myMate?.autoPost ?? true),
            ),
            child: const Text(
              'Privacy · who sees my profile',
              style: TextStyle(
                color: HomiziColors.ink,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          TextButton(
            key: const Key('logout'),
            onPressed: store.logout,
            child: const Text(
              'Log out',
              style: TextStyle(
                color: HomiziColors.danger,
                fontWeight: FontWeight.w700,
              ),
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
