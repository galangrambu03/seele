import 'package:material_ui/material_ui.dart';

import '../../../../core/dimensions/dimensions.dart';
import '../../../../core/theme/seele_colors.dart';
import '../../../../core/widgets/seele_ui.dart';
import '../../domain/entities/quest_entity.dart';

enum QuestSortOption {
  category,
  status,
  rewardHighToLow,
  nameAscending;

  String get displayName {
    switch (this) {
      case QuestSortOption.category:
        return 'Category';
      case QuestSortOption.status:
        return 'Status';
      case QuestSortOption.rewardHighToLow:
        return 'Reward (High to Low)';
      case QuestSortOption.nameAscending:
        return 'Name (A-Z)';
    }
  }
}

/// Search field plus category and sort buttons on a single line.
class QuestFilterBar extends StatelessWidget {
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final QuestCategory? selectedCategory;
  final ValueChanged<QuestCategory?> onCategorySelected;
  final QuestSortOption selectedSort;
  final ValueChanged<QuestSortOption> onSortChanged;

  const QuestFilterBar({
    super.key,
    required this.searchController,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.selectedCategory,
    required this.onCategorySelected,
    required this.selectedSort,
    required this.onSortChanged,
  });

  Widget _slot(BuildContext context, IconData icon, {required bool active}) {
    final c = context.seele;
    return Container(
      width: 44,
      height: 44,
      decoration: ShapeDecoration(
        color: active ? c.accentSoft : c.sunken,
        shape: squircle(12),
      ),
      child: Icon(icon, size: 22, color: active ? c.accent : c.muted),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.seele;

    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: searchController,
            onChanged: onSearchChanged,
            decoration: InputDecoration(
              hintText: 'Search',
              prefixIcon: Icon(Icons.search_rounded, color: c.muted),
              suffixIcon: searchController.text.isNotEmpty
                  ? IconButton(
                      tooltip: 'Clear search',
                      icon: Icon(
                        Icons.cancel_rounded,
                        size: 18,
                        color: c.muted,
                      ),
                      onPressed: onClearSearch,
                    )
                  : null,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        // `PopupMenuButton` ignores null values, so index -1 means all.
        PopupMenuButton<int>(
          tooltip: 'Category: ${selectedCategory?.displayName ?? 'All'}',
          initialValue: selectedCategory?.index ?? -1,
          onSelected: (i) =>
              onCategorySelected(i < 0 ? null : QuestCategory.values[i]),
          child: _slot(
            context,
            selectedCategory?.iconData ?? Icons.filter_list_rounded,
            active: selectedCategory != null,
          ),
          itemBuilder: (context) => [
            const PopupMenuItem(value: -1, child: Text('All categories')),
            for (final category in QuestCategory.values)
              PopupMenuItem(
                value: category.index,
                child: Text(category.displayName),
              ),
          ],
        ),
        const SizedBox(width: AppSpacing.sm),
        PopupMenuButton<QuestSortOption>(
          tooltip: 'Sort: ${selectedSort.displayName}',
          initialValue: selectedSort,
          onSelected: onSortChanged,
          child: _slot(context, Icons.swap_vert_rounded, active: false),
          itemBuilder: (context) => [
            for (final option in QuestSortOption.values)
              PopupMenuItem(value: option, child: Text(option.displayName)),
          ],
        ),
      ],
    );
  }
}
