import 'package:esports_result_maker/data/team_list.dart';
import 'package:esports_result_maker/viewmodels/tournament_viewmodel.dart';
import 'package:esports_result_maker/views/home_screen.dart';
import 'package:esports_result_maker/views/tournament/match_entry_screen.dart';
import 'package:esports_result_maker/views/tournament/result_table_screen.dart';
import 'package:esports_result_maker/views/tournament/team_management_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'support.dart';

void main() {
  setUpAll(loadAppFonts);

  void phone(WidgetTester tester, {double textScale = 1}) {
    tester.view.physicalSize = const Size(360, 660);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
  }

  test('reads the slot lists people paste', () {
    expect(parseTeamNames('*FRIDAY SCRIMS*\nIDP 8:45\n\n1. Night Owls\n2) Team 7\nSlot 3 - 4 Kings\n*04) Echo*\n05 -'),
        ['Night Owls', 'Team 7', '4 Kings', 'Echo']);
    expect(parseTeamNames('Night Owls\r\n100 Hearts\n  Echo  '), ['Night Owls', '100 Hearts', 'Echo']);
    expect(parseTeamNames('Slot 1: Echo\nSlot 2: Redline'), ['Echo', 'Redline']);
    expect(parseTeamNames(' \n '), isEmpty);
  });

  test('a new day keeps teams and rules but no results', () async {
    final first = sampleTournament(name: 'Friday Cup', groups: ['A', 'B', 'C'], played: 6);
    final vm = await startApp([first]);
    await vm.runAgain(first);
    final next = vm.activeTournament!;
    expect(next.name, 'Friday Cup Day 2');
    expect(next.teams.map((t) => (t.name, t.group)), first.teams.map((t) => (t.name, t.group)));
    expect((next.playedCount, next.matches.length, next.qualifyCount), (0, 6, 3));
    expect(next.matches.first.playingGroups, ['A', 'B']);
    next.teams.first.name = 'Changed';
    expect(first.teams.first.name, 'Night Owls');
    expect(first.playedCount, 6);
    await vm.runAgain(next);
    expect(vm.activeTournament!.name, 'Friday Cup Day 3');
    expect(vm.tournaments, hasLength(3));
  });

  testWidgets('paste a team list', (tester) async {
    phone(tester);
    final t = sampleTournament(teams: 3, played: 0);
    final vm = await startApp([t]);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async => call.method == 'Clipboard.getData'
          ? {'text': '1. Alpha\n2. Beta\n3. Gamma\n4. Delta'}
          : null,
    );
    await tester.pumpWidget(wrapApp(vm, const TeamManagementScreen()));
    await tester.tap(find.text('Paste list'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Paste from clipboard'));
    await tester.pumpAndSettle();
    expect(find.text('Alpha, Beta, Gamma and 1 more. Adds 1 team.'), findsOneWidget);
    await tester.tap(find.text('Use 4 names'));
    await tester.pumpAndSettle();
    expect(t.teams.map((t) => t.name), ['Alpha', 'Beta', 'Gamma', 'Delta']);
    expect(t.teams.first.id, 't1-0');
    expect(t.numberOfTeams, 4);
  });

  testWidgets('tap the finishing order, save, and land on that match', (tester) async {
    phone(tester);
    final t = sampleTournament(teams: 4, played: 0);
    final vm = await startApp([t]);
    await tester.pumpWidget(wrapApp(vm, const MatchEntryScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tap finishing order'));
    await tester.pumpAndSettle();
    Finder tile(String name) => find.descendant(of: find.byType(GridView), matching: find.text(name));
    for (final name in ['Delta Nine', 'Night Owls', 'Team Vortex', 'Night Owls']) {
      await tester.tap(tile(name));
      await tester.pump();
    }
    expect(find.textContaining('Tap the team in position 3'), findsOneWidget);
    await tester.tap(tile('Crimson Hawks'));
    await tester.pump();
    await tester.tap(find.text('Use this order'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save and see table'));
    await tester.pumpAndSettle();

    final places = {for (final r in t.matchAt(1)!.results) r.teamId: r.placement};
    expect(places, {'t1-3': 1, 't1-1': 2, 't1-2': 3, 't1-0': 0});
    expect(find.byType(MatchEntryScreen), findsNothing);
    expect(tester.widget<ResultTableScreen>(find.byType(ResultTableScreen)).initialMatch, 1);
  });

  testWidgets('start a new day and rename from home', (tester) async {
    phone(tester);
    final vm = await startApp([sampleTournament(name: 'Friday Cup', played: 6)]);
    await tester.pumpWidget(wrapApp(vm, const HomeScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New day'));
    await tester.pumpAndSettle();
    expect(find.byType(TeamManagementScreen), findsOneWidget);
    expect(vm.activeTournament!.name, 'Friday Cup Day 2');
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.byType(PopupMenuButton<VoidCallback>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rename'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Saturday Cup');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Saturday Cup'), findsOneWidget);
  });

  testWidgets('the new sheets fit a small phone with large text', (tester) async {
    phone(tester, textScale: 1.3);
    final vm = await startApp([sampleTournament(teams: 25, played: 0)]);
    await tester.pumpWidget(wrapApp(vm, const MatchEntryScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tap finishing order'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(wrapApp(vm, const TeamManagementScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Paste list'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
