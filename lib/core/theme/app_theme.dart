import 'package:material_ui/material_ui.dart';

import 'seele_colors.dart';

class AppTheme {
  AppTheme._();

  /// Follows the device until the user picks a theme (not persisted).
  static final ValueNotifier<ThemeMode> mode = ValueNotifier(ThemeMode.system);

  static ThemeData get lightTheme =>
      _build(SeeleColors.light, Brightness.light);

  static ThemeData get darkTheme => _build(SeeleColors.dark, Brightness.dark);

  static ThemeData _build(SeeleColors c, Brightness brightness) {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: c.accent,
          brightness: brightness,
        ).copyWith(
          primary: c.accent,
          onPrimary: c.onAccent,
          surface: c.surface,
          onSurface: c.text,
          error: c.danger,
          outline: c.line,
        );

    const noBorder = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(12)),
      borderSide: BorderSide.none,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: c.background,
      extensions: [c],
      dividerColor: c.line,
      dividerTheme: DividerThemeData(color: c.line, space: 0.5, thickness: 0.5),
      // Apple highlights a pressed row with a soft gray, never a ripple.
      splashFactory: NoSplash.splashFactory,
      highlightColor: c.text.withValues(alpha: 0.06),
      hoverColor: c.text.withValues(alpha: 0.04),
      appBarTheme: AppBarTheme(
        backgroundColor: c.background,
        foregroundColor: c.text,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      textTheme: TextTheme(
        // Large title.
        headlineMedium: TextStyle(
          fontSize: 34,
          height: 1.15,
          letterSpacing: 0.37,
          fontWeight: FontWeight.w700,
          color: c.text,
        ),
        titleLarge: TextStyle(
          fontSize: 22,
          height: 1.25,
          letterSpacing: 0.35,
          fontWeight: FontWeight.w600,
          color: c.text,
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          height: 1.3,
          letterSpacing: -0.2,
          fontWeight: FontWeight.w600,
          color: c.text,
        ),
        bodyLarge: TextStyle(
          fontSize: 16,
          height: 1.4,
          letterSpacing: -0.2,
          color: c.text,
        ),
        bodyMedium: TextStyle(
          fontSize: 15,
          height: 1.4,
          letterSpacing: -0.1,
          color: c.muted,
        ),
        bodySmall: TextStyle(fontSize: 13, height: 1.35, color: c.muted),
        labelLarge: const TextStyle(
          fontSize: 16,
          letterSpacing: -0.2,
          fontWeight: FontWeight.w600,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.accent,
          textStyle: const TextStyle(
            fontSize: 16,
            letterSpacing: -0.2,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: c.accent,
        linearTrackColor: c.sunken,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: c.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        shadowColor: Colors.black.withValues(alpha: 0.25),
        textStyle: TextStyle(color: c.text, fontSize: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.sunken,
        hintStyle: TextStyle(color: c.muted),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        border: noBorder,
        enabledBorder: noBorder,
        focusedBorder: noBorder,
        disabledBorder: noBorder,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: brightness == Brightness.dark
            ? const Color(0xFF3A3A3C)
            : const Color(0xFF2C2C2E),
        contentTextStyle: const TextStyle(
          color: Colors.white,
          fontSize: 14.5,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }
}
