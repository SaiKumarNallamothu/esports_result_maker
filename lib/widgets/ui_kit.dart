import 'dart:io';

import 'package:flutter/material.dart';
import '../data/game_info.dart';
import '../data/models.dart';
import '../theme/theme.dart';

/// A panel with the app's clipped corners. Tappable when [onTap] is set.
class Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color color;
  final Color borderColor;
  final double cut;

  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.color = AppColors.surface,
    this.borderColor = AppColors.line,
    this.cut = 14,
  });

  @override
  Widget build(BuildContext context) {
    final shape = cutCorner(cut, color: borderColor);
    return Material(
      color: color,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        customBorder: shape,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// A selectable option: chips, tiles and pills all use this.
class SelectTile extends StatelessWidget {
  final bool selected;
  final VoidCallback? onTap;
  final Widget child;
  final EdgeInsetsGeometry padding;
  final String? semanticLabel;

  const SelectTile({
    super.key,
    required this.selected,
    required this.onTap,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    this.semanticLabel,
  });

  static Color foreground(bool selected) =>
      selected ? AppColors.onAccent : AppColors.text;

  @override
  Widget build(BuildContext context) {
    final shape = cutCorner(
      8,
      color: selected ? AppColors.accent : AppColors.line,
    );
    return Semantics(
      button: true,
      selected: selected,
      label: semanticLabel,
      child: Material(
        color: selected ? AppColors.accent : AppColors.surface,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          customBorder: shape,
          child: Padding(
            padding: padding,
            child: DefaultTextStyle.merge(
              style: AppText.button.copyWith(
                fontSize: 17,
                color: foreground(selected),
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

class GameTag extends StatelessWidget {
  final String gameId;
  const GameTag(this.gameId, {super.key});

  @override
  Widget build(BuildContext context) {
    final game = GameInfo.of(gameId);
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 2, 10, 3),
      decoration: ShapeDecoration(color: game.color, shape: cutCorner(5)),
      child: Text(
        game.label,
        style: AppText.button.copyWith(
          fontSize: 14,
          color: AppColors.onAccent,
        ),
      ),
    );
  }
}

/// Team logo, or initials on a steady per-team colour.
class TeamBadge extends StatelessWidget {
  final String name;
  final String? logoPath;
  final double size;
  final OutlinedBorder shape;

  const TeamBadge({
    super.key,
    required this.name,
    this.logoPath,
    this.size = 40,
    this.shape = const CircleBorder(),
  });

  TeamBadge.of(Team team, {super.key, this.size = 40})
      : name = team.name,
        logoPath = team.logoPath,
        shape = const CircleBorder();

  @override
  Widget build(BuildContext context) {
    final initials = Container(
      color: AppTheme.teamColor(name),
      alignment: Alignment.center,
      child: Padding(
        padding: EdgeInsets.all(size * 0.14),
        child: FittedBox(
          child: Text(
            AppTheme.teamInitials(name),
            style: TextStyle(
              fontFamily: AppFonts.display,
              fontSize: size * 0.44,
              height: 1,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
    return SizedBox.square(
      dimension: size,
      child: ClipPath(
        clipper: ShapeBorderClipper(shape: shape),
        child: logoPath == null
            ? initials
            : Image.file(
                File(logoPath!),
                fit: BoxFit.cover,
                cacheWidth: (size * 3).round(),
                errorBuilder: (_, _, _) => initials,
              ),
      ),
    );
  }
}

/// One slanted segment per match, filled as matches are played.
class MatchProgress extends StatelessWidget {
  final int played;
  final int total;
  const MatchProgress({super.key, required this.played, required this.total});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$played of $total matches played',
      child: SizedBox(
        height: 8,
        width: double.infinity,
        child: CustomPaint(painter: _ProgressPainter(played, total)),
      ),
    );
  }
}

class _ProgressPainter extends CustomPainter {
  final int played;
  final int total;
  _ProgressPainter(this.played, this.total);

  @override
  void paint(Canvas canvas, Size size) {
    // Past 20 matches single segments are too thin to read, so use 20 steps.
    final count = total.clamp(1, 20);
    final filled = total == 0 ? 0 : (played / total * count).floor();
    const gap = 3.0;
    const slant = 4.0;
    final width = (size.width - slant - gap * (count - 1)) / count;
    for (var i = 0; i < count; i++) {
      final x = i * (width + gap);
      canvas.drawPath(
        Path()
          ..moveTo(x + slant, 0)
          ..lineTo(x + slant + width, 0)
          ..lineTo(x + width, size.height)
          ..lineTo(x, size.height)
          ..close(),
        Paint()..color = i < filled ? AppColors.accent : AppColors.line,
      );
    }
  }

  @override
  bool shouldRepaint(_ProgressPainter old) =>
      old.played != played || old.total != total;
}

/// The diagonal slashes from the app icon, for headers and empty states.
class SlashPainter extends CustomPainter {
  final Color color;
  const SlashPainter({this.color = AppColors.accent});

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.height;
    void slash(double x, double width, double alpha) {
      canvas.drawPath(
        Path()
          ..moveTo(size.width - x, 0)
          ..lineTo(size.width - x + width, 0)
          ..lineTo(size.width - x + width - unit * 0.8, unit)
          ..lineTo(size.width - x - unit * 0.8, unit)
          ..close(),
        Paint()..color = color.withValues(alpha: alpha),
      );
    }

    canvas.clipRect(Offset.zero & size);
    slash(unit * 0.15, unit * 0.3, 0.16);
    slash(unit * 0.32, unit * 0.06, 0.3);
    slash(unit * 0.62, unit * 0.16, 0.08);
  }

  @override
  bool shouldRepaint(SlashPainter old) => old.color != color;
}

/// A number with minus and plus buttons that can also be typed into.
class CountField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;
  final double buttonSize;

  const CountField({
    super.key,
    required this.controller,
    required this.label,
    required this.onChanged,
    this.min = 0,
    this.max = 999,
    this.buttonSize = 44,
  });

  int get _value => int.tryParse(controller.text) ?? min;

  void _set(int value) {
    final next = value.clamp(min, max);
    controller.text = '$next';
    onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    Widget button(IconData icon, String action, int step) => IconButton(
          icon: Icon(icon, size: 20),
          tooltip: '$action $label',
          color: AppColors.text,
          constraints: BoxConstraints.tightFor(
            width: buttonSize,
            height: buttonSize,
          ),
          padding: EdgeInsets.zero,
          onPressed: () => _set(_value + step),
        );

    return Container(
      decoration: BoxDecoration(
        color: AppColors.raised,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          button(Icons.remove, 'Decrease', -1),
          SizedBox(
            width: 40,
            child: Semantics(
              label: label,
              child: TextField(
                controller: controller,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                style: AppText.number,
                decoration: const InputDecoration(
                  filled: false,
                  isDense: true,
                  hintText: '0',
                  contentPadding: EdgeInsets.symmetric(vertical: 8),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
                onTap: () => controller.selection = TextSelection(
                  baseOffset: 0,
                  extentOffset: controller.text.length,
                ),
                onChanged: (text) =>
                    onChanged((int.tryParse(text) ?? min).clamp(min, max)),
              ),
            ),
          ),
          button(Icons.add, 'Increase', 1),
        ],
      ),
    );
  }
}

/// Fixed action area at the bottom of a screen.
class BottomActions extends StatelessWidget {
  final Widget child;
  final bool safeArea;
  const BottomActions({super.key, required this.child, this.safeArea = true});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: SafeArea(
        top: false,
        bottom: safeArea,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: SizedBox(width: double.infinity, child: child),
            ),
          ),
        ),
      ),
    );
  }
}

/// Scrolls its horizontal list so this child starts in view.
class StartInView extends StatefulWidget {
  final bool enabled;
  final Widget child;
  const StartInView({super.key, required this.enabled, required this.child});

  @override
  State<StartInView> createState() => _StartInViewState();
}

class _StartInViewState extends State<StartInView> {
  @override
  void initState() {
    super.initState();
    _reveal();
  }

  @override
  void didUpdateWidget(StartInView old) {
    super.didUpdateWidget(old);
    if (widget.enabled && !old.enabled) _reveal();
  }

  void _reveal() {
    if (!widget.enabled) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final list = Scrollable.maybeOf(context, axis: Axis.horizontal);
      final box = context.findRenderObject();
      if (list != null && box != null) {
        list.position.ensureVisible(box, alignment: 0.5);
      }
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Bottom sheet with a title, sized to its content and clear of the keyboard.
Future<T?> showAppSheet<T>(
  BuildContext context, {
  required String title,
  required WidgetBuilder builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: const BoxConstraints(maxWidth: 600),
    builder: (context) => Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 +
            MediaQuery.viewInsetsOf(context).bottom +
            MediaQuery.viewPaddingOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: AppText.screenTitle),
            const SizedBox(height: 16),
            builder(context),
          ],
        ),
      ),
    ),
  );
}

