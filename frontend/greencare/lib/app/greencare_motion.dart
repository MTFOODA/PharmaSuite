import 'package:flutter/material.dart';

/// قيم حركة مشتركة قابلة للضبط بعد المقارنة البصرية؛ ليست قياسات مؤكدة من Figma.
abstract final class GreenCareMotion {
  static const quick = Duration(milliseconds: 120);
  static const standard = Duration(milliseconds: 220);
  static const expand = Duration(milliseconds: 320);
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

/// انتقال المسار يتبع اتجاه اللغة ويزيل الحركة بالكامل عند طلب تقليلها.
class GreenCarePageTransitions extends PageTransitionsBuilder {
  const GreenCarePageTransitions();
  @override
  Duration get transitionDuration =>
      WidgetsBinding
          .instance
          .platformDispatcher
          .accessibilityFeatures
          .disableAnimations
      ? Duration.zero
      : GreenCareMotion.standard;
  @override
  Duration get reverseTransitionDuration =>
      WidgetsBinding
          .instance
          .platformDispatcher
          .accessibilityFeatures
          .disableAnimations
      ? Duration.zero
      : GreenCareMotion.quick;
  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (GreenCareMotion.reduced(context)) return child;
    final curved = animation.drive(CurveTween(curve: GreenCareMotion.curve));
    final direction = Directionality.of(context) == TextDirection.rtl
        ? -1.0
        : 1.0;
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween(
          begin: Offset(.025 * direction, 0),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}

/// يتجاوز AnimatedSize كلياً عند تقليل الحركة لتجنب إعادة التخطيط أثناء الإطار نفسه.
class GreenCareExpansion extends StatelessWidget {
  const GreenCareExpansion({
    required this.child,
    this.duration = GreenCareMotion.expand,
    this.curve = GreenCareMotion.curve,
    this.alignment = AlignmentDirectional.topStart,
    super.key,
  });
  final Widget child;
  final Duration duration;
  final Curve curve;
  final AlignmentGeometry alignment;
  @override
  Widget build(BuildContext context) => GreenCareMotion.reduced(context)
      ? child
      : AnimatedSize(
          duration: duration,
          curve: curve,
          alignment: alignment,
          child: child,
        );
}

/// نافذة موحّدة للحركة والحاجز وإمكانية إغلاقها، مع المحافظة على عقد showDialog.
Future<T?> showGreenCareDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
  bool useRootNavigator = true,
}) => showDialog<T>(
  context: context,
  useRootNavigator: useRootNavigator,
  barrierDismissible: barrierDismissible,
  animationStyle: AnimationStyle(
    duration: GreenCareMotion.duration(context),
    reverseDuration: GreenCareMotion.duration(context, GreenCareMotion.quick),
    curve: GreenCareMotion.curve,
    reverseCurve: Curves.easeInCubic,
  ),
  builder: builder,
);

/// سطح تفاعلي موحّد للتحويم والتركيز والاختيار دون نبضات أو مؤقتات مستمرة.
class GreenCareMotionSurface extends StatefulWidget {
  const GreenCareMotionSurface({
    required this.child,
    this.selected = false,
    this.onTap,
    this.semanticLabel,
    super.key,
  });
  final Widget child;
  final bool selected;
  final VoidCallback? onTap;
  final String? semanticLabel;
  @override
  State<GreenCareMotionSurface> createState() => _GreenCareMotionSurfaceState();
}

class _GreenCareMotionSurfaceState extends State<GreenCareMotionSurface> {
  bool _hover = false;
  bool _focus = false;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final emphasized = _hover || _focus || widget.selected;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AnimatedContainer(
        duration: GreenCareMotion.duration(context, GreenCareMotion.quick),
        curve: GreenCareMotion.curve,
        decoration: BoxDecoration(
          color: widget.selected ? colors.primaryContainer : colors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: emphasized ? colors.primary : colors.outlineVariant,
            width: 1,
          ),
          boxShadow: _hover && !GreenCareMotion.reduced(context)
              ? [
                  BoxShadow(
                    color: colors.shadow.withValues(alpha: .06),
                    blurRadius: 12,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: widget.onTap,
            onFocusChange: (value) => setState(() => _focus = value),
            child: Semantics(
              label: widget.semanticLabel,
              selected: widget.selected,
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}
