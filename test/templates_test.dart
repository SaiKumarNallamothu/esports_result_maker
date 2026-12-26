import 'package:esports_result_maker/viewmodels/tournament_viewmodel.dart';
import 'package:esports_result_maker/views/templates/board_data.dart';
import 'package:esports_result_maker/views/templates/board_template.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'support.dart';

/// An overflow fails the test, so this covers every template at every size.
void main() {
  setUpAll(loadAppFonts);

  test('template ids are unique', () {
    expect(BoardTemplate.all.map((t) => t.id).toSet(), hasLength(BoardTemplate.all.length));
  });

  for (final template in BoardTemplate.all) {
    testWidgets('${template.name} fits every table', (tester) async {
      final vm = TournamentViewModel();
      const groups = ['Group Alpha', 'Group Epsilon'];
      for (final t in [
        sampleTournament(teams: 0),
        sampleTournament(teams: 1, played: 6),
        sampleTournament(teams: 2),
        sampleTournament(teams: 3, played: 0),
        sampleTournament(
          name: 'Community Masters Invitational Championship Season Four Grand Finals',
          teams: 25, matches: 50, played: 50, game: 'freefire', groups: groups, adjustments: true,
        ),
      ]) {
        final overall = vm.leaderboardFor(t);
        for (final match in [null, if (t.isPlayed(1)) 1]) {
          final data = BoardData.from(
            t,
            match == null ? overall : vm.leaderboardFor(t, matchNumber: match),
            matchNumber: match,
            qualified: vm.qualifiedTeamIds(t, overall),
          );
          await tester.pumpWidget(MaterialApp(
            home: SingleChildScrollView(
              child: Align(alignment: Alignment.topLeft, child: FittedBox(child: template.build(data))),
            ),
          ));
          expect(tester.takeException(), isNull, reason: '${t.teams.length} teams, match $match');
        }
      }
    });
  }
}