/// Asks before something destructive. Resolves to true only on confirm.
Future<bool> confirmDestructive(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
          onPressed: () => Navigator.pop(context, true),
          child: Text(action),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}

/// Asks for one line of text. Resolves to null if dismissed.
Future<String?> askForText(
  BuildContext context, {
  required String title,
  required String label,
  required String action,
  String initial = '',
  List<String> taken = const [],
  bool number = false,
}) {
  return showAppSheet<String>(
    context,
    title: title,
    builder: (_) => _TextPrompt(
      label: label,
      action: action,
      initial: initial,
      taken: taken,
      number: number,
    ),
  );
}

class _TextPrompt extends StatefulWidget {
  final String label;
  final String action;
  final String initial;
  final List<String> taken;
  final bool number;

  const _TextPrompt({
    required this.label,
    required this.action,
    required this.initial,
    required this.taken,
    required this.number,
  });

  @override
  State<_TextPrompt> createState() => _TextPromptState();
}

class _TextPromptState extends State<_TextPrompt> {
  late final _text = TextEditingController(text: widget.initial);
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _submit() {
    final value = _text.text.trim();
    final error = widget.number
        ? ((int.tryParse(value) ?? 0) > 0 ? null : 'Enter a number above zero')
        : value.isEmpty
            ? 'Enter a name'
            : widget.taken.contains(value)
                ? 'That name is already used'
                : null;
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.pop(context, value);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _text,
          autofocus: true,
          style: AppText.body,
          keyboardType: widget.number ? TextInputType.number : null,
          textCapitalization: TextCapitalization.words,
          onSubmitted: (_) => _submit(),
          decoration: InputDecoration(
            labelText: widget.label,
            errorText: _error,
          ),
        ),
        const SizedBox(height: 16),
        FilledButton(onPressed: _submit, child: Text(widget.action)),
      ],
    );
  }
}
