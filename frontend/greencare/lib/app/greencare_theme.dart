import 'package:flutter/material.dart';

/// ألوان ومسافات الواجهة المستمدة من هوية GreenCare المعتمدة.
abstract final class GreenCareTokens {
  static const brand = Color(0xFF08724C);
  static const ink = Color(0xFF142821);
  static const canvas = Color(0xFFF4F7F5);
  static const tint = Color(0xFFE5F5EC);
  static const border = Color(0xFFDCE7E1);
  static const sidebarWidth = 236.0;
  static const topBarHeight = 72.0;
  static const cardRadius = 14.0;
}

/// يضبط السمات المشتركة دون تغيير منطق المستودعات أو صلاحياتها.
abstract final class GreenCareTheme {
  static ThemeData create(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final scheme =
        ColorScheme.fromSeed(
          seedColor: GreenCareTokens.brand,
          brightness: brightness,
        ).copyWith(
          primary: isDark ? const Color(0xFF8CDBB6) : GreenCareTokens.brand,
          surface: isDark ? const Color(0xFF182C23) : Colors.white,
          primaryContainer: isDark
              ? const Color(0xFF234A38)
              : GreenCareTokens.tint,
          outlineVariant: isDark
              ? const Color(0xFF385247)
              : GreenCareTokens.border,
        );
    return ThemeData(
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: isDark
          ? const Color(0xFF102019)
          : GreenCareTokens.canvas,
      useMaterial3: true,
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
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }
}
