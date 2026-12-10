import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../dimensions/dimensions.dart';
import '../theme/seele_colors.dart';
import 'animated_content.dart';
import 'seele_ui.dart';

/// A distinct hue per quest category (Apple system colors).
Color categoryTone(BuildContext context, int index) {
  const light = [
    Color(0xFF0071E3),
    Color(0xFF1B9AAA),
    Color(0xFFD8336B),
    Color(0xFFE67E00),
    Color(0xFF2E9E5B),
    Color(0xFF3B6EA8),
  ];
  const dark = [
    Color(0xFF0A84FF),
    Color(0xFF40C8E0),
    Color(0xFFFF375F),
    Color(0xFFFF9F0A),
    Color(0xFF30D158),
    Color(0xFF64A0FF),
  ];
  final list = Theme.of(context).brightness == Brightness.dark ? dark : light;
  return list[index % list.length];
}

/// Number that counts up to [value], and from the old value on change.
class CountUp extends StatelessWidget {
  final int value;
  final TextStyle? style;
  final String prefix;

  const CountUp({super.key, required this.value, this.style, this.prefix = ''});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.toDouble()),
      duration: motionOf(context, const Duration(milliseconds: 900)),
      curve: seeleEase,
      builder: (context, v, _) => Text('$prefix${v.round()}', style: style),
    );
  }
}

/// Small rounded label tinted with its own color.
class StatusPill extends StatelessWidget {
  final String label;
  final Color color;

  const StatusPill({super.key, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: ShapeDecoration(
        color: color.withValues(alpha: 0.14),
        shape: const StadiumBorder(),
      ),
      child: Text(
        label,
        maxLines: 1,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.1,
          color: color,
        ),
      ),
    );
  }
}

/// Dot with a ring that pulses outward while [active].
class LiveDot extends StatefulWidget {
  final bool active;
  final Color? color;

  const LiveDot({super.key, required this.active, this.color});

  @override
  State<LiveDot> createState() => _LiveDotState();
}

class _LiveDotState extends State<LiveDot> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );

  void _sync() {
    if (widget.active && !MediaQuery.disableAnimationsOf(context)) {
      _controller.repeat();
    } else {
      _controller.stop();
      _controller.value = 0;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(LiveDot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active) _sync();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.seele;
    final tone = widget.color ?? (widget.active ? c.success : c.muted);
    return SizedBox.square(
      dimension: 16,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final v = _controller.value;
          return Stack(
            alignment: Alignment.center,
            children: [
              if (widget.active)
                Container(
                  width: 8 + 8 * v,
                  height: 8 + 8 * v,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: tone.withValues(alpha: (1 - v) * 0.4),
                  ),
                ),
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(shape: BoxShape.circle, color: tone),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Speech line from Seele. Changing [text] cross-fades with a small lift.
class SeeleBubble extends StatelessWidget {
  final String text;

  const SeeleBubble({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    final c = context.seele;
    return AnimatedSwitcher(
      duration: motionOf(context, AppMotion.base),
      switchInCurve: seeleEase,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0, 0.25),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      ),
      child: Container(
        key: ValueKey(text),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: ShapeDecoration(color: c.sunken, shape: squircle(16)),
        child: Text(
          text,
          style: TextStyle(fontSize: 14, color: c.text, letterSpacing: -0.1),
        ),
      ),
    );
  }
}

/// Scrolling page with an Apple-style large title. Once the title scrolls
/// away, a blurred compact bar fades in. Bounces at the edges.
class CollapsingPage extends StatefulWidget {
  final String title;
  final Widget? trailing;
  final List<Widget> children;
  final double maxWidth;
  final double horizontalPadding;

  const CollapsingPage({
    super.key,
    required this.title,
    required this.children,
    this.trailing,
    this.maxWidth = 1040,
    this.horizontalPadding = AppSpacing.md,
  });

  @override
  State<CollapsingPage> createState() => _CollapsingPageState();
}

class _CollapsingPageState extends State<CollapsingPage> {
  final _scroll = ScrollController();
  final _offset = ValueNotifier<double>(0);

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      _offset.value = _scroll.hasClients ? _scroll.offset : 0;
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    _offset.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.seele;
    // On phones the floating tab bar sits over the bottom edge; leave room
    // so the last card can scroll fully clear of it.
    final barInset = BottomBarInset.of(context);
    return SafeArea(
      child: Stack(
        children: [
          SingleChildScrollView(
            controller: _scroll,
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            padding: EdgeInsets.fromLTRB(
              widget.horizontalPadding,
              AppSpacing.md,
              widget.horizontalPadding,
              barInset > 0 ? barInset + AppSpacing.md : 48,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: widget.maxWidth),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Entrance(
                      child: PageHeader(
                        title: widget.title,
                        trailing: widget.trailing,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    ...widget.children,
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: ValueListenableBuilder<double>(
              valueListenable: _offset,
              builder: (context, o, _) {
                final t = ((o - 28) / 28).clamp(0.0, 1.0).toDouble();
                return IgnorePointer(
                  child: ClipRect(
                    // BackdropFilter cannot inherit an OpacityLayer on all
                    // Impeller backends. Fade the blur and its contents
                    // directly instead of compositing the whole subtree.
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 24 * t, sigmaY: 24 * t),
                      child: Container(
                        height: 48,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: c.background.withValues(alpha: 0.78 * t),
                          border: Border(
                            bottom: BorderSide(
                              color: c.line.withValues(alpha: t),
                              width: 0.5,
                            ),
                          ),
                        ),
                        child: Text(
                          widget.title,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            color: c.text.withValues(alpha: t),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
