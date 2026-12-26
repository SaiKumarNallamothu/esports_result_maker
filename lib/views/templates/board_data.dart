import '../../data/game_info.dart';
import '../../data/models.dart';
import '../../viewmodels/tournament_viewmodel.dart';

/// Everything a result template needs to draw, already worded and sorted.
class BoardData {
  final String title;

  /// "OVERALL STANDINGS" or "MATCH 3 RESULTS".
  final String scope;

  /// "AFTER 3 OF 6 MATCHES", or the groups that played.
  final String detail;
  final String killsColumn;
  final String winLabel;

  /// Whether first place is settled, so templates can say "winner".
  final bool isFinal;
  final bool showMatches;

  /// Bonus or penalty points exist, so totals need the extra column to add up.
  final bool showAdjustment;
  final List<BoardRow> rows;

  const BoardData({
    required this.title,
    required this.scope,
    required this.detail,
    required this.killsColumn,
    required this.winLabel,
    required this.isFinal,
    required this.showMatches,
    required this.showAdjustment,
    required this.rows,
  });

  factory BoardData.from(
    Tournament tournament,
    List<TeamStats> leaderboard, {
    int? matchNumber,
    Set<String> qualified = const {},
  }) {
    final game = GameInfo.of(tournament.gameCategory);
    final played = tournament.playedCount;
    final total = tournament.numberOfMatches;
    final overall = matchNumber == null;
    final groups = overall ? null : tournament.matchAt(matchNumber)?.playingGroups;

    return BoardData(
      title: tournament.name.toUpperCase(),
      scope: overall ? 'OVERALL STANDINGS' : 'MATCH $matchNumber RESULTS',
      detail: overall
          ? (tournament.isComplete
              ? 'FINAL AFTER $total ${total == 1 ? 'MATCH' : 'MATCHES'}'
              : 'AFTER $played OF $total MATCHES')
          : tournament.hasGroups && groups != null
              ? groups.join(' VS ').toUpperCase()
              : 'MATCH $matchNumber OF $total',
      killsColumn: game.killsColumn,
      winLabel: game.winLabel,
      isFinal: overall ? tournament.isComplete : tournament.isPlayed(matchNumber),
      showMatches: overall,
      showAdjustment: leaderboard.any((s) => s.adjustment != 0),
      rows: [
        for (final (i, s) in leaderboard.indexed)
          BoardRow(
            rank: i + 1,
            name: s.team.name.toUpperCase(),
            logoPath: s.team.logoPath,
            group: tournament.hasGroups ? _shortGroup(s.team.group) : null,
            qualified: qualified.contains(s.team.id),
            wins: s.wwcdCount,
            matches: s.matchesPlayed,
            placement: s.placementPoints,
            kills: s.finishes,
            adjustment: s.adjustment,
            total: s.totalPoints,
          ),
      ],
    );
  }

  /// Shown to people who open Pro before they have a table of their own.
  static final sample = BoardData(
    title: 'FRIDAY NIGHT SCRIMS',
    scope: 'OVERALL STANDINGS',
    detail: 'AFTER 4 OF 6 MATCHES',
    killsColumn: 'FINISH',
    winLabel: 'WWCD',
    isFinal: false,
    showMatches: true,
    showAdjustment: false,
    rows: [
      for (final (i, (name, place, kills)) in const [
        ('NIGHT OWLS', 34, 41),
        ('CRIMSON HAWKS', 30, 36),
        ('TEAM VORTEX', 27, 32),
        ('DELTA NINE', 22, 29),
        ('ROGUE TIGERS', 18, 27),
        ('IRON LOTUS', 16, 22),
        ('PAPER PLANES', 12, 21),
        ('ZERO HOUR', 11, 17),
        ('SILENT STORM', 8, 16),
        ('LAST LAP', 6, 13),
        ('MONSOON', 4, 11),
        ('SKY RAIDERS', 2, 9),
      ].indexed)
        BoardRow(
          rank: i + 1,
          name: name,
          wins: i < 3 ? 1 : 0,
          matches: 4,
          placement: place,
          kills: kills,
          total: place + kills,
        ),
    ],
  );

  /// The same board cut to its first rows, for picker thumbnails.
  BoardData preview(int count) => BoardData(
        title: title,
        scope: scope,
        detail: detail,
        killsColumn: killsColumn,
        winLabel: winLabel,
        isFinal: isFinal,
        showMatches: showMatches,
        showAdjustment: showAdjustment,
        rows: rows.take(count).toList(),
      );

  /// "Group Alpha" is just "ALPHA" beside a team name.
  static String? _shortGroup(String? group) =>
      group?.replaceFirst(RegExp(r'^group\s+', caseSensitive: false), '').toUpperCase();
}

class BoardRow {
  final int rank;
  final String name;
  final String? logoPath;
  final String? group;
  final bool qualified;
  final int wins;
  final int matches;
  final int placement;
  final int kills;
  final int adjustment;
  final int total;

  const BoardRow({
    required this.rank,
    required this.name,
    this.logoPath,
    this.group,
    this.qualified = false,
    this.wins = 0,
    this.matches = 0,
    this.placement = 0,
    this.kills = 0,
    this.adjustment = 0,
    this.total = 0,
  });

  String get adjustmentText => adjustment > 0 ? '+$adjustment' : '$adjustment';
}
