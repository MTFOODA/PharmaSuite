import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import 'project_status_page.dart';

/// يهيئ التطبيق باللغات والسمات المتاحة دون تفعيل ميزات غير مكتملة.
class GreenCareApp extends StatelessWidget {
  const GreenCareApp({super.key, this.locale});

  final Locale? locale;

  @override
  Widget build(BuildContext context) {
    const seedColor = Color(0xFF096B4D);
    final lightColors = ColorScheme.fromSeed(seedColor: seedColor);
    final darkColors = ColorScheme.fromSeed(
      seedColor: seedColor,
      brightness: Brightness.dark,
    );

    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context)!.appTitle,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: locale,
      theme: ThemeData(
        colorScheme: lightColors,
        scaffoldBackgroundColor: const Color(0xFFF3F7F4),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: darkColors,
        scaffoldBackgroundColor: const Color(0xFF0D2018),
        useMaterial3: true,
      ),
      home: const ProjectStatusPage(),
    );
  }
}
