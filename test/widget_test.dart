import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:discord_quest_seele/core/session/account_session.dart';
import 'package:discord_quest_seele/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:discord_quest_seele/features/dashboard/presentation/widgets/dashboard_bottom_nav.dart';
import 'package:discord_quest_seele/features/quests/presentation/pages/quests_page.dart';
import 'package:discord_quest_seele/features/quests/presentation/widgets/quest_detail_modal.dart';
import 'package:discord_quest_seele/core/theme/app_theme.dart';

void main() {
  // The mascot loops forever, so these tests pump instead of settling.
  Future<void> pumpDashboard(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final session = AccountSession();
    addTearDown(session.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: DashboardPage(accountSession: session),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('Dashboard renders on desktop', (tester) async {
    await pumpDashboard(tester, const Size(1280, 800));

    expect(find.text('Welcome back, Guest!'), findsOneWidget);
    expect(find.text('Available quests'), findsOneWidget);
    expect(find.text('Start automation'), findsOneWidget);
  });

  testWidgets('Dashboard fits a 360px phone', (tester) async {
    await pumpDashboard(tester, const Size(360, 780));

    expect(find.byType(DashboardBottomNav), findsOneWidget);
    expect(find.text('Orbs'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Quests page searches and opens quest detail', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.lightTheme, home: const QuestsPage()),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Mock Data'), findsOneWidget);
    expect(find.text('All'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Devstream');
    await tester.pumpAndSettle();

    expect(find.text('Watch Devstream Episode #4'), findsOneWidget);
    expect(find.text('Conquer the Cyber Labyrinth'), findsNothing);

    await tester.tap(find.text('Watch Devstream Episode #4'));
    await tester.pumpAndSettle();

    expect(find.byType(QuestDetailModal), findsOneWidget);
    expect(find.text('Requirements'), findsOneWidget);
    expect(find.text('+150 Orbs'), findsOneWidget);
  });

  testWidgets('Sidebar opens the Quests page', (tester) async {
    await pumpDashboard(tester, const Size(1280, 800));

    await tester.tap(find.text('Quests'));
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(QuestsPage), findsOneWidget);
  });
}
