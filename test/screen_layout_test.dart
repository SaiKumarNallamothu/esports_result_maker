import 'package:esports_result_maker/views/home_screen.dart';
import 'package:esports_result_maker/views/scoring_presets_screen.dart';
import 'package:esports_result_maker/views/tournament/create_tournament_screen.dart';
import 'package:esports_result_maker/views/tournament/match_entry_screen.dart';
import 'package:esports_result_maker/views/tournament/result_table_screen.dart';
import 'package:esports_result_maker/views/tournament/team_management_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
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

  final screens = <String, Widget Function()>{
    'home': () => const HomeScreen(),
    'create': () => const CreateTournamentScreen(),
    'teams': () => const TeamManagementScreen(),
    'entry': () => const MatchEntryScreen(),
    'results': () => const ResultTableScreen(),
    'scoring': () => const ScoringPresetsScreen(),
  };
  for (final screen in screens.entries) {
    for (final scale in [1.0, 1.3]) {
      testWidgets('${screen.key} fits a small phone at text size $scale', (tester) async {
        phone(tester, textScale: scale);
        for (final t in [
          sampleTournament(name: 'Community Masters Invitational Season Four'),
          sampleTournament(groups: ['Group Alpha', 'Group Beta'], played: 0),
        ]) {
          final vm = await startApp([t]);
          await tester.pumpWidget(wrapApp(vm, KeyedSubtree(key: ValueKey(t), child: screen.value())));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      });
    }
  }

  for (final scale in [1.0, 1.3]) {
    testWidgets('match entry keeps each word of a team name whole at text size $scale', (tester) async {
      phone(tester, textScale: scale);
      final t = sampleTournament();
      final vm = await startApp([t]);
      await tester.pumpWidget(wrapApp(vm, const MatchEntryScreen()));
      await tester.pumpAndSettle();

      var checked = 0;
      for (final team in t.teams) {
        final name = find.text(team.name);
        if (name.evaluate().isEmpty) continue; // further down the list
        final paragraph = tester.renderObject<RenderParagraph>(name);
        for (final word in RegExp(r'\S+').allMatches(team.name)) {
          final lines = paragraph
              .getBoxesForSelection(TextSelection(baseOffset: word.start, extentOffset: word.end))
              .map((box) => box.top)
              .toSet();
          expect(lines.length, lessThan(2), reason: '"${word[0]}" in "${team.name}" is split');
        }
        checked++;
      }
      expect(checked, greaterThan(2));
    });
  }
}
