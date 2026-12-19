import 'package:flutter/material.dart';

import 'greencare_motion.dart';

/// ألوان ومسافات الواجهة المستمدة من هوية GreenCare المعتمدة.
abstract final class GreenCareTokens {
  static const brand = Color(0xFF08724C);
  static const ink = Color(0xFF142821);
  static const canvas = Color(0xFFF4F7F5);
  static const tint = Color(0xFFE5F5EC);
  static const border = Color(0xFFE2EAE5);
  static const sidebarWidth = 236.0;
  static const topBarHeight = 72.0;
  static const cardRadius = 12.0;
}

/// يضبط السمات المشتركة دون تغيير منطق المستودعات أو صلاحياتها.
abstract final class GreenCareTheme {
  static ThemeData create(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final ink = isDark ? const Color(0xFFEAF7EF) : GreenCareTokens.ink;
    final muted = isDark ? const Color(0xFFB2C7BB) : const Color(0xFF52645D);
    final scheme =
        ColorScheme.fromSeed(
          seedColor: GreenCareTokens.brand,
          brightness: brightness,
        ).copyWith(
          primary: isDark ? const Color(0xFF8CDBB6) : GreenCareTokens.brand,
          onSurface: ink,
          onSurfaceVariant: muted,
          surface: isDark ? const Color(0xFF182C23) : Colors.white,
          primaryContainer: isDark
              ? const Color(0xFF234A38)
              : GreenCareTokens.tint,
          outlineVariant: isDark
              ? const Color(0xFF354B40)
              : GreenCareTokens.border,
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
      scaffoldBackgroundColor: isDark
          ? const Color(0xFF102019)
          : GreenCareTokens.canvas,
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
        color: scheme.surface,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: scheme.outlineVariant),
          borderRadius: BorderRadius.circular(GreenCareTokens.cardRadius),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 44),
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
        fillColor: scheme.surface,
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
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 68,
        backgroundColor: scheme.surface,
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
        backgroundColor: scheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
