import 'package:material_ui/material_ui.dart';

import '../../../../core/dimensions/dimensions.dart';
import '../../../../core/theme/seele_colors.dart';
import '../../../../core/widgets/seele_ui.dart';

/// Tab bar: outline icons turn solid and blue when selected.
class DashboardBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int>? onTap;

  const DashboardBottomNav({super.key, this.currentIndex = 0, this.onTap});

  static const _items = [
    (
      index: 0,
      icon: Icons.grid_view_outlined,
      active: Icons.grid_view_rounded,
      label: 'Dashboard',
    ),
    (
      index: 1,
      icon: Icons.flag_outlined,
      active: Icons.flag_rounded,
      label: 'Quests',
    ),
    (
      index: 3,
      icon: Icons.account_circle_outlined,
      active: Icons.account_circle_rounded,
      label: 'Account',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.seele;
    // 3, 4 and 5 all open the account page.
    final slot = currentIndex >= 3 ? 2 : (currentIndex == 1 ? 1 : 0);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface.withValues(alpha: 0.96),
        border: Border(top: BorderSide(color: c.line, width: 0.5)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 56,
          child: Row(
            children: [
              for (var i = 0; i < _items.length; i++)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: i == slot,
                    label: _items[i].label,
                    excludeSemantics: true,
                    child: PressScale(
                      onTap: () => onTap?.call(_items[i].index),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          AnimatedSwitcher(
                            duration: motionOf(context, AppMotion.base),
                            switchInCurve: seeleSpring,
                            transitionBuilder: (child, animation) =>
                                ScaleTransition(
                                  scale: Tween(
                                    begin: 0.8,
                                    end: 1.0,
                                  ).animate(animation),
                                  child: FadeTransition(
                                    opacity: animation,
                                    child: child,
                                  ),
                                ),
                            child: Icon(
                              i == slot ? _items[i].active : _items[i].icon,
                              key: ValueKey(i == slot),
                              size: 26,
                              color: i == slot ? c.accent : c.muted,
                            ),
                          ),
                          const SizedBox(height: 2),
                          AnimatedDefaultTextStyle(
                            duration: motionOf(context, AppMotion.fast),
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w500,
                              color: i == slot ? c.accent : c.muted,
                            ),
                            child: Text(_items[i].label),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
