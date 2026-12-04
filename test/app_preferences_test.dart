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
  });
}
