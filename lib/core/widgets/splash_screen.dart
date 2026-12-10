import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/seele_colors.dart';
import 'seele_companion.dart';
import 'seele_ui.dart';

/// Opening screen: Seele, the name, and a bar that shows real startup work.
///
/// The bar never runs ahead of the app. It shows whichever is behind: the
/// intro animation or [progress], so it only reaches full when the app is
/// genuinely ready. Tap anywhere to skip the animation.
class SplashScreen extends StatefulWidget {
  /// Real startup progress, from 0 to 1.
  final ValueListenable<double> progress;

  /// Called once the intro animation has finished (or was skipped by tap or
  /// reduced motion). The caller still decides when startup is ready.
  final VoidCallback? onAnimationDone;

  /// Draws the finished screen at once, with no animation, tap or callback.
  /// Used for the two halves of the slash reveal.
  final bool frozen;

  const SplashScreen({
    super.key,
    required this.progress,
    this.onAnimationDone,
    this.frozen = false,
  });

  static const duration = Duration(milliseconds: 2200);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: SplashScreen.duration)
        ..addStatusListener((status) {
          if (!widget.frozen && status == AnimationStatus.completed) {
            _notifyDone();
          }
        });

  bool _notified = false;

  /// Deferred to after the frame, so the caller can safely call setState.
  void _notifyDone() {
    if (_notified) return;
    _notified = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onAnimationDone?.call();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.frozen || MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else if (!_controller.isAnimating && _controller.value == 0) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _skip() {
    if (_controller.isCompleted) return;
    _controller.animateTo(
      1,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
  }

  double _segment(double t, double start, double end) => seeleEase.transform(
    ((t - start) / (end - start)).clamp(0.0, 1.0).toDouble(),
  );

  @override
  Widget build(BuildContext context) {
    final c = context.seele;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: c.background,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.frozen ? null : _skip,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final t = _controller.value;
            final mascot = _segment(t, 0, 0.45);
            final name = _segment(t, 0.2, 0.55);
            final footer = _segment(t, 0.4, 0.75);

            return Stack(
              fit: StackFit.expand,
              children: [
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Opacity(
                        opacity: mascot,
                        child: Transform.scale(
                          scale: 0.9 + 0.1 * mascot,
                          child: SeeleCompanion(
                            mood: SeeleMood.idle,
                            size: 176,
                            showGlow: false,
                            loop: !widget.frozen,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Opacity(
                        opacity: name,
                        child: Transform.translate(
                          offset: Offset(0, 12 * (1 - name)),
                          child: Text(
                            'Seele',
                            style: text.headlineMedium?.copyWith(
                              fontSize: 46,
                              height: 1.1,
                              letterSpacing: -1.6,
                              fontWeight: FontWeight.w700,
                              color: c.text,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: SafeArea(
                    minimum: const EdgeInsets.only(bottom: 44),
                    child: Opacity(
                      opacity: footer,
                      child: ValueListenableBuilder<double>(
                        valueListenable: widget.progress,
                        builder: (context, real, _) => SizedBox(
                          width: 120,
                          // Whichever is behind wins, so a full bar always
                          // means the app is really ready.
                          child: SeeleProgressBar(value: real < t ? real : t),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
