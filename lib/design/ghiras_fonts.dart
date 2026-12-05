import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../data/app_preferences.dart';

/// Original OFL assets, bundled at build time; no runtime network calls.
abstract final class GhirasFonts {
  static const families = <GhirasFont, (String, String, List<String>)>{
    GhirasFont.tajawal: ('Tajawal', 'OFL.txt', ['Tajawal-Regular.ttf','Tajawal-Medium.ttf','Tajawal-Bold.ttf','Tajawal-ExtraBold.ttf']),
    GhirasFont.cairo: ('Cairo', 'Cairo-OFL.txt', ['Cairo-Variable.ttf']),
    GhirasFont.amiri: ('Amiri', 'Amiri-OFL.txt', ['Amiri-Regular.ttf','Amiri-Bold.ttf']),
    GhirasFont.plex: ('IBMPlexSansArabic', 'Plex-OFL.txt', ['IBMPlexSansArabic-Regular.ttf','IBMPlexSansArabic-Medium.ttf','IBMPlexSansArabic-Bold.ttf']),
    GhirasFont.alexandria: ('Alexandria', 'Alexandria-OFL.txt', ['Alexandria-Variable.ttf']),
  };
  static final _loaded = <GhirasFont>{};
  static bool isAvailable(GhirasFont font) => font == GhirasFont.system || _loaded.contains(font);
  static String? familyFor(GhirasFont font) => isAvailable(font) ? families[font]?.$1 : null;
  static String label(GhirasFont font) => switch (font) {
    GhirasFont.system => 'خط النظام',
    GhirasFont.tajawal => 'تجوال',
    GhirasFont.cairo => 'القاهرة',
    GhirasFont.amiri => 'أميري',
    GhirasFont.plex => 'آي بي إم بلكس',
    GhirasFont.alexandria => 'الإسكندرية',
  };
  static Future<void> load() async {
    for (final entry in families.entries) {
      if (_loaded.contains(entry.key)) continue;
      final (family, licenseName, files) = entry.value;
      try {
        final license = await rootBundle.loadString('assets/fonts/$licenseName');
        final weights = await Future.wait([for (final name in files) rootBundle.load('assets/fonts/$name')]);
        final loader = FontLoader(family);
        for (final weight in weights) {
          loader.addFont(Future.value(weight));
        }
        await loader.load();
        LicenseRegistry.addLicense(() async* {
          yield LicenseEntryWithLineBreaks([family], license);
        });
        _loaded.add(entry.key);
      } catch (error) {
        debugPrint('[Ghiras/fonts] $family unavailable: $error');
      }
    }
  }
}
