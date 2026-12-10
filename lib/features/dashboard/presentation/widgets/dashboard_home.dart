import 'package:material_ui/material_ui.dart';

import '../../../../core/audio/seele_sound.dart';
import '../../../../core/dimensions/dimensions.dart';
import '../../../../core/theme/seele_colors.dart';
import '../../../../core/widgets/animated_content.dart';
import '../../../../core/widgets/seele_companion.dart';
import '../../../../core/widgets/seele_extras.dart';
import '../../../../core/widgets/seele_ui.dart';
import '../../../quests/domain/entities/quest_entity.dart';
import 'discord_orb_icon.dart';

/// One line of engine output, kept for the activity timeline.
class LogEntry {
  final String level;
  final String message;
  final DateTime time;

  const LogEntry(this.level, this.message, this.time);
}

String greeting() {
  final h = DateTime.now().hour;
  if (h >= 5 && h < 11) return 'Good morning';
  if (h >= 11 && h < 17) return 'Good afternoon';
  if (h >= 17 && h < 22) return 'Good evening';
  return 'Still up';
}

/// Big card at the top: greeting, status, Seele's line and the actions.
class DashboardHero extends StatelessWidget {
  final String username;
  final bool running;
  final SeeleMood mood;
  final String bubble;
  final bool wide;
  final VoidCallback onStart;
  final VoidCallback onStop;
  final VoidCallback onSync;

  const DashboardHero({
    super.key,
    required this.username,
    required this.running,
    required this.mood,
    required this.bubble,
    required this.wide,
    required this.onStart,
    required this.onStop,
    required this.onSync,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.seele;
    final text = Theme.of(context).textTheme;

    final mascotAsset = switch (mood) {
      SeeleMood.idle => 'assets/images/seele_idle.gif',
      SeeleMood.work => 'assets/images/seele_running.gif',
      SeeleMood.done => 'assets/images/seele_jumping.gif',
    };
    final art = Image.asset(
      mascotAsset,
      width: wide ? 230 : 160,
      height: wide ? 230 : 160,
      fit: BoxFit.contain,
    );

    final info = Column(
      crossAxisAlignment: wide
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            LiveDot(active: running),
            const SizedBox(width: 6),
            Text(
              running ? 'RUNNING' : 'IDLE',
              style: TextStyle(
                fontSize: 11,
                letterSpacing: 1.4,
                fontWeight: FontWeight.w700,
                color: running ? c.success : c.muted,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          '${greeting()}, $username',
          textAlign: wide ? TextAlign.start : TextAlign.center,
          style: text.headlineMedium?.copyWith(fontSize: 28),
        ),
        const SizedBox(height: AppSpacing.compact),
        SeeleBubble(text: bubble),
        const SizedBox(height: AppSpacing.lg),
        Wrap(
          alignment: wide ? WrapAlignment.start : WrapAlignment.center,
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            SeeleButton(
              label: running ? 'Stop' : 'Start automation',
              icon: running ? Icons.stop_rounded : Icons.play_arrow_rounded,
              kind: running ? SeeleButtonKind.danger : SeeleButtonKind.primary,
              sound: running ? SeeleSfx.stop : SeeleSfx.start,
              onPressed: running ? onStop : onStart,
            ),
            SeeleButton(
              label: 'Sync quests',
              icon: Icons.sync_rounded,
              kind: SeeleButtonKind.quiet,
              onPressed: onSync,
            ),
          ],
        ),
      ],
    );

    return Material(
      color: c.surface,
      clipBehavior: Clip.antiAlias,
      shape: squircle(28),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: wide
                ? Row(
                    children: [
                      Expanded(child: info),
                      const SizedBox(width: AppSpacing.md),
                      art,
                    ],
                  )
                : Column(children: [art, info]),
          ),
        ],
      ),
    );
  }
}

/// 2x2 grid of numbers that count up.
class DashboardStats extends StatelessWidget {
  final List<Quest> quests;

