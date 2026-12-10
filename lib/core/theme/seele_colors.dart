import 'package:material_ui/material_ui.dart';

/// Semantic colors for both themes. Widgets read them through `context.seele`.
///
/// Modeled on Apple's system palette: grouped gray background with white
/// cards in light, true black with elevated gray in dark, one blue accent.
class SeeleColors extends ThemeExtension<SeeleColors> {
  /// Page background.
  final Color background;

  /// Cards and sheets sitting on the background.
  final Color surface;

  /// Fills inside a card: search field, segmented track, quiet tiles.
  final Color sunken;

  /// Hairline separators.
  final Color line;
  final Color text;
  final Color muted;
  final Color accent;
  final Color onAccent;

  /// Accent at low strength, for tinted buttons and selected rows.
  final Color accentSoft;

  /// Warm tone for work in progress.
  final Color spark;

  /// Yellow highlight, used by celebration effects.
  final Color gold;
  final Color success;
  final Color danger;

  const SeeleColors({
    required this.background,
    required this.surface,
    required this.sunken,
    required this.line,
    required this.text,
    required this.muted,
    required this.accent,
    required this.onAccent,
    required this.accentSoft,
    required this.spark,
    required this.gold,
    required this.success,
    required this.danger,
  });

  static const light = SeeleColors(
    background: Color(0xFFF2F2F7),
    surface: Color(0xFFFFFFFF),
    sunken: Color(0xFFE9E9EE),
    line: Color(0xFFE1E1E6),
    text: Color(0xFF1C1C1E),
    muted: Color(0xFF6C6C70),
    accent: Color(0xFF0071E3),
    onAccent: Color(0xFFFFFFFF),
    accentSoft: Color(0xFFE5F0FC),
    spark: Color(0xFFF08A00),
    gold: Color(0xFFE6A100),
    success: Color(0xFF248A3D),
    danger: Color(0xFFD70015),
  );

  static const dark = SeeleColors(
    background: Color(0xFF000000),
    surface: Color(0xFF1C1C1E),
    sunken: Color(0xFF2C2C2E),
    line: Color(0xFF38383A),
    text: Color(0xFFF5F5F7),
    muted: Color(0xFFA1A1A6),
    accent: Color(0xFF0A84FF),
    onAccent: Color(0xFFFFFFFF),
    accentSoft: Color(0xFF192F46),
    spark: Color(0xFFFF9F0A),
    gold: Color(0xFFFFD60A),
    success: Color(0xFF30D158),
    danger: Color(0xFFFF453A),
  );

  @override
  SeeleColors copyWith() => this;

  @override
  SeeleColors lerp(ThemeExtension<SeeleColors>? other, double t) {
    if (other is! SeeleColors) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return SeeleColors(
      background: mix(background, other.background),
      surface: mix(surface, other.surface),
      sunken: mix(sunken, other.sunken),
      line: mix(line, other.line),
      text: mix(text, other.text),
      muted: mix(muted, other.muted),
      accent: mix(accent, other.accent),
      onAccent: mix(onAccent, other.onAccent),
      accentSoft: mix(accentSoft, other.accentSoft),
      spark: mix(spark, other.spark),
      gold: mix(gold, other.gold),
      success: mix(success, other.success),
      danger: mix(danger, other.danger),
    );
  }
}

extension SeeleThemeContext on BuildContext {
  SeeleColors get seele {
    final theme = Theme.of(this);
    return theme.extension<SeeleColors>() ??
        (theme.brightness == Brightness.dark
            ? SeeleColors.dark
            : SeeleColors.light);
  }
}
