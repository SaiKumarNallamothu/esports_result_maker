import 'dart:io';

import 'package:flutter/material.dart';
import '../../data/brand.dart';
import '../../widgets/ui_kit.dart';
import 'board_data.dart';

/// Every template is drawn on a canvas this wide, whatever the phone, so an
/// export looks the same from any device.
const double boardWidth = 540;

const _tabular = [FontFeature.tabularFigures()];

/// Type and colours for the parts templates share.
class BoardStyle {
  final String font;
  final FontWeight weight;
  final FontStyle fontStyle;

  /// Multiplies every size, since fonts differ a lot in width.
  final double scale;
  final Color text;
  final Color muted;
  final Color head;
  final Color total;
  final Color win;
  final Color group;
  final Color qualified;
  final OutlinedBorder badgeShape;

  const BoardStyle({
    required this.font,
    required this.text,
    required this.muted,
    required this.head,
    required this.total,
    required this.win,
    required this.group,
    required this.qualified,
    this.weight = FontWeight.w700,
    this.fontStyle = FontStyle.normal,
    this.scale = 1,
    this.badgeShape = const CircleBorder(),
  });

  TextStyle type(double size, Color color, {double spacing = 0}) => TextStyle(
        fontFamily: font,
        fontSize: size * scale,
        fontWeight: weight,
        fontStyle: fontStyle,
        letterSpacing: spacing,
        color: color,
        height: 1.15,
        fontFeatures: _tabular,
      );
}

/// Shrinks a headline as the tournament name gets longer.
double fitTitle(String text, double size, {int chars = 14}) {
  final length = text.characters.length;
  return length <= chars ? size : size * (chars / length).clamp(0.55, 1.0);
}

class _Column {
  final String label;
  final double width;
  final String Function(BoardRow) value;
  const _Column(this.label, this.width, this.value);
}

List<_Column> _columns(BoardData data) => [
      if (data.showMatches) _Column('M', 32, (r) => '${r.matches}'),
      _Column('PLACE', 50, (r) => '${r.placement}'),
      _Column(data.killsColumn, 52, (r) => '${r.kills}'),
      if (data.showAdjustment) _Column('+/-', 38, (r) => r.adjustmentText),
    ];

const double _rankWidth = 40;
const double _totalWidth = 58;

/// Column headings that line up with [BoardLine].
class BoardHeadings extends StatelessWidget {
  final BoardData data;
  final BoardStyle style;
  final EdgeInsets padding;
  final double height;

  const BoardHeadings({
    super.key,
    required this.data,
    required this.style,
    this.padding = const EdgeInsets.symmetric(horizontal: 10),
    this.height = 30,
  });

  @override
  Widget build(BuildContext context) {
    final type = style.type(13, style.head, spacing: 0.4);
    Widget cell(String text, double width) => SizedBox(
          width: width,
          child: Text(
            text,
            textAlign: TextAlign.center,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.visible,
            style: type,
          ),
        );
    return Container(
      height: height,
      padding: padding,
      child: Row(
        children: [
          cell('#', _rankWidth),
          const SizedBox(width: 8),
          Expanded(child: Text('TEAM', style: type)),
          for (final column in _columns(data)) cell(column.label, column.width),
          cell('TOTAL', _totalWidth),
        ],
      ),
    );
  }
}

/// One team: rank, logo, name, tags, stats and total.
class BoardLine extends StatelessWidget {
  final BoardData data;
  final BoardRow row;
  final BoardStyle style;
  final double height;
  final EdgeInsets padding;

  /// Replaces the plain rank number.
  final Widget? rank;

  /// Replaces the plain total.
  final Widget? total;
  final double nameSize;

  const BoardLine({
    super.key,
    required this.data,
    required this.row,
    required this.style,
    this.height = 38,
    this.padding = const EdgeInsets.symmetric(horizontal: 10),
    this.rank,
    this.total,
    this.nameSize = 18,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      padding: padding,
      child: Row(
        children: [
          SizedBox(
            width: _rankWidth,
            child: rank ??
                Text(
                  '${row.rank}',
                  textAlign: TextAlign.center,
                  style: style.type(19, style.text),
                ),
          ),
          const SizedBox(width: 8),
          TeamBadge(
            name: row.name,
            logoPath: row.logoPath,
            size: height * 0.7,
            shape: style.badgeShape,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        row.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: style
                            .type(nameSize, style.text, spacing: 0.3)
                            .copyWith(height: row.group == null ? 1.15 : 1),
                      ),
                      if (row.group != null) BoardGroup(row.group!, style.group),
                    ],
                  ),
                ),
                BoardTags(data: data, row: row, style: style),
              ],
            ),
          ),
          const SizedBox(width: 4),
          for (final column in _columns(data))
            SizedBox(
              width: column.width,
              child: Text(
                column.value(row),
                textAlign: TextAlign.center,
                maxLines: 1,
                style: style.type(17, style.muted),
              ),
            ),
          SizedBox(
            width: _totalWidth,
            child: total ??
                Text(
                  '${row.total}',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  style: style.type(21, style.total),
                ),
          ),
        ],
      ),
    );
  }
}

