import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/audio/seele_sound.dart';
import '../../../../core/dimensions/dimensions.dart';
import '../../../../core/session/account_session.dart';
import '../../../../core/theme/seele_colors.dart';
import '../../../../core/widgets/seele_companion.dart';
import '../../../../core/widgets/seele_extras.dart';
import '../../../../core/widgets/seele_ui.dart';
import '../../../account/presentation/pages/account_page.dart';
import '../../../onboarding/onboarding_page.dart';
import '../../../onboarding/onboarding_store.dart';
import '../../../quests/data/repositories/parsed_quest_repository.dart';
import '../../../quests/domain/engines/quest_engine.dart';
import '../../../quests/presentation/pages/quests_page.dart';
import '../widgets/dashboard_home.dart';
import '../widgets/dashboard_sidebar.dart';
import '../widgets/desktop_workspace.dart';
import '../widgets/quest_section.dart';

class DashboardPage extends StatefulWidget {
  final int initialNavIndex;
  final AccountSession accountSession;

  const DashboardPage({
    super.key,
    this.initialNavIndex = 0,
    required this.accountSession,
  });

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  ParsedQuestRepository? _questRepository;
  QuestEngine? _questEngine;
  late int _currentNavIndex;

  /// -1 or 1: which way the last tab change moved, for the page transition.
  int _direction = 1;

  String? _loadError;

  /// Hidden until storage answers, so the card never flashes in and out.
  bool _guideDismissed = true;

  // Log terbaru untuk timeline aktivitas
  final List<LogEntry> _logs = [];
  bool _automationDialogVisible = false;

  @override
  void initState() {
    super.initState();
    _currentNavIndex = widget.initialNavIndex;
    OnboardingStore.guideDismissed().then((dismissed) {
      if (mounted) setState(() => _guideDismissed = dismissed);
    });
    _initQuests();
  }

  /// Builds the repository and engine right away. There is nothing to wait
  /// for here (the splash already covers startup), so the dashboard appears
  /// complete instead of showing a second loading screen and a "ready" dialog.
  void _initQuests() {
    ParsedQuestRepository? repository;
    try {
      // Langsung buat repo live tanpa data palsu (fixture)
      repository = ParsedQuestRepository(
        accountSession: widget.accountSession,
      );

      _questRepository = repository;
      _questEngine = QuestEngine(repository: repository)
        ..onLog = ((message, level) {
          debugPrint('[QuestEngine][$level] $message');
          if (!mounted) return;
          setState(() {
            _logs.add(LogEntry(level.toString(), message, DateTime.now()));
            if (_logs.length > 6) {
              _logs.removeAt(0);
            }
          });
        })
        ..onAutomationFinished = (reason) {
          _showAutomationFinished(reason);
        };
    } catch (e, stackTrace) {
      debugPrintStack(stackTrace: stackTrace);
      repository?.dispose();
      _questRepository = null;
      _questEngine = null;
      _loadError = e.toString();
    }
  }

  @override
  void dispose() {
    _questEngine?.dispose();
    _questRepository?.dispose();
    super.dispose();
  }

  // Logika pemilihan gambar Seele berdasarkan status
  SeeleMood _seeleMood(QuestEngine engine) {
    if (!engine.isRunning) return SeeleMood.idle;

    // Cek apakah ada quest yang baru saja selesai (done)
    if (engine.runs.any((r) => r.completed)) return SeeleMood.done;

    return SeeleMood.work;
  }

  String _bubble(QuestEngine engine, int questCount, SeeleMood mood) {
    if (mood == SeeleMood.done) return 'All done. Nice work!';
    if (engine.isRunning) return 'On it! I\'ll keep going while you relax.';
    if (!widget.accountSession.isConnected) {
      return 'Connect your Discord account and I\'ll get started.';
    }
    if (questCount == 0) return 'Sync first, then I\'ll get to work.';
    return 'Ready when you are.';
  }

