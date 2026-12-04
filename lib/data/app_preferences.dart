enum GhirasAppearance { system, light, dark }

class AppPreferences {
  const AppPreferences({this.appearance = GhirasAppearance.system, this.reduceMotion = false});
  final GhirasAppearance appearance;
  final bool reduceMotion;

  AppPreferences copyWith({GhirasAppearance? appearance, bool? reduceMotion}) =>
      AppPreferences(appearance: appearance ?? this.appearance, reduceMotion: reduceMotion ?? this.reduceMotion);

  factory AppPreferences.fromJson(Object? data) {
    if (data is! Map) return const AppPreferences();
    return AppPreferences(
      appearance: switch (data['appearance']) {
        'light' => GhirasAppearance.light,
        'dark' => GhirasAppearance.dark,
        _ => GhirasAppearance.system,
      },
      reduceMotion: data['reduceMotion'] == true,
    );
  }
  Map<String, Object> toJson() => {'appearance': appearance.name, 'reduceMotion': reduceMotion};
}
