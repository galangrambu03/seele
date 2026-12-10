import 'package:material_ui/material_ui.dart';

import '../../../../core/dimensions/dimensions.dart';
import '../../../../core/theme/seele_colors.dart';
import '../../../../core/widgets/animated_content.dart';
import '../../../../core/widgets/seele_extras.dart';
import '../../../../core/widgets/seele_ui.dart';
import '../../../quests/domain/entities/quest_entity.dart';
import 'discord_orb_icon.dart';

/// One quest row: a tile in the category's color, title, status pill,
/// reward badge and a disclosure chevron.
class QuestCard extends StatelessWidget {
  final Quest quest;
  final VoidCallback? onTap;
  final VoidCallback? onAction;

  const QuestCard({super.key, required this.quest, this.onTap, this.onAction});

  @override
  Widget build(BuildContext context) {
    final c = context.seele;
    final text = Theme.of(context).textTheme;
    final done = quest.isCompleted;
    final categoryColor = categoryTone(context, quest.category.index);
    final statusColor = done
        ? c.success
        : (quest.isInProgress ? c.spark : c.accent);
    final tile = done ? c.success : categoryColor;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.compact,
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: ShapeDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color.lerp(tile, Colors.white, 0.22)!, tile],
                ),
                shape: squircle(12),
                shadows: [
                  BoxShadow(
                    color: tile.withValues(alpha: 0.32),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Icon(
                done ? Icons.check_rounded : quest.category.iconData,
                size: 24,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: AppSpacing.compact),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    quest.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          quest.category.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodySmall,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      StatusPill(
                        label: quest.status.displayName,
                        color: statusColor,
                      ),
                    ],
                  ),
                  if (!done && (quest.progress > 0 || quest.isInProgress)) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      children: [
                        Expanded(
                          child: SeeleProgressBar(
                            value: quest.progress,
                            color: statusColor,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Text(
                          '${(quest.progress * 100).toInt()}%',
                          style: text.bodySmall,
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.compact),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: ShapeDecoration(
                color: c.sunken,
                shape: const StadiumBorder(),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const DiscordOrbIcon(size: 15),
                  const SizedBox(width: 4),
                  Text(
                    '${quest.rewardOrbs}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: c.text,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: 22,
              color: c.muted.withValues(alpha: 0.6),
            ),
          ],
        ),
      ),
    );
  }
}

/// Rows in one grouped card; two cards side by side on wide screens.
class QuestList extends StatelessWidget {
  final List<Quest> quests;
  final ValueChanged<Quest> onOpen;

  const QuestList({super.key, required this.quests, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 820 || quests.length < 2) {
          return _panel(context, quests, 0);
        }
        final half = (quests.length / 2).ceil();
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _panel(context, quests.sublist(0, half), 0)),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: _panel(context, quests.sublist(half), 1)),
          ],
        );
      },
    );
  }

  Widget _panel(BuildContext context, List<Quest> items, int offset) {
    return SeelePanel(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const Divider(height: 1, indent: 72),
            Entrance(
              key: ValueKey(items[i].id),
              index: i + offset,
              child: QuestCard(
                quest: items[i],
                onTap: () => onOpen(items[i]),
                onAction: () => onOpen(items[i]),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
