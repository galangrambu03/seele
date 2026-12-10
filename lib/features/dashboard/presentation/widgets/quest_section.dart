import 'package:material_ui/material_ui.dart';

import '../../../../core/dimensions/dimensions.dart';
import '../../../../core/widgets/seele_ui.dart';
import '../../../quests/domain/repositories/quest_repository.dart';
import '../../../quests/presentation/widgets/quest_detail_modal.dart';
import '../../domain/entities/quest_entity.dart';
import 'quest_card.dart';

class QuestSection extends StatefulWidget {
  final List<Quest>? quests;
  final QuestRepository repository;
  final VoidCallback? onViewAll;

  const QuestSection({
    super.key,
    this.quests,
    required this.repository,
    this.onViewAll,
  });

  @override
  State<QuestSection> createState() => _QuestSectionState();
}

class _QuestSectionState extends State<QuestSection> {
  QuestStatus? _status; // null = all

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: widget.repository,
      builder: (context, _) {
        final all = widget.quests ?? widget.repository.getAllQuests();
        final shown = all
            .where((q) => _status == null || q.status == _status)
            .toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: Text('Quests', style: text.titleLarge)),
                if (widget.onViewAll != null)
                  TextButton(
                    onPressed: widget.onViewAll,
                    child: const Text('See all'),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            SlidingTabs(
              labels: [
                'All',
                for (final status in QuestStatus.values) status.displayName,
              ],
              selected: _status == null ? 0 : _status!.index + 1,
              onSelected: (i) => setState(
                () => _status = i == 0 ? null : QuestStatus.values[i - 1],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            if (shown.isEmpty)
              SeelePanel(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Text(
                  all.isEmpty
                      ? 'No quests yet. Connect your account, then sync.'
                      : 'No quests with this status.',
                  textAlign: TextAlign.center,
                  style: text.bodyMedium,
                ),
              )
            else
              QuestList(
                quests: shown,
                onOpen: (quest) => QuestDetailModal.show(context, quest),
              ),
          ],
        );
      },
    );
  }
}
