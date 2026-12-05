import 'package:flutter/material.dart';
import '../data/app_preferences.dart';

class GhirasColors extends ThemeExtension<GhirasColors> {
  const GhirasColors({required this.ink, required this.paper, required this.night,
    required this.accent, required this.darkTile, required this.lightTile, required this.gold});
  final Color ink, paper, night, accent, darkTile, lightTile, gold;
  static const palettes = <GhirasPalette, GhirasColors>{
    GhirasPalette.riwaq: GhirasColors(ink: Color(0xFF182B39), paper: Color(0xFFF5F1E8), night: Color(0xFF111C28), accent: Color(0xFF416B6B), darkTile: Color(0xFF202F3D), lightTile: Color(0xFFE9E0D1), gold: Color(0xFFF0D7AA)),
    GhirasPalette.forest: GhirasColors(ink: Color(0xFF173D32), paper: Color(0xFFF3F5EE), night: Color(0xFF10271F), accent: Color(0xFF39735A), darkTile: Color(0xFF203C31), lightTile: Color(0xFFDCE9DC), gold: Color(0xFFDFD5A1)),
    GhirasPalette.ocean: GhirasColors(ink: Color(0xFF203D60), paper: Color(0xFFF0F5FA), night: Color(0xFF122034), accent: Color(0xFF416C9C), darkTile: Color(0xFF233850), lightTile: Color(0xFFDCE8F7), gold: Color(0xFFBFDCEB)),
    GhirasPalette.parchment: GhirasColors(ink: Color(0xFF59402D), paper: Color(0xFFF8F0DE), night: Color(0xFF292019), accent: Color(0xFF956A3F), darkTile: Color(0xFF3C3026), lightTile: Color(0xFFEADBC3), gold: Color(0xFFF2D19A)),
    GhirasPalette.dusk: GhirasColors(ink: Color(0xFF44334F), paper: Color(0xFFF6F1F7), night: Color(0xFF241D2E), accent: Color(0xFF805C8D), darkTile: Color(0xFF3B3048), lightTile: Color(0xFFE9DDEA), gold: Color(0xFFE6C9E8)),
  };
  static GhirasColors of(BuildContext context) => Theme.of(context).extension<GhirasColors>() ?? palettes[GhirasPalette.riwaq]!;
  static String label(GhirasPalette palette) => switch (palette) {
    GhirasPalette.riwaq => 'رِواق',
    GhirasPalette.forest => 'غابة',
    GhirasPalette.ocean => 'أفق',
    GhirasPalette.parchment => 'مخطوطة',
    GhirasPalette.dusk => 'شفق',
  };

  @override
  GhirasColors copyWith({Color? ink, Color? paper, Color? night, Color? accent, Color? darkTile, Color? lightTile, Color? gold}) =>
    GhirasColors(ink: ink ?? this.ink, paper: paper ?? this.paper, night: night ?? this.night, accent: accent ?? this.accent,
      darkTile: darkTile ?? this.darkTile, lightTile: lightTile ?? this.lightTile, gold: gold ?? this.gold);
  @override
  GhirasColors lerp(covariant GhirasColors? other, double t) {
    if (other == null) return this;
    return GhirasColors(ink: Color.lerp(ink, other.ink, t)!, paper: Color.lerp(paper, other.paper, t)!,
      night: Color.lerp(night, other.night, t)!, accent: Color.lerp(accent, other.accent, t)!,
      darkTile: Color.lerp(darkTile, other.darkTile, t)!, lightTile: Color.lerp(lightTile, other.lightTile, t)!,
      gold: Color.lerp(gold, other.gold, t)!);
  }
}
