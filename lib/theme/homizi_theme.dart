import 'package:material_ui/material_ui.dart';
import 'package:homizi/theme/homizi_colors.dart';

ThemeData homiziTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.light,
    primary: HomiziColors.primary,
    onPrimary: HomiziColors.onPrimary,
    secondary: HomiziColors.ink,
    onSecondary: HomiziColors.white,
    error: HomiziColors.danger,
    onError: HomiziColors.onError,
    surface: HomiziColors.white,
    onSurface: HomiziColors.ink,
  );
  const radius = BorderRadius.all(Radius.circular(HomiziSpace.radius));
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
      centerTitle: false,
      titleTextStyle: homiziTitle,
    ),
    dividerColor: HomiziColors.line,
    cardTheme: CardThemeData(
      color: HomiziColors.glass,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(HomiziSpace.card),
        side: const BorderSide(color: HomiziColors.line),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: HomiziColors.primary,
        foregroundColor: HomiziColors.onPrimary,
        disabledBackgroundColor: HomiziColors.accentDisabled,
        disabledForegroundColor: HomiziColors.onPrimary,
        minimumSize: const Size(44, 52),
        elevation: 0,
        shape: const RoundedRectangleBorder(borderRadius: radius),
        textStyle: const TextStyle(
          fontFamily: 'PlusJakartaSans',
          fontSize: 16,
          fontWeight: FontWeight.w800,
        ),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: HomiziColors.white,
      selectedColor: HomiziColors.accentWash,
      side: const BorderSide(color: HomiziColors.line),
      labelStyle: const TextStyle(
        color: HomiziColors.ink,
        fontWeight: FontWeight.w700,
      ),
    ),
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
