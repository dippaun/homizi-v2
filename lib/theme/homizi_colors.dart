import 'package:material_ui/material_ui.dart';

/// Every colour in the app lives here.
///
/// Logo orange is `#F75620`. Ink is `#172033`.
/// The rest of the ramp is the old Homizi theme: yellow and golden fills
/// take ink, never white. White is used on [primary], success, and error,
/// where those pairs stay above 4.5:1.
abstract final class HomiziColors {
  static const Color brandYellow = Color(0xFFFFD20A);
  static const Color brandGolden = Color(0xFFF9AD0B);
  static const Color brandOrange = Color(0xFFF47B0B);
  static const Color brandDeepOrange = Color(0xFFED5419);
  static const Color brandVermilion = Color(0xFFE43C1B);
  static const Color brandRedOrange = Color(0xFFCC3015);
  static const Color brandDeepRed = Color(0xFFA92310);
  static const Color brandDarkRed = Color(0xFF88180B);

  /// Filled buttons. White on this red is about 4.6:1.
  static const Color primary = Color(0xFFD63E12);
  static const Color onPrimary = Color(0xFFFFFFFF);

  /// Logo, splash mark, and the active tab. Not a fill for white text.
  static const Color logoOrange = Color(0xFFF75620);
  static const Color orange = logoOrange;

  static const Color homiziPurple = Color(0xFF6A3DE8);
  static const Color homiziLavender = Color(0xFFF3EEFF);

  static const Color white = Color(0xFFFFFFFF);
  static const Color surface = white;
  static const Color soft = Color(0xFFF6F5F3);
  static const Color ink = Color(0xFF172033);
  static const Color inkSoft = Color(0xFF3A4660);
  static const Color muted = Color(0xFF57606A);
  static const Color line = Color(0xFFEEECE8);

  /// Pale yellow. Ink on this stays above 4.5:1. Never put white on it.
  static const Color accentWash = Color(0xFFFFF6D0);
  static const Color orangeWash = Color(0xFFFFF1E8);

  static const Color success = Color(0xFF14632F);
  static const Color onSuccess = white;
  static const Color successWash = Color(0xFFE9F6EE);

  static const Color roommate = Color(0xFF5B3CC4);
  static const Color roommateWash = Color(0xFFF1EDFD);

  static const Color caution = Color(0xFF9A3412);
  static const Color cautionWash = Color(0xFFFFF1E8);

  static const Color warning = Color(0xFF9A6700);
  static const Color onWarning = white;
  static const Color warningWash = Color(0xFFFFF6D6);

  static const Color error = Color(0xFFB42318);
  static const Color danger = error;
  static const Color onError = white;
  static const Color errorWash = Color(0xFFFDECEC);
  static const Color dangerWash = errorWash;

  static const Color shadow = Color(0x1A172033);
  static const Color shadowSoft = Color(0x14172033);
  static const Color shadowStrong = Color(0x33172033);
  static const Color heroScrim = Color(0xCC172033);
  static const Color scrim = heroScrim;

  static const Color accentDisabled = Color(0x7AD63E12);
  static const Color inkPressed = Color(0x24172033);
  static const Color whiteVeil = Color(0xF7FFFFFF);
  static const Color whiteSoft = whiteVeil;
  static const Color whiteClear = Color(0x00FFFFFF);
  static const Color clear = Color(0x00000000);

  /// Glass cards: a white veil over the warm page.
  static const Color glass = Color(0xF2FFFFFF);
  static const Color glassLine = Color(0x99EEECE8);
}

abstract final class HomiziSpace {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double radius = 14;
  static const double card = 20;
  static const double frame = 480;
}
