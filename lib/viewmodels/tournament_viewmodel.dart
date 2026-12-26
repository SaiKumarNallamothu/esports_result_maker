import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../data/brand.dart';
import '../data/models.dart';
import '../data/hive_service.dart';

class TeamStats {
  final Team team;
  int matchesPlayed = 0;
  int placementPoints = 0;
  int finishes = 0;
  int bonusPoints = 0;
  int penaltyPoints = 0;
  int totalPoints = 0;
  int wwcdCount = 0;

  /// Bonus minus penalty.
  int get adjustment => bonusPoints - penaltyPoints;

  TeamStats({required this.team});
}

extension TournamentProgress on Tournament {
  Match? matchAt(int number) {
    for (final match in matches) {
      if (match.matchNumber == number) return match;
    }
    return null;
  }

  /// True once a match has at least one real result in it.
  bool isPlayed(int number) =>
      matchAt(number)?.results.any((r) =>
          r.placement > 0 || r.finishes > 0 || r.bonusPoints > 0 || r.penaltyPoints > 0) ??
      false;

  List<int> get matchNumbers => List.generate(numberOfMatches, (i) => i + 1);
  int get playedCount => matchNumbers.where(isPlayed).length;
  bool get isComplete => playedCount == numberOfMatches;

  /// First match without results, or null when every match is done.
  int? get nextMatch {
    for (final n in matchNumbers) {
      if (!isPlayed(n)) return n;
    }
    return null;
  }

  bool get hasGroups => format == 'group_fixtures';

  /// Teams on the map for [number]: everyone, or only the paired groups.
  List<Team> teamsInMatch(int number) {
    final playing = matchAt(number)?.playingGroups;
    if (!hasGroups || playing == null) return teams;
    return teams.where((t) => playing.contains(t.group)).toList();
  }
}

class TournamentViewModel extends ChangeNotifier {
  final HiveService _hiveService = HiveService();
  final _uuid = const Uuid();

  List<Tournament> _tournaments = [];
  List<PointSystem> _presets = [];
  Tournament? _activeTournament;

  List<Tournament> get tournaments => _tournaments;
  List<PointSystem> get presets => _presets;
  Tournament? get activeTournament => _activeTournament;

  void loadTournaments() {
    _tournaments = _hiveService.getAllTournaments();
    notifyListeners();
  }

  void loadPresets() {
    _presets = _hiveService.getAllPresets();
    notifyListeners();
  }

  void setActiveTournament(Tournament? tournament) {
    _activeTournament = tournament;
    notifyListeners();
  }

  String? get lastTemplateId => _hiveService.lastTemplateId;

  void rememberTemplate(String id) => _hiveService.saveLastTemplateId(id);

  Brand get brand => _hiveService.brand;

  Future<void> saveBrand(Brand brand) async {
    await _hiveService.saveBrand(brand);
    notifyListeners();
  }

  // --- CRUD Operations ---