  const DashboardStats({super.key, required this.quests});

  @override
  Widget build(BuildContext context) {
    final c = context.seele;
    final open = quests.where((q) => !q.isCompleted);
    final orbs = open.fold<int>(0, (sum, q) => sum + q.rewardOrbs);
    final inProgress = quests.where((q) => q.isInProgress).length;
    final done = quests.where((q) => q.isCompleted).length;
    final available = quests.length - inProgress - done;

    Widget row(Widget a, Widget b) => Row(
      children: [
        Expanded(child: a),
        const SizedBox(width: AppSpacing.compact),
        Expanded(child: b),
      ],
    );

    return Column(
      children: [
        row(
          Entrance(
            child: _StatTile(
              icon: const DiscordOrbIcon(size: 20),
              tone: c.spark,
              value: orbs,
              label: 'Orbs to earn',
            ),
          ),
          Entrance(
            index: 1,
            child: _StatTile(
              icon: const Icon(Icons.bolt_rounded, size: 20),
              tone: c.accent,
              value: available,
              label: 'Available',
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.compact),
        row(
          Entrance(
            index: 2,
            child: _StatTile(
              icon: const Icon(Icons.autorenew_rounded, size: 20),
              tone: c.spark,
              value: inProgress,
              label: 'In progress',
            ),
          ),
          Entrance(
            index: 3,
            child: _StatTile(
              icon: const Icon(Icons.check_rounded, size: 20),
              tone: c.success,
              value: done,
              label: 'Completed',
            ),
          ),
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  final Widget icon;
  final Color tone;
  final int value;
  final String label;

  const _StatTile({
    required this.icon,
    required this.tone,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.seele;
    final text = Theme.of(context).textTheme;

    return Material(
      color: c.surface,
      shape: squircle(20),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: tone.withValues(alpha: 0.14),
              ),
              child: IconTheme(
                data: IconThemeData(color: tone),
                child: Center(child: icon),
              ),
            ),
            const SizedBox(height: AppSpacing.compact),
            CountUp(
              value: value,
              style: text.headlineMedium?.copyWith(fontSize: 28),
            ),
            const SizedBox(height: 2),
            Text(label, style: text.bodySmall),
          ],
        ),
      ),
    );
  }
}

/// Setup checklist. The next undone step gets a button.
class GettingStartedCard extends StatelessWidget {
  final bool connected;
  final bool synced;
  final bool started;
  final VoidCallback onConnect;
  final VoidCallback onSync;
  final VoidCallback onStart;
  final VoidCallback onDismiss;
  final VoidCallback onReplayIntro;

  const GettingStartedCard({
    super.key,
    required this.connected,
    required this.synced,
    required this.started,
    required this.onConnect,
    required this.onSync,
    required this.onStart,
    required this.onDismiss,
    required this.onReplayIntro,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.seele;
    final text = Theme.of(context).textTheme;

    final steps = [
      (
        done: connected,
        title: 'Connect your account',
        body: 'Add your Discord token in Account.',
        action: 'Connect',
        onTap: onConnect,
      ),
      (
        done: synced,
        title: 'Sync your quests',
        body: 'Pull the latest quests from Discord.',
        action: 'Sync',
        onTap: onSync,
      ),
      (
        done: started,
        title: 'Start automation',
        body: 'Let Seele finish them for you.',
        action: 'Start',
        onTap: onStart,
      ),
    ];
    final doneCount = steps.where((s) => s.done).length;
    final allDone = doneCount == steps.length;
    final next = steps.indexWhere((s) => !s.done);

    return SeelePanel(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  allDone ? 'You\'re all set' : 'Get started',
                  style: text.titleMedium,
                ),
              ),
              Text('$doneCount of ${steps.length}', style: text.bodySmall),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          SeeleProgressBar(
            value: doneCount / steps.length,
            color: allDone ? c.success : c.accent,
          ),
          const SizedBox(height: AppSpacing.compact),
          for (var i = 0; i < steps.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  AnimatedSwitcher(
                    duration: motionOf(context, AppMotion.base),
                    switchInCurve: seeleSpring,
                    transitionBuilder: (child, animation) =>
                        ScaleTransition(scale: animation, child: child),
                    child: Icon(
                      steps[i].done
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      key: ValueKey(steps[i].done),
                      size: 24,
                      color: steps[i].done ? c.success : c.muted,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.compact),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          steps[i].title,
                          style: text.titleMedium?.copyWith(
                            fontSize: 15,
                            color: steps[i].done ? c.muted : c.text,
                          ),
                        ),
                        Text(steps[i].body, style: text.bodySmall),
                      ],
                    ),
                  ),
                  if (i == next)
                    PressScale(
                      onTap: steps[i].onTap,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: ShapeDecoration(
                          color: c.accentSoft,
                          shape: squircle(10),
                        ),
                        child: Text(
                          steps[i].action,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: c.accent,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              TextButton(
                onPressed: onReplayIntro,
                child: const Text('Replay intro'),
              ),
              const Spacer(),
              if (allDone)
                TextButton(
                  onPressed: onDismiss,
                  child: const Text('Dismiss'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Newest engine messages on a vertical timeline, never empty.
class ActivityTimeline extends StatelessWidget {
  final List<LogEntry> entries;
  final bool running;

  const ActivityTimeline({
    super.key,
    required this.entries,
    required this.running,
  });

  ({Color color, IconData icon}) _style(SeeleColors c, String level) {
    final l = level.toLowerCase();
    if (l.contains('err') || l.contains('fail')) {
      return (color: c.danger, icon: Icons.error_rounded);
    }
    if (l.contains('warn')) {
      return (color: c.spark, icon: Icons.warning_rounded);
    }
    if (l.contains('succ') || l.contains('done') || l.contains('complete')) {
      return (color: c.success, icon: Icons.check_circle_rounded);
    }
    return (color: c.accent, icon: Icons.info_rounded);
  }

  String _ago(DateTime t) {
    final s = DateTime.now().difference(t).inSeconds;
    if (s < 5) return 'now';
    if (s < 60) return '${s}s ago';
    if (s < 3600) return '${s ~/ 60}m ago';
    return '${s ~/ 3600}h ago';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.seele;
    final text = Theme.of(context).textTheme;
    final shown = entries.reversed.toList();

    return SeelePanel(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text('Live activity', style: text.titleMedium)),
              LiveDot(active: running),
            ],
          ),
          const SizedBox(height: AppSpacing.compact),
          if (shown.isEmpty)
            Row(
              children: [
                Icon(Icons.timeline_rounded, size: 22, color: c.muted),
                const SizedBox(width: AppSpacing.compact),
                Expanded(
                  child: Text(
                    'Nothing yet. Start automation and updates appear here.',
                    style: text.bodySmall,
                  ),
                ),
              ],
            )
          else
            for (var i = 0; i < shown.length; i++)
              Entrance(
                // DateTime.now() can produce the same microsecond for two
                // logs; include the row index so sibling keys stay unique.
                key: ValueKey('${shown[i].time.microsecondsSinceEpoch}-$i'),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        width: 24,
                        child: Column(
                          children: [
                            Icon(
                              _style(c, shown[i].level).icon,
                              size: 20,
                              color: _style(c, shown[i].level).color,
                            ),
                            if (i < shown.length - 1)
                              Expanded(
                                child: Container(width: 1.5, color: c.line),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.compact),
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(
                            bottom: i < shown.length - 1 ? 14 : 0,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                shown[i].message,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: text.bodyLarge?.copyWith(
                                  fontSize: 14,
                                  color: i == 0 ? c.text : c.muted,
                                ),
                              ),
                              Text(_ago(shown[i].time), style: text.bodySmall),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
