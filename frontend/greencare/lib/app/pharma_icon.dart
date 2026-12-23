import 'package:flutter/material.dart';

import 'pharma_motion_tokens.dart';

/// رموز دلالية هادئة تشبه المرجع: نفس شكل الإجراء، مع لون السياق وبدون صور زخرفية.
class PharmaIcon extends StatelessWidget {
  const PharmaIcon(
    this.icon, {
    this.size,
    this.color,
    this.semanticLabel,
    this.textDirection,
    super.key,
  }) : _google = false;
  const PharmaIcon.google({this.size, this.semanticLabel, super.key})
    : icon = null,
      color = null,
      textDirection = null,
      _google = true;
  final bool _google;
  final IconData? icon;
  final double? size;
  final Color? color;
  final String? semanticLabel;
  final TextDirection? textDirection;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final extent = size ?? theme.size ?? 24;
    // نحافظ على ألوان حالات التحذير/التحديد وشفافية الزر المعطّل من IconTheme.
    return Semantics(
      label: semanticLabel,
      image: semanticLabel != null,
      child: ExcludeSemantics(
        child: SizedBox(
          width: extent,
          height: extent,
          child: _google
              ? Image.asset(
                  'assets/brand/google-g.png',
                  width: extent,
                  height: extent,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.high,
                  excludeFromSemantics: true,
                )
              : Icon(
                  icon,
                  size: extent,
                  color: color,
                  textDirection: textDirection,
                ),
        ),
      ),
    );
  }
}

/// يعرض فعل تغيير الثيم القادم مع احترام تقليل الحركة.
class PharmaThemeIcon extends StatelessWidget {
  const PharmaThemeIcon({super.key});
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return AnimatedSwitcher(
      duration: GreenCareMotion.duration(context, GreenCareMotion.quick),
      switchInCurve: GreenCareMotion.curve,
      switchOutCurve: GreenCareMotion.curve,
      child: PharmaIcon(
        dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
        key: ValueKey(dark),
      ),
    );
  }
}
