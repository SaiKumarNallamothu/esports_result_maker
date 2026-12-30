import 'dart:math';

import 'package:esports_result_maker/data/models.dart';

/// Invented teams, so no real organisation appears in the store listing.
const _teams = [
  'Night Owls', 'Crimson Hawks', 'Team Vortex', 'Iron Lotus', 'Rogue Tigers', 'Zero Hour',
  'Silent Storm', 'Sky Raiders', 'Delta Nine', 'Saffron Six', 'Redline', 'Blue Hour',
  'Bravo Unit', 'Kite Squad', 'Monsoon', 'Last Lap', 'Paper Planes', 'Old Town',
  'Granite', 'Echo Five', 'Coastline', 'Storm Riders', 'Neon Wolves', 'Phantom Aces',
  'Solar Flare', 'Black Mamba', 'Apex Union', 'Wild Cards', 'Night Shift', 'Venom Squad',
  'Rapid Fire', 'Cobalt Kings',
];

/// A tournament with believable results: stronger teams place higher more
/// often, and a lobby never has more finishes than players.
Tournament demoTournament({
  required String id,
  required String name,
  required String game,
  required PointSystem scoring,
  required DateTime created,
  int teams = 16,
  int matches = 6,
  int played = 4,
  List<String>? groups,
  int? qualify,
  int seed = 7,
  int nameOffset = 0,
}) {
  final random = Random(seed);
  final list = [
    for (var i = 0; i < teams; i++)
      Team(
        id: '$id-$i',
        name: _teams[(i + nameOffset) % _teams.length],
        group: groups?[i % groups.length],
      ),
  ];
  final pairs = <List<String>>[
    if (groups != null)
      for (var a = 0; a < groups.length; a++)
        for (var b = a + 1; b < groups.length; b++) [groups[a], groups[b]],
  ];

  List<MatchResult> results(List<Team> lobby) {
    final form = {
      for (final t in lobby) t: list.indexOf(t) * 0.4 + random.nextDouble() * 9,
    };
    final order = [...lobby]..sort((a, b) => form[a]!.compareTo(form[b]!));
    return [
      for (final (place, team) in order.indexed)
        MatchResult(
          teamId: team.id,
          placement: place + 1,
          finishes: max(0, (9 - place * 0.75 + random.nextInt(6) - 2).round()),
        ),
    ];
  }

  return Tournament(
    id: id,
    name: name,
    numberOfMatches: matches,
    numberOfTeams: teams,
    teams: list,
    pointSystem: scoring,
    createdAt: created,
    gameCategory: game,
    format: groups == null ? 'classic' : 'group_fixtures',
    numberOfGroups: groups?.length,
    groupNames: groups,
    qualifyCount: qualify,
    matches: [
      for (var m = 1; m <= matches; m++)
        () {
          final playing = pairs.isEmpty ? null : pairs[(m - 1) % pairs.length];
          final lobby = playing == null
              ? list
              : list.where((t) => playing.contains(t.group)).toList();
          return Match(
            matchNumber: m,
            playingGroups: playing,
            results: m > played ? [] : results(lobby),
          );
        }(),
    ],
  );
}

/// What the home screen shows, newest first.
List<Tournament> demoTournaments() => [
      demoTournament(
        id: 'scrims',
        name: 'Friday Night Scrims',
        game: 'bgmi',
        scoring: PointSystem.bgisNew,
        created: DateTime(2026, 12, 28),
      ),
      demoTournament(
        id: 'showdown',
        name: 'Weekend Showdown S2',
        game: 'freefire',
        scoring: PointSystem.freeFireDefault,
        created: DateTime(2026, 12, 21),
        teams: 12,
        matches: 5,
        played: 5,
        seed: 21,
        nameOffset: 5,
      ),
      demoTournament(
        id: 'qualifier',
        name: 'City Open Qualifier',
        game: 'pubg',
        scoring: PointSystem.pubgDefault,
        created: DateTime(2026, 12, 14),
        teams: 32,
        matches: 6,
        played: 4,
        groups: const ['Group A', 'Group B', 'Group C', 'Group D'],
        qualify: 4,
        seed: 3,
      ),
      // Below the fold on a phone. These fill the two-column tablet home.
      demoTournament(
        id: 'rookie',
        name: 'Rookie Cup Day 3',
        game: 'bgmi',
        scoring: PointSystem.bgmiDefault,
        created: DateTime(2026, 12, 9),
        teams: 20,
        matches: 6,
        played: 6,
        seed: 11,
        nameOffset: 9,
      ),
      demoTournament(
        id: 'clash',
        name: 'Squad Clash Finals',
        game: 'pubg',
        scoring: PointSystem.pubgDefault,
        created: DateTime(2026, 12, 5),
        matches: 5,
        played: 3,
        seed: 15,
        nameOffset: 14,
      ),
      demoTournament(
        id: 'customs',
        name: 'Midweek Customs',
        game: 'custom',
        scoring: PointSystem.bgmiDefault,
        created: DateTime(2026, 12, 2),
        teams: 12,
        matches: 4,
        played: 1,
        seed: 5,
        nameOffset: 20,
      ),
    ];
