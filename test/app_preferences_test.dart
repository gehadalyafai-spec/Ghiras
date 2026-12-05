import 'package:flutter_test/flutter_test.dart';
import 'package:ghiras/data/app_preferences.dart';

void main() {
  test('preferences default safely for legacy or malformed data', () {
    expect(AppPreferences.fromJson(null).appearance, GhirasAppearance.system);
    expect(AppPreferences.fromJson({'appearance': 'unknown', 'reduceMotion': 1}).reduceMotion, isFalse);
    final prefs = const AppPreferences().copyWith(appearance: GhirasAppearance.dark, reduceMotion: true);
    final restored = AppPreferences.fromJson(prefs.toJson());
    expect(restored.appearance, GhirasAppearance.dark);
    expect(restored.reduceMotion, isTrue);
    final selected = AppPreferences.fromJson(const AppPreferences(palette: GhirasPalette.ocean, font: GhirasFont.amiri).toJson());
    expect(selected.palette, GhirasPalette.ocean);
    expect(selected.font, GhirasFont.amiri);
    expect(AppPreferences.fromJson({'palette': 'invalid', 'font': 'invalid'}).palette, GhirasPalette.riwaq);
    expect(AppPreferences.fromJson({'font': 'invalid'}).font, GhirasFont.tajawal);
  });
}
