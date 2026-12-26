import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../../widgets/ui_kit.dart';
import 'board_data.dart';
import 'board_parts.dart';

/// Templates that break out of the plain table: heroes, podiums, two columns.

// ---------------------------------------------------------------------------
// Podium: top three on steps, everyone else below.
// ---------------------------------------------------------------------------

class PodiumBoard extends StatelessWidget {
  final BoardData data;
  const PodiumBoard(this.data, {super.key});

  static const _lime = Color(0xFFC9F24B);
  static const _deep = Color(0xFF0B2B27);
  static const _style = BoardStyle(
    font: 'BarlowCondensed',
    weight: FontWeight.w700,
    scale: 1.08,
    text: Color(0xFFF2FBEF),
    muted: Color(0xFFA9CBBF),
    head: Color(0xFFA9CBBF),
    total: _lime,
    win: Color(0xFFFFD968),
    group: Color(0xFFA9CBBF),
    qualified: _lime,
  );

  @override
  Widget build(BuildContext context) {
    final rows = data.rows;
    // Second place stands on the left, first in the middle, third on the right.
    final steps = [
      if (rows.length > 1) rows[1],
      if (rows.isNotEmpty) rows[0],
      if (rows.length > 2) rows[2],
    ];
    return Container(
      color: _deep,
      child: CustomPaint(
        painter: BoardArt(_paintRays),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 30, 20, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                data.title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'BarlowCondensed',
                  fontWeight: FontWeight.w800,
                  fontSize: fitTitle(data.title, 52, chars: 18),
                  height: 1,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${data.scope}  /  ${data.detail}',
                textAlign: TextAlign.center,
                style: _style.type(17, _lime, spacing: 0.5),
              ),
              const SizedBox(height: 24),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final row in steps)
                    Expanded(child: _PodiumStep(data: data, row: row)),
                ],
              ),
              if (rows.length > 3) ...[
                const SizedBox(height: 14),
                BoardHeadings(data: data, style: _style),
                for (final row in rows.skip(3))
                  Container(
                    margin: const EdgeInsets.only(bottom: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFF143D37),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: BoardLine(
                      data: data,
                      row: row,
                      style: _style,
                      height: 36,
                    ),
                  ),
              ],
              const BoardCredit(color: Color(0xFF7FA99B)),
            ],
          ),
        ),
      ),
    );
  }

  static void _paintRays(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final center = Offset(size.width / 2, 250);
    for (var i = 0; i < 18; i++) {
      final a = i / 18 * 2 * math.pi;
      const half = math.pi / 36;
      canvas.drawPath(
        Path()
          ..moveTo(center.dx, center.dy)
          ..lineTo(
            center.dx + math.cos(a - half) * 900,
            center.dy + math.sin(a - half) * 900,
          )
          ..lineTo(
            center.dx + math.cos(a + half) * 900,
            center.dy + math.sin(a + half) * 900,
          )
          ..close(),
        Paint()..color = _lime.withValues(alpha: 0.045),
      );
    }
  }
}

class _PodiumStep extends StatelessWidget {
  final BoardData data;
  final BoardRow row;
  const _PodiumStep({required this.data, required this.row});

