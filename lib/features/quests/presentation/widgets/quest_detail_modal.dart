import 'package:material_ui/material_ui.dart';

import '../../../../core/dimensions/dimensions.dart';
import '../../../../core/theme/seele_colors.dart';
import '../../../../core/widgets/animated_content.dart';
import '../../../../core/widgets/seele_companion.dart';
import '../../../../core/widgets/seele_ui.dart';
import '../../../../core/widgets/success_celebration.dart';
import '../../../dashboard/presentation/widgets/discord_orb_icon.dart';
import '../../domain/entities/quest_entity.dart';
import '../../domain/engines/quest_engine.dart';

/// Quest detail as an iOS-style sheet: grabber, centered Seele, title,
/// two stat tiles, requirements as a grouped list, one clear action.
class QuestDetailModal extends StatelessWidget {
  final Quest quest;
  final QuestEngine? engine;
  final VoidCallback? onStartOrResume;
  final VoidCallback? onPause;
  final VoidCallback? onStop;
  final QuestRunStatus? runStatus;

  const QuestDetailModal({
    super.key,
    required this.quest,
    this.engine,
    this.onStartOrResume,
    this.onPause,
    this.onStop,
    this.runStatus,
  });

  static Future<void> show(
    BuildContext context,
    Quest quest, {
    VoidCallback? onStartOrResume,
    VoidCallback? onPause,
    VoidCallback? onStop,
    QuestRunStatus? runStatus,
    QuestEngine? engine,
  }) {
    final modal = QuestDetailModal(
      quest: quest,
      engine: engine,
      onStartOrResume: onStartOrResume,
      onPause: onPause,
      onStop: onStop,
      runStatus: runStatus,
    );

    if (MediaQuery.of(context).size.width >= 700) {
      return showGeneralDialog<void>(
        context: context,
        barrierDismissible: true,
        barrierLabel: 'Close',
        barrierColor: Colors.black.withValues(alpha: 0.35),
        transitionDuration: motionOf(context, AppMotion.base),
        pageBuilder: (context, _, _) => Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: modal,
          ),
        ),
        transitionBuilder: (context, animation, _, child) {
          final eased = CurvedAnimation(parent: animation, curve: seeleEase);
          return FadeTransition(
            opacity: animation,
            child: ScaleTransition(
              scale: Tween(begin: 0.96, end: 1.0).animate(eased),
              child: child,
            ),
          );
        },
      );
    }

    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.35),
      builder: (context) => modal,
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentEngine = engine;

    if (currentEngine == null) {
      return _buildContent(context, quest, runStatus);
    }

    return AnimatedBuilder(
      animation: Listenable.merge([currentEngine, currentEngine.repository]),
      builder: (context, _) {
        final liveQuest =
            currentEngine.repository.getQuestById(quest.id) ?? quest;

        return _buildContent(
          context,
          liveQuest,
          currentEngine.getRun(quest.id)?.status,
        );
      },
    );
  }

  Widget _tile(BuildContext context, Widget icon, String value, String label) {
    final c = context.seele;
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
      decoration: ShapeDecoration(color: c.sunken, shape: squircle(14)),
      child: Column(
        children: [
          icon,
          const SizedBox(height: 6),
          Text(value, style: text.titleMedium),
          const SizedBox(height: 2),
          Text(label, style: text.bodySmall),
        ],
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    Quest quest,
    QuestRunStatus? runStatus,
  ) {
    final c = context.seele;
    final text = Theme.of(context).textTheme;
    final running = runStatus == QuestRunStatus.running;
    final paused = runStatus == QuestRunStatus.paused;
    final wide = MediaQuery.sizeOf(context).width >= 700;

    return Material(
      color: c.surface,
      // A bottom sheet rounds only the top; the desktop dialog rounds all.
      shape: RoundedSuperellipseBorder(
        borderRadius: BorderRadius.vertical(
          top: const Radius.circular(28),
          bottom: Radius.circular(wide ? 28 : 0),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screen,
          AppSpacing.sm,
          AppSpacing.screen,
          AppSpacing.screen,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!wide)
              Center(
                child: Container(
                  width: 36,
                  height: 5,
                  margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: c.muted.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            Align(
              alignment: Alignment.centerRight,
              child: GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Semantics(
                  button: true,
                  label: 'Close',
                  excludeSemantics: true,
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: c.sunken,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.close_rounded, size: 17, color: c.muted),
                  ),
                ),
              ),
            ),
            Center(
              child: SeeleCompanion(
                size: 112,
                loop: running,
                mood: quest.isCompleted
                    ? SeeleMood.done
                    : (running ? SeeleMood.work : SeeleMood.idle),
              ),
            ),
            const SizedBox(height: AppSpacing.compact),
            Text(
              quest.title,
              textAlign: TextAlign.center,
              style: text.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              '${quest.category.displayName} · ${quest.status.displayName}',
              textAlign: TextAlign.center,
              style: text.bodySmall,
            ),
            const SizedBox(height: AppSpacing.compact),
            Text(
              quest.description,
              textAlign: TextAlign.center,
              style: text.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.screen),
            Row(
              children: [
                Expanded(
                  child: _tile(
                    context,
                    const DiscordOrbIcon(size: 24),
                    '+${quest.rewardOrbs}',
                    'Orbs',
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _tile(
                    context,
                    Icon(Icons.schedule_rounded, size: 24, color: c.muted),
                    quest.duration,
                    'Duration',
                  ),
                ),
              ],
            ),
            if (quest.isInProgress) ...[
              const SizedBox(height: AppSpacing.md),
              SeeleProgressBar(value: quest.progress),
              const SizedBox(height: AppSpacing.xs),
              Text(
                '${(quest.progress * 100).toInt()}% completed',
                style: text.bodySmall,
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            const SectionLabel('Requirements'),
            DecoratedBox(
              decoration: ShapeDecoration(
                color: c.sunken,
                shape: squircle(14),
              ),
              child: quest.requirements.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Text(
                        'Complete the primary objective described above.',
                        style: text.bodyMedium,
                      ),
                    )
                  : Column(
                      children: [
                        for (var i = 0; i < quest.requirements.length; i++) ...[
                          if (i > 0)
                            Divider(
                              height: 1,
                              indent: 44,
                              color: c.muted.withValues(alpha: 0.2),
                            ),
                          Entrance(
                            index: i,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.md,
                                vertical: AppSpacing.compact,
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    quest.isCompleted
                                        ? Icons.check_circle_rounded
                                        : Icons.radio_button_unchecked_rounded,
                                    size: 20,
                                    color: quest.isCompleted
                                        ? c.success
                                        : c.muted,
                                  ),
                                  const SizedBox(width: AppSpacing.compact),
                                  Expanded(
                                    child: Text(
                                      quest.requirements[i],
                                      style: text.bodyLarge,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
            ),
            const SizedBox(height: AppSpacing.lg),
            if (quest.isCompleted) ...[
              const Center(child: SuccessCelebration()),
              Text(
                'Quest completed',
                textAlign: TextAlign.center,
                style: text.titleMedium?.copyWith(color: c.success),
              ),
            ] else if ((running || paused) &&
                quest.category != QuestCategory.activity)
              Row(
                children: [
                  Expanded(
                    child: SeeleButton(
                      label: running ? 'Pause' : 'Resume',
                      icon: running
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      onPressed: () {
                        Navigator.of(context).pop();
                        if (running) {
                          onPause?.call();
                        } else {
                          onStartOrResume?.call();
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: SeeleButton(
                      label: 'Stop',
                      icon: Icons.stop_rounded,
                      kind: SeeleButtonKind.danger,
                      onPressed: () {
                        Navigator.of(context).pop();
                        onStop?.call();
                      },
                    ),
                  ),
                ],
              )
            else if (quest.category == QuestCategory.activity)
              Semantics(
                button: true,
                enabled: false,
                label: 'Cannot be run by Seele',
                child: Container(
                  constraints: const BoxConstraints(minHeight: 50),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  decoration: ShapeDecoration(
                    color: c.sunken,
                    shape: squircle(14),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.block_rounded,
                        size: 20,
                        color: c.muted,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Cannot be run by Seele',
                        style: TextStyle(
                          fontSize: 16,
                          letterSpacing: -0.2,
                          fontWeight: FontWeight.w600,
                          color: c.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              SeeleButton(
                label: 'Start quest',
                icon: Icons.play_arrow_rounded,
                onPressed: () {
                  final messenger = ScaffoldMessenger.of(context);
                  Navigator.of(context).pop();
                  if (onStartOrResume != null) {
                    onStartOrResume?.call();
                  } else {
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(
                          'Simulasi: Misi "${quest.title}" memerlukan koneksi Discord Gateway API.',
                        ),
                        duration: const Duration(seconds: 3),
                      ),
                    );
                  }
                },
              ),
          ],
        ),
      ),
    );
  }
}
