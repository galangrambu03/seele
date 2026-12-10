import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Remembers whether the intro was seen and whether the dashboard
/// "Get started" card was dismissed. Storage errors count as "not yet".
class OnboardingStore {
  OnboardingStore._();

  static const _storage = FlutterSecureStorage();
  static const _introKey = 'onboarding_intro_done';
  static const _guideKey = 'onboarding_guide_dismissed';

  static Future<bool> _read(String key) async {
    try {
      return await _storage.read(key: key) == '1';
    } catch (_) {
      return false;
    }
  }

  static Future<void> _write(String key, bool value) async {
    try {
      await _storage.write(key: key, value: value ? '1' : '0');
    } catch (_) {}
  }

  static Future<bool> introDone() => _read(_introKey);

  static Future<void> setIntroDone() => _write(_introKey, true);

  static const _soundKey = 'sound_effects_enabled';

  /// Sound effects are on unless the user turned them off.
  static Future<bool> soundEnabled() async {
    try {
      return await _storage.read(key: _soundKey) != '0';
    } catch (_) {
      return true;
    }
  }

  static Future<void> setSoundEnabled(bool value) => _write(_soundKey, value);

  static Future<bool> guideDismissed() => _read(_guideKey);

  static Future<void> setGuideDismissed() => _write(_guideKey, true);
}
