import 'package:material_ui/material_ui.dart';
import 'package:homizi/screens/auth_stage.dart';
import 'package:homizi/screens/listing_stage.dart';
import 'package:homizi/screens/shell_stage.dart';
import 'package:homizi/screens/wizard_stage.dart';
import 'package:homizi/ui/chrome.dart';

class StagePage extends StatelessWidget {
  const StagePage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = HomiziScope.of(context);
    return switch (store.stage) {
      'splash' => const SplashPage(),
      'register' => const RegisterPage(),
      'otp' => const OtpPage(),
      'otpDone' => const ConfirmPage(
        heading: 'Phone verified',
        body: 'Your phone is verified. You can enter HOMIZI.',
        action: 'Continue',
      ),
      'beforeRole' => const BeforeRolePage(),
      'tenantChoice' => const TenantChoicePage(),
      'flatsDetails' => const FlatsDetailsPage(),
      'flatsCommute' => CommutePage(
        office: store.flatsDraft.office,
        onOffice: (value) => store.flatsDraft.office = value,
        max: store.flatsDraft.maxCommute,
        onMax: (value) {
          store.flatsDraft.maxCommute = value;
          store.touch();
        },
      ),
      'flatsPrefs' => const FlatsPrefsPage(),
      'flatsScoring' => const ScoringPage(
        ruleSet: 'tenant_flats_pref_to_listings',
        action: 'Add for scoring',
      ),
      'flatsDone' => const ConfirmPage(
        heading: 'Profile posted',
        body: 'Owners can see you as a tenent seeker.',
        action: 'Show search of Homes',
      ),
      'mateChoices' => const MateChoicesPage(),
      'mateCommute' => CommutePage(
        office: store.mateDraft.office,
        onOffice: (value) => store.mateDraft.office = value,
        max: store.mateDraft.maxCommute,
        onMax: (value) {
          store.mateDraft.maxCommute = value;
          store.touch();
        },
      ),
      'matePrefs' => const MatePrefsPage(),
      'mateScoring' => const ScoringPage(
        ruleSet: 'flatmate_pref_to_flatmates',
        action: 'Add for scoring',
      ),
      'mateDone' => const ConfirmPage(
        heading: 'Profile posted',
        body: 'Roommate seekers can see your profile.',
        action: 'Show Roommate page',
      ),
      'listKind' => const ListKindPage(),
      'sharedQ' => const SharedQuestionPage(),
      'place' => const PlacePage(),
      'bhk' => const BhkPage(),
      'price' => const PricePage(),
      'furniture' => const FurniturePage(),
      'amenities' => const AmenitiesPage(),
      'parking' => const ParkingPage(),
      'photos' => const PhotosPage(),
      'consent' => const ConsentPage(),
      'preview' => const PreviewPage(),
      'accurate' => const AccuratePage(),
      'ownerPrefs' => const OwnerPrefsPage(),
      'ownerScoring' => const ScoringPage(
        ruleSet: 'owner_pref_to_tenant_flats',
        action: 'Add for scoring',
      ),
      'published' => ConfirmPage(
        heading: 'Published',
        body: store.user?.role == 'owner' && store.listingDraft.accurate == false
            ? 'Your listing is on the homepage.'
            : 'Your listing is live on HOMIZI.',
        action: store.user?.role == 'owner' && store.listingDraft.accurate == false
            ? 'Go to homepage'
            : 'Continue',
      ),
      'pgName' => const PgNamePage(),
      'pgArea' => const PgAreaPage(),
      'pgSharings' => const PgSharingsPage(),
      'pgPrices' => const PgPricesPage(),
      'shell' => const ShellPage(),
      'detail' => const DetailPage(),
      'fits' => const FitsPage(),
      'message' => const MessagePage(),
      'visit' => const VisitPage(),
      _ => const HomiziPage(title: 'HOMIZI', children: [Text('This step is missing.')]),
    };
  }
}
