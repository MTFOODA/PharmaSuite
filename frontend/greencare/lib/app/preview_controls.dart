import 'package:flutter/material.dart';

/// يربط عناصر المعاينة بإعداداتها المحلية دون توفير صلاحيات إنتاجية.
class PreviewControls extends InheritedWidget {
  const PreviewControls({
    required this.onSwitchExperience,
    required this.onToggleLanguage,
    required this.onToggleTheme,
    required super.child,
    super.key,
  });

  final VoidCallback onSwitchExperience;
  final ValueChanged<Locale> onToggleLanguage;
  final VoidCallback onToggleTheme;

  static PreviewControls? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PreviewControls>();

  @override
  bool updateShouldNotify(PreviewControls oldWidget) =>
      onSwitchExperience != oldWidget.onSwitchExperience ||
      onToggleLanguage != oldWidget.onToggleLanguage ||
      onToggleTheme != oldWidget.onToggleTheme;
}
