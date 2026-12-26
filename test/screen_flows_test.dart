import 'package:esports_result_maker/viewmodels/tournament_viewmodel.dart';
import 'package:esports_result_maker/views/home_screen.dart';
import 'package:esports_result_maker/views/tournament/match_entry_screen.dart';
import 'package:esports_result_maker/views/tournament/result_table_screen.dart';
import 'package:esports_result_maker/views/tournament/team_management_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'support.dart';

void main() {
  setUpAll(loadAppFonts);

  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(360, 660);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  testWidgets('create a tournament from the empty home screen', (tester) async {
    phone(tester);
    final vm = await startApp([]);
    await tester.pumpWidget(wrapApp(vm, const HomeScreen()));
    await tester.tap(find.text('New tournament'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create and add teams'));
    await tester.pumpAndSettle();
    expect(find.text('Give your tournament a name'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, 'Friday Cup');
    await tester.tap(find.text('Free Fire'));
    await tester.tap(find.text('Groups'));
    await tester.pumpAndSettle();
    // One group is no group stage, so 16 teams becomes 32.
    expect(find.text('Makes 2 groups from 32 teams'), findsOneWidget);
    await tester.ensureVisible(find.text('64'));
    await tester.tap(find.text('64'));
    await tester.tap(find.text('Create and add teams'));
    await tester.pumpAndSettle();

    final t = vm.activeTournament!;
    expect((t.name, t.gameCategory, t.numberOfTeams, t.groupNames!.length, t.qualifyCount),
        ('Friday Cup', 'freefire', 64, 4, 8));
    expect(t.pointSystem.id, 'freefire_default');
    expect(find.byType(TeamManagementScreen), findsOneWidget);
  });

  testWidgets('enter a match, swap positions, and save', (tester) async {
    phone(tester);
    final t = sampleTournament(teams: 3, played: 0);
    final vm = await startApp([t]);
    await tester.pumpWidget(wrapApp(vm, const TeamManagementScreen()));
    await tester.tap(find.text('Enter match 1'));
    await tester.pumpAndSettle();

    Future<void> place(int team, String position) async {
      await tester.tap(find.byWidgetPredicate((w) =>
          w is SizedBox && w.width == 50 && w.height == 50).at(team));
      await tester.pumpAndSettle();
      await tester.tap(find.descendant(of: find.byType(GridView), matching: find.text(position)));
      await tester.pumpAndSettle();
    }

    await place(0, '1');
    await place(1, '2');
    await place(1, '1'); // swaps with the first team
    await tester.tap(find.byTooltip('Increase Finishes for Night Owls'));
    await tester.pump();
    await tester.tap(find.text('Save and see table'));
    await tester.pumpAndSettle();

    final results = {for (final r in t.matchAt(1)!.results) r.teamId: r};
    expect(results['t1-0']!.placement, 2);
    expect(results['t1-0']!.finishes, 1);
    expect(results['t1-1']!.placement, 1);
    expect(results['t1-2']!.placement, 0);

    // Straight to the table, and one step back to carry on.
    expect(find.byType(ResultTableScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Enter match 2'), findsOneWidget);
  });

  testWidgets('unsaved results are never dropped silently', (tester) async {
    phone(tester);
    final t = sampleTournament(teams: 3, played: 0);
    final vm = await startApp([t]);
    await tester.pumpWidget(wrapApp(vm, const TeamManagementScreen()));
    await tester.tap(find.text('Enter match 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Increase Finishes for Night Owls'));
    await tester.pump();

    await tester.tap(find.text('Match 2').last);
    await tester.pumpAndSettle();
    expect(find.text('Save match 1?'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(t.isPlayed(1), isTrue);
    expect(find.byType(MatchEntryScreen), findsOneWidget);

    await tester.tap(find.byTooltip('Increase Finishes for Night Owls'));
    await tester.pump();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.byType(MatchEntryScreen), findsNothing);
    expect(t.isPlayed(2), isFalse);
  });

  testWidgets('picking a template is remembered', (tester) async {
    phone(tester);
    final vm = await startApp([sampleTournament()]);
    await tester.pumpWidget(wrapApp(vm, const ResultTableScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Podium'));
    await tester.pumpAndSettle();
    expect(vm.lastTemplateId, 'podium');
  });
}
