import 'package:material_ui/material_ui.dart';

import '../../../../core/audio/seele_sound.dart';
import '../../../../core/dimensions/dimensions.dart';
import '../../../../core/theme/seele_colors.dart';
import '../../../../core/widgets/seele_companion.dart';
import '../../../../core/widgets/seele_extras.dart';
import '../../../../core/widgets/seele_ui.dart';
import '../../../quests/domain/entities/quest_entity.dart';
import '../../../quests/presentation/widgets/quest_detail_modal.dart';
import 'dashboard_home.dart';
import 'discord_orb_icon.dart';

/// The dashboard on a wide screen, laid out like a Mac app: a toolbar on
/// top, a sortable table of quests in the middle and an inspector on the
/// right with Seele, the numbers and the live log.
class DesktopHome extends StatelessWidget {
  final String username;
  final bool running;
  final SeeleMood mood;
  final String bubble;
  final List<Quest> quests;
  final List<LogEntry> logs;

  /// The "Get started" card, or null once dismissed.
  final Widget? guide;
  final VoidCallback onStart;
  final VoidCallback onStop;
  final VoidCallback onSync;

  const DesktopHome({
    super.key,
    required this.username,
    required this.running,
    required this.mood,
    required this.bubble,
    required this.quests,
    required this.logs,
    required this.guide,
    required this.onStart,
    required this.onStop,
    required this.onSync,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.seele;

    return Column(
      children: [
        _Toolbar(
          subtitle: '${greeting()}, $username',
          running: running,
          onStart: onStart,
          onStop: onStop,
          onSync: onSync,
        ),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _QuestTable(quests: quests)),
              Container(width: 0.5, color: c.line),
              SizedBox(
                width: 340,
                child: _Inspector(
                  running: running,
                  mood: mood,
                  bubble: bubble,
                  quests: quests,
                  logs: logs,
                  guide: guide,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------- toolbar

class _Toolbar extends StatelessWidget {
  final String subtitle;
  final bool running;
  final VoidCallback onStart;
  final VoidCallback onStop;
  final VoidCallback onSync;

  const _Toolbar({
    required this.subtitle,
    required this.running,
    required this.onStart,
    required this.onStop,
    required this.onSync,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.seele;
    final text = Theme.of(context).textTheme;

    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
      decoration: BoxDecoration(
        color: c.background,
        border: Border(bottom: BorderSide(color: c.line, width: 0.5)),
      ),
      child: Row(
        children: [
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Dashboard',
                style: TextStyle(
                  fontSize: 17,
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                  color: c.text,
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Transform.scale(scale: 0.7, child: LiveDot(active: running)),
                  Text(
                    '${running ? 'Running' : 'Idle'}  ·  $subtitle',
                    style: text.bodySmall,
                  ),
                ],
              ),
            ],
          ),
          const Spacer(),
          _ToolbarButton(
            icon: Icons.sync_rounded,
            label: 'Sync',
            kind: SeeleButtonKind.quiet,
            onTap: onSync,
          ),
          const SizedBox(width: AppSpacing.sm),
          _ToolbarButton(
            icon: running ? Icons.stop_rounded : Icons.play_arrow_rounded,
            label: running ? 'Stop' : 'Start',
            kind: running ? SeeleButtonKind.danger : SeeleButtonKind.primary,
            sound: running ? SeeleSfx.stop : SeeleSfx.start,
            onTap: running ? onStop : onStart,
          ),
          const SizedBox(width: AppSpacing.xs),
          const ThemeToggleButton(),
        ],
      ),
    );
  }
}

/// A compact toolbar button, the size a Mac toolbar uses.
class _ToolbarButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final SeeleButtonKind kind;
  final SeeleSfx sound;
  final VoidCallback onTap;

  const _ToolbarButton({
    required this.icon,
    required this.label,
    required this.kind,
    required this.onTap,
    this.sound = SeeleSfx.click,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.seele;
    final (Color fill, Color ink) = switch (kind) {
      SeeleButtonKind.primary => (c.accent, c.onAccent),
      SeeleButtonKind.quiet => (c.accentSoft, c.accent),
      SeeleButtonKind.danger => (c.danger.withValues(alpha: 0.12), c.danger),
    };

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: PressScale(
        onTap: onTap,
        sound: sound,
        child: Container(
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: ShapeDecoration(color: fill, shape: squircle(9)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: ink),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.1,
                  color: ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------ quest table

enum _SortKey { name, status, progress, orbs }

double _progressOf(Quest q) => q.isCompleted ? 1.0 : q.taskProgress;

Color _statusColor(SeeleColors c, QuestStatus status) => switch (status) {
  QuestStatus.available => c.accent,
  QuestStatus.inProgress => c.spark,
  QuestStatus.completed => c.success,
};

class _QuestTable extends StatefulWidget {
  final List<Quest> quests;

  const _QuestTable({required this.quests});

  @override
  State<_QuestTable> createState() => _QuestTableState();
}

class _QuestTableState extends State<_QuestTable> {
  QuestStatus? _filter;
  _SortKey? _sort;
  bool _ascending = true;

  List<Quest> _visible() {
    final list = widget.quests
        .where((q) => _filter == null || q.status == _filter)
        .toList();
    final key = _sort;
    if (key != null) {
      int compare(Quest a, Quest b) => switch (key) {
        _SortKey.name => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
        _SortKey.status => a.status.index.compareTo(b.status.index),
        _SortKey.progress => _progressOf(a).compareTo(_progressOf(b)),
        _SortKey.orbs => a.rewardOrbs.compareTo(b.rewardOrbs),
      };
      list.sort((a, b) => _ascending ? compare(a, b) : compare(b, a));
    }
    return list;
  }

  void _sortBy(_SortKey key) {
    SeeleSound.play(SeeleSfx.tab);
    setState(() {
      if (_sort == key) {
        _ascending = !_ascending;
      } else {
        _sort = key;
        _ascending = true;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.seele;
    final text = Theme.of(context).textTheme;
    final shown = _visible();

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screen,
        AppSpacing.md,
        AppSpacing.screen,
        AppSpacing.screen,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text('Quests', style: text.titleLarge),
              const SizedBox(width: AppSpacing.sm),
              Text('${shown.length}', style: text.bodyMedium),
              const Spacer(),
              SizedBox(
                width: 400,
                child: SlidingTabs(
                  labels: [
                    'All',
                    for (final status in QuestStatus.values) status.displayName,
                  ],
                  selected: _filter == null ? 0 : _filter!.index + 1,
                  onSelected: (i) => setState(
                    () => _filter = i == 0 ? null : QuestStatus.values[i - 1],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.compact),
          Expanded(
            child: Material(
              color: c.surface,
              clipBehavior: Clip.antiAlias,
              shape: squircle(16),
              child: Column(
                children: [
                  _headerRow(c),
                  Container(height: 0.5, color: c.line),
                  Expanded(
                    child: shown.isEmpty
                        ? _empty(context)
                        : ListView.separated(
                            itemCount: shown.length,
                            separatorBuilder: (context, _) => Container(
                              height: 0.5,
                              margin: const EdgeInsets.only(left: 62),
                              color: c.line,
                            ),
                            itemBuilder: (context, i) => _QuestRow(
                              quest: shown[i],
                              onTap: () =>
                                  QuestDetailModal.show(context, shown[i]),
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

  Widget _headerRow(SeeleColors c) {
    Widget cell(String label, {_SortKey? key, bool right = false}) {
      final active = key != null && _sort == key;
      final content = Row(
        mainAxisAlignment: right
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.2,
              color: active ? c.text : c.muted,
            ),
          ),
          if (active) ...[
            const SizedBox(width: 3),
            Icon(
              _ascending
                  ? Icons.arrow_upward_rounded
                  : Icons.arrow_downward_rounded,
              size: 13,
              color: c.text,
            ),
          ],
        ],
      );
      if (key == null) return content;
      return MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _sortBy(key),
          child: content,
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: Row(
        children: [
          const SizedBox(width: 46),
          Expanded(flex: 5, child: cell('Quest', key: _SortKey.name)),
          Expanded(flex: 2, child: cell('Type')),
          Expanded(flex: 2, child: cell('Status', key: _SortKey.status)),
          Expanded(flex: 3, child: cell('Progress', key: _SortKey.progress)),
          SizedBox(
            width: 76,
            child: Align(
              alignment: Alignment.centerRight,
              child: cell('Orbs', key: _SortKey.orbs, right: true),
            ),
          ),
        ],
      ),
    );
  }

  Widget _empty(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SeeleCompanion(mood: SeeleMood.idle, size: 120),
          const SizedBox(height: AppSpacing.sm),
          Text(
            widget.quests.isEmpty
                ? 'No quests yet. Connect your account, then sync.'
                : 'No quests with this status.',
            textAlign: TextAlign.center,
            style: text.bodyMedium,
          ),
        ],
      ),
    );
  }
}

class _QuestRow extends StatefulWidget {
  final Quest quest;
  final VoidCallback onTap;

  const _QuestRow({required this.quest, required this.onTap});

  @override
  State<_QuestRow> createState() => _QuestRowState();
}

class _QuestRowState extends State<_QuestRow> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final c = context.seele;
    final text = Theme.of(context).textTheme;
    final q = widget.quest;
    final tone = categoryTone(context, q.category.index);
    final status = _statusColor(c, q.status);
    final progress = _progressOf(q);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          SeeleSound.play(SeeleSfx.tab);
          widget.onTap();
        },
        child: AnimatedContainer(
          duration: motionOf(context, AppMotion.fast),
          color: _hover
              ? c.accentSoft.withValues(alpha: 0.55)
              : c.accentSoft.withValues(alpha: 0),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: ShapeDecoration(
                  color: tone.withValues(alpha: 0.14),
                  shape: squircle(9),
                ),
                child: Icon(q.category.iconData, size: 18, color: tone),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 5,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      q.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.2,
                        color: c.text,
                      ),
                    ),
                    Text(
                      q.description,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall,
                    ),
                  ],
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  q.category.displayName,
                  style: TextStyle(fontSize: 13.5, color: c.muted),
                ),
              ),
              Expanded(
                flex: 2,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: StatusPill(
                    label: q.status.displayName,
                    color: status,
                  ),
                ),
              ),
              Expanded(
                flex: 3,
                child: Row(
                  children: [
                    Expanded(
                      child: SeeleProgressBar(value: progress, color: status),
                    ),
                    SizedBox(
                      width: 42,
                      child: Text(
                        '${(progress * 100).round()}%',
                        textAlign: TextAlign.end,
                        style: TextStyle(
                          fontSize: 12,
                          color: c.muted,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: 76,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    const DiscordOrbIcon(size: 16),
                    const SizedBox(width: 4),
                    Text(
                      '${q.rewardOrbs}',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: c.text,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// -------------------------------------------------------------- inspector

class _Inspector extends StatelessWidget {
  final bool running;
  final SeeleMood mood;
  final String bubble;
  final List<Quest> quests;
  final List<LogEntry> logs;
  final Widget? guide;

  const _Inspector({
    required this.running,
    required this.mood,
    required this.bubble,
    required this.quests,
    required this.logs,
    required this.guide,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.seele;
    final text = Theme.of(context).textTheme;

    final mascot = switch (mood) {
      SeeleMood.idle => 'assets/images/seele_idle.gif',
      SeeleMood.work => 'assets/images/seele_running.gif',
      SeeleMood.done => 'assets/images/seele_jumping.gif',
    };

    final open = quests.where((q) => !q.isCompleted);
    final orbs = open.fold<int>(0, (sum, q) => sum + q.rewardOrbs);
    final inProgress = quests.where((q) => q.isInProgress).length;
    final done = quests.where((q) => q.isCompleted).length;
    final available = quests.length - inProgress - done;
    final shownLogs = logs.reversed.toList();

    return ColoredBox(
      color: c.surface.withValues(alpha: 0.55),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.screen),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Image.asset(
                mascot,
                width: 190,
                height: 190,
                fit: BoxFit.contain,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Center(child: SeeleBubble(text: bubble)),
            const SizedBox(height: AppSpacing.lg),
            const _SectionTitle('OVERVIEW'),
            _StatRow(
              icon: const DiscordOrbIcon(size: 18),
              tone: c.spark,
              label: 'Orbs to earn',
              value: orbs,
            ),
            _StatRow(
              icon: const Icon(Icons.bolt_rounded, size: 18),
              tone: c.accent,
              label: 'Available',
              value: available,
            ),
            _StatRow(
              icon: const Icon(Icons.autorenew_rounded, size: 18),
              tone: c.spark,
              label: 'In progress',
              value: inProgress,
            ),
            _StatRow(
              icon: const Icon(Icons.check_rounded, size: 18),
              tone: c.success,
              label: 'Completed',
              value: done,
              last: true,
            ),
            if (guide != null) ...[
              const SizedBox(height: AppSpacing.lg),
              guide!,
            ],
            const SizedBox(height: AppSpacing.lg),
            const _SectionTitle('ACTIVITY'),
            if (shownLogs.isEmpty)
              Text(
                'Nothing yet. Start automation and updates appear here.',
                style: text.bodySmall,
              )
            else
              for (final entry in shownLogs) _LogLine(entry: entry),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String label;

  const _SectionTitle(this.label);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          letterSpacing: 1.2,
          fontWeight: FontWeight.w700,
          color: context.seele.muted,
        ),
      ),
    );
  }
}

/// One "label ... number" line, the way a Get Info panel lists values.
class _StatRow extends StatelessWidget {
  final Widget icon;
  final Color tone;
  final String label;
  final int value;
  final bool last;

  const _StatRow({
    required this.icon,
    required this.tone,
    required this.label,
    required this.value,
    this.last = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.seele;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: BoxDecoration(
        border: last
            ? null
            : Border(bottom: BorderSide(color: c.line, width: 0.5)),
      ),
      child: Row(
        children: [
          IconTheme(
            data: IconThemeData(color: tone),
            child: SizedBox(width: 22, child: Center(child: icon)),
          ),
          const SizedBox(width: AppSpacing.compact),
          Expanded(
            child: Text(
              label,
              style: TextStyle(fontSize: 14, color: c.text),
            ),
          ),
          CountUp(
            value: value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: c.text,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

/// One console-style line: time, colored dot, message.
class _LogLine extends StatelessWidget {
  final LogEntry entry;

  const _LogLine({required this.entry});

  Color _tone(SeeleColors c) {
    final l = entry.level.toLowerCase();
    if (l.contains('err') || l.contains('fail')) return c.danger;
    if (l.contains('warn')) return c.spark;
    if (l.contains('succ') || l.contains('done') || l.contains('complete')) {
      return c.success;
    }
    return c.accent;
  }

  String _time() {
    String two(int n) => n.toString().padLeft(2, '0');
    final t = entry.time;
    return '${two(t.hour)}:${two(t.minute)}:${two(t.second)}';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.seele;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(shape: BoxShape.circle, color: _tone(c)),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            _time(),
            style: seeleMono.copyWith(fontSize: 11.5, color: c.muted),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              entry.message,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12.5, height: 1.35, color: c.text),
            ),
          ),
        ],
      ),
    );
  }
}
