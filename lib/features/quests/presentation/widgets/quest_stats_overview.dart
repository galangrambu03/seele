import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/seele_ui.dart';
import '../../domain/entities/quest_entity.dart';

/// Counts and status filter in one control.
class QuestStatsOverview extends StatelessWidget {
  final int totalCount;
  final int availableCount;
  final int inProgressCount;
  final int completedCount;
  final QuestStatus? selectedStatus;
  final ValueChanged<QuestStatus?> onStatusSelected;

  const QuestStatsOverview({
    super.key,
    required this.totalCount,
    required this.availableCount,
    required this.inProgressCount,
    required this.completedCount,
    required this.selectedStatus,
    required this.onStatusSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SlidingTabs(
      labels: [
        'All',
        for (final status in QuestStatus.values) status.displayName,
      ],
      counts: [totalCount, availableCount, inProgressCount, completedCount],
      selected: selectedStatus == null ? 0 : selectedStatus!.index + 1,
      onSelected: (i) =>
          onStatusSelected(i == 0 ? null : QuestStatus.values[i - 1]),
    );
  }
}
