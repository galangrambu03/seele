import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/seele_colors.dart';

/// Cuts the screen in two with one swing of a scythe and slides the halves
/// apart, showing whatever is underneath.
///
/// [builder] draws the covering screen. It is used twice, once for each half,
/// so it must look the same every time it is built (no running animation).
/// [animation] runs 0 to 1 over [duration]: the scythe appears and swings
/// along a curved arc, lands, holds for a beat, then the halves leave.
///
/// Everything is painted in code; there are no image assets.
class SlashReveal extends StatelessWidget {
  static const duration = Duration(milliseconds: 1300);

  /// The scythe appears and coils back during this share of the timeline.
  static const _appearEnd = 0.10;

  /// The moment the swing lands. Use it to time a haptic.
  static const impactAt = 0.42;

  /// Where the halves start to move. The gap between [impactAt] and this is
  /// the hit-stop: a short hold so the cut registers before anything moves.
  static const _splitStart = 0.48;

  /// Slow wind-up, fast middle, hard stop.
  static const _swingCurve = Cubic(0.55, 0, 0.3, 1);

  final Animation<double> animation;
  final WidgetBuilder builder;

  const SlashReveal({
    super.key,
    required this.animation,
    required this.builder,
  });

  @override
  Widget build(BuildContext context) {
    final color = context.seele.text;

    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, box) {
          final size = box.biggest;
          final cut = _Cut(size);

          // Built once; only the transforms around them change per frame.
          final left = RepaintBoundary(
            child: ClipPath(
              clipper: _HalfClipper(size, left: true),
              clipBehavior: Clip.antiAlias,
              child: builder(context),
            ),
          );
          final right = RepaintBoundary(
            child: ClipPath(
              clipper: _HalfClipper(size, left: false),
              clipBehavior: Clip.antiAlias,
              child: builder(context),
            ),
          );

          return AnimatedBuilder(
            animation: animation,
            builder: (context, _) {
              final t = animation.value;
              final appear = Curves.easeOut.transform(
                (t / _appearEnd).clamp(0.0, 1.0),
              );
              final swing = _swingCurve.transform(
                ((t - _appearEnd) / (impactAt - _appearEnd)).clamp(0.0, 1.0),
              );
              final split = Curves.easeInCubic.transform(
                ((t - _splitStart) / (1 - _splitStart)).clamp(0.0, 1.0),
              );
              final trail = 1 - ((t - _splitStart) / 0.18).clamp(0.0, 1.0);
              final push = cut.push * split;
              final turn = 0.07 * split;

              return Stack(
                fit: StackFit.expand,
                children: [
                  Transform.translate(
                    offset: -cut.normal * push,
                    child: Transform.rotate(
                      angle: -turn,
                      alignment: const Alignment(-0.5, 0),
                      child: left,
                    ),
                  ),
                  Transform.translate(
                    offset: cut.normal * push,
                    child: Transform.rotate(
                      angle: turn,
                      alignment: const Alignment(0.5, 0),
                      child: right,
                    ),
                  ),
                  CustomPaint(
                    painter: _SlashPainter(
                      cut: cut,
                      appear: appear,
                      swing: swing,
                      trail: trail,
                      color: color,
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

/// The cut: a curved arc from above the top edge to below the bottom edge,
/// bulging to the right, like the path of a swung blade.
class _Cut {
  final Size size;

  const _Cut(this.size);

  Offset get a => Offset(size.width * 0.85, -size.height * 0.05);
  Offset get b => Offset(size.width * 0.15, size.height * 1.05);

  /// Control point that gives the arc its bulge.
  Offset get c => Offset(size.width * 0.95, size.height * 0.45);

  /// Point on the arc. [t] is 0 at the top end and 1 at the bottom end;
  /// values a little outside that range continue the arc off screen.
  Offset at(double t) {
    final u = 1 - t;
    return a * (u * u) + c * (2 * u * t) + b * (t * t);
  }

  /// Unit direction of travel along the arc at [t].
  Offset tangent(double t) {
    final u = 1 - t;
    final d = (c - a) * (2 * u) + (b - c) * (2 * t);
    return d / d.distance;
  }

  /// Unit vector from the cut toward the right half, taken from the chord.
  Offset get normal {
    final d = b - a;
    return Offset(d.dy, -d.dx) / d.distance;
  }

  /// How far each half must travel to be fully off screen.
  double get push => size.width * 0.95 / normal.dx.abs() + 40;

  @override
  bool operator ==(Object other) => other is _Cut && other.size == size;

  @override
  int get hashCode => size.hashCode;
}

class _HalfClipper extends CustomClipper<Path> {
  final Size size;
  final bool left;

  const _HalfClipper(this.size, {required this.left});

  @override
  Path getClip(Size _) {
    final cut = _Cut(size);
    final a = cut.a;
    final b = cut.b;
    final c = cut.c;

    if (left) {
      return Path()
        ..moveTo(0, a.dy)
        ..lineTo(a.dx, a.dy)
        ..quadraticBezierTo(c.dx, c.dy, b.dx, b.dy)
        ..lineTo(0, b.dy)
        ..close();
    }
    return Path()
      ..moveTo(a.dx, a.dy)
      ..lineTo(size.width, a.dy)
      ..lineTo(size.width, b.dy)
      ..lineTo(b.dx, b.dy)
      ..quadraticBezierTo(c.dx, c.dy, a.dx, a.dy)
      ..close();
  }

  @override
  bool shouldReclip(_HalfClipper old) => old.size != size || old.left != left;
}

class _SlashPainter extends CustomPainter {
  final _Cut cut;

  /// 0 to 1: the scythe fading and scaling in.
  final double appear;

  /// 0 to 1: how far through the swing.
  final double swing;

  /// 1 while the stroke is fully drawn, fading to 0 as the halves leave.
  final double trail;
  final Color color;

  const _SlashPainter({
    required this.cut,
    required this.appear,
    required this.swing,
    required this.trail,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (appear <= 0) return;

    // Starts just inside the top edge and ends past the bottom one, so the
    // scythe enters and leaves the screen instead of popping in.
    final head = 0.08 + 1.14 * swing;

    _paintTrail(canvas, size, head.clamp(0.0, 1.0));

    if (head < 1.2) {
      final at = cut.at(head);
      final dir = cut.tangent(head);
      // Starts tilted back, then uncoils into the swing.
      final coil = -0.6 * (1 - swing);
      final unit = (size.shortestSide * 0.3).clamp(90.0, 160.0);

      canvas
        ..save()
        ..translate(at.dx, at.dy)
        ..rotate(math.atan2(dir.dy, dir.dx) + coil)
        ..scale(0.85 + 0.15 * appear);
      _paintScythe(canvas, unit, color.withValues(alpha: appear));
      canvas.restore();
    }
  }

  /// A brush stroke along the arc: pointed at both ends, widest in the
  /// middle, so it reads as a swept blade and not a ruled line.
  void _paintTrail(Canvas canvas, Size size, double end) {
    if (trail <= 0 || end < 0.01) return;

    final maxWidth = (size.shortestSide * 0.03).clamp(7.0, 14.0);
    const steps = 48;
    final one = <Offset>[];
    final other = <Offset>[];

    for (var i = 0; i <= steps; i++) {
      final t = end * i / steps;
      final p = cut.at(t);
      final dir = cut.tangent(t);
      final normal = Offset(-dir.dy, dir.dx);
      final half =
          maxWidth * math.pow(math.sin(math.pi * t), 0.6).toDouble() / 2;
      one.add(p + normal * half);
      other.add(p - normal * half);
    }

    canvas.drawPath(
      Path()..addPolygon([...one, ...other.reversed], true),
      Paint()
        ..color = color.withValues(alpha: trail)
        ..style = PaintingStyle.fill
        ..isAntiAlias = true,
    );
  }

  /// A crescent blade on a curved handle. The tip leads along +x.
  void _paintScythe(Canvas canvas, double l, Color paint) {
    final blade = Path()
      ..moveTo(-0.5 * l, 0)
      ..quadraticBezierTo(0.2 * l, -0.75 * l, 0.8 * l, 0.3 * l)
      ..quadraticBezierTo(0.3 * l, -0.12 * l, -0.5 * l, 0)
      ..close();

    canvas.drawPath(
      blade,
      Paint()
        ..color = paint
        ..style = PaintingStyle.fill
        ..isAntiAlias = true,
    );

    final handle = Path()
      ..moveTo(-0.45 * l, 0.02 * l)
      ..quadraticBezierTo(-1.1 * l, 0.05 * l, -1.9 * l, 0.75 * l);
    canvas.drawPath(
      handle,
      Paint()
        ..color = paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.4
        ..strokeCap = StrokeCap.round
        ..isAntiAlias = true,
    );
  }

  @override
  bool shouldRepaint(_SlashPainter old) =>
      old.cut != cut ||
      old.appear != appear ||
      old.swing != swing ||
      old.trail != trail ||
      old.color != color;
}
