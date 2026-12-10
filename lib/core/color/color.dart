import 'package:material_ui/material_ui.dart';

class AppColor {
  AppColor._();

  // Seele light design system.
  static const Color background = Color(0xFFEEF1F6);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceLight = Color(0xFFF5F6FB);
  static const Color surfaceHighlight = Color(0xFFE7E9F4);
  static const Color cardBorder = Color(0xFFE4E6EF);

  // ── Aksen Utama: Merah Seele Vollerei ───────────────────────────────
  static const Color lime = Color(0xFF4338F5);
  static const Color limeDark = Color(0xFF3026C7);
  static const Color limeSoft = Color(0xFFCFDCFF);

  // ── Aksen Sekunder: Ungu Stigmata ───────────────────────────────────
  static const Color cyan = Color(0xFFC64F24);
  static const Color cyanDark = Color(0xFF9C3A1A);
  static const Color cyanSoft = Color(0xFFFFD9B8);

  // ── Aksen Tersier: Kuning/Amber (untuk variasi) ─────────────────────
  static const Color amber = Color(0xFF8A5B00);
  static const Color amberDark = Color(0xFF704700);
  static const Color amberSoft = Color(0xFFFFE8B8);

  // ── Aksen Khusus: Lavender (Nuansa Seele) ───────────────────────────
  static const Color lavender = Color(0xFF7789D8);
  static const Color lavenderDark = Color(0xFF5266B7);
  static const Color lavenderSoft = Color(0xFFCFDCFF);

  // ── Teks ────────────────────────────────────────────────────────────
  static const Color textPrimary = Color(0xFF14162B);
  static const Color textSecondary = Color(0xFF555A73);
  static const Color textMuted = Color(0xFF73788E);

  // ── Status ──────────────────────────────────────────────────────────
  static const Color success = Color(0xFF39865B);
  static const Color successDark = Color(0xFF286B46);
  static const Color error = Color(0xFFC84455);

  // ── Warna Spesifik Kategori Quest ───────────────────────────────────
  static const Color questVideo = lime; // Merah
  static const Color questGame = cyan; // Ungu
  static const Color questStream = lavender; // Lavender
  static const Color questActivity = amber; // Amber
}
