enum GhirasAppearance { system, light, dark }
enum GhirasPalette { riwaq, forest, ocean, parchment, dusk }
enum GhirasFont { system, tajawal, cairo, amiri, plex, alexandria }

T _readEnum<T extends Enum>(List<T> values, Object? name, T fallback) =>
    values.where((value) => value.name == name).firstOrNull ?? fallback;

class AppPreferences {
  const AppPreferences({this.appearance = GhirasAppearance.system, this.reduceMotion = false,
    this.palette = GhirasPalette.riwaq, this.font = GhirasFont.tajawal});
  final GhirasAppearance appearance;
  final bool reduceMotion;
  final GhirasPalette palette;
  final GhirasFont font;

  AppPreferences copyWith({GhirasAppearance? appearance, bool? reduceMotion, GhirasPalette? palette, GhirasFont? font}) =>
      AppPreferences(appearance: appearance ?? this.appearance, reduceMotion: reduceMotion ?? this.reduceMotion,
        palette: palette ?? this.palette, font: font ?? this.font);

  factory AppPreferences.fromJson(Object? data) {
    if (data is! Map) return const AppPreferences();
    return AppPreferences(
      appearance: _readEnum(GhirasAppearance.values, data['appearance'], GhirasAppearance.system),
      reduceMotion: data['reduceMotion'] == true,
      palette: _readEnum(GhirasPalette.values, data['palette'], GhirasPalette.riwaq),
      font: _readEnum(GhirasFont.values, data['font'], GhirasFont.tajawal),
    );
  }
  Map<String, Object> toJson() => {'appearance': appearance.name, 'reduceMotion': reduceMotion,
    'palette': palette.name, 'font': font.name};
}
