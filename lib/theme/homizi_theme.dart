import 'package:material_ui/material_ui.dart';
import 'package:homizi/theme/homizi_colors.dart';

ThemeData homiziTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.light,
    primary: HomiziColors.orange,
    onPrimary: HomiziColors.white,
    secondary: HomiziColors.ink,
    onSecondary: HomiziColors.white,
    error: HomiziColors.danger,
    onError: HomiziColors.white,
    surface: HomiziColors.white,
    onSurface: HomiziColors.ink,
  );
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: HomiziColors.soft,
    fontFamily: 'Inter',
    splashColor: HomiziColors.orangeWash,
    highlightColor: HomiziColors.clear,
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(
      fontFamily: 'Inter',
      bodyColor: HomiziColors.ink,
      displayColor: HomiziColors.ink,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: HomiziColors.soft,
      foregroundColor: HomiziColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
    ),
    dividerColor: HomiziColors.line,
  );
}

const homiziTitle = TextStyle(
  fontFamily: 'PlusJakartaSans',
  fontWeight: FontWeight.w800,
  fontSize: 22,
  color: HomiziColors.ink,
  height: 1.2,
);

const homiziLabel = TextStyle(
  fontFamily: 'PlusJakartaSans',
  fontWeight: FontWeight.w700,
  fontSize: 13,
  color: HomiziColors.muted,
  letterSpacing: 0.2,
);
