import 'package:esports_result_maker/data/models.dart';
import 'package:esports_result_maker/viewmodels/tournament_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'support.dart';

void main() {
  const groups = ['Group Alpha', 'Group Beta', 'Group Gamma'];

  test('totals add placement, kills and adjustments', () async {
    final t = sampleTournament(adjustments: true);
    final vm = await startApp([t]);
    for (final s in vm.leaderboardFor(t)) {
      expect(s.totalPoints, s.placementPoints + s.finishes + s.adjustment);
      expect(s.matchesPlayed, 4);
    }
  });

  test('a match with only empty results is not played', () async {
    final t = sampleTournament(played: 1);
    final vm = await startApp([t]);
    vm.updateMatchResults(2, [
      for (final team in t.teams) MatchResult(teamId: team.id, placement: 0, finishes: 0),
    ]);
    expect(t.playedCount, 1);
    expect(t.nextMatch, 2);
    expect(vm.leaderboardFor(t).first.matchesPlayed, 1);
  });

  test('teams that sat out are not counted or listed in that match', () async {
    final t = sampleTournament(teams: 12, groups: groups, played: 0);
    final vm = await startApp([t]);
    // Saved the way the entry screen does it: every team, empty if sitting out.
    vm.updateMatchResults(1, [
      for (final (i, team) in t.teams.indexed)
        MatchResult(
          teamId: team.id,
          placement: team.group == 'Group Gamma' ? 0 : i + 1,
          finishes: 0,
        ),
    ]);
    final overall = vm.leaderboardFor(t);
    expect(overall, hasLength(12));
    for (final s in overall) {
      expect(s.matchesPlayed, s.team.group == 'Group Gamma' ? 0 : 1);
    }
    expect(vm.leaderboardFor(t, matchNumber: 1), hasLength(8));
  });

  test('top teams of each group qualify and carry into the next round', () async {
    final t = sampleTournament(teams: 12, groups: groups);
    final vm = await startApp([t]);
    expect(vm.qualifiedTeamIds(sampleTournament(teams: 12, groups: groups, played: 0), []), isEmpty);

    final overall = vm.leaderboardFor(t);
    final ids = vm.qualifiedTeamIds(t, overall);
    expect(ids, hasLength(9));

    final teams = [for (final s in overall) if (ids.contains(s.team.id)) s.team];
    await vm.createNextRound(
      from: t, qualified: teams, name: 'Finals', numberOfMatches: 3, format: 'group_fixtures',
    );
    final next = vm.activeTournament!;
    expect(next.name, 'Finals');
    expect(next.teams.map((e) => e.name), teams.map((e) => e.name));
    expect(next.teams.map((e) => e.group).toSet(), {'Group Alpha', 'Group Beta'});
    expect(next.matches.every((m) => m.playingGroups!.length == 2), isTrue);
    expect(vm.tournaments, hasLength(2));
  });

  test('reordering drops a team where it was released', () async {
    final t = sampleTournament(teams: 4);
    final vm = await startApp([t]);
    final first = t.teams.first.id;
    vm.reorderTeams(0, 2);
    expect(t.teams[2].id, first);
  });
}
