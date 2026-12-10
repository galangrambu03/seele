class AppSpacing {
  AppSpacing._();

  static const xs = 4.0;
  static const sm = 8.0;
  static const compact = 12.0;
  static const md = 16.0;
  static const screen = 20.0;
  static const lg = 24.0;
  static const xl = 32.0;
  static const xxl = 48.0;
}

class AppRadius {
  AppRadius._();

  static const xs = 16.0;
  static const sm = 16.0;
  static const md = 24.0;
  static const lg = 24.0;
  static const xl = 36.0;
  static const pill = 100.0;
}

class AppMotion {
  AppMotion._();
  static const fast = Duration(milliseconds: 180);
  static const base = Duration(milliseconds: 350);
  static const enter = Duration(milliseconds: 550);
  static const bounce = Duration(milliseconds: 450);
  static const progress = Duration(milliseconds: 900);
  static const float = Duration(milliseconds: 3600);
  static const stagger = Duration(milliseconds: 90);
  static const success = Duration(milliseconds: 2200);
}

class AppTactile {
  AppTactile._();

  static const depthSm = 2.0;
  static const depthMd = 4.0;
  static const depthLg = 6.0;
}
