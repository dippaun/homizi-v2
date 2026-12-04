import 'package:material_ui/material_ui.dart';

/// Every colour in the app lives here.
/// Brand orange is `#F75620`. Brand ink is `#172033`.
/// White text is never placed on yellow. This palette has no yellow fill.
abstract final class HomiziColors {
  static const Color orange = Color(0xFFF75620);
  static const Color ink = Color(0xFF172033);
  static const Color white = Color(0xFFFFFFFF);
  static const Color soft = Color(0xFFF6F5F3);
  static const Color line = Color(0xFFE7E2DC);
  static const Color muted = Color(0xFF5C6678);
  static const Color inkSoft = Color(0xFF3A4660);
  static const Color success = Color(0xFF14632F);
  static const Color successWash = Color(0xFFE7F6EE);
  static const Color danger = Color(0xFFB42318);
  static const Color dangerWash = Color(0xFFFDECEC);
  static const Color orangeWash = Color(0xFFFFE8DF);
  static const Color scrim = Color(0xCC172033);
  static const Color shadow = Color(0x1A172033);
  static const Color clear = Color(0x00000000);
  static const Color whiteSoft = Color(0xF2FFFFFF);
}

abstract final class HomiziSpace {
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double radius = 16;
  static const double card = 24;
  static const double frame = 480;
}