/// The group, small, so it never competes with the team name for width.
class BoardGroup extends StatelessWidget {
  final String group;
  final Color color;
  const BoardGroup(this.group, this.color, {super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      group,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontFamily: 'BarlowCondensed',
        fontSize: 11,
        height: 1.05,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.5,
        color: color,
      ),
    );
  }
}

/// Qualified and win markers that follow a team name.
class BoardTags extends StatelessWidget {
  final BoardData data;
  final BoardRow row;
  final BoardStyle style;
  const BoardTags({
    super.key,
    required this.data,
    required this.row,
    required this.style,
  });

  @override
  Widget build(BuildContext context) {
    Widget tag(String text, Color color, {IconData? icon}) => Container(
          margin: const EdgeInsets.only(left: 5),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1.5),
          decoration: BoxDecoration(
            border: Border.all(color: color, width: 1),
            borderRadius: BorderRadius.circular(3),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 10, color: color),
                const SizedBox(width: 2),
              ],
              Text(
                text,
                style: TextStyle(
                  fontFamily: 'BarlowCondensed',
                  fontSize: 11,
                  height: 1.1,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ],
          ),
        );

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (row.qualified) tag('Q', style.qualified),
        if (row.wins > 0)
          // One match can only be won once, so there is room for the word.
          data.showMatches
              ? tag('${row.wins}', style.win, icon: Icons.emoji_events)
              : tag(data.winLabel, style.win, icon: Icons.emoji_events),
      ],
    );
  }
}

/// Hands the organizer's brand to [BoardCredit], wherever a template puts it.
class BoardBrand extends InheritedWidget {
  final Brand brand;
  const BoardBrand({super.key, required this.brand, required super.child});

  static Brand of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<BoardBrand>()?.brand ??
      const Brand();

  @override
  bool updateShouldNotify(BoardBrand old) => old.brand != brand;
}

/// The foot of every table: the organizer's brand, or else the app's credit.
class BoardCredit extends StatelessWidget {
  final Color color;
  final EdgeInsets padding;
  final TextAlign align;

  /// Set on light boards, so the brand prints dark instead of white.
  final bool onLight;

  /// For templates with a typeface of their own.
  final TextStyle? style;
  const BoardCredit({
    super.key,
    required this.color,
    this.padding = const EdgeInsets.only(top: 16),
    this.align = TextAlign.center,
    this.onLight = false,
    this.style,
  });

  @override
  Widget build(BuildContext context) {
    final brand = BoardBrand.of(context);
    final credit = style ??
        TextStyle(
          fontFamily: 'BarlowCondensed',
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.2,
          color: color,
        );
    if (brand.isEmpty) {
      return Padding(
        padding: padding,
        child: Text(
          'MADE WITH ESPORTS RESULT MAKER',
          textAlign: align,
          style: credit,
        ),
      );
    }
    final strong = onLight ? const Color(0xFF12151C) : Colors.white;
    final logo = brand.logoPath;
    return Padding(
      padding: padding,
      child: Row(
        mainAxisAlignment: align == TextAlign.start
            ? MainAxisAlignment.start
            : MainAxisAlignment.center,
        children: [
          if (logo != null) ...[
            Image.file(
              File(logo),
              height: 44,
              width: 44,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
            const SizedBox(width: 10),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment: logo == null && align != TextAlign.start
                  ? CrossAxisAlignment.center
                  : CrossAxisAlignment.start,
              children: [
                if (brand.name.isNotEmpty)
                  Text(
                    brand.name.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: credit.copyWith(
                      color: strong,
                      fontWeight: FontWeight.w800,
                      fontSize: credit.fontSize! * 1.9,
                      letterSpacing: 0.4,
                      height: 1.15,
                    ),
                  ),
                if (brand.line.isNotEmpty)
                  Text(
                    brand.line,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: credit.copyWith(
                      color: Color.lerp(credit.color, strong, 0.5),
                      fontSize: credit.fontSize! * 1.25,
                      letterSpacing: 0.2,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A parallelogram, the building block of the slanted templates.
class SlantBorder extends OutlinedBorder {
  final double slant;
  const SlantBorder(this.slant, {super.side});

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => Path()
    ..moveTo(rect.left + slant, rect.top)
    ..lineTo(rect.right, rect.top)
    ..lineTo(rect.right - slant, rect.bottom)
    ..lineTo(rect.left, rect.bottom)
    ..close();

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style != BorderStyle.none) {
      canvas.drawPath(getOuterPath(rect), side.toPaint());
    }
  }

  @override
  SlantBorder copyWith({BorderSide? side}) =>
      SlantBorder(slant, side: side ?? this.side);

  @override
  ShapeBorder scale(double t) => SlantBorder(slant * t, side: side.scale(t));
}

/// A painter from a function, for one-off template backgrounds.
class BoardArt extends CustomPainter {
  final void Function(Canvas canvas, Size size) draw;
  const BoardArt(this.draw);

  @override
  void paint(Canvas canvas, Size size) => draw(canvas, size);

  // Art depends only on size, which repaints on its own.
  @override
  bool shouldRepaint(BoardArt old) => false;
}
