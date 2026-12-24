import 'package:flutter/material.dart';
import 'package:animations/animations.dart';

import 'pharma_design.dart';
import 'pharma_motion_tokens.dart';
export 'pharma_motion_tokens.dart';

/// قيم حركة مشتركة قابلة للضبط بعد المقارنة البصرية؛ ليست قياسات مؤكدة من Figma.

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
    final slide = SlideTransition(
      position: Tween(
        begin: Offset(.012 * direction, 0),
        end: Offset.zero,
      ).animate(curved),
      child: child,
    );
    // Impeller على Android لا يقبل inherited opacity لبعض محتويات الزجاج؛ حركة مكانية تحافظ على الفلاتر.
    if (Theme.of(context).platform == TargetPlatform.android) return slide;
    return FadeThroughTransition(
      animation: animation,
      secondaryAnimation: secondaryAnimation,
      fillColor: Colors.transparent,
      child: slide,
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
  builder: (context) => PharmaGlassDialog(child: builder(context)),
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
        transform: Matrix4.translationValues(
          0,
          _hover && widget.onTap != null && !GreenCareMotion.reduced(context)
              ? -2
              : 0,
          0,
        ),
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(PharmaVisuals.of(context).radius),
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
        child: PharmaGlassSurface(
          color: widget.selected ? colors.primaryContainer : null,
          shadow: false,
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
      ),
    );
  }
}
