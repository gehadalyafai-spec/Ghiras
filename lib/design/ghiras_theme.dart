import 'package:animations/animations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart' as cupertino;
import '../data/app_preferences.dart';
import 'ghiras_fonts.dart';
import 'package:flex_color_scheme/flex_color_scheme.dart';
import 'riwaq.dart';

class GhirasTheme {
  static const forest = Riwaq.ink;
  static const paper = Riwaq.paper;
  static const night = Riwaq.night;
  static const gold = Riwaq.sand;

  static ThemeMode mode(GhirasAppearance value) => switch (value) {
    GhirasAppearance.system => ThemeMode.system,
    GhirasAppearance.light => ThemeMode.light,
    GhirasAppearance.dark => ThemeMode.dark,
  };

  static bool dark(BuildContext context) => Theme.of(context).brightness == Brightness.dark;
  static Color ink(BuildContext context) => dark(context) ? const Color(0xFFF5EBDD) : forest;
  static Color muted(BuildContext context) => dark(context) ? const Color(0xFFBAC6D1) : const Color(0xFF59636B);
  static Color tile(BuildContext context) => dark(context) ? const Color(0xFF202F3D) : Colors.white;
  static Color accentTile(BuildContext context) => dark(context) ? const Color(0xFF304453) : const Color(0xFFE9E0D1);

  static ThemeData build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final background = isDark ? night : paper;
    final scheme = ColorScheme.fromSeed(seedColor: const Color(0xFF416B6B), brightness: brightness, surface: background);
    final font = GhirasFonts.available ? GhirasFonts.family : null;
    final foundation = isDark
      ? FlexThemeData.dark(colorScheme: scheme, fontFamily: font)
      : FlexThemeData.light(colorScheme: scheme, fontFamily: font);
    final base = foundation.copyWith(
      scaffoldBackgroundColor: background,
      appBarTheme: AppBarTheme(backgroundColor: background, foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent, centerTitle: false, elevation: 0),
      dividerTheme: DividerThemeData(color: isDark ? const Color(0xFF344657) : const Color(0xFFE5E3D9)),
      inputDecorationTheme: InputDecorationTheme(
        filled: true, fillColor: isDark ? const Color(0xFF202F3D) : Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(Riwaq.radius), borderSide: BorderSide.none),
      ),
      cardTheme: CardThemeData(
        color: isDark ? const Color(0xFF202F3D) : Colors.white, elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Riwaq.radius)),
      ),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
      pageTransitionsTheme: PageTransitionsTheme(builders: {
        TargetPlatform.android: const FadeThroughPageTransitionsBuilder(),
        TargetPlatform.windows: const FadeThroughPageTransitionsBuilder(),
        TargetPlatform.iOS: cupertino.CupertinoPageTransitionsBuilder(),
      }),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: isDark ? const Color(0xFF202F3D) : const Color(0xFFF0E9DB),
        indicatorColor: scheme.primaryContainer, elevation: 0,
        labelTextStyle: WidgetStatePropertyAll(TextStyle(
          fontSize: 12, fontWeight: FontWeight.w600, color: scheme.onSurface)),
      ),
    );
    // Use the verified local font if prepared; otherwise retain system typography.
    return base.copyWith(textTheme: base.textTheme.apply(bodyColor: scheme.onSurface, displayColor: scheme.onSurface));
  }
}
