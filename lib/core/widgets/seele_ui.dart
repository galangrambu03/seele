import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:material_ui/material_ui.dart';

import '../audio/seele_sound.dart';
import '../dimensions/dimensions.dart';
import '../theme/app_theme.dart';
import '../theme/seele_colors.dart';

Duration motionOf(BuildContext context, Duration duration) =>
    MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;

/// Fast start, long soft landing. The default curve for movement.
const seeleEase = Cubic(0.16, 1, 0.3, 1);

/// Like [seeleEase] with a very small overshoot, for things that pop in.
const seeleSpring = Cubic(0.34, 1.25, 0.64, 1);

/// Monospace style for IDs.
const seeleMono = TextStyle(
  fontFamily: 'Consolas',
  fontFamilyFallback: ['Menlo', 'Roboto Mono', 'monospace'],
  fontSize: 12.5,
  height: 1.4,
);

/// Continuous-corner shape, the way Apple rounds rectangles.
ShapeBorder squircle(double radius, {BorderSide side = BorderSide.none}) {
  return RoundedSuperellipseBorder(
    borderRadius: BorderRadius.circular(radius),
    side: side,
  );
}

/// Dips and fades while pressed, then springs back.
class PressScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;

  /// Turn the press effect off, e.g. for a disabled button.
  final bool enabled;

  /// Sound played on tap. Pass null for silence.
  final SeeleSfx? sound;

  const PressScale({
    super.key,
    required this.child,
    this.onTap,
    this.enabled = true,
    this.sound = SeeleSfx.click,
  });

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;

  void _set(bool value) {
    if (mounted && _down != value) setState(() => _down = value);
  }

  @override
  Widget build(BuildContext context) {
    final pressed = _down && widget.enabled;
    Widget result = AnimatedScale(
      scale: pressed ? 0.96 : 1,
      duration: motionOf(context, AppMotion.fast),
      // Presses in quickly, springs back with a tiny overshoot.
      curve: pressed ? seeleEase : seeleSpring,
      child: AnimatedOpacity(
        opacity: pressed ? 0.8 : 1,
        duration: motionOf(context, AppMotion.fast),
        child: widget.child,
      ),
    );

    if (widget.onTap != null) {
      result = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.enabled
            ? () {
                HapticFeedback.selectionClick();
                final sfx = widget.sound;
                if (sfx != null) SeeleSound.play(sfx);
                widget.onTap!();
              }
            : null,
        child: result,
      );
    }

    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: result,
    );
  }
}

enum SeeleButtonKind { primary, quiet, danger }

/// Filled (primary) and tinted (quiet, danger) buttons.
class SeeleButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final SeeleButtonKind kind;

  /// Sound played on tap. Pass null for silence.
  final SeeleSfx? sound;

  const SeeleButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.kind = SeeleButtonKind.primary,
    this.sound = SeeleSfx.click,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.seele;
    final enabled = onPressed != null;
    final (Color fill, Color ink) = switch (kind) {
      SeeleButtonKind.primary => (c.accent, c.onAccent),
      SeeleButtonKind.quiet => (c.accentSoft, c.accent),
      SeeleButtonKind.danger => (c.danger.withValues(alpha: 0.12), c.danger),
    };

    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: AnimatedOpacity(
        opacity: enabled ? 1 : 0.4,
        duration: motionOf(context, AppMotion.fast),
        child: PressScale(
          onTap: onPressed,
          enabled: enabled,
          sound: sound,
          child: Container(
            constraints: const BoxConstraints(minHeight: 50),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            decoration: ShapeDecoration(color: fill, shape: squircle(14)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 20, color: ink),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16,
                      letterSpacing: -0.2,
                      fontWeight: FontWeight.w600,
                      color: ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// White (or elevated gray) rounded card, no border, no shadow.
class SeelePanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const SeelePanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.md),
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.seele.surface,
      clipBehavior: Clip.antiAlias,
      shape: squircle(18),
      child: Padding(padding: padding, child: child),
    );
  }
}

/// Small gray caption above a card, like a Settings group header.
class SectionLabel extends StatelessWidget {
  final String label;

  const SectionLabel(this.label, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 13,
          letterSpacing: -0.1,
          fontWeight: FontWeight.w500,
          color: context.seele.muted,
        ),
      ),
    );
  }
}

/// Large title with an optional subtitle and trailing action.
class PageHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;

  const PageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: text.headlineMedium),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(subtitle!, style: text.bodyMedium),
              ],
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}

/// iOS-style segmented control. The white thumb glides to the selection.
class SlidingTabs extends StatelessWidget {
  final List<String> labels;
  final List<int>? counts;
  final int selected;
  final ValueChanged<int> onSelected;

