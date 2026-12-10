import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../../../../core/dimensions/dimensions.dart';
import '../../../../core/session/account_session.dart';
import '../../../../core/theme/seele_colors.dart';
import '../../../../core/widgets/seele_ui.dart';

/// Desktop sidebar in the style of a Mac app: app icon, a short list of
/// destinations with a tinted selection, account at the bottom.
class DashboardSidebar extends StatelessWidget {
  final AccountSession accountSession;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  const DashboardSidebar({
    super.key,
    required this.accountSession,
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.seele;
    final text = Theme.of(context).textTheme;
    final info = accountSession.accountInfo;
    final name = info?.effectiveDisplayName ?? 'Guest';
    final avatar = info?.avatarUrl;
    final hasAvatar = avatar != null && avatar.isNotEmpty;
    final connected = accountSession.isConnected;

    // Frosted: the page's color glows show through a blurred, see-through
    // panel instead of a flat white one.
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: c.surface.withValues(alpha: 0.6),
            border: Border(right: BorderSide(color: c.line, width: 0.5)),
          ),
          child: SizedBox(
        width: 240,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.compact),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 24),
                  child: Row(
                    children: [
                      ClipPath(
                        clipper: ShapeBorderClipper(shape: squircle(9)),
                        child: Image.asset(
                          'assets/images/seele_icon_app.png',
                          width: 36,
                          height: 36,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.compact),
                      Text('Seele', style: text.titleLarge),
                    ],
                  ),
                ),
                _item(context, 0, Icons.grid_view_rounded, 'Dashboard'),
                _item(context, 1, Icons.flag_rounded, 'Quests'),
                _item(context, 5, Icons.account_circle_rounded, 'Account'),
                const Spacer(),
                const Divider(),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    CircleAvatar(
                      radius: 17,
                      backgroundColor: c.accentSoft,
                      backgroundImage: hasAvatar ? NetworkImage(avatar) : null,
                      child: hasAvatar
                          ? null
                          : Icon(
                              Icons.person_rounded,
                              size: 18,
                              color: c.accent,
                            ),
                    ),
                    const SizedBox(width: AppSpacing.compact),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.titleMedium,
                          ),
                          Row(
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: connected ? c.success : c.muted,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                connected ? 'Connected' : 'Not connected',
                                style: text.bodySmall,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const ThemeToggleButton(),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
        ),
      ),
    );
  }

  Widget _item(BuildContext context, int index, IconData icon, String label) {
    final c = context.seele;
    final selected = index == 5 ? selectedIndex >= 3 : selectedIndex == index;

    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: AnimatedContainer(
        duration: motionOf(context, AppMotion.base),
        curve: seeleEase,
        decoration: ShapeDecoration(
          color: selected ? c.accentSoft : c.accentSoft.withValues(alpha: 0),
          shape: squircle(10),
        ),
        child: InkWell(
          customBorder: squircle(10),
          onTap: () => onDestinationSelected(index),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Icon(icon, size: 20, color: selected ? c.accent : c.muted),
                const SizedBox(width: AppSpacing.compact),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 15,
                    letterSpacing: -0.2,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    color: selected ? c.accent : c.text,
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
