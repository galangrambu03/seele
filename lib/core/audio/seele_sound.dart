import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import '../../features/onboarding/onboarding_store.dart';

/// Every sound the app can make.
enum SeeleSfx { click, tab, start, stop, success, slash }

/// Short interface sounds, built in code so the app ships no audio files.
///
/// The first call writes each sound to a small WAV in the temp folder and
/// keeps one player per sound. Any failure (no audio device, web, missing
/// plugin) turns sound off quietly; the app never depends on it.
class SeeleSound {
  SeeleSound._();

  /// Master switch, remembered between launches. On by default.
  static final ValueNotifier<bool> enabled = ValueNotifier<bool>(true);

  static const _volume = 0.7;
  static final Map<SeeleSfx, AudioPlayer> _players = {};
  static final Map<SeeleSfx, String> _paths = {};
  static final Map<SeeleSfx, int> _lastPlayed = {};
  static Future<void>? _ready;
  static bool _broken = false;

  /// Prepares everything ahead of the first tap. Safe to call many times.
  static Future<void> init() => _ready ??= _prepare();

  static void warmUp() => unawaited(init());

  static Future<void> setEnabled(bool value) async {
    enabled.value = value;
    await OnboardingStore.setSoundEnabled(value);
  }

  static Future<void> _prepare() async {
    if (kIsWeb) {
      _broken = true;
      return;
    }
    try {
      enabled.value = await OnboardingStore.soundEnabled();

      // Mix with whatever the user is already listening to.
      try {
        await AudioPlayer.global.setAudioContext(
          AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers)
              .build(),
        );
      } catch (_) {
        // Not supported on every platform.
      }

      final sep = Platform.pathSeparator;
      final dir = Directory('${Directory.systemTemp.path}${sep}seele_sfx');
      await dir.create(recursive: true);

      for (final sfx in SeeleSfx.values) {
        final file = File('${dir.path}$sep${sfx.name}.wav');
        await file.writeAsBytes(_synthesize(sfx), flush: true);
        _paths[sfx] = file.path;

        final player = AudioPlayer();
        await player.setReleaseMode(ReleaseMode.stop);
        _players[sfx] = player;
      }
    } catch (_) {
      _broken = true;
    }
  }

  /// Plays [sfx] now. Returns immediately and never throws.
  static void play(SeeleSfx sfx) {
    if (!enabled.value) return;
    unawaited(_play(sfx));
  }

  static Future<void> _play(SeeleSfx sfx) async {
    try {
      await init();
      if (_broken || !enabled.value) return;

      // Ignore a repeat of the same sound within a few milliseconds.
      final now = DateTime.now().millisecondsSinceEpoch;
      if (now - (_lastPlayed[sfx] ?? 0) < 45) return;
      _lastPlayed[sfx] = now;

      final player = _players[sfx]!;
      await player.stop();
      await player.play(DeviceFileSource(_paths[sfx]!), volume: _volume);
    } catch (_) {
      // Sound is a nicety; swallow anything that goes wrong.
    }
  }
}

const _rate = 44100;

Uint8List _synthesize(SeeleSfx sfx) {
  switch (sfx) {
    case SeeleSfx.click:
      // A dry "tock": a bright tick on top of a short low thump.
      return (_Track(110)
            ..noise(0, 8, 0.25, from: 0.6, to: 0.6, attack: 0.02)
            ..bell(0, 2100, tau: 7, amp: 0.45, h2: 0.2)
            ..bell(0, 300, tau: 16, amp: 0.55))
          .toWav();
    case SeeleSfx.tab:
      // Softer and lower than a click, so switching feels gentle.
      return (_Track(130)
            ..noise(0, 6, 0.15, from: 0.5, to: 0.5, attack: 0.02)
            ..bell(0, 1500, tau: 10, amp: 0.35, h2: 0.15)
            ..bell(0, 240, tau: 18, amp: 0.4))
          .toWav();
    case SeeleSfx.start:
      // Two notes going up.
      return (_Track(560)
            ..bell(0, 587.33, tau: 80, amp: 0.38, h2: 0.3)
            ..bell(75, 880, tau: 140, amp: 0.42, h2: 0.3, h3: 0.1))
          .toWav();
    case SeeleSfx.stop:
      // The same two notes coming down.
      return (_Track(560)
            ..bell(0, 880, tau: 80, amp: 0.38, h2: 0.3)
            ..bell(75, 587.33, tau: 160, amp: 0.42, h2: 0.3))
          .toWav();
    case SeeleSfx.success:
      // A small rising arpeggio with a sparkle on the top note.
      return (_Track(1500)
            ..bell(0, 523.25, tau: 150, amp: 0.3, h2: 0.3, h3: 0.08)
            ..bell(85, 659.25, tau: 150, amp: 0.3, h2: 0.3, h3: 0.08)
            ..bell(170, 783.99, tau: 160, amp: 0.3, h2: 0.3, h3: 0.08)
            ..bell(260, 1046.5, tau: 240, amp: 0.34, h2: 0.3, h3: 0.08)
            ..bell(260, 2093, tau: 200, amp: 0.1))
          .toWav();
    case SeeleSfx.slash:
      // Air rushing in, then the blade lands at 42% of the 1.3 s cut
      // (about 546 ms) with a thud and a metal ring.
      return (_Track(1200)
            ..noise(0, 540, 0.7, from: 0.02, to: 0.55, attack: 0.9)
            ..bell(546, 140, tau: 110, amp: 0.75, glideTo: 55, glideMs: 90)
            ..noise(546, 40, 0.5, from: 0.5, to: 0.1, attack: 0.02)
            ..bell(546, 1480, tau: 180, amp: 0.2, h2: 0.6, h3: 0.3)
            ..bell(546, 2220, tau: 120, amp: 0.1))
          .toWav();
  }
}

