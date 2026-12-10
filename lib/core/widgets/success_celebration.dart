import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../audio/seele_sound.dart';
import '../dimensions/dimensions.dart';
import '../theme/seele_colors.dart';

class SuccessCelebration extends StatefulWidget {
  const SuccessCelebration({super.key});

  @override
  State<SuccessCelebration> createState() => _SuccessCelebrationState();
}

class _SuccessCelebrationState extends State<SuccessCelebration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: AppMotion.success);
    SeeleSound.play(SeeleSfx.success);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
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

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox(
        width: 180,
        height: 100,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) => CustomPaint(
            painter: _SuccessPainter(
              progress: _controller.value,
              colors: context.seele,
            ),
          ),
        ),
      ),
    );
  }
}

class _SuccessPainter extends CustomPainter {
  final double progress;

  final SeeleColors colors;

  const _SuccessPainter({required this.progress, required this.colors});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final checkProgress = ((progress - 0.12) / 0.48).clamp(0.0, 1.0);
    final circlePaint = Paint()
      ..color = colors.success.withValues(alpha: 0.12)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, 28, circlePaint);

    final checkPath = Path()
      ..moveTo(center.dx - 13, center.dy)
      ..lineTo(center.dx - 4, center.dy + 9)
      ..lineTo(center.dx + 15, center.dy - 12);
    final checkMetrics = checkPath.computeMetrics().toList();
    if (checkMetrics.isNotEmpty) {
      final checkPaint = Paint()
        ..color = colors.success
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(
        checkMetrics.first.extractPath(
          0,
          checkMetrics.first.length * checkProgress,
        ),
        checkPaint,
      );
    }

    if (progress < 0.18) return;
    final burstProgress = ((progress - 0.18) / 0.82).clamp(0.0, 1.0);
    final particlePaint = Paint()..style = PaintingStyle.fill;
    final palette = [colors.accent, colors.spark, colors.success];
    for (var index = 0; index < 18; index++) {
      final angle = index * (math.pi * 2 / 18);
      final distance = 24 + (42 * burstProgress);
      final fade = (1 - burstProgress).clamp(0.0, 1.0);
      final point =
          center + Offset(math.cos(angle), math.sin(angle)) * distance;
      particlePaint.color = palette[index % palette.length].withValues(
        alpha: fade,
      );
      final rect = Rect.fromCenter(
        center: point,
        width: index.isEven ? 5 : 3,
        height: index.isEven ? 8 : 5,
      );
      canvas.save();
      canvas.translate(point.dx, point.dy);
      canvas.rotate(angle);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          rect.shift(Offset(-point.dx, -point.dy)),
          const Radius.circular(2),
        ),
        particlePaint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _SuccessPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.colors != colors;
}
