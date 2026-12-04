import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Optional, locally bundled original Tajawal assets. Never fetch at runtime.
class GhirasFonts {
  static const family = 'Tajawal';
  static bool available = false;

  static Future<void> load() async {
    if (available) return;
    try {
      final license = await rootBundle.loadString('assets/fonts/OFL.txt');
      final weights = await Future.wait([
        for (final name in ['Regular', 'Medium', 'Bold', 'ExtraBold'])
          rootBundle.load('assets/fonts/Tajawal-$name.ttf'),
      ]);
      final loader = FontLoader(family);
      for (final weight in weights) {
        loader.addFont(Future.value(weight));
      }
      await loader.load();
      LicenseRegistry.addLicense(() async* {
        yield LicenseEntryWithLineBreaks(['Tajawal'], license);
      });
      available = true;
    } catch (error) {
      debugPrint('[Ghiras/fonts] Using system fonts: $error');
    }
  }
}
