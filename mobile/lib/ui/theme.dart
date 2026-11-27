// Файл: theme-ҳои равшан ва торики Material 3.

import 'package:flutter/material.dart';

/// Палитраи NIGOH 3: чор ранги торики ҳамоҳанг ва ҳамтоёни равшани онҳо.
///
/// Торик: Abyss → Midnight → Dusk → Indigo — ҳар қабат каме равшантар, то
/// кортҳо бе сояи вазнин аз замина ҷудо шаванд. Равшан ҳамон тартибро бо
/// оҳангҳои мулоими кабуду хокистарӣ такрор мекунад.
abstract final class NigohPalette {
  // Торик.
  static const abyss = Color(0xFF080B14);
  static const midnight = Color(0xFF0F1424);
  static const dusk = Color(0xFF171E35);
  static const indigo = Color(0xFF242C4B);
  static const darkPrimary = Color(0xFF8E9DFF);
  static const darkTeal = Color(0xFF52D6C4);
  static const darkText = Color(0xFFE8EBF7);
  static const darkMuted = Color(0xFF98A0BC);

  // Равшан.
  static const mist = Color(0xFFF3F5FB);
  static const paper = Color(0xFFFFFFFF);
  static const cloud = Color(0xFFE9EDF8);
  static const haze = Color(0xFFD9DFEE);
  static const lightPrimary = Color(0xFF4357E0);
  static const lightTeal = Color(0xFF0C9F94);
  static const lightText = Color(0xFF0E1428);
  static const lightMuted = Color(0xFF5B6380);
}

/// Қадами дохилии theme-ҳои равшан ва торики Material 3.
abstract final class NigohTheme {
  static const ink = NigohPalette.lightText;
  static const muted = NigohPalette.lightMuted;
  static const line = NigohPalette.haze;
  static const soft = NigohPalette.mist;
  static const blue = NigohPalette.lightPrimary;

  /// light мантиқи зарурии theme-ҳои равшан ва торики Material 3-ро иҷро мекунад.
  static ThemeData light() => _build(
    ColorScheme.fromSeed(
      seedColor: NigohPalette.lightPrimary,
      primary: NigohPalette.lightPrimary,
      secondary: NigohPalette.lightTeal,
      surface: NigohPalette.paper,
      onSurface: NigohPalette.lightText,
      error: const Color(0xFFE5484D),
    ).copyWith(
      surfaceContainerLowest: NigohPalette.paper,
      surfaceContainerLow: NigohPalette.mist,
      surfaceContainer: NigohPalette.cloud,
      surfaceContainerHigh: NigohPalette.cloud,
      surfaceContainerHighest: NigohPalette.haze,
      outlineVariant: NigohPalette.haze,
      onSurfaceVariant: NigohPalette.lightMuted,
    ),
    scaffold: NigohPalette.mist,
  );

  /// dark мантиқи зарурии theme-ҳои равшан ва торики Material 3-ро иҷро мекунад.
  static ThemeData dark() => _build(
    ColorScheme.fromSeed(
      seedColor: NigohPalette.darkPrimary,
      brightness: Brightness.dark,
      primary: NigohPalette.darkPrimary,
      onPrimary: NigohPalette.abyss,
      secondary: NigohPalette.darkTeal,
      onSecondary: NigohPalette.abyss,
      surface: NigohPalette.midnight,
      onSurface: NigohPalette.darkText,
      error: const Color(0xFFFF7A85),
    ).copyWith(
      surfaceContainerLowest: NigohPalette.abyss,
      surfaceContainerLow: NigohPalette.midnight,
      surfaceContainer: NigohPalette.dusk,
      surfaceContainerHigh: NigohPalette.dusk,
      surfaceContainerHighest: NigohPalette.indigo,
      outlineVariant: NigohPalette.indigo,
      onSurfaceVariant: NigohPalette.darkMuted,
    ),
    scaffold: NigohPalette.abyss,
  );

  /// Widget-и -ро барои мавзӯъ ва рангҳои барнома месозад.
  static ThemeData _build(ColorScheme scheme, {required Color scaffold}) {
    final base = ThemeData(useMaterial3: true, colorScheme: scheme);
    final radius = BorderRadius.circular(16);
    return base.copyWith(
      scaffoldBackgroundColor: scaffold,
      textTheme: base.textTheme.apply(
        bodyColor: scheme.onSurface,
        displayColor: scheme.onSurface,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: scaffold,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: scheme.onSurface,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -.2,
        ),
      ),
      // Равшан: кортҳои сафед бо сояи мулоим ва бе хатти канор; торик: канори нозук.
      cardTheme: CardThemeData(
        color: scheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: scheme.brightness == Brightness.light ? 2 : 0,
        shadowColor: const Color(0xFF1B2559).withValues(alpha: .18),
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: scheme.brightness == Brightness.light
              ? BorderSide.none
              : BorderSide(color: scheme.outlineVariant),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: radius),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      switchTheme: SwitchThemeData(
        trackOutlineColor: WidgetStatePropertyAll(scheme.outlineVariant),
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 1),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: radius),
          side: BorderSide(color: scheme.outlineVariant),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        indicatorColor: scheme.primary.withValues(alpha: .12),
        elevation: 0,
        height: 68,
        // Қадами дохилии theme-ҳои равшан ва торики Material 3.
        labelTextStyle: WidgetStatePropertyAll(
          TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            letterSpacing: -.1,
            color: scheme.onSurface,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        },
      ),
    );
  }
}