  Future<void> createTournament({
    required String name,
    required int numberOfMatches,
    required int numberOfTeams,
    required PointSystem pointSystem,
    String format = 'classic',
    int? numberOfGroups,
    String gameCategory = 'bgmi',
    List<String>? groupNames,
    int? qualifyCount,
    int? teamsPerMatch,
  }) async {
    final List<String> groupsList = [];
    if (format == 'group_fixtures') {
      if (groupNames != null && groupNames.isNotEmpty) {
        groupsList.addAll(groupNames);
      } else if (numberOfGroups != null && numberOfGroups > 0) {
        for (int i = 0; i < numberOfGroups; i++) {
          groupsList.add(String.fromCharCode(65 + i)); // 'A', 'B', 'C', etc.
        }
      }
    }

    final List<Team> teams = List.generate(
      numberOfTeams,
      (index) {
        String? teamGroup;
        if (groupsList.isNotEmpty) {
          final groupIndex = index % groupsList.length;
          teamGroup = groupsList[groupIndex];
        }
        return Team(
          id: _uuid.v4(),
          name: 'Team ${index + 1}',
          logoPath: null,
          group: teamGroup,
        );
      },
    );

    // Generate round robin pairs of groups
    final List<List<String>> uniquePairs = [];
    if (groupsList.isNotEmpty) {
      for (int i = 0; i < groupsList.length; i++) {
        for (int j = i + 1; j < groupsList.length; j++) {
          uniquePairs.add([groupsList[i], groupsList[j]]);
        }
      }
    }

    final List<Match> matches = List.generate(
      numberOfMatches,
      (index) {
        List<String>? playingGroups;
        if (format == 'group_fixtures' && uniquePairs.isNotEmpty) {
          final pairIndex = index % uniquePairs.length;
          playingGroups = uniquePairs[pairIndex];
        }
        return Match(
          matchNumber: index + 1,
          results: [],
          playingGroups: playingGroups,
        );
      },
    );

    final newTournament = Tournament(
      id: _uuid.v4(),
      name: name,
      numberOfMatches: numberOfMatches,
      numberOfTeams: numberOfTeams,
      teams: teams,
      matches: matches,
      pointSystem: pointSystem,
      createdAt: DateTime.now(),
      format: format,
      numberOfGroups: groupsList.length,
      gameCategory: gameCategory,
      groupNames: groupsList,
      qualifyCount: qualifyCount,
      teamsPerMatch: teamsPerMatch,
    );

    await _hiveService.saveTournament(newTournament);
    _activeTournament = newTournament;
    loadTournaments();
  }

  /// Starts a new tournament from [qualified], keeping names, logos, game and
  /// scoring, and makes it the active one.
  Future<void> createNextRound({
    required Tournament from,
    required List<Team> qualified,
    required String name,
    required int numberOfMatches,
    required String format,
  }) async {
    final groups = format == 'group_fixtures' ? ['Group Alpha', 'Group Beta'] : <String>[];
    await createTournament(
      name: name,
      numberOfMatches: numberOfMatches,
      numberOfTeams: qualified.length,
      pointSystem: from.pointSystem,
      format: format,
      numberOfGroups: groups.isEmpty ? null : groups.length,
      gameCategory: from.gameCategory,
      groupNames: groups.isEmpty ? null : groups,
    );
    _activeTournament!.teams = [
      for (int i = 0; i < qualified.length; i++)
        Team(
          id: _uuid.v4(),
          name: qualified[i].name,
          logoPath: qualified[i].logoPath,
          group: groups.isEmpty ? null : groups[i % groups.length],
        ),
    ];
    await saveActiveTournament();
  }

  Future<void> saveActiveTournament() async {
    if (_activeTournament != null) {
      await _hiveService.saveTournament(_activeTournament!);
      loadTournaments();
    }
  }

  Future<void> deleteTournament(String id) async {
    await _hiveService.deleteTournament(id);
    if (_activeTournament?.id == id) {
      _activeTournament = null;
    }
    loadTournaments();
  }

  Future<void> duplicateTournament(Tournament tournament) async {
    // Deep copy teams
    final copiedTeams = tournament.teams
        .map((t) => Team(id: _uuid.v4(), name: t.name, logoPath: t.logoPath, group: t.group))
        .toList();

    // Map old team IDs to new team IDs to map match results correctly
    final Map<String, String> teamIdMapping = {};
    for (int i = 0; i < tournament.teams.length; i++) {
      teamIdMapping[tournament.teams[i].id] = copiedTeams[i].id;
    }

    // Deep copy matches
    final copiedMatches = tournament.matches.map((m) {
      final copiedResults = m.results.map((r) {
        return MatchResult(
          teamId: teamIdMapping[r.teamId] ?? _uuid.v4(),
          placement: r.placement,
          finishes: r.finishes,
          bonusPoints: r.bonusPoints,
          penaltyPoints: r.penaltyPoints,
        );
      }).toList();
      return Match(
        matchNumber: m.matchNumber,
        results: copiedResults,
        playingGroups: m.playingGroups != null ? List<String>.from(m.playingGroups!) : null,
      );
    }).toList();

    final duplicated = Tournament(
      id: _uuid.v4(),
      name: '${tournament.name} (Copy)',
      numberOfMatches: tournament.numberOfMatches,
      numberOfTeams: tournament.numberOfTeams,
      teams: copiedTeams,
      matches: copiedMatches,
      pointSystem: tournament.pointSystem,
      createdAt: DateTime.now(),
      format: tournament.format,
      numberOfGroups: tournament.numberOfGroups,
      gameCategory: tournament.gameCategory,
      groupNames: tournament.groupNames != null ? List<String>.from(tournament.groupNames!) : null,
      qualifyCount: tournament.qualifyCount,
      teamsPerMatch: tournament.teamsPerMatch,
    );

    await _hiveService.saveTournament(duplicated);
    loadTournaments();
  }

