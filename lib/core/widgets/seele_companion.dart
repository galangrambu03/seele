import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../dimensions/dimensions.dart';
import '../theme/seele_colors.dart';
import 'seele_ui.dart';

enum SeeleMood { idle, work, done }

/// The mascot artwork. A soft glow sits behind it and breathes while she
/// works, small motes rise around her, the artwork floats and sways, and it
/// hops when tapped.
class SeeleCompanion extends StatefulWidget {
  final SeeleMood mood;
  final double size;

  /// Turn off where a never-ending animation is unwanted.
  final bool loop;

  /// The soft round glow behind the artwork.
  final bool showGlow;

  const SeeleCompanion({
    super.key,
    required this.mood,
    this.size = 84,
    this.loop = true,
    this.showGlow = true,
  });

  @override
  State<SeeleCompanion> createState() => _SeeleCompanionState();
}

class _SeeleCompanionState extends State<SeeleCompanion>
    with TickerProviderStateMixin {
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: AppMotion.float,
  );
  late final AnimationController _hop = AnimationController(
    vsync: this,
    duration: AppMotion.bounce,
  );

  void _syncLoop() {
    _loop.duration = widget.mood == SeeleMood.work
        ? Duration(milliseconds: (AppMotion.float.inMilliseconds / 1.6).round())
        : AppMotion.float;
    if (!widget.loop || MediaQuery.disableAnimationsOf(context)) {
      _loop.stop();
      _loop.value = 0;
    } else {
      _loop.repeat();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncLoop();
  }

  @override
  void didUpdateWidget(SeeleCompanion oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mood != widget.mood || oldWidget.loop != widget.loop) {
      _syncLoop();
    }
  }

  @override
  void dispose() {
    _loop.dispose();
    _hop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.seele;
    final working = widget.mood == SeeleMood.work;
    final done = widget.mood == SeeleMood.done;
    final glow = done ? c.success : c.accent;

    return GestureDetector(
      onTap: () {
        if (!MediaQuery.disableAnimationsOf(context)) _hop.forward(from: 0);
      },
      child: RepaintBoundary(
        child: SizedBox.square(
          dimension: widget.size,
          child: AnimatedBuilder(
            animation: Listenable.merge([_loop, _hop]),
            builder: (context, _) {
              final wave = math.sin(_loop.value * math.pi * 2);
              final hop = Curves.easeOut.transform(
                math.sin(_hop.value * math.pi),
              );
              return CustomPaint(
                painter: widget.showGlow
                    ? _GlowPainter(
                        color: glow,
                        strength: working
                            ? 0.28 + 0.1 * wave
                            : (done ? 0.22 : 0.15),
                        spread: working ? 0.52 + 0.03 * wave : 0.48,
                      )
                    : null,
                foregroundPainter: (working || done)
                    ? _MotePainter(
                        progress: _loop.value,
                        color: done ? c.gold : c.accent,
                      )
                    : null,
                child: Transform.translate(
                  offset: Offset(0, wave * (working ? 3 : 2) - hop * 8),
                  child: Transform.rotate(
                    angle: wave * 0.018 + hop * 0.04,
                    child: Transform.scale(
                      scale: 1 + hop * 0.06,
                      child: AnimatedSwitcher(
                        duration: motionOf(context, AppMotion.base),
                        switchInCurve: seeleEase,
                        transitionBuilder: (child, animation) =>
                            FadeTransition(
                              opacity: animation,
                              child: ScaleTransition(
                                scale: Tween(
                                  begin: 0.94,
                                  end: 1.0,
                                ).animate(animation),
                                child: child,
                              ),
                            ),
                        child: Image.asset(
                          'assets/images/seele_${widget.mood.name}.webp',
                          key: ValueKey(widget.mood),
                          width: widget.size * 0.85,
                          height: widget.size * 0.85,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Soft round glow, a radial fade with no hard edge.
class _GlowPainter extends CustomPainter {
  final Color color;
  final double strength;
  final double spread;

  const _GlowPainter({
    required this.color,
    required this.strength,
    required this.spread,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width * spread;
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: strength),
            color.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );
  }

  @override
  bool shouldRepaint(_GlowPainter old) =>
      old.color != color ||
      old.strength != strength ||
      old.spread != spread;
}

/// Tiny lights drifting upward around the artwork.
class _MotePainter extends CustomPainter {
  final double progress;
  final Color color;

  const _MotePainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    const count = 8;
    for (var i = 0; i < count; i++) {
      final phase = (progress + i / count) % 1;
      final angle = i * 2.4;
      final x =
          size.width * 0.5 +
          math.cos(angle) * size.width * (0.28 + 0.14 * math.sin(i * 1.7));
      final y = size.height * 0.92 - phase * size.height * 0.84;
      final fade = math.sin(phase * math.pi);
      canvas.drawCircle(
        Offset(x, y),
        1.6 + (i % 3) * 0.8,
        Paint()..color = color.withValues(alpha: fade * 0.75),
      );
    }
  }

  @override
  bool shouldRepaint(_MotePainter old) =>
      old.progress != progress || old.color != color;
}