/// A mono buffer sounds are mixed into, then turned into a WAV file.
class _Track {
  _Track(double ms) : _d = Float64List((ms * _rate / 1000).round());

  final Float64List _d;
  final math.Random _rng = math.Random(7);

  /// A ringing tone that fades out exponentially. [tau] is how many
  /// milliseconds it takes to fall to about a third of its volume.
  void bell(
    double atMs,
    double freq, {
    required double tau,
    required double amp,
    double h2 = 0,
    double h3 = 0,
    double? glideTo,
    double glideMs = 80,
  }) {
    final start = (atMs * _rate / 1000).round();
    final len = (tau * 7 * _rate / 1000).round();
    var phase = 0.0;
    for (var i = 0; i < len && start + i < _d.length; i++) {
      final t = i / _rate;
      final env = math.exp(-t * 1000 / tau) * math.min(1.0, t / 0.002);
      var f = freq;
      if (glideTo != null) {
        f = freq + (glideTo - freq) * math.min(1.0, t * 1000 / glideMs);
      }
      phase += 2 * math.pi * f / _rate;
      final s =
          math.sin(phase) + h2 * math.sin(2 * phase) + h3 * math.sin(3 * phase);
      _d[start + i] += amp * env * s;
    }
  }

  /// Filtered noise. [from] and [to] are the filter's openness at the start
  /// and end (small = dull, large = bright). [attack] is the share of the
  /// length spent rising before it fades.
  void noise(
    double atMs,
    double lenMs,
    double amp, {
    required double from,
    required double to,
    required double attack,
  }) {
    final start = (atMs * _rate / 1000).round();
    final len = (lenMs * _rate / 1000).round();
    var lp = 0.0;
    for (var i = 0; i < len && start + i < _d.length; i++) {
      final p = i / len;
      final a = from + (to - from) * p;
      final env = p < attack ? p / attack : 1 - (p - attack) / (1 - attack);
      lp += a * ((_rng.nextDouble() * 2 - 1) - lp);
      _d[start + i] += amp * math.max(0.0, env) * lp;
    }
  }

  Uint8List toWav() {
    final n = _d.length;
    final bytes = ByteData(44 + n * 2);

    void tag(int offset, String s) {
      for (var i = 0; i < s.length; i++) {
        bytes.setUint8(offset + i, s.codeUnitAt(i));
      }
    }

    tag(0, 'RIFF');
    bytes.setUint32(4, 36 + n * 2, Endian.little);
    tag(8, 'WAVE');
    tag(12, 'fmt ');
    bytes.setUint32(16, 16, Endian.little);
    bytes.setUint16(20, 1, Endian.little); // PCM
    bytes.setUint16(22, 1, Endian.little); // mono
    bytes.setUint32(24, _rate, Endian.little);
    bytes.setUint32(28, _rate * 2, Endian.little);
    bytes.setUint16(32, 2, Endian.little);
    bytes.setUint16(34, 16, Endian.little);
    tag(36, 'data');
    bytes.setUint32(40, n * 2, Endian.little);

    for (var i = 0; i < n; i++) {
      final y = (_d[i] * 0.9).clamp(-1.0, 1.0);
      bytes.setInt16(44 + i * 2, (y * 32767).round(), Endian.little);
    }
    return bytes.buffer.asUint8List();
  }
}
