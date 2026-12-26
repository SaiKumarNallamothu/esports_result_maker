import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../../theme/theme.dart';
import 'board_data.dart';
import 'board_parts.dart';

/// Templates built around a full stats table.

// ---------------------------------------------------------------------------
// Classic Gold: a double-lined certificate frame with medal ranks.
// ---------------------------------------------------------------------------

class ClassicGoldBoard extends StatelessWidget {
  final BoardData data;
  const ClassicGoldBoard(this.data, {super.key});

  static const _gold = Color(0xFFE3B84A);
  static const _foil = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFFFF0B8), Color(0xFFE3B84A), Color(0xFFA97720)],
  );
  static const _style = BoardStyle(
    font: 'BebasNeue',
    weight: FontWeight.w400,
    scale: 1.08,
    text: Color(0xFFF7F0DE),
    muted: Color(0xFFB9B09A),
    head: Color(0xFF1B1407),
    total: Color(0xFFFFD977),
    win: _gold,
    group: Color(0xFFB9B09A),
    qualified: Color(0xFF7FD6A0),
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(0, -1),
          radius: 1.3,
          colors: [Color(0xFF33270F), Color(0xFF100D08)],
        ),
      ),
      child: CustomPaint(
        painter: BoardArt(_paintFrame),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 30, 20, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ShaderMask(
                shaderCallback: _foil.createShader,
                child: Text(
                  data.title,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'BebasNeue',
                    fontSize: fitTitle(data.title, 60),
                    height: 1.02,
                    letterSpacing: 2,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Expanded(child: _GoldRule()),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Text(
                      data.scope,
                      style: _style.type(22, _style.text, spacing: 3),
                    ),
                  ),
                  const Expanded(child: _GoldRule(flip: true)),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                data.detail,
                textAlign: TextAlign.center,
                style: _style.type(14, _style.muted, spacing: 2),
              ),
              const SizedBox(height: 20),
              DecoratedBox(
                decoration: const BoxDecoration(gradient: _foil),
                child: BoardHeadings(data: data, style: _style),
              ),
              for (final row in data.rows)
                DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: _gold.withValues(alpha: 0.22)),
                    ),
                  ),
                  child: BoardLine(
                    data: data,
                    row: row,
                    style: _style,
                    rank: row.rank <= 3 ? _Medal(row.rank) : null,
                  ),
                ),
              BoardCredit(color: _gold.withValues(alpha: 0.6)),
            ],
          ),
        ),
      ),
    );
  }

  static void _paintFrame(Canvas canvas, Size size) {
    final line = Paint()
      ..color = _gold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final rect = Offset.zero & size;
    canvas.drawRect(rect, line);
    canvas.drawRect(
      rect.deflate(6),
      line
        ..strokeWidth = 0.8
        ..color = _gold.withValues(alpha: 0.55),
    );
    for (final corner in [
      rect.topLeft,
      rect.topRight,
      rect.bottomLeft,
      rect.bottomRight,
    ]) {
      canvas.save();
      canvas.translate(corner.dx, corner.dy);
      canvas.rotate(math.pi / 4);
      final diamond = Rect.fromCenter(
        center: Offset.zero,
        width: 14,
        height: 14,
      );
      canvas.drawRect(diamond, Paint()..color = const Color(0xFF1C160B));
      canvas.drawRect(diamond.deflate(3), Paint()..color = _gold);
      canvas.restore();
    }
  }
}

class _GoldRule extends StatelessWidget {
  final bool flip;
  const _GoldRule({this.flip = false});

  @override
  Widget build(BuildContext context) {
    final colors = [
      ClassicGoldBoard._gold.withValues(alpha: 0),
      ClassicGoldBoard._gold,
    ];
    return Container(
      height: 1.2,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: flip ? colors.reversed.toList() : colors,
        ),
      ),
    );
  }
}

class _Medal extends StatelessWidget {
  final int rank;
  const _Medal(this.rank);

