// lib/ui/app_theme.dart
import 'package:flutter/material.dart';

/// Рангҳо ва услуби умумии барнома (равшан ва торик).
class AppColors {
  static const navy = Color(0xff0C447C);
  static const blue = Color(0xff185FA5);
  static const sky = Color(0xffB5D4F4);
  static const gold = Color(0xffFAC775);
  static const urgent = Color(0xffA32D2D);
  static const urgentSoft = Color(0xffF7C1C1);
}

/// Ҷуфти ранг барои кортҳо ва нишонаҳо: замина ва ранги нишона/матн.
class Tone {
  const Tone(this.light, this.lightFg, this.dark, this.darkFg);
  final Color light, lightFg, dark, darkFg;
  Color bg(BuildContext c) => _isDark(c) ? dark : light;
  Color fg(BuildContext c) => _isDark(c) ? darkFg : lightFg;
}

bool _isDark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;

class Tones {
  static const blue = Tone(
    Color(0xffE6F1FB),
    Color(0xff185FA5),
    Color(0xff0C2F52),
    Color(0xff85B7EB),
  );
  static const teal = Tone(
    Color(0xffE1F5EE),
    Color(0xff0F6E56),
    Color(0xff0A3A2E),
    Color(0xff5DCAA5),
  );
  static const amber = Tone(
    Color(0xffFAEEDA),
    Color(0xff854F0B),
    Color(0xff3E2A08),
    Color(0xffEF9F27),
  );
  static const purple = Tone(
    Color(0xffEEEDFE),
    Color(0xff534AB7),
    Color(0xff28245A),
    Color(0xffAFA9EC),
  );
  static const coral = Tone(
    Color(0xffFAECE7),
    Color(0xff993C1D),
    Color(0xff47200F),
    Color(0xffF0997B),
  );
  static const red = Tone(
    Color(0xffFCEBEB),
    Color(0xffA32D2D),
    Color(0xff4A1616),
    Color(0xffF09595),
  );
}

class AppTheme {
  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.navy,
      brightness: brightness,
      primary: dark ? const Color(0xff85B7EB) : AppColors.navy,
      surface: dark ? const Color(0xff181B21) : Colors.white,
    );
    final radius = BorderRadius.circular(14);
    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Tajik',
      colorScheme: scheme,
      scaffoldBackgroundColor: dark
          ? const Color(0xff101318)
          : const Color(0xffF4F6FA),
      appBarTheme: AppBarTheme(
        backgroundColor: dark
            ? const Color(0xff101318)
            : const Color(0xffF4F6FA),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: 'Tajik',
          fontSize: 19,
          fontWeight: FontWeight.w800,
          color: scheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: scheme.outlineVariant.withValues(alpha: .5)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: dark ? AppColors.blue : AppColors.navy,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 46),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 44),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant.withValues(alpha: .5),
        space: 1,
      ),
    );
  }
}