  const SlidingTabs({
    super.key,
    required this.labels,
    this.counts,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    // Plain labels use the liquid glass segmented control; the version with
    // counts keeps its own two-line layout, which the package cannot show.
    if (counts == null) {
      return GlassSegmentedControl(
        segments: [for (final label in labels) GlassSegment(label: label)],
        selectedIndex: selected,
        onSegmentSelected: (i) {
          HapticFeedback.selectionClick();
          SeeleSound.play(SeeleSfx.tab);
          onSelected(i);
        },
        quality: GlassQuality.standard,
      );
    }

    final c = context.seele;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final last = labels.length - 1;

    return Container(
      height: 58,
      padding: const EdgeInsets.all(2),
      decoration: ShapeDecoration(color: c.sunken, shape: squircle(11)),
      child: Stack(
        children: [
          AnimatedAlign(
            alignment: Alignment(last == 0 ? 0 : -1 + 2 * selected / last, 0),
            duration: motionOf(context, AppMotion.base),
            curve: seeleEase,
            child: FractionallySizedBox(
              widthFactor: 1 / labels.length,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: ShapeDecoration(
                  color: dark ? const Color(0xFF636366) : Colors.white,
                  shape: squircle(9),
                  shadows: dark
                      ? null
                      : const [
                          BoxShadow(
                            color: Color(0x1F000000),
                            blurRadius: 4,
                            offset: Offset(0, 1),
                          ),
                        ],
                ),
              ),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < labels.length; i++)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: i == selected,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        SeeleSound.play(SeeleSfx.tab);
                        onSelected(i);
                      },
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (counts != null)
                            AnimatedSwitcher(
                              duration: motionOf(context, AppMotion.base),
                              transitionBuilder: (child, animation) =>
                                  FadeTransition(
                                    opacity: animation,
                                    child: ScaleTransition(
                                      scale: Tween(
                                        begin: 0.85,
                                        end: 1.0,
                                      ).animate(animation),
                                      child: child,
                                    ),
                                  ),
                              child: Text(
                                '${counts![i]}',
                                // Counts can repeat (for example, several
                                // tabs may all show zero). The tab index is
                                // the stable identity, not the displayed value.
                                key: ValueKey(i),
                                style: TextStyle(
                                  fontSize: 18,
                                  height: 1.15,
                                  fontWeight: FontWeight.w600,
                                  color: c.text,
                                ),
                              ),
                            ),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                              child: Text(
                                labels[i],
                                maxLines: 1,
                                style: TextStyle(
                                  fontSize: counts == null ? 13 : 12,
                                  fontWeight: i == selected
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                  color: i == selected || counts == null
                                      ? c.text
                                      : c.muted,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Slim capsule bar. Animates from the previous value.
class SeeleProgressBar extends StatelessWidget {
  final double value;
  final Color? color;

  const SeeleProgressBar({super.key, required this.value, this.color});

  @override
  Widget build(BuildContext context) {
    final c = context.seele;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: value.clamp(0.0, 1.0)),
        duration: motionOf(context, AppMotion.progress),
        curve: seeleEase,
        builder: (context, animated, _) => LinearProgressIndicator(
          value: animated,
          minHeight: 4,
          backgroundColor: c.sunken,
          color: color ?? c.accent,
        ),
      ),
    );
  }
}

/// Page background: the plain theme color. No gradient, no glow; depth comes
/// from the surfaces on top of it, the way Apple's own apps do it.
class SeeleBackdrop extends StatelessWidget {
  final Widget child;

  const SeeleBackdrop({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(child: ColoredBox(color: context.seele.background)),
        child,
      ],
    );
  }
}

/// Height of the floating tab bar, so scrolling pages can leave that much
/// room under their last item. Pages already keep clear of the system inset
/// with a SafeArea, so this is the bar alone. Zero where there is no bar
/// (desktop).
class BottomBarInset extends InheritedWidget {
  final double inset;

  const BottomBarInset({super.key, required this.inset, required super.child});

  static double of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<BottomBarInset>()?.inset ?? 0;

  @override
  bool updateShouldNotify(BottomBarInset old) => old.inset != inset;
}

class ThemeToggleButton extends StatelessWidget {
  const ThemeToggleButton({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return IconButton(
      tooltip: isDark ? 'Use light theme' : 'Use dark theme',
      onPressed: () {
        SeeleSound.play(SeeleSfx.click);
        AppTheme.mode.value = isDark ? ThemeMode.light : ThemeMode.dark;
      },
      icon: AnimatedSwitcher(
        duration: motionOf(context, AppMotion.base),
        switchInCurve: seeleEase,
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween(begin: 0.7, end: 1.0).animate(animation),
            child: child,
          ),
        ),
        child: Icon(
          isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
          key: ValueKey(isDark),
          color: context.seele.muted,
        ),
      ),
    );
  }
}