  /// The same teams, groups and scoring with every match empty again, for
  /// organizers who run the same lobby night after night. Becomes active.
  Future<void> runAgain(Tournament tournament) async {
    final day = RegExp(r'^(.*\bday\s*)(\d+)$', caseSensitive: false).firstMatch(tournament.name);
    final next = Tournament(
      id: _uuid.v4(),
      name: day == null
          ? '${tournament.name} Day 2'
          : '${day.group(1)}${int.parse(day.group(2)!) + 1}',
      numberOfMatches: tournament.numberOfMatches,
      numberOfTeams: tournament.teams.length,
      teams: [
        for (final t in tournament.teams)
          Team(id: _uuid.v4(), name: t.name, logoPath: t.logoPath, group: t.group),
      ],
      matches: [
        for (final m in tournament.matches)
          Match(
            matchNumber: m.matchNumber,
            results: [],
            playingGroups: m.playingGroups == null ? null : List.of(m.playingGroups!),
          ),
      ],
      pointSystem: tournament.pointSystem,
      createdAt: DateTime.now(),
      format: tournament.format,
      numberOfGroups: tournament.numberOfGroups,
      gameCategory: tournament.gameCategory,
      groupNames: tournament.groupNames == null ? null : List.of(tournament.groupNames!),
      qualifyCount: tournament.qualifyCount,
      teamsPerMatch: tournament.teamsPerMatch,
    );
    await _hiveService.saveTournament(next);
    _activeTournament = next;
    loadTournaments();
  }

  Future<void> renameTournament(Tournament tournament, String name) async {
    tournament.name = name;
    await _hiveService.saveTournament(tournament);
    loadTournaments();
  }

  // --- Group Management Actions ---

  void addGroup(String groupName) {
    if (_activeTournament == null) return;
    _activeTournament!.groupNames ??= [];
    if (!_activeTournament!.groupNames!.contains(groupName)) {
      _activeTournament!.groupNames!.add(groupName);
      _activeTournament!.numberOfGroups = _activeTournament!.groupNames!.length;
      _regenerateMatchesForGroups();
      saveActiveTournament();
      notifyListeners();
    }
  }

  void renameGroup(String oldName, String newName) {
    if (_activeTournament == null) return;
    if (_activeTournament!.groupNames != null) {
      final index = _activeTournament!.groupNames!.indexOf(oldName);
      if (index != -1) {
        _activeTournament!.groupNames![index] = newName;
      }
    }
    for (var team in _activeTournament!.teams) {
      if (team.group == oldName) {
        team.group = newName;
      }
    }
    for (var match in _activeTournament!.matches) {
      if (match.playingGroups != null) {
        for (int i = 0; i < match.playingGroups!.length; i++) {
          if (match.playingGroups![i] == oldName) {
            match.playingGroups![i] = newName;
          }
        }
      }
    }
    saveActiveTournament();
    notifyListeners();
  }

  void deleteGroup(String groupName) {
    if (_activeTournament == null) return;
    if (_activeTournament!.groupNames != null) {
      _activeTournament!.groupNames!.remove(groupName);
      _activeTournament!.numberOfGroups = _activeTournament!.groupNames!.length;
    }
    for (var team in _activeTournament!.teams) {
      if (team.group == groupName) {
        team.group = null;
      }
    }
    _regenerateMatchesForGroups();
    saveActiveTournament();
    notifyListeners();
  }

  void reorderGroups(int oldIndex, int newIndex) {
    if (_activeTournament == null || _activeTournament!.groupNames == null) return;
    final name = _activeTournament!.groupNames!.removeAt(oldIndex);
    _activeTournament!.groupNames!.insert(newIndex, name);
    _regenerateMatchesForGroups();
    saveActiveTournament();
    notifyListeners();
  }