  @override
  Widget build(BuildContext context) {
    final color = const [
      Color(0xFFF2C84B),
      Color(0xFFC9CED6),
      Color(0xFFD08A52),
    ][rank - 1];
    return Center(
      child: Container(
        width: 27,
        height: 27,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        child: Text(
          '$rank',
          style: const TextStyle(
            fontFamily: 'BebasNeue',
            fontSize: 19,
            height: 1.15,
            color: Color(0xFF1B1407),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Arctic Blue: separate armour plates with cyan end caps.
// ---------------------------------------------------------------------------

class ArcticBlueBoard extends StatelessWidget {
  final BoardData data;
  const ArcticBlueBoard(this.data, {super.key});

  static const _cyan = Color(0xFF43E0FF);
  static const _style = BoardStyle(
    font: 'ChakraPetch',
    scale: 0.84,
    text: Color(0xFFF1FAFF),
    muted: Color(0xFFA9C4DA),
    head: Color(0xFF8FB3CE),
    total: Color(0xFF04202E),
    win: Color(0xFFFFD35C),
    group: Color(0xFF8FB3CE),
    qualified: Color(0xFF6BE3A8),
    badgeShape: BeveledRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(7)),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0F3558), Color(0xFF071524)],
        ),
      ),
      child: CustomPaint(
        painter: BoardArt(_paintShards),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 30, 18, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                data.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'ChakraPetch',
                  fontWeight: FontWeight.w700,
                  fontSize: fitTitle(data.title, 48),
                  height: 1.05,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text(data.scope, style: _style.type(20, _cyan)),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      data.detail,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _style.type(17, _style.muted),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              BoardHeadings(data: data, style: _style, padding: EdgeInsets.zero),
              for (final row in data.rows)
                Container(
                  margin: const EdgeInsets.only(bottom: 4),
                  decoration: ShapeDecoration(
                    color: row.rank == 1
                        ? const Color(0xFF1C5A85)
                        : const Color(0xFF123150),
                    shape: cutCorner(9),
                  ),
                  child: BoardLine(
                    data: data,
                    row: row,
                    style: _style,
                    padding: EdgeInsets.zero,
                    rank: Container(
                      alignment: Alignment.center,
                      decoration: ShapeDecoration(
                        color: row.rank <= 3
                            ? _cyan
                            : const Color(0xFF1F4B73),
                        shape: const BeveledRectangleBorder(
                          borderRadius: BorderRadius.only(
                            bottomLeft: Radius.circular(9),
                          ),
                        ),
                      ),
                      child: Text(
                        '${row.rank}',
                        style: _style.type(
                          20,
                          row.rank <= 3 ? _style.total : _style.text,
                        ),
                      ),
                    ),
                    total: Container(
                      alignment: Alignment.center,
                      decoration: const ShapeDecoration(
                        color: _cyan,
                        shape: BeveledRectangleBorder(
                          borderRadius: BorderRadius.only(
                            topRight: Radius.circular(9),
                          ),
                        ),
                      ),
                      child: Text(
                        '${row.total}',
                        style: _style.type(22, _style.total),
                      ),
                    ),
                  ),
                ),
              const BoardCredit(
                color: Color(0xFF7FA3BF),
                padding: EdgeInsets.only(top: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static void _paintShards(Canvas canvas, Size size) {
    final w = size.width;
    void shard(List<Offset> points, double alpha) => canvas.drawPath(
          Path()..addPolygon(points, true),
          Paint()..color = _cyan.withValues(alpha: alpha),
        );
    shard([Offset(w * .55, 0), Offset(w, 0), Offset(w, 190)], .10);
    shard([Offset(w * .78, 0), Offset(w, 0), Offset(w, 90)], .12);
    shard([Offset(0, 120), const Offset(130, 0), Offset.zero], .06);
  }
}

// ---------------------------------------------------------------------------
// Neon Purple: synthwave horizon over glowing outlined rows.
// ---------------------------------------------------------------------------

class NeonPurpleBoard extends StatelessWidget {
  final BoardData data;
  const NeonPurpleBoard(this.data, {super.key});

  static const _pink = Color(0xFFFF4FA3);
  static const _violet = Color(0xFF9A5BFF);
  static const _style = BoardStyle(
    font: 'ChakraPetch',
    weight: FontWeight.w600,
    scale: 0.84,
    text: Color(0xFFFFF3FB),
    muted: Color(0xFFC5B0E6),
    head: Color(0xFFB79BE6),
    total: Color(0xFFFF8CC6),
    win: Color(0xFFFFD36B),
    group: Color(0xFFB79BE6),
    qualified: Color(0xFF6DF0C2),
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF0D041D),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CustomPaint(
            painter: BoardArt(_paintHorizon),
            child: SizedBox(
              height: 236,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 62),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      data.title,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'BebasNeue',
                        fontSize: fitTitle(data.title, 64),
                        height: 1,
                        letterSpacing: 2,
                        color: Colors.white,
                        shadows: const [
                          Shadow(color: _pink, blurRadius: 6),
                          Shadow(color: _pink, blurRadius: 22),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${data.scope}  /  ${data.detail}',
                      textAlign: TextAlign.center,
                      style: _style.type(17, _style.text).copyWith(
                        shadows: const [Shadow(color: _violet, blurRadius: 12)],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                BoardHeadings(data: data, style: _style),
                for (final row in data.rows)
                  Container(
                    margin: const EdgeInsets.only(bottom: 5),
                    padding: const EdgeInsets.all(1.2),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      gradient: LinearGradient(
                        colors: row.rank <= 3
                            ? const [_pink, _violet]
                            : [
                                _violet.withValues(alpha: 0.55),
                                _violet.withValues(alpha: 0.2),
                              ],
                      ),
                      boxShadow: row.rank == 1
                          ? [
                              BoxShadow(
                                color: _pink.withValues(alpha: 0.55),
                                blurRadius: 14,
                              ),
                            ]
                          : null,
                    ),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: row.rank == 1
                            ? const Color(0xFF35104F)
                            : const Color(0xFF150729),
                        borderRadius: BorderRadius.circular(19),
                      ),
                      child: BoardLine(
                        data: data,
                        row: row,
                        style: _style,
                        height: 36,
                      ),
                    ),
                  ),
                const BoardCredit(
                  color: Color(0xFF9C86C2),
                  padding: EdgeInsets.only(top: 10),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static void _paintHorizon(Canvas canvas, Size size) {
    final w = size.width;
    final horizon = size.height - 48;
    canvas.clipRect(Offset.zero & size);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, horizon),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF12052B), Color(0xFF5A1B7E)],
        ).createShader(Rect.fromLTWH(0, 0, w, horizon)),
    );

    // Striped sun, sitting on the horizon.
    final sun = Rect.fromCircle(center: Offset(w / 2, horizon), radius: 150);
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, w, horizon));
    canvas.drawOval(
      sun,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.center,
          colors: [
            const Color(0xFFFFA35C).withValues(alpha: 0.75),
            _pink.withValues(alpha: 0.55),
          ],
        ).createShader(sun),
    );
    for (var i = 0; i < 6; i++) {
      canvas.drawRect(
        Rect.fromLTWH(0, horizon - 14 - i * 20, w, 7 - i.toDouble()),
        Paint()..color = const Color(0xFF4A1670),
      );
    }
    canvas.restore();

    // Perspective floor.
    final grid = Paint()
      ..color = _violet.withValues(alpha: 0.8)
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(0, horizon),
      Offset(w, horizon),
      Paint()
        ..color = _pink
        ..strokeWidth = 2,
    );
    for (var i = -14; i <= 14; i++) {
      canvas.drawLine(
        Offset(w / 2 + i * 22, horizon),
        Offset(w / 2 + i * 74, size.height),
        grid,
      );
    }
    for (final y in const [7.0, 17.0, 31.0]) {
      canvas.drawLine(Offset(0, horizon + y), Offset(w, horizon + y), grid);
    }
  }
}

