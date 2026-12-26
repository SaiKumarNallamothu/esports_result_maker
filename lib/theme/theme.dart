import 'package:flutter/material.dart';

/// Colours lifted from the app icon: near-black metal and one hot yellow.
/// Yellow means "do this next" or "selected", nothing else.
class AppColors {
  static const background = Color(0xFF0B0B0D);
  static const surface = Color(0xFF151518);
  static const raised = Color(0xFF1E1E23);
  static const line = Color(0xFF303038);
  static const text = Color(0xFFF6F5F1);
  static const muted = Color(0xFFA3A3AD);
  static const accent = Color(0xFFFFC61A);
  static const onAccent = Color(0xFF14110A);
  static const success = Color(0xFF4CCB8B);
  static const danger = Color(0xFFFF6A5E);
}

class AppFonts {
  static const body = 'Barlow';
  static const display = 'BarlowCondensed';
}

class AppText {
  static const _tabular = [FontFeature.tabularFigures()];

  static const screenTitle = TextStyle(
    fontFamily: AppFonts.display,
    fontSize: 24,
    fontWeight: FontWeight.w800,
    color: AppColors.text,
    height: 1.1,
  );
  static const cardTitle = TextStyle(
    fontFamily: AppFonts.display,
    fontSize: 26,
    fontWeight: FontWeight.w800,
    color: AppColors.text,
    height: 1.05,
  );
  static const section = TextStyle(
    fontFamily: AppFonts.display,
    fontSize: 20,
    fontWeight: FontWeight.w700,
    color: AppColors.text,
    height: 1.15,
  );
  static const name = TextStyle(
    fontFamily: AppFonts.display,
    fontSize: 19,
    fontWeight: FontWeight.w700,
    color: AppColors.text,
    height: 1.15,
  );
  static const number = TextStyle(
    fontFamily: AppFonts.display,
    fontSize: 22,
    fontWeight: FontWeight.w800,
    color: AppColors.text,
    fontFeatures: _tabular,
    height: 1.1,
  );
  static const button = TextStyle(
    fontFamily: AppFonts.display,
    fontSize: 18,
    fontWeight: FontWeight.w700,
    height: 1.15,
  );
  static const body = TextStyle(
    fontFamily: AppFonts.body,
    fontSize: 15,
    color: AppColors.text,
    height: 1.4,
  );
  static const small = TextStyle(
    fontFamily: AppFonts.body,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    color: AppColors.muted,
    height: 1.35,
  );
}

/// The clipped top-right / bottom-left corner used on every panel and button.
BeveledRectangleBorder cutCorner(double cut, {Color? color, double width = 1}) {
  return BeveledRectangleBorder(
    borderRadius: BorderRadius.only(
      topRight: Radius.circular(cut),
      bottomLeft: Radius.circular(cut),
    ),
    side: color == null
        ? BorderSide.none
        : BorderSide(color: color, width: width),
  );
}

class AppTheme {
  static ThemeData get dark {
    const scheme = ColorScheme.dark(
      primary: AppColors.accent,
      onPrimary: AppColors.onAccent,
      secondary: AppColors.accent,
      onSecondary: AppColors.onAccent,
      surface: AppColors.surface,
      onSurface: AppColors.text,
      onSurfaceVariant: AppColors.muted,
      outline: AppColors.line,
      outlineVariant: AppColors.line,
      error: AppColors.danger,
    );

    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: BorderSide(color: color, width: width),
        );

    return ThemeData(
      brightness: Brightness.dark,
      colorScheme: scheme,
      fontFamily: AppFonts.body,
      scaffoldBackgroundColor: AppColors.background,
      dividerColor: AppColors.line,
      splashFactory: InkRipple.splashFactory,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleSpacing: 4,
        titleTextStyle: AppText.screenTitle,
        iconTheme: IconThemeData(color: AppColors.text),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        hintStyle: AppText.body.copyWith(color: AppColors.muted),
        labelStyle: AppText.body.copyWith(color: AppColors.muted),
        floatingLabelStyle: AppText.body.copyWith(color: AppColors.accent),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: border(AppColors.line),
        enabledBorder: border(AppColors.line),
        focusedBorder: border(AppColors.accent, 1.5),
        errorBorder: border(AppColors.danger),
        focusedErrorBorder: border(AppColors.danger, 1.5),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.accent,
          foregroundColor: AppColors.onAccent,
          disabledBackgroundColor: AppColors.raised,
          disabledForegroundColor: AppColors.muted,
          minimumSize: const Size(64, 50),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          shape: cutCorner(10),
          textStyle: AppText.button,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.text,
          minimumSize: const Size(64, 50),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          side: const BorderSide(color: AppColors.line),
          shape: cutCorner(10),
          textStyle: AppText.button,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.text,
          minimumSize: const Size(48, 48),
          textStyle: AppText.button.copyWith(fontSize: 17),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: AppColors.accent,
        foregroundColor: AppColors.onAccent,
        elevation: 3,
        shape: cutCorner(12),
        extendedTextStyle: AppText.button,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: AppColors.raised,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: const BorderSide(color: AppColors.line),
        ),
        textStyle: AppText.body,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.raised,
        surfaceTintColor: Colors.transparent,
        shape: cutCorner(18, color: AppColors.line),
        titleTextStyle: AppText.screenTitle,
        contentTextStyle: AppText.body.copyWith(color: AppColors.muted),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: AppColors.line,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.raised,
        contentTextStyle: AppText.body,
        actionTextColor: AppColors.accent,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: const BorderSide(color: AppColors.line),
        ),
      ),
    );
  }

  /// Badge colours for teams without a logo. All carry white text.
  static const List<Color> _teamColors = [
    Color(0xFFC8372D),
    Color(0xFF2A6FC9),
    Color(0xFF1F8A55),
    Color(0xFFB0670B),
    Color(0xFF7B4BC4),
    Color(0xFF14808A),
    Color(0xFFC03A78),
    Color(0xFF566273),
  ];

  static Color teamColor(String name) {
    if (name.isEmpty) return _teamColors.first;
    // Order-sensitive, so "Team 12" and "Team 21" differ.
    // Case-blind: tables print names in capitals.
    final hash = name.toUpperCase().codeUnits.fold(7, (a, b) => (a * 31 + b) & 0x3fffffff);
    return _teamColors[(hash ^ (hash >> 9)) % _teamColors.length];
  }

  /// "Team Soul" is TS, "Team 12" is T12, "GodLike" is GO.
  static String teamInitials(String name) {
    final words =
        name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.isEmpty) return '?';
    final first = words.first.characters;
    if (words.length == 1) return first.take(2).toString().toUpperCase();
    final last = words.last;
    if (RegExp(r'^\d{1,2}$').hasMatch(last)) {
      return '${first.first}$last'.toUpperCase();
    }
    return '${first.first}${words[1].characters.first}'.toUpperCase();
  }
}
