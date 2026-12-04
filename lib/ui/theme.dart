import 'package:flutter/material.dart';

class Oxro {
  static const appName = 'OXRO Rider';
  static const logoAsset = 'assets/images/oxro_logo.jpg';
  static const navy = Color(0xff002046);
  static const navyLight = Color(0xff1b365d);
  static const paleBlue = Color(0xffaec7f7);
  static const green = Color(0xff006e2a);
  static const lime = Color(0xff8ffa9b);
  static const orange = Color(0xffff781f);
  static const slate = Color(0xff565f70);
  static const fontFamily = 'Inter';
  static const numericFontFeatures = [FontFeature.tabularFigures()];

  static ThemeData theme(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final colors = ColorScheme.fromSeed(seedColor: navy, brightness: brightness)
        .copyWith(
          primary: dark ? paleBlue : navy,
          onPrimary: dark ? navy : Colors.white,
          primaryContainer: navyLight,
          onPrimaryContainer: paleBlue,
          surface: dark ? const Color(0xff121316) : const Color(0xfffaf9fd),
          surfaceContainerLowest: dark ? const Color(0xff1a1b1e) : Colors.white,
          surfaceContainerLow: dark
              ? const Color(0xff202226)
              : const Color(0xfff4f3f7),
          onSurfaceVariant: dark ? const Color(0xffc4c6cf) : slate,
          outlineVariant: dark
              ? const Color(0xff454851)
              : const Color(0xffd5d8e2),
        );
    const shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(12)),
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: colors,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: colors.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: colors.surface,
        foregroundColor: colors.onSurface,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: colors.onSurface,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 48),
          shape: shape,
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 48),
          shape: shape,
          side: BorderSide(color: colors.outlineVariant),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.surfaceContainerLowest,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colors.outlineVariant),
        ),
      ),
    );
  }
}

extension OxroContext on BuildContext {
  ColorScheme get colors => Theme.of(this).colorScheme;
  bool get dark => colors.brightness == Brightness.dark;
  Color get success => dark ? const Color(0xff73dc82) : Oxro.green;
  Color get successFill =>
      dark ? const Color(0xff16452a) : const Color(0xffe0f8e5);
  Color get warning => dark ? const Color(0xffffa769) : const Color(0xff8b3600);
  Color get warningAccent => dark ? Oxro.orange : const Color(0xffc74b00);
  Color get warningFill =>
      dark ? const Color(0xff4c2915) : const Color(0xffffdcc0);
}
