import 'package:flutter/material.dart';

/// Wording and colour for each supported game, so screens and tables agree.
class GameInfo {
  final String id;
  final String label;
  final Color color;

  /// Column heading on tables ("FINISH").
  final String killsColumn;

  /// Field label in forms ("Finishes").
  final String killsLabel;

  /// Badge for a first-place finish.
  final String winLabel;
  final String hashtag;

  const GameInfo._({
    required this.id,
    required this.label,
    required this.color,
    required this.killsColumn,
    required this.killsLabel,
    required this.winLabel,
    required this.hashtag,
  });

  static const List<GameInfo> all = [
    GameInfo._(
      id: 'bgmi',
      label: 'BGMI',
      color: Color(0xFFFFB02E),
      killsColumn: 'FINISH',
      killsLabel: 'Finishes',
      winLabel: 'WWCD',
      hashtag: '#BGMI',
    ),
    GameInfo._(
      id: 'pubg',
      label: 'PUBG',
      color: Color(0xFF5AA9FF),
      killsColumn: 'KILLS',
      killsLabel: 'Kills',
      winLabel: 'WWCD',
      hashtag: '#PUBG',
    ),
    GameInfo._(
      id: 'freefire',
      label: 'Free Fire',
      color: Color(0xFFFF6B4A),
      killsColumn: 'ELIMS',
      killsLabel: 'Elims',
      winLabel: 'BOOYAH',
      hashtag: '#FreeFire',
    ),
    GameInfo._(
      id: 'custom',
      label: 'Custom',
      color: Color(0xFF7ED6A5),
      killsColumn: 'KILLS',
      killsLabel: 'Kills',
      winLabel: 'WIN',
      hashtag: '#Gaming',
    ),
  ];

  static GameInfo of(String id) =>
      all.firstWhere((g) => g.id == id, orElse: () => all.last);
}