// ---------------------------------------------------------------------------
// Minimal Light: Swiss layout, hairlines, leader in reverse.
// ---------------------------------------------------------------------------

class MinimalLightBoard extends StatelessWidget {
  final BoardData data;
  const MinimalLightBoard(this.data, {super.key});

  static const _ink = Color(0xFF15161A);
  static const _style = BoardStyle(
    font: 'Barlow',
    weight: FontWeight.w600,
    scale: 0.9,
    text: _ink,
    muted: Color(0xFF6B6E78),
    head: Color(0xFF6B6E78),
    total: _ink,
    win: Color(0xFF9A6A00),
    group: Color(0xFF6B6E78),
    qualified: Color(0xFF1B7F4B),
  );
  static const _leader = BoardStyle(
    font: 'Barlow',
    weight: FontWeight.w600,
    scale: 0.9,
    text: Colors.white,
    muted: Color(0xFFC3C5CC),
    head: Colors.white,
    total: Colors.white,
    win: Color(0xFFFFD35C),
    group: Color(0xFFC3C5CC),
    qualified: Color(0xFF7FE0AC),
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(28, 34, 28, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            data.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Barlow',
              fontWeight: FontWeight.w700,
              fontSize: fitTitle(data.title, 46),
              height: 1.02,
              letterSpacing: -1,
              color: _ink,
            ),
          ),
          const SizedBox(height: 14),
          Container(height: 5, color: _ink),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(data.scope, style: _style.type(15, _ink)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  data.detail,
                  textAlign: TextAlign.end,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _style.type(15, _style.muted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          BoardHeadings(data: data, style: _style, padding: EdgeInsets.zero),
          for (final row in data.rows)
            Container(
              decoration: BoxDecoration(
                color: row.rank == 1 ? _ink : null,
                border: Border(
                  bottom: BorderSide(
                    color: row.rank == 1 ? _ink : const Color(0xFFDFE0E5),
                  ),
                ),
              ),
              child: BoardLine(
                data: data,
                row: row,
                style: row.rank == 1 ? _leader : _style,
                padding: EdgeInsets.zero,
                height: row.rank == 1 ? 46 : 38,
              ),
            ),
          const BoardCredit(
            color: Color(0xFF8A8D96),
            align: TextAlign.start,
            onLight: true,
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Broadcast: slanted lower-third plates on crimson.
// ---------------------------------------------------------------------------

class BroadcastBoard extends StatelessWidget {
  final BoardData data;
  const BroadcastBoard(this.data, {super.key});

  static const _ink = Color(0xFF18090C);
  static const _red = Color(0xFFE0203A);
  static const _style = BoardStyle(
    font: 'BarlowCondensed',
    weight: FontWeight.w800,
    fontStyle: FontStyle.italic,
    scale: 1.08,
    text: _ink,
    muted: Color(0xFF5E4A4E),
    head: Color(0xFFFFD5DA),
    total: Colors.white,
    win: Color(0xFFA35F00),
    group: Color(0xFF5E4A4E),
    qualified: Color(0xFF14784A),
    badgeShape: SlantBorder(5),
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color(0xFFB4142B), Color(0xFF3E0610)],
        ),
      ),
      child: CustomPaint(
        painter: BoardArt(_paintStripes),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 28, 18, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                data.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'BarlowCondensed',
                  fontStyle: FontStyle.italic,
                  fontWeight: FontWeight.w800,
                  fontSize: fitTitle(data.title, 60, chars: 16),
                  height: 0.98,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 5),
                    decoration: const ShapeDecoration(
                      color: Colors.white,
                      shape: SlantBorder(9),
                    ),
                    child: Text(data.scope, style: _style.type(18, _red)),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(left: 12),
                      child: Text(
                        data.detail,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _style.type(17, Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              BoardHeadings(data: data, style: _style, padding: EdgeInsets.zero),
              for (final row in data.rows)
                Container(
                  margin: const EdgeInsets.only(bottom: 4),
                  decoration: const ShapeDecoration(
                    color: Color(0xFFFFF7F5),
                    shape: SlantBorder(11),
                  ),
                  child: BoardLine(
                    data: data,
                    row: row,
                    style: _style,
                    padding: EdgeInsets.zero,
                    rank: Container(
                      alignment: Alignment.center,
                      decoration: ShapeDecoration(
                        color: row.rank <= 3 ? _red : _ink,
                        shape: const SlantBorder(11),
                      ),
                      child: Text(
                        '${row.rank}',
                        style: _style.type(22, Colors.white),
                      ),
                    ),
                    total: Container(
                      alignment: Alignment.center,
                      decoration: const ShapeDecoration(
                        color: _ink,
                        shape: SlantBorder(11),
                      ),
                      child: Text(
                        '${row.total}',
                        style: _style.type(23, Colors.white),
                      ),
                    ),
                  ),
                ),
              const BoardCredit(
                color: Color(0xFFE9A5AE),
                padding: EdgeInsets.only(top: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static void _paintStripes(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    void stripe(double x, double width, double alpha) => canvas.drawPath(
          Path()
            ..moveTo(x, 0)
            ..lineTo(x + width, 0)
            ..lineTo(x + width - size.height * 0.32, size.height)
            ..lineTo(x - size.height * 0.32, size.height)
            ..close(),
          Paint()..color = Colors.white.withValues(alpha: alpha),
        );
    stripe(size.width * .62, 90, .06);
    stripe(size.width * .84, 24, .10);
    stripe(size.width * .93, 150, .05);
  }
}

// ---------------------------------------------------------------------------
// Dropzone: olive field map with contour lines and stencil type.
// ---------------------------------------------------------------------------

class DropzoneBoard extends StatelessWidget {
  final BoardData data;
  const DropzoneBoard(this.data, {super.key});

  static const _sand = Color(0xFFE9DFC0);
  static const _orange = Color(0xFFFF9142);
  static const _style = BoardStyle(
    font: 'BarlowCondensed',
    weight: FontWeight.w700,
    scale: 1.08,
    text: _sand,
    muted: Color(0xFFB9B692),
    head: Color(0xFFB9B692),
    total: _orange,
    win: Color(0xFFFFCB5C),
    group: Color(0xFFB9B692),
    qualified: Color(0xFFA5DB7D),
    badgeShape: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(3)),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF2C321F),
      child: CustomPaint(
        painter: BoardArt(_paintMap),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 40, 28, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                data.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'BlackOpsOne',
                  fontSize: fitTitle(data.title, 46, chars: 15),
                  height: 1.05,
                  color: _sand,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Container(
                    color: _orange,
                    padding: const EdgeInsets.fromLTRB(8, 2, 8, 3),
                    child: Text(
                      data.scope,
                      style: _style.type(17, const Color(0xFF23190D)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      data.detail,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _style.type(17, _style.muted),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              BoardHeadings(data: data, style: _style, padding: EdgeInsets.zero),
              for (final row in data.rows)
                CustomPaint(
                  painter: BoardArt(_paintDashes),
                  child: ColoredBox(
                    color: row.rank <= 3
                        ? const Color(0x33E9DFC0)
                        : const Color(0x00000000),
                    child: BoardLine(
                      data: data,
                      row: row,
                      style: _style,
                      padding: EdgeInsets.zero,
                      rank: Text(
                        '${row.rank}'.padLeft(2, '0'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'BlackOpsOne',
                          fontSize: 19,
                          color: row.rank <= 3 ? _orange : _sand,
                        ),
                      ),
                    ),
                  ),
                ),
              const BoardCredit(color: Color(0xFF9C9A78)),
            ],
          ),
        ),
      ),
    );
  }

  static void _paintDashes(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0x66E9DFC0)
      ..strokeWidth = 1;
    for (var x = 0.0; x < size.width; x += 8) {
      canvas.drawLine(Offset(x, 0), Offset(x + 4, 0), paint);
    }
  }

  static void _paintMap(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final contour = Paint()
      ..color = const Color(0xFFE9DFC0).withValues(alpha: 0.09)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    void hill(Offset center, double seed, int rings) {
      for (var ring = 1; ring <= rings; ring++) {
        final path = Path();
        for (var step = 0; step <= 72; step++) {
          final a = step / 72 * 2 * math.pi;
          final wobble = 1 +
              0.16 * math.sin(a * 2 + seed) +
              0.09 * math.sin(a * 3 + seed * 2);
          final r = ring * 24.0 * wobble;
          final p = center + Offset(math.cos(a) * r * 1.25, math.sin(a) * r);
          step == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
        }
        canvas.drawPath(path, contour);
      }
    }

    hill(Offset(size.width * 0.86, 70), 0.6, 8);
    hill(Offset(size.width * 0.1, size.height * 0.62), 2.1, 8);
    hill(Offset(size.width * 0.9, size.height * 0.95), 4.0, 6);
    canvas.restore();

    // Viewfinder corners.
    final bracket = Paint()
      ..color = _sand
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    final r = (Offset.zero & size).deflate(14);
    const l = 24.0;
    for (final (corner, dx, dy) in [
      (r.topLeft, l, l),
      (r.topRight, -l, l),
      (r.bottomLeft, l, -l),
      (r.bottomRight, -l, -l),
    ]) {
      canvas.drawPath(
        Path()
          ..moveTo(corner.dx + dx, corner.dy)
          ..lineTo(corner.dx, corner.dy)
          ..lineTo(corner.dx, corner.dy + dy),
        bracket,
      );
    }
  }
}

// ---------------------------------------------------------------------------
// Inferno: every row is a heat bar, as long as the team's share of the lead.
// ---------------------------------------------------------------------------

class InfernoBoard extends StatelessWidget {
  final BoardData data;
  const InfernoBoard(this.data, {super.key});

  static const _style = BoardStyle(
    font: 'BarlowCondensed',
    weight: FontWeight.w800,
    scale: 1.08,
    text: Colors.white,
    muted: Color(0xFFFFE3D1),
    head: Color(0xFFFFB48A),
    total: Colors.white,
    win: Color(0xFFFFE27A),
    group: Color(0xFFFFE3D1),
    qualified: Color(0xFFB6F5C9),
  );

  @override
  Widget build(BuildContext context) {
    final best = data.rows.isEmpty ? 0 : data.rows.first.total;
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: [0, 0.4],
          colors: [Color(0xFF7A1C08), Color(0xFF160705)],
        ),
      ),
      child: CustomPaint(
        painter: BoardArt(_paintEmbers),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 32, 18, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Transform(
                transform: Matrix4.skewX(-0.12),
                alignment: Alignment.center,
                child: ShaderMask(
                  shaderCallback: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFFFFF2A8), Color(0xFFFF7A1F)],
                  ).createShader,
                  child: Text(
                    data.title,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Anton',
                      fontSize: fitTitle(data.title, 54),
                      height: 1.15,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${data.scope}  /  ${data.detail}',
                textAlign: TextAlign.center,
                style: _style.type(18, Colors.white, spacing: 0.6),
              ),
              const SizedBox(height: 18),
              BoardHeadings(data: data, style: _style, padding: EdgeInsets.zero),
              for (final row in data.rows)
                Container(
                  margin: const EdgeInsets.only(bottom: 4),
                  color: const Color(0xFF2B0F0A),
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor:
                              best <= 0 ? 0 : (row.total / best).clamp(0.0, 1.0),
                          child: const DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [Color(0xFF8E1F0A), Color(0xFFD4560E)],
                              ),
                            ),
                          ),
                        ),
                      ),
                      BoardLine(
                        data: data,
                        row: row,
                        style: _style,
                        padding: EdgeInsets.zero,
                      ),
                    ],
                  ),
                ),
              const BoardCredit(
                color: Color(0xFFD08E74),
                padding: EdgeInsets.only(top: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static void _paintEmbers(Canvas canvas, Size size) {
    // Fixed seed, so the thumbnail, preview and export all match.
    final random = math.Random(7);
    for (var i = 0; i < 44; i++) {
      final x = random.nextDouble() * size.width;
      final y = math.pow(random.nextDouble(), 1.6) * 230;
      final r = 0.8 + random.nextDouble() * 2.4;
      canvas.save();
      canvas.translate(x, y.toDouble());
      canvas.rotate(0.7);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: r * 3, height: r),
        Paint()
          ..color = Color.lerp(
            const Color(0xFFFF6A1A),
            const Color(0xFFFFE08A),
            random.nextDouble(),
          )!
              .withValues(alpha: 0.15 + random.nextDouble() * 0.35),
      );
      canvas.restore();
    }
  }
}