  @override
  Widget build(BuildContext context) {
    const style = PodiumBoard._style;
    final first = row.rank == 1;
    final (height, color) = switch (row.rank) {
      1 => (138.0, PodiumBoard._lime),
      2 => (108.0, const Color(0xFF9CCB3F)),
      _ => (88.0, const Color(0xFF75A33A)),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Column(
        children: [
          if (first)
            const Icon(Icons.emoji_events, size: 34, color: Color(0xFFFFD968)),
          const SizedBox(height: 4),
          TeamBadge(
            name: row.name,
            logoPath: row.logoPath,
            size: first ? 88 : 68,
          ),
          const SizedBox(height: 8),
          Text(
            row.name,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style.type(first ? 24 : 20, Colors.white),
          ),
          Text(
            '${row.placement} PLACE  ${row.kills} ${data.killsColumn}',
            maxLines: 1,
            style: style.type(13, style.muted),
          ),
          const SizedBox(height: 8),
          Container(
            height: height,
            width: double.infinity,
            alignment: Alignment.topCenter,
            padding: const EdgeInsets.only(top: 6),
            decoration: BoxDecoration(
              color: color,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(6),
              ),
            ),
            child: FittedBox(
              child: Column(
                children: [
                  Text(
                    '${row.total}',
                    style: style
                        .type(first ? 60 : 46, PodiumBoard._deep)
                        .copyWith(fontWeight: FontWeight.w800, height: 1),
                  ),
                  Text(
                    'POINTS',
                    style: style.type(14, PodiumBoard._deep, spacing: 1),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Champion: the leader takes half the poster, on flat cobalt.
// ---------------------------------------------------------------------------

class ChampionBoard extends StatelessWidget {
  final BoardData data;
  const ChampionBoard(this.data, {super.key});

  static const _cobalt = Color(0xFF1737D1);
  static const _navy = Color(0xFF0C1C77);
  static const _sun = Color(0xFFFFD43B);
  static const _style = BoardStyle(
    font: 'BarlowCondensed',
    weight: FontWeight.w700,
    scale: 1.08,
    text: Colors.white,
    muted: Color(0xFFCAD3FF),
    head: Color(0xFFCAD3FF),
    total: _sun,
    win: _sun,
    group: Color(0xFFCAD3FF),
    qualified: Color(0xFF9CF5C4),
  );

  @override
  Widget build(BuildContext context) {
    final leader = data.rows.isEmpty ? null : data.rows.first;
    return Container(
      color: _cobalt,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CustomPaint(
            painter: BoardArt(_paintHero),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 26, 24, 26),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    data.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: _style
                        .type(fitTitle(data.title, 28, chars: 30), Colors.white)
                        .copyWith(fontWeight: FontWeight.w800),
                  ),
                  Text(
                    '${data.scope}  /  ${data.detail}',
                    style: _style.type(16, _style.muted),
                  ),
                  if (leader != null) ...[
                    const SizedBox(height: 22),
                    _hero(leader),
                  ],
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (data.rows.length > 1)
                  BoardHeadings(data: data, style: _style),
                for (final row in data.rows.skip(1))
                  DecoratedBox(
                    decoration: const BoxDecoration(
                      border: Border(top: BorderSide(color: Color(0xFF4460E8))),
                    ),
                    child: BoardLine(data: data, row: row, style: _style),
                  ),
                const BoardCredit(color: Color(0xFFA9B7FF)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _hero(BoardRow leader) {
    Widget stat(String label, String value) => Padding(
          padding: const EdgeInsets.only(right: 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: _style.type(30, Colors.white).copyWith(height: 1),
              ),
              Text(label, style: _style.type(13, _style.muted)),
            ],
          ),
        );
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(5),
          decoration: const BoxDecoration(color: _sun, shape: BoxShape.circle),
          child: TeamBadge(
            name: leader.name,
            logoPath: leader.logoPath,
            size: 128,
          ),
        ),
        const SizedBox(width: 22),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                color: _sun,
                padding: const EdgeInsets.fromLTRB(8, 1, 8, 2),
                child: Text(
                  data.isFinal ? 'WINNER' : 'LEADER',
                  style: _style.type(17, _navy),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                leader.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'BarlowCondensed',
                  fontWeight: FontWeight.w800,
                  fontSize: fitTitle(leader.name, 54, chars: 11),
                  height: 0.98,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 12),
              FittedBox(
                child: Row(
                  children: [
                    stat('TOTAL', '${leader.total}'),
                    stat('PLACE', '${leader.placement}'),
                    stat(data.killsColumn, '${leader.kills}'),
                    if (leader.adjustment != 0)
                      stat('+/-', leader.adjustmentText),
                    if (data.showMatches) stat(data.winLabel, '${leader.wins}'),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  static void _paintHero(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, Paint()..color = _navy);
    // One big flat disc behind the leader's logo.
    canvas.drawCircle(
      Offset(92, size.height - 90),
      size.height * 0.85,
      Paint()..color = const Color(0xFF122899),
    );
    canvas.drawCircle(
      Offset(92, size.height - 90),
      size.height * 0.56,
      Paint()..color = _cobalt,
    );
  }
}

// ---------------------------------------------------------------------------
// Matchday: black poster type on the app icon's yellow.
// ---------------------------------------------------------------------------

class MatchdayBoard extends StatelessWidget {
  final BoardData data;
  const MatchdayBoard(this.data, {super.key});

  static const _yellow = Color(0xFFFFCB1F);
  static const _ink = Color(0xFF14110A);
  static const _style = BoardStyle(
    font: 'BarlowCondensed',
    weight: FontWeight.w800,
    scale: 1.1,
    text: _ink,
    muted: Color(0xFF4D410F),
    head: Color(0xFF4D410F),
    total: _ink,
    win: _ink,
    group: Color(0xFF4D410F),
    qualified: Color(0xFF0B5C33),
  );
  static const _leader = BoardStyle(
    font: 'BarlowCondensed',
    weight: FontWeight.w800,
    scale: 1.1,
    text: _yellow,
    muted: Color(0xFFE7D9A4),
    head: _yellow,
    total: _yellow,
    win: _yellow,
    group: Color(0xFFE7D9A4),
    qualified: Color(0xFF8FE3B0),
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _yellow,
      child: CustomPaint(
        painter: BoardArt(_paintHalftone),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 26, 24, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                data.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Anton',
                  fontSize: fitTitle(data.title, 76, chars: 12),
                  height: 1.08,
                  letterSpacing: -0.5,
                  color: _ink,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                color: _ink,
                padding: const EdgeInsets.fromLTRB(12, 5, 12, 6),
                child: Row(
                  children: [
                    Text(data.scope, style: _style.type(19, _yellow)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        data.detail,
                        textAlign: TextAlign.end,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _style.type(17, Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              BoardHeadings(data: data, style: _style, padding: EdgeInsets.zero),
              for (final row in data.rows)
                Container(
                  decoration: BoxDecoration(
                    color: row.rank == 1 ? _ink : null,
                    border: const Border(
                      top: BorderSide(color: _ink, width: 2),
                    ),
                  ),
                  child: BoardLine(
                    data: data,
                    row: row,
                    style: row.rank == 1 ? _leader : _style,
                    padding: EdgeInsets.zero,
                    height: row.rank == 1 ? 52 : 38,
                    nameSize: row.rank == 1 ? 24 : 19,
                  ),
                ),
              Container(height: 6, color: _ink),
              const BoardCredit(
                color: Color(0xFF4D410F),
                onLight: true,
                padding: EdgeInsets.only(top: 12),
                align: TextAlign.start,
              ),
            ],
          ),
        ),
      ),
    );
  }

  static void _paintHalftone(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final paint = Paint()..color = const Color(0xFFF2A900);
    const gap = 13.0;
    for (var row = 0; row < 18; row++) {
      for (var col = 0; col < 26; col++) {
        final offset = row.isOdd ? gap / 2 : 0.0;
        final x = size.width - col * gap - offset;
        final y = row * gap;
        final r = 6.2 - (col * 0.24 + row * 0.24);
        if (r > 0.5) canvas.drawCircle(Offset(x, y), r, paint);
      }
    }
  }
}

// ---------------------------------------------------------------------------
// Split: two columns of cards, so big lobbies stay close to square.
// ---------------------------------------------------------------------------

class SplitBoard extends StatelessWidget {
  final BoardData data;
  const SplitBoard(this.data, {super.key});

  static const _navy = Color(0xFF14254A);
  static const _coral = Color(0xFFE8442F);
  static const _style = BoardStyle(
    font: 'BarlowCondensed',
    weight: FontWeight.w700,
    scale: 1.05,
    text: _navy,
    muted: Color(0xFF56658A),
    head: Color(0xFF56658A),
    total: _navy,
    win: Color(0xFF9A6100),
    group: Color(0xFF56658A),
    qualified: Color(0xFF14784A),
    badgeShape: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(8)),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final half = (data.rows.length / 2).ceil();
    Widget column(Iterable<BoardRow> rows) => Expanded(
          child: Column(children: [for (final row in rows) _card(row)]),
        );
    return Container(
      color: const Color(0xFFDDE6F3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: _navy,
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Text(
                    data.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'BarlowCondensed',
                      fontWeight: FontWeight.w800,
                      fontSize: fitTitle(data.title, 46, chars: 15),
                      height: 1,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(data.scope, style: _style.type(18, Colors.white)),
                    Text(
                      data.detail,
                      style: _style.type(15, const Color(0xFFB4C2E3)),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Container(height: 5, color: _coral),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                column(data.rows.take(half)),
                const SizedBox(width: 8),
                column(data.rows.skip(half)),
              ],
            ),
          ),
          const BoardCredit(
            color: Color(0xFF56658A),
            onLight: true,
            padding: EdgeInsets.fromLTRB(12, 6, 12, 14),
          ),
        ],
      ),
    );
  }

  Widget _card(BoardRow row) {
    final top = row.rank <= 3;
    final stats = [
      '${row.placement} PL',
      '${row.kills} ${data.killsColumn == 'KILLS' ? 'K' : data.killsColumn.substring(0, 3)}',
      if (row.adjustment != 0) row.adjustmentText,
    ].join('  ');
    return Container(
      height: 54,
      margin: const EdgeInsets.only(bottom: 6),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            alignment: Alignment.center,
            color: top ? _coral : const Color(0xFFC6D3E8),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${row.rank}',
                  style: _style.type(20, top ? Colors.white : _navy),
                ),
                if (row.group != null)
                  BoardGroup(row.group!, top ? Colors.white : _navy),
              ],
            ),
          ),
          const SizedBox(width: 8),
          TeamBadge(
            name: row.name,
            logoPath: row.logoPath,
            size: 34,
            shape: _style.badgeShape,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  row.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _style.type(18, _navy),
                ),
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        stats,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _style.type(13, _style.muted),
                      ),
                    ),
                    BoardTags(data: data, row: row, style: _style),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(
            width: 50,
            child: Text(
              '${row.total}',
              textAlign: TextAlign.center,
              maxLines: 1,
              style: _style
                  .type(25, _navy)
                  .copyWith(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Arcade: a high-score screen, one colour per place.
// ---------------------------------------------------------------------------

class ArcadeBoard extends StatelessWidget {
  final BoardData data;
  const ArcadeBoard(this.data, {super.key});

  static const _colors = [
    Color(0xFFFFE14D),
    Color(0xFFFF9D3B),
    Color(0xFFFF6B6B),
    Color(0xFFFF7BD5),
    Color(0xFFB79BFF),
    Color(0xFF6FB6FF),
    Color(0xFF4FE3E0),
    Color(0xFF6BEB7E),
  ];

  static TextStyle _pixel(double size, Color color) => TextStyle(
        fontFamily: 'PressStart2P',
        fontSize: size,
        height: 1.35,
        color: color,
      );

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF05060F),
      child: CustomPaint(
        painter: BoardArt(_paintStars),
        foregroundPainter: BoardArt(_paintScanlines),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 34, 22, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                data.title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: _pixel(fitTitle(data.title, 32, chars: 14), Colors.white)
                    .copyWith(
                  shadows: const [
                    Shadow(color: Color(0xFFE0247B), offset: Offset(3, 3)),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                data.scope,
                textAlign: TextAlign.center,
                style: _pixel(15, _colors.first),
              ),
              const SizedBox(height: 6),
              Text(
                data.detail,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _pixel(10, const Color(0xFF9FB0D6)),
              ),
              const SizedBox(height: 24),
              _line('RANK', 'TEAM', 'PLC', data.killsColumn, 'SCORE',
                  const Color(0xFF9FB0D6), 10),
              const SizedBox(height: 4),
              for (final row in data.rows)
                _line(
                  _ordinal(row.rank),
                  row.name,
                  '${row.placement}',
                  '${row.kills}',
                  row.total < 0 ? '${row.total}' : '${row.total}'.padLeft(3, '0'),
                  _colors[(row.rank - 1) % _colors.length],
                  row.rank == 1 ? 15 : 12.5,
                  row: row,
                ),
              const SizedBox(height: 8),
              BoardCredit(
                color: const Color(0xFF7584AB),
                padding: EdgeInsets.zero,
                style: _pixel(8, const Color(0xFF8E9CC2)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _line(
    String rank,
    String name,
    String place,
    String kills,
    String total,
    Color color,
    double size, {
    BoardRow? row,
  }) {
    final style = _pixel(size, color);
    final small = _pixel(10, color);
    return SizedBox(
      height: row == null ? 22 : 32,
      child: Row(
        children: [
          SizedBox(width: 66, child: Text(rank, maxLines: 1, style: style)),
          Expanded(
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: style,
            ),
          ),
          if (row != null && row.qualified)
            Text(' Q', style: _pixel(10, const Color(0xFF6BEB7E))),
          if (row != null && row.wins > 0)
            Padding(
              padding: const EdgeInsets.only(left: 6),
              child: Icon(Icons.emoji_events, size: 16, color: _colors.first),
            ),
          const SizedBox(width: 6),
          SizedBox(
            width: 42,
            child: Text(place, textAlign: TextAlign.center, style: small),
          ),
          SizedBox(
            width: 64,
            child: Text(
              kills,
              textAlign: TextAlign.center,
              maxLines: 1,
              style: small,
            ),
          ),
          if (data.showAdjustment)
            SizedBox(
              width: 36,
              child: Text(
                row?.adjustmentText ?? '+/-',
                textAlign: TextAlign.center,
                style: small,
              ),
            ),
          SizedBox(
            width: 62,
            child: Text(
              total,
              textAlign: TextAlign.end,
              maxLines: 1,
              style: style,
            ),
          ),
        ],
      ),
    );
  }

  static String _ordinal(int n) {
    if (n % 100 >= 11 && n % 100 <= 13) return '${n}TH';
    return switch (n % 10) {
      1 => '${n}ST',
      2 => '${n}ND',
      3 => '${n}RD',
      _ => '${n}TH',
    };
  }

  static void _paintStars(Canvas canvas, Size size) {
    final random = math.Random(11);
    final count = (size.height / 9).round();
    for (var i = 0; i < count; i++) {
      final side = random.nextBool() ? 2.0 : 3.0;
      canvas.drawRect(
        Rect.fromLTWH(
          (random.nextDouble() * size.width / 3).floor() * 3.0,
          (random.nextDouble() * size.height / 3).floor() * 3.0,
          side,
          side,
        ),
        Paint()
          ..color = Colors.white.withValues(
            alpha: 0.12 + random.nextDouble() * 0.3,
          ),
      );
    }
  }

  static void _paintScanlines(Canvas canvas, Size size) {
    final line = Paint()..color = const Color(0x2E000000);
    for (var y = 0.0; y < size.height; y += 4) {
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, 1.5), line);
    }
  }
}