  void _notify(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _sync() async {
    final repo = _questRepository;
    if (repo == null) return;
    _notify('Menarik data quest dari Discord...');
    try {
      await repo.fetchAndSyncOnly();
      if (mounted) _notify('Quest berhasil disinkronisasi.');
    } catch (e) {
      if (mounted) _notify('Gagal sync: $e');
    }
  }

  void _start() {
    final engine = _questEngine;
    if (engine == null) return;
    if (engine.isRunning) {
      _notify('Automation sedang berjalan.');
      return;
    }
    engine.startAutomation();
    _notify('Automation dimulai. Cek aktivitas.');
  }

  void _stop() {
    _questEngine?.stop();
    _notify('Automation dihentikan.');
  }

  Future<void> _showAutomationFinished(
    QuestAutomationEndReason reason,
  ) async {
    if (!mounted || _automationDialogVisible) return;
    _automationDialogVisible = true;

    final (title, message) = switch (reason) {
      QuestAutomationEndReason.noQuests => (
          'No quests left',
          'There are no quests left on your account right now.',
        ),
      QuestAutomationEndReason.activityOnly => (
          'Activity quests only',
          'Only Activity quests remain. These quests cannot be run by Seele.',
        ),
      QuestAutomationEndReason.allCompleted => (
          'All quests completed!',
          'You have completed every available quest. Nice work!',
        ),
    };

    try {
      final c = context.seele;
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: c.surface,
          surfaceTintColor: Colors.transparent,
          shape: squircle(24),
          title: Text(title),
          content: Text(message),
          actions: [
            SeeleButton(
              label: 'Got it',
              icon: Icons.check_rounded,
              onPressed: () => Navigator.of(dialogContext).pop(),
            ),
          ],
        ),
      );
    } finally {
      _automationDialogVisible = false;
    }
  }

  void _goTo(int index) {
    // Account (3+) sits to the right of Quests (1), which is right of home.
    int slot(int i) => i >= 3 ? 2 : i;
    if (slot(index) != slot(_currentNavIndex)) {
      SeeleSound.play(SeeleSfx.tab);
    }
    setState(() {
      _direction = slot(index) >= slot(_currentNavIndex) ? 1 : -1;
      _currentNavIndex = index;
    });
  }

  void _dismissGuide() {
    OnboardingStore.setGuideDismissed();
    setState(() => _guideDismissed = true);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.accountSession,
      builder: (context, child) {
        if (!widget.accountSession.isConnected) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              // stop() menulis log lalu memicu rebuild; tanpa cek ini
              // halaman rebuild terus selama akun belum terhubung.
              if (_questEngine?.isRunning ?? false) _questEngine?.stop();
              _questRepository?.clearQuests();
            }
          });
        }
        return LayoutBuilder(
          builder: (context, constraints) {
            final isDesktop = constraints.maxWidth >= 960;
            final questRepository = _questRepository;
            final questEngine = _questEngine;

            if (_loadError != null ||
                questRepository == null ||
                questEngine == null) {
              return Scaffold(
                body: Center(
                  child: Text(
                    'Gagal memuat quest: ${_loadError ?? "Repository tidak tersedia"}',
                  ),
                ),
              );
            }

            final Widget page;
            final int pageId;
            if (_currentNavIndex == 1) {
              pageId = 1;
              page = QuestsPage(
                repository: questRepository,
                engine: questEngine,
                embedded: true,
                onNavigate: _goTo,
              );
            } else if (_currentNavIndex >= 3) {
              // Index 3/4 (mobile) dan 5 (desktop) membuka Account.
              pageId = 2;
              page = AccountPage(
                accountSession: widget.accountSession,
                onReplayIntro: () => showOnboarding(context),
              );
            } else {
              pageId = 0;
              page = _buildHome(
                context,
                questRepository,
                questEngine,
                isDesktop,
              );
            }

            final direction = _direction;

            // Which of the three tabs is active (3, 4 and 5 are Account).
            final tab = _currentNavIndex >= 3
                ? 2
                : (_currentNavIndex == 1 ? 1 : 0);

            // Liquid glass tab bar floats over the content on phones.
            final tabBar = isDesktop
                ? null
                : GlassTabBar.bottom(
                    selectedIndex: tab,
                    onTabSelected: (i) => _goTo(const [0, 1, 3][i]),
                    tabs: const [
                      GlassTab(
                        icon: Icon(Icons.grid_view_rounded),
                        label: 'Dashboard',
                      ),
                      GlassTab(icon: Icon(Icons.flag_rounded), label: 'Quests'),
                      GlassTab(
                        icon: Icon(Icons.account_circle_rounded),
                        label: 'Account',
                      ),
                    ],
                  );

            // The body runs behind the floating bar, so every page needs to
            // know how much of its bottom edge the bar covers.
            final barInset = tabBar?.preferredSize.height ?? 0.0;

            // GlassScaffold owns the glass layout, but it does not register
            // with material_ui's ScaffoldMessenger. Keep a transparent
            // Scaffold host so existing SnackBars have a presenter.
            final scaffold = Scaffold(
              backgroundColor: Colors.transparent,
              body: GlassScaffold(
                // The glass refracts this, so it carries the page color.
                background: const SeeleBackdrop(child: SizedBox.expand()),
                bottomBar: tabBar,
                body: Row(
                  children: [
                    if (isDesktop)
                      DashboardSidebar(
                        accountSession: widget.accountSession,
                        selectedIndex: _currentNavIndex,
                        onDestinationSelected: _goTo,
                      ),
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: motionOf(
                          context,
                          const Duration(milliseconds: 450),
                        ),
                        switchInCurve: seeleEase,
                        switchOutCurve: Curves.easeIn,
                        // Only the incoming page is kept, so no duplicates.
                        layoutBuilder: (current, previous) =>
                            current ?? const SizedBox.shrink(),
                        // New page slides in from the side it lives on.
                        transitionBuilder: (child, animation) => FadeTransition(
                          opacity: animation,
                          child: SlideTransition(
                            position: Tween(
                              begin: Offset(0.06 * direction, 0),
                              end: Offset.zero,
                            ).animate(animation),
                            child: child,
                          ),
                        ),
                        child: KeyedSubtree(
                          key: ValueKey(pageId),
                          child: BottomBarInset(inset: barInset, child: page),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );

            if (!isDesktop) return scaffold;

            // Ctrl (or Cmd on a Mac) + 1, 2, 3 jumps between the sections.
            CallbackShortcuts shortcuts(Widget child) => CallbackShortcuts(
              bindings: {
                for (final control in [true, false])
                  ...{
                    SingleActivator(
                      LogicalKeyboardKey.digit1,
                      control: control,
                      meta: !control,
                    ): () => _goTo(0),
                    SingleActivator(
                      LogicalKeyboardKey.digit2,
                      control: control,
                      meta: !control,
                    ): () => _goTo(1),
                    SingleActivator(
                      LogicalKeyboardKey.digit3,
                      control: control,
                      meta: !control,
                    ): () => _goTo(5),
                  },
              },
              child: Focus(autofocus: true, child: child),
            );
            return shortcuts(scaffold);
          },
        );
      },
    );
  }

  Widget _buildHome(
    BuildContext context,
    ParsedQuestRepository repository,
    QuestEngine engine,
    bool isDesktop,
  ) {
    final username =
        widget.accountSession.accountInfo?.effectiveDisplayName ?? 'Guest';

    return ListenableBuilder(
      listenable: Listenable.merge([repository, engine]),
      builder: (context, _) {
        final quests = repository.getAllQuests();
        final running = engine.isRunning;
        final mood = _seeleMood(engine);

        final hero = DashboardHero(
          username: username,
          running: running,
          mood: mood,
          bubble: _bubble(engine, quests.length, mood),
          wide: isDesktop,
          onStart: _start,
          onStop: _stop,
          onSync: _sync,
        );
        final stats = DashboardStats(quests: quests);
        final guide = _guideDismissed
            ? null
            : GettingStartedCard(
                connected: widget.accountSession.isConnected,
                synced: quests.isNotEmpty,
                started: running || engine.runs.isNotEmpty,
                onConnect: () => _goTo(5),
                onSync: _sync,
                onStart: _start,
                onDismiss: _dismissGuide,
                onReplayIntro: () => showOnboarding(context),
              );
        if (isDesktop) {
          return DesktopHome(
            username: username,
            running: running,
            mood: mood,
            bubble: _bubble(engine, quests.length, mood),
            quests: quests,
            logs: _logs,
            guide: guide,
            onStart: _start,
            onStop: _stop,
            onSync: _sync,
          );
        }

        final activity = ActivityTimeline(entries: _logs, running: running);
        final questSection = QuestSection(
          repository: repository,
          onViewAll: () => _goTo(1),
        );

        return CollapsingPage(
          title: 'Dashboard',
          maxWidth: 720,
          horizontalPadding: AppSpacing.md,
          trailing: const ThemeToggleButton(),
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                hero,
                const SizedBox(height: AppSpacing.md),
                ?guide,
                if (guide != null) const SizedBox(height: AppSpacing.md),
                stats,
                const SizedBox(height: AppSpacing.md),
                activity,
                const SizedBox(height: AppSpacing.xl),
                questSection,
              ],
            ),
          ],
        );
      },
    );
  }
}