  void distributeTeamsAutomatically(int teamsPerGroup) {
    if (_activeTournament == null || _activeTournament!.groupNames == null || _activeTournament!.groupNames!.isEmpty) return;
    final groups = _activeTournament!.groupNames!;
    for (int i = 0; i < _activeTournament!.teams.length; i++) {
      final groupIndex = (i ~/ teamsPerGroup) % groups.length;
      _activeTournament!.teams[i].group = groups[groupIndex];
    }
    saveActiveTournament();
    notifyListeners();
  }

  void _regenerateMatchesForGroups() {
    if (_activeTournament == null) return;
    final groupsList = _activeTournament!.groupNames ?? [];
    final List<List<String>> uniquePairs = [];
    if (groupsList.isNotEmpty) {
      for (int i = 0; i < groupsList.length; i++) {
        for (int j = i + 1; j < groupsList.length; j++) {
          uniquePairs.add([groupsList[i], groupsList[j]]);
        }
      }
    }
    for (int i = 0; i < _activeTournament!.matches.length; i++) {
      final match = _activeTournament!.matches[i];
      List<String>? playingGroups;
      if (uniquePairs.isNotEmpty) {
        final pairIndex = i % uniquePairs.length;
        playingGroups = uniquePairs[pairIndex];
      }
      _activeTournament!.matches[i] = Match(
        matchNumber: match.matchNumber,
        results: match.results,
        playingGroups: playingGroups,
      );
    }
  }

  // --- Team Management Actions ---

  void updateTeamName(String teamId, String newName) {
    if (_activeTournament == null) return;
    final index = _activeTournament!.teams.indexWhere((t) => t.id == teamId);
    if (index != -1) {
      _activeTournament!.teams[index].name = newName;
      saveActiveTournament();
      notifyListeners();
    }
  }

  /// Names teams in order. Extra names become new teams; teams past the end of
  /// the list keep the name they have.
  void applyTeamNames(List<String> names) {
    final tournament = _activeTournament;
    if (tournament == null) return;
    for (final (i, name) in names.indexed) {
      if (i < tournament.teams.length) {
        tournament.teams[i].name = name;
      } else {
        tournament.teams.add(Team(id: _uuid.v4(), name: name));
      }
    }
    tournament.numberOfTeams = tournament.teams.length;
    saveActiveTournament();
    notifyListeners();
  }

  void updateTeamLogo(String teamId, String? logoPath) {
    if (_activeTournament == null) return;
    final index = _activeTournament!.teams.indexWhere((t) => t.id == teamId);
    if (index != -1) {
      _activeTournament!.teams[index].logoPath = logoPath;
      saveActiveTournament();
      notifyListeners();
    }
  }

  void reorderTeams(int oldIndex, int newIndex) {
    if (_activeTournament == null) return;
    final Team item = _activeTournament!.teams.removeAt(oldIndex);
    _activeTournament!.teams.insert(newIndex, item);
    saveActiveTournament();
    notifyListeners();
  }

  void updateTeamGroup(String teamId, String? newGroup) {
    if (_activeTournament == null) return;
    final index = _activeTournament!.teams.indexWhere((t) => t.id == teamId);
    if (index != -1) {
      _activeTournament!.teams[index].group = newGroup;
      saveActiveTournament();
      notifyListeners();
    }
  }

  // --- Match Result Actions ---

  void updateMatchResults(int matchNumber, List<MatchResult> results) {
    if (_activeTournament == null) return;
    final matchIndex = _activeTournament!.matches.indexWhere((m) => m.matchNumber == matchNumber);
    if (matchIndex != -1) {
      final existingMatch = _activeTournament!.matches[matchIndex];
      _activeTournament!.matches[matchIndex] = Match(
        matchNumber: matchNumber,
        results: results,
        playingGroups: existingMatch.playingGroups != null
            ? List<String>.from(existingMatch.playingGroups!)
            : null,
      );
      saveActiveTournament();
      notifyListeners();
    }
  }

  // --- Calculations & Leaderboard ---

