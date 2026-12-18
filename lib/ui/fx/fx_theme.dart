// lib/ui/fx/fx_theme.dart
import 'package:flutter/material.dart';
import '../app_theme.dart';
import 'fx_colors.dart';

/// Мавзӯи «Liquid Glass» барои саҳифаҳои Намунаҳо ва Видео:
/// заминаи торики зинда, кортҳои шишагӣ ва ҳошияҳои нимшаффоф.
ThemeData fxGlassTheme() {
  final base = AppTheme.dark;
  const glass = Color(0x14FFFFFF); // 8% сафед — «шиша»
  const glassHigh = Color(0x1FFFFFFF); // 12%
  const line = Color(0x2EFFFFFF); // 18% — ҳошия
  final scheme = base.colorScheme.copyWith(
    primary: Fx.sky,
    onPrimary: Fx.deepSpace,
    secondary: Fx.cyan,
    surface: glass,
    onSurface: Fx.crystal,
    onSurfaceVariant: Fx.titanium,
    surfaceContainerHighest: const Color(0x0DFFFFFF),
    outline: line,
    outlineVariant: line,
  );
  final radius = BorderRadius.circular(14);
  return base.copyWith(
    colorScheme: scheme,
    scaffoldBackgroundColor: Colors.transparent,
    canvasColor: const Color(0xff0A1A33),
    cardTheme: CardThemeData(
      elevation: 0,
      color: glass,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: line),
      ),
    ),
    inputDecorationTheme: base.inputDecorationTheme.copyWith(
      fillColor: glass,
      hintStyle: const TextStyle(color: Fx.titanium),
      prefixIconColor: Fx.titanium,
      border: OutlineInputBorder(
        borderRadius: radius,
        borderSide: const BorderSide(color: line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: const BorderSide(color: line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: const BorderSide(color: Fx.cyan, width: 1.4),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: glass,
      selectedColor: const Color(0x3300E5FF),
      side: const BorderSide(color: line),
      labelStyle: const TextStyle(color: Fx.crystal, fontFamily: 'Tajik'),
      checkmarkColor: Fx.cyan,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: Fx.electric,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 46),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Fx.crystal,
        side: const BorderSide(color: line),
        backgroundColor: glass,
        minimumSize: const Size(0, 44),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: Fx.cyan),
    ),
    listTileTheme: const ListTileThemeData(
      textColor: Fx.crystal,
      iconColor: Fx.titanium,
    ),
    dividerTheme: const DividerThemeData(color: line, space: 1),
    expansionTileTheme: const ExpansionTileThemeData(
      backgroundColor: glassHigh,
      collapsedBackgroundColor: glass,
      iconColor: Fx.cyan,
      collapsedIconColor: Fx.titanium,
      textColor: Fx.crystal,
      collapsedTextColor: Fx.crystal,
    ),
    textTheme: base.textTheme.apply(
      bodyColor: Fx.crystal,
      displayColor: Fx.crystal,
    ),
    iconTheme: const IconThemeData(color: Fx.titanium),
  );
}

/// Мавзӯи умумии барнома: ҳамаи саҳифаҳо (ҳатто саҳифаҳои кушодашаванда,
/// равзанаҳо ва менюҳо) бо ҳамон рангҳои торики «Liquid Glass».
ThemeData fxAppTheme() {
  const panel = Color(0xff0B1E3A); // рангҳои равзанаҳо ва менюҳо
  final glass = fxGlassTheme();
  return glass.copyWith(
    scaffoldBackgroundColor: Fx.deepSpace,
    canvasColor: panel,
    appBarTheme: glass.appBarTheme.copyWith(
      backgroundColor: Fx.deepSpace,
      foregroundColor: Fx.crystal,
      surfaceTintColor: Colors.transparent,
      iconTheme: const IconThemeData(color: Fx.crystal),
      titleTextStyle: const TextStyle(
        fontFamily: 'Tajik',
        fontSize: 19,
        fontWeight: FontWeight.w800,
        color: Fx.crystal,
      ),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: panel,
      surfaceTintColor: Colors.transparent,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: panel,
      surfaceTintColor: Colors.transparent,
    ),
    popupMenuTheme: const PopupMenuThemeData(
      color: panel,
      surfaceTintColor: Colors.transparent,
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: Color(0xff12305A),
      contentTextStyle: TextStyle(color: Fx.crystal, fontFamily: 'Tajik'),
      behavior: SnackBarBehavior.floating,
    ),
  );
}
