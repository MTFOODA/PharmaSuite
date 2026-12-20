import 'package:flutter/material.dart';

/// توقيت مركزي للحركة؛ يقلل المسافة والمدة دون افتراض قياسات من صورة ثابتة.
abstract final class GreenCareMotion {
  static const quick = Duration(milliseconds: 140);
  static const standard = Duration(milliseconds: 280);
  static const expand = Duration(milliseconds: 320);
  static const theme = Duration(milliseconds: 420);
  static const curve = Curves.easeOutCubic;
  static bool reduced(BuildContext context) {
    final media = MediaQuery.maybeOf(context);
    return (media?.disableAnimations ??
            WidgetsBinding
                .instance
                .platformDispatcher
                .accessibilityFeatures
                .disableAnimations) ||
        (media?.accessibleNavigation ?? false);
  }

  static Duration duration(BuildContext context, [Duration value = standard]) =>
      reduced(context) ? Duration.zero : value;
}
