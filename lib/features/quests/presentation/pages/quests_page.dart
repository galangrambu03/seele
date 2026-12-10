import 'package:material_ui/material_ui.dart';

import '../../../../core/dimensions/dimensions.dart';
import '../../../../core/session/account_session.dart';
import '../../../../core/widgets/seele_ui.dart';
import '../../../dashboard/presentation/widgets/dashboard_bottom_nav.dart';
import '../../../dashboard/presentation/widgets/dashboard_sidebar.dart';
import '../../../dashboard/presentation/widgets/quest_card.dart';
import '../../data/repositories/mock_quest_repository.dart';
import '../../domain/entities/quest_entity.dart';
import '../../domain/engines/quest_engine.dart';
import '../../domain/repositories/quest_repository.dart';
import '../widgets/mock_data_banner.dart';
import '../widgets/quest_detail_modal.dart';
import '../widgets/quest_filter_bar.dart';
import '../widgets/quest_stats_overview.dart';

class QuestsPage extends StatefulWidget {
  final QuestRepository? repository;
  final QuestEngine? engine;
  final AccountSession? accountSession; // Tambahan untuk Sidebar
  final ValueChanged<int>? onNavigate;
  final bool embedded;

  const QuestsPage({
    super.key,
    this.repository,
    this.engine,
    this.accountSession,
    this.onNavigate,
    this.embedded = false,
  });

  @override
  State<QuestsPage> createState() => _QuestsPageState();
}

class _QuestsPageState extends State<QuestsPage> {
  late final QuestRepository _repository;
  final TextEditingController _searchController = TextEditingController();

  String _searchQuery = '';
  QuestCategory? _selectedCategory;
  QuestStatus? _selectedStatus;
  QuestSortOption _selectedSort = QuestSortOption.category;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? MockQuestRepository();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Quest> get _processedQuests {
    final all = _repository.getAllQuests();

    // 1. Filter by Search Query
    final filtered = all.where((q) {
      if (_searchQuery.isNotEmpty) {
        final titleMatches = q.title.toLowerCase().contains(
          _searchQuery.toLowerCase(),
        );
        final descMatches = q.description.toLowerCase().contains(
          _searchQuery.toLowerCase(),
        );
        if (!titleMatches && !descMatches) return false;
      }

      // 2. Filter by Category
      if (_selectedCategory != null && q.category != _selectedCategory) {
        return false;
      }

      // 3. Filter by Status
      if (_selectedStatus != null && q.status != _selectedStatus) {
        return false;
      }

      return true;
    }).toList();

    // 4. Sorting
    switch (_selectedSort) {
      case QuestSortOption.category:
        filtered.sort((a, b) => a.category.index.compareTo(b.category.index));
        break;
      case QuestSortOption.status:
        filtered.sort((a, b) => a.status.index.compareTo(b.status.index));
        break;
      case QuestSortOption.rewardHighToLow:
        filtered.sort((a, b) => b.rewardOrbs.compareTo(a.rewardOrbs));
        break;
      case QuestSortOption.nameAscending:
        filtered.sort((a, b) => a.title.compareTo(b.title));
        break;
    }

    return filtered;
  }

  void _reset() {
    _searchController.clear();
    setState(() {
      _searchQuery = '';
      _selectedCategory = null;
      _selectedStatus = null;
      _selectedSort = QuestSortOption.category;
    });
  }

  void _open(Quest quest) {
    final engine = widget.engine;
    QuestDetailModal.show(
      context,
      quest,
      engine: engine,
      runStatus: engine?.getRun(quest.id)?.status,
      onStartOrResume: engine == null
          ? null
          : () {
              final status = engine.getRun(quest.id)?.status;
              if (status == QuestRunStatus.paused) {
                engine.resume(quest.id);
              } else {
                engine.start(quest.id);
              }
            },
      onPause: engine == null ? null : () => engine.pause(quest.id),
      onStop: engine == null ? null : () => engine.stop(quest.id),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: _repository,
      builder: (context, child) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final isDesktop = constraints.maxWidth >= 960;
            final processed = _processedQuests;
            final isFiltered =
                _selectedCategory != null ||
                _selectedStatus != null ||
                _searchQuery.isNotEmpty;

            // The floating tab bar covers the bottom edge on phones; leave
            // room so the last quest can scroll fully clear of it.
            final barInset = BottomBarInset.of(context);
            final body = SafeArea(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  isDesktop ? AppSpacing.xl : AppSpacing.md,
                  AppSpacing.lg,
                  isDesktop ? AppSpacing.xl : AppSpacing.md,
                  barInset > 0 ? barInset + AppSpacing.md : AppSpacing.lg,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1040),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const PageHeader(title: 'Quests'),
                        const SizedBox(height: AppSpacing.md),
                        if (_repository.isMockDataSource) ...[
                          MockDataBanner(label: _repository.dataSourceLabel),
                          const SizedBox(height: AppSpacing.compact),
                        ],
                        QuestStatsOverview(
                          totalCount: _repository.getTotalQuestsCount(),
                          availableCount: _repository.getAvailableQuestsCount(),
                          inProgressCount: _repository
                              .getInProgressQuestsCount(),
                          completedCount: _repository.getCompletedQuestsCount(),
                          selectedStatus: _selectedStatus,
                          onStatusSelected: (status) =>
                              setState(() => _selectedStatus = status),
                        ),
                        const SizedBox(height: AppSpacing.compact),
                        QuestFilterBar(
                          searchController: _searchController,
                          onSearchChanged: (val) =>
                              setState(() => _searchQuery = val),
                          onClearSearch: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                          selectedCategory: _selectedCategory,
                          onCategorySelected: (cat) =>
                              setState(() => _selectedCategory = cat),
                          selectedSort: _selectedSort,
                          onSortChanged: (sort) =>
                              setState(() => _selectedSort = sort),
                        ),
                        if (isFiltered)
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Showing ${processed.length} of ${_repository.getTotalQuestsCount()}',
                                  style: text.bodySmall,
                                ),
                              ),
                              TextButton(
                                onPressed: _reset,
                                child: const Text('Reset filters'),
                              ),
                            ],
                          )
                        else
                          const SizedBox(height: AppSpacing.compact),
                        if (processed.isEmpty)
                          SeelePanel(
                            padding: const EdgeInsets.all(AppSpacing.xl),
                            child: Text(
                              isFiltered
                                  ? 'No quests match. Try resetting the filters.'
                                  : 'No quests yet. Sync from the dashboard.',
                              textAlign: TextAlign.center,
                              style: text.bodyMedium,
                            ),
                          )
                        else
                          QuestList(quests: processed, onOpen: _open),
                      ],
                    ),
                  ),
                ),
              ),
            );

            if (widget.embedded) return body;

            return Scaffold(
              bottomNavigationBar: isDesktop
                  ? null
                  : DashboardBottomNav(
                      currentIndex: 1, // Quests is tab 1
                      onTap: (idx) => widget.onNavigate?.call(idx),
                    ),
              body: SeeleBackdrop(
                child: Row(
                  children: [
                    if (isDesktop)
                      DashboardSidebar(
                        accountSession:
                            widget.accountSession ?? AccountSession(),
                        selectedIndex: 1, // Quests is tab 1
                        onDestinationSelected: (idx) =>
                            widget.onNavigate?.call(idx),
                      ),
                    Expanded(child: body),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
