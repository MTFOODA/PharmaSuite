import 'package:flutter/material.dart';

import 'greencare_motion.dart';
import 'pharma_design.dart';

/// ألوان ومسافات الواجهة المستمدة من هوية GreenCare المعتمدة.
abstract final class GreenCareTokens {
  static const brand = Color(0xFF007D63);
  static const ink = Color(0xFF142821);
  static const canvas = Color(0xFFF4F7F5);
  static const tint = Color(0xFFE5F5EC);
  static const border = Color(0xFFE2EAE5);
  static const sidebarWidth = 236.0;
  static const topBarHeight = 64.0;
  static const cardRadius = 18.0;
}

/// يضبط السمات المشتركة دون تغيير منطق المستودعات أو صلاحياتها.
abstract final class GreenCareTheme {
  static ThemeData create(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final visual = isDark ? PharmaVisuals.night : PharmaVisuals.light;
    final ink = isDark ? const Color(0xFFF2F9FF) : const Color(0xFF142F3B);
    final muted = isDark ? const Color(0xFFD0E0EA) : const Color(0xFF415E70);
    final scheme =
        ColorScheme.fromSeed(
          seedColor: GreenCareTokens.brand,
          brightness: brightness,
        ).copyWith(
          primary: isDark ? const Color(0xFF55D6AA) : GreenCareTokens.brand,
          onPrimary: isDark ? const Color(0xFF062A20) : Colors.white,
          onSurface: ink,
          onSurfaceVariant: muted,
          surface: visual.glass,
          surfaceContainerLowest: isDark
              ? const Color(0xFF29475D)
              : const Color(0xFFEDF5FC),
          surfaceContainerLow: isDark
              ? const Color(0xFF2A4A60)
              : const Color(0xFFEAF4FA),
          surfaceContainer: isDark
              ? const Color(0xFF31546A)
              : const Color(0xFFE4F1F8),
          surfaceContainerHigh: isDark
              ? const Color(0xFF385F74)
              : const Color(0xFFDAEBF3),
          surfaceContainerHighest: isDark
              ? const Color(0xFF426E80)
              : const Color(0xFFD2E7F0),
          surfaceTint: Colors.transparent,
          outline: isDark ? const Color(0xFF97BDCC) : const Color(0xFF6C8C9F),
          primaryContainer: isDark
              ? const Color(0xFF206154)
              : const Color(0xFFD2F1E8),
          outlineVariant: isDark
              ? const Color(0xFF6F9CAB)
              : const Color(0xFFB9D4E1),
        );
    final baseText = Typography.material2021().black.apply(
      fontFamily: 'DMSans',
      fontFamilyFallback: const ['NotoSansArabic'],
      bodyColor: ink,
      displayColor: ink,
    );
    return ThemeData(
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: Colors.transparent,
      canvasColor: visual.strongGlass,
      extensions: [visual],
      useMaterial3: true,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: GreenCarePageTransitions(),
          TargetPlatform.iOS: GreenCarePageTransitions(),
          TargetPlatform.windows: GreenCarePageTransitions(),
          TargetPlatform.macOS: GreenCarePageTransitions(),
          TargetPlatform.linux: GreenCarePageTransitions(),
          TargetPlatform.fuchsia: GreenCarePageTransitions(),
        },
      ),
      textTheme: baseText.copyWith(
        headlineMedium: baseText.headlineMedium?.copyWith(
          fontFamily: 'Manrope',
          fontSize: 32,
          height: 1.2,
          fontWeight: FontWeight.w800,
        ),
        headlineSmall: baseText.headlineSmall?.copyWith(
          fontFamily: 'Manrope',
          fontSize: 26,
          height: 1.25,
          fontWeight: FontWeight.w800,
        ),
        titleMedium: baseText.titleMedium?.copyWith(
          fontFamily: 'Manrope',
          fontSize: 17,
          fontWeight: FontWeight.w800,
        ),
        bodyMedium: baseText.bodyMedium?.copyWith(fontSize: 14, height: 1.45),
        labelLarge: baseText.labelLarge?.copyWith(
          fontSize: 14,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: const EdgeInsets.only(bottom: 10),
        color: visual.glass,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: visual.border),
          borderRadius: BorderRadius.circular(GreenCareTokens.cardRadius),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 44),
          backgroundColor: GreenCareTokens.brand,
          foregroundColor: Colors.white,
          elevation: 2,
          shadowColor: visual.shadow,
          side: BorderSide(color: visual.border.withValues(alpha: .3)),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 44),
          foregroundColor: ink,
          side: BorderSide(color: scheme.outlineVariant),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: visual.input,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: scheme.primary, width: 1.5),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 68,
        backgroundColor: visual.sidebar,
        indicatorColor: scheme.primaryContainer,
        labelTextStyle: WidgetStateProperty.all(
          TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: muted),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        thickness: 1,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: visual.strongGlass,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: visual.sidebar,
        foregroundColor: ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: visual.strongGlass,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          side: BorderSide(color: visual.border),
        ),
      ),
      dataTableTheme: DataTableThemeData(
        headingRowColor: WidgetStatePropertyAll(visual.strongGlass),
        dataRowColor: WidgetStatePropertyAll(visual.glass),
        headingTextStyle: baseText.titleSmall?.copyWith(
          color: ink,
          fontWeight: FontWeight.w800,
        ),
        dataTextStyle: baseText.bodyMedium?.copyWith(color: ink),
      ),
    );
  }
}
