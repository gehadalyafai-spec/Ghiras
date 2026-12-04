import 'package:animations/animations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart' as cupertino;
import '../data/app_preferences.dart';
import 'ghiras_fonts.dart';

class GhirasTheme {
  static const forest = Color(0xFF173D32);
  static const paper = Color(0xFFF8F6EF);
  static const night = Color(0xFF101D19);
  static const gold = Color(0xFFDBC58F);

  static ThemeMode mode(GhirasAppearance value) => switch (value) {
    GhirasAppearance.system => ThemeMode.system,
    GhirasAppearance.light => ThemeMode.light,
    GhirasAppearance.dark => ThemeMode.dark,
  };

  static bool dark(BuildContext context) => Theme.of(context).brightness == Brightness.dark;
  static Color ink(BuildContext context) => dark(context) ? const Color(0xFFD8E9DA) : forest;
  static Color muted(BuildContext context) => dark(context) ? const Color(0xFFB0C3B8) : const Color(0xFF647468);
  static Color tile(BuildContext context) => dark(context) ? const Color(0xFF1C3029) : Colors.white;
  static Color accentTile(BuildContext context) => dark(context) ? const Color(0xFF233C32) : const Color(0xFFE1E9DC);

  static ThemeData build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final background = isDark ? night : paper;
    final scheme = ColorScheme.fromSeed(seedColor: const Color(0xFF34765C), brightness: brightness, surface: background);
    final base = ThemeData(
      useMaterial3: true,
      fontFamily: GhirasFonts.available ? GhirasFonts.family : null,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      appBarTheme: AppBarTheme(backgroundColor: background, foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent, centerTitle: false, elevation: 0),
      dividerTheme: DividerThemeData(color: isDark ? const Color(0xFF354B40) : const Color(0xFFE5E3D9)),
      inputDecorationTheme: InputDecorationTheme(
        filled: true, fillColor: isDark ? const Color(0xFF1C3029) : Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
      ),
      cardTheme: CardThemeData(
        color: isDark ? const Color(0xFF1C3029) : Colors.white, elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
      pageTransitionsTheme: PageTransitionsTheme(builders: {
        TargetPlatform.android: const FadeThroughPageTransitionsBuilder(),
        TargetPlatform.windows: const FadeThroughPageTransitionsBuilder(),
        TargetPlatform.iOS: cupertino.CupertinoPageTransitionsBuilder(),
      }),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: isDark ? const Color(0xFF1C3029) : const Color(0xFFECEEE5),
        indicatorColor: scheme.primaryContainer, elevation: 0,
        labelTextStyle: WidgetStatePropertyAll(TextStyle(
          fontSize: 12, fontWeight: FontWeight.w600, color: scheme.onSurface)),
      ),
    );
    // Use the verified local font if prepared; otherwise retain system typography.
    return base.copyWith(textTheme: base.textTheme.apply(bodyColor: scheme.onSurface, displayColor: scheme.onSurface));
  }
}
