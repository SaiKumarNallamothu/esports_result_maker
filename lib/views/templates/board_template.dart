import 'package:flutter/material.dart';
import '../../data/brand.dart';
import 'board_data.dart';
import 'board_parts.dart';
import 'poster_templates.dart';
import 'table_templates.dart';

class BoardTemplate {
  /// Stored as the user's last choice, so never change an existing one.
  final String id;
  final String name;
  final Widget Function(BoardData data) _builder;

  /// The rest come with Pro.
  final bool isFree;

  const BoardTemplate._(this.id, this.name, this._builder, {this.isFree = false});

  static final List<BoardTemplate> all = [
    BoardTemplate._('classic_gold', 'Classic Gold', ClassicGoldBoard.new, isFree: true),
    BoardTemplate._('arcade', 'Arcade', ArcadeBoard.new, isFree: true),
    BoardTemplate._('podium', 'Podium', PodiumBoard.new),
    BoardTemplate._('champion', 'Champion', ChampionBoard.new),
    BoardTemplate._('broadcast', 'Broadcast', BroadcastBoard.new),
    BoardTemplate._('inferno', 'Inferno', InfernoBoard.new),
    BoardTemplate._('matchday', 'Matchday', MatchdayBoard.new),
    BoardTemplate._('neon_purple', 'Neon Purple', NeonPurpleBoard.new),
    BoardTemplate._('dropzone', 'Dropzone', DropzoneBoard.new),
    BoardTemplate._('split', 'Split', SplitBoard.new),
    BoardTemplate._('arctic_blue', 'Arctic Blue', ArcticBlueBoard.new),
    BoardTemplate._('minimal_light', 'Minimal Light', MinimalLightBoard.new),
  ];

  static BoardTemplate byId(String? id) =>
      all.firstWhere((t) => t.id == id, orElse: () => all.first);

  /// The template at its fixed canvas width. Scale it with a [FittedBox].
  /// [brand] replaces the app's credit when it isn't empty.
  Widget build(BoardData data, {Brand brand = const Brand()}) =>
      MediaQuery.withNoTextScaling(
        child: Material(
          type: MaterialType.transparency,
          child: BoardBrand(
            brand: brand,
            child: SizedBox(width: boardWidth, child: _builder(data)),
          ),
        ),
      );
}