  /// Teams through to the next round: the top [Tournament.qualifyCount] of
  /// each group in the overall standings.
  Set<String> qualifiedTeamIds(Tournament tournament, List<TeamStats> overall) {
    final limit = tournament.qualifyCount;
    if (!tournament.hasGroups || limit == null || tournament.playedCount == 0) return {};
    final perGroup = <String, int>{};
    final ids = <String>{};
    for (final stats in overall) {
      final group = stats.team.group;
      if (group == null) continue;
      final taken = perGroup[group] ?? 0;
      if (taken < limit) {
        perGroup[group] = taken + 1;
        ids.add(stats.team.id);
      }
    }
    return ids;
  }

  /// Standings for one match, or overall when [matchNumber] is null.
  List<TeamStats> leaderboardFor(Tournament tournament, {int? matchNumber}) {
    final pointSystem = tournament.pointSystem;

    // A single match lists only the teams that were in it.
    final listed = matchNumber == null ? tournament.teams : tournament.teamsInMatch(matchNumber);
    final Map<String, TeamStats> statsMap = {
      for (var team in listed) team.id: TeamStats(team: team),
    };

    // Aggregate stats from all matches
    for (var match in tournament.matches) {
      if (!tournament.isPlayed(match.matchNumber)) continue;
      if (matchNumber != null && match.matchNumber != matchNumber) continue;

      for (var result in match.results) {
        final stats = statsMap[result.teamId];
        if (stats != null) {
          // Teams outside the playing groups are stored with empty results.
          final satOut = tournament.hasGroups &&
              match.playingGroups != null &&
              !match.playingGroups!.contains(stats.team.group) &&
              result.placement == 0 &&
              result.finishes == 0;
          if (!satOut) stats.matchesPlayed++;
          stats.finishes += result.finishes;
          stats.bonusPoints += result.bonusPoints;
          stats.penaltyPoints += result.penaltyPoints;

          // Placement points calculation
          final placementPt = pointSystem.positionPoints[result.placement] ?? 0;
          stats.placementPoints += placementPt;

          // Chicken Dinner check
          if (result.placement == 1) {
            stats.wwcdCount++;
          }
        }
      }
    }

    // Compute total points
    for (var stats in statsMap.values) {
      stats.totalPoints = stats.placementPoints +
          (stats.finishes * pointSystem.finishPoints) +
          stats.bonusPoints -
          stats.penaltyPoints;
    }

    // Convert to list
    final List<TeamStats> leaderboard = statsMap.values.toList();

    // Sort with robust tiebreakers:
    // 1. Total Points (descending)
    // 2. Organizer specified tiebreaker hierarchy
    // 3. Team name (alphabetical ascending as fallback)
    leaderboard.sort((a, b) {
      if (b.totalPoints != a.totalPoints) {
        return b.totalPoints.compareTo(a.totalPoints);
      }
      for (final criteria in pointSystem.tiebreakerOrder) {
        if (criteria == 'wwcd') {
          if (b.wwcdCount != a.wwcdCount) {
            return b.wwcdCount.compareTo(a.wwcdCount);
          }
        } else if (criteria == 'finishes') {
          if (b.finishes != a.finishes) {
            return b.finishes.compareTo(a.finishes);
          }
        } else if (criteria == 'placementPoints') {
          if (b.placementPoints != a.placementPoints) {
            return b.placementPoints.compareTo(a.placementPoints);
          }
        }
      }
      return a.team.name.toLowerCase().compareTo(b.team.name.toLowerCase());
    });

    return leaderboard;
  }

  // --- Point System CRUD Presets ---

  Future<void> saveCustomPreset(String name, Map<int, int> positionPoints, int finishPoints, List<String> tiebreakerHierarchy) async {
    final system = PointSystem(
      id: _uuid.v4(),
      name: name,
      positionPoints: positionPoints,
      finishPoints: finishPoints,
      tiebreakerHierarchy: tiebreakerHierarchy,
    );
    await _hiveService.savePreset(system);
    loadPresets();
  }

  Future<void> deleteCustomPreset(String id) async {
    await _hiveService.deletePreset(id);
    loadPresets();
  }
}
