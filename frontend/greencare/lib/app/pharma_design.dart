import 'dart:ui' as ui;
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'pharma_motion_tokens.dart';

/// مفردات الزجاج والخلفية موحّدة؛ تغيير الثيم يستوفي الألوان دون منطق أعمال داخل الشاشة.
@immutable
class PharmaVisuals extends ThemeExtension<PharmaVisuals> {
  const PharmaVisuals({
    required this.canvas,
    required this.glass,
    required this.strongGlass,
    required this.border,
    required this.sidebar,
    required this.input,
    required this.shadow,
    required this.mesh,
    required this.dark,
    this.radius = 18,
    this.blur = 12,
  });
  final Color canvas, glass, strongGlass, border, sidebar, input, shadow, mesh;
  final bool dark;
  final double radius, blur;
  static const light = PharmaVisuals(
    canvas: Color(0xFFE5EEF5),
    glass: Color(0xA8F9FDFF),
    strongGlass: Color(0xE3F5FAFE),
    border: Color(0xD9FFFFFF),
    sidebar: Color(0xB8EAF4FC),
    input: Color(0xABF8FCFF),
    shadow: Color(0x20465E78),
    mesh: Color(0xFF7BDBC7),
    dark: false,
  );
  static const night = PharmaVisuals(
    canvas: Color(0xFF38576D),
    glass: Color(0xB3294C60),
    strongGlass: Color(0xED28485D),
    border: Color(0x668FC3D3),
    sidebar: Color(0xCE2A465C),
    input: Color(0xB0234358),
    shadow: Color(0x40203348),
    mesh: Color(0xFF39CBAA),
    dark: true,
  );
  static PharmaVisuals of(BuildContext context) =>
      Theme.of(context).extension<PharmaVisuals>() ??
      (Theme.of(context).brightness == Brightness.dark ? night : light);
  @override
  PharmaVisuals copyWith({
    Color? canvas,
    Color? glass,
    Color? strongGlass,
    Color? border,
    Color? sidebar,
    Color? input,
    Color? shadow,
    Color? mesh,
    bool? dark,
    double? radius,
    double? blur,
  }) => PharmaVisuals(
    canvas: canvas ?? this.canvas,
    glass: glass ?? this.glass,
    strongGlass: strongGlass ?? this.strongGlass,
    border: border ?? this.border,
    sidebar: sidebar ?? this.sidebar,
    input: input ?? this.input,
    shadow: shadow ?? this.shadow,
    mesh: mesh ?? this.mesh,
    dark: dark ?? this.dark,
    radius: radius ?? this.radius,
    blur: blur ?? this.blur,
  );
  @override
  PharmaVisuals lerp(covariant PharmaVisuals? other, double t) => other == null
      ? this
      : PharmaVisuals(
          canvas: Color.lerp(canvas, other.canvas, t)!,
          glass: Color.lerp(glass, other.glass, t)!,
          strongGlass: Color.lerp(strongGlass, other.strongGlass, t)!,
          border: Color.lerp(border, other.border, t)!,
          sidebar: Color.lerp(sidebar, other.sidebar, t)!,
          input: Color.lerp(input, other.input, t)!,
          shadow: Color.lerp(shadow, other.shadow, t)!,
          mesh: Color.lerp(mesh, other.mesh, t)!,
          dark: t < .5 ? dark : other.dark,
          radius: ui.lerpDouble(radius, other.radius, t)!,
          blur: ui.lerpDouble(blur, other.blur, t)!,
        );
}

/// خلفية فنية واحدة تحت كل المسارات؛ الحركة محدودة عند الدخول والثيم وليست حلقة مستمرة.
class PharmaBackground extends StatefulWidget {
  const PharmaBackground({required this.child, this.frame = true, super.key});
  final Widget child;
  final bool frame;
  @override
  State<PharmaBackground> createState() => _PharmaBackgroundState();
}

class _PharmaBackgroundState extends State<PharmaBackground> {
  int? _cachedWidth;
  bool? _cachedDark;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final width =
        (MediaQuery.sizeOf(context).width *
                MediaQuery.devicePixelRatioOf(context))
            .clamp(800, 1800)
            .round();
    final dark = Theme.of(context).brightness == Brightness.dark;
    if (_cachedWidth == width && _cachedDark == dark) return;
    _cachedWidth = width;
    _cachedDark = dark;
    // تحميل الثيمين مسبقًا يمنع فراغ الخلفية عند أول تبديل، مع حد لذاكرة فك الصورة.
    for (final mode in ['light', 'dark']) {
      unawaited(
        precacheImage(
          ResizeImage(
            AssetImage('assets/backgrounds/pharma-$mode.png'),
            width: width,
          ),
          context,
          onError: (Object _, StackTrace? _) {},
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final frame = widget.frame;
    final child = widget.child;
    final visuals = PharmaVisuals.of(context);
    final size = MediaQuery.sizeOf(context);
    final reduced = GreenCareMotion.reduced(context);
    final narrow = size.width < 700;
    final asset =
        'assets/backgrounds/pharma-${visuals.dark ? 'dark' : 'light'}.png';
    return ColoredBox(
      color: visuals.canvas,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: RepaintBoundary(
                  child: AnimatedSwitcher(
                    duration: reduced
                        ? Duration.zero
                        : const Duration(milliseconds: 500),
                    child: SizedBox.expand(
                      key: ValueKey(asset),
                      child: Image.asset(
                        asset,
                        fit: BoxFit.cover,
                        alignment: narrow
                            ? Alignment.centerRight
                            : Alignment.center,
                        cacheWidth:
                            (size.width *
                                    MediaQuery.devicePixelRatioOf(context))
                                .clamp(800, 1800)
                                .round(),
                        filterQuality: FilterQuality.medium,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: reduced
                    ? Duration.zero
                    : const Duration(milliseconds: 1100),
                curve: Curves.easeOutCubic,
                builder: (context, value, _) => DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment(.85 - value * .12, .9 - value * .08),
                      radius: 1.2,
                      colors: [
                        visuals.mesh.withValues(
                          alpha: visuals.dark ? 0.11 : 0.06,
                        ),
                        visuals.canvas.withValues(alpha: .06),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: frame && !narrow
                ? EdgeInsets.all(size.width >= 1000 ? 24 : 8)
                : EdgeInsets.zero,
            child: DecoratedBox(
              decoration: frame
                  ? BoxDecoration(
                      borderRadius: BorderRadius.circular(narrow ? 18 : 24),
                      border: Border.all(color: visuals.border),
                      boxShadow: [
                        BoxShadow(
                          color: visuals.shadow,
                          blurRadius: 28,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    )
                  : const BoxDecoration(),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(frame && !narrow ? 24 : 0),
                child: LayoutBuilder(
                  builder: (context, constraints) => MediaQuery(
                    data: MediaQuery.of(context)
                        .copyWith(size: constraints.biggest),
                    child: BackdropGroup(child: child),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GlassDepth extends InheritedWidget {
  const _GlassDepth({required this.depth, required super.child});
  final int depth;
  static int of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_GlassDepth>()?.depth ?? 0;
  @override
  bool updateShouldNotify(_GlassDepth oldWidget) => depth != oldWidget.depth;
}

/// الزجاج مقصوص ومجمّع؛ الأسطح المتداخلة لا تضيف blur آخر، والموبايل يستعمل قيمة أقل.
class PharmaGlassSurface extends StatelessWidget {
  const PharmaGlassSurface({
    required this.child,
    this.padding = EdgeInsets.zero,
    this.color,
    this.radius,
    this.blur = true,
    this.shadow = true,
    super.key,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final double? radius;
  final bool blur, shadow;
  @override
  Widget build(BuildContext context) {
    final v = PharmaVisuals.of(context);
    final depth = _GlassDepth.of(context);
    final contrast = MediaQuery.maybeOf(context)?.highContrast ?? false;
    final sigma = MediaQuery.sizeOf(context).width < 700 ? 5.0 : v.blur;
    final rounding = BorderRadius.circular(radius ?? v.radius);
    Widget panel = DecoratedBox(
      decoration: BoxDecoration(
        color: contrast ? v.strongGlass.withValues(alpha: 1) : color ?? v.glass,
        borderRadius: rounding,
        border: Border.all(color: v.border),
      ),
      child: Padding(
        padding: padding,
        child: _GlassDepth(depth: depth + 1, child: child),
      ),
    );
    if (blur && depth == 0 && !contrast) {
      panel = BackdropFilter.grouped(
        filter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
        child: panel,
      );
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: rounding,
        boxShadow: shadow
            ? [
                BoxShadow(
                  color: v.shadow.withValues(alpha: v.dark ? 0.20 : 0.09),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      child: ClipRRect(borderRadius: rounding, child: panel),
    );
  }
}

/// يحافظ على عقد Card الأصلي بينما يضيف سطح الزجاج دون تغيير حقول الشاشة أو أفعالها.
class PharmaGlassCard extends StatelessWidget {
  const PharmaGlassCard({
    this.child,
    this.margin,
    this.color,
    this.elevation,
    this.shape,
    this.clipBehavior,
    this.surfaceTintColor,
    this.entranceIndex = 0,
    super.key,
  });
  final Widget? child;
  final EdgeInsetsGeometry? margin;
  final Color? color, surfaceTintColor;
  final double? elevation;
  final ShapeBorder? shape;
  final Clip? clipBehavior;
  final int entranceIndex;
  @override
  Widget build(BuildContext context) => Padding(
    padding:
        margin ??
        Theme.of(context).cardTheme.margin ??
        const EdgeInsets.only(bottom: 12),
    child: PharmaGlassSurface(
      color: color,
      child: PharmaEntrance(
        index: entranceIndex,
        child: Card(
          margin: EdgeInsets.zero,
          elevation: 0,
          color: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          clipBehavior: clipBehavior ?? Clip.antiAlias,
          shape:
              shape ??
              RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(
                  PharmaVisuals.of(context).radius,
                ),
              ),
          child: child,
        ),
      ),
    ),
  );
}

class PharmaGlassSidebar extends StatelessWidget {
  const PharmaGlassSidebar({required this.child, super.key});
  final Widget child;
  @override
  Widget build(BuildContext context) => PharmaGlassSurface(
    radius: 0,
    shadow: false,
    color: PharmaVisuals.of(context).sidebar,
    child: child,
  );
}

class PharmaGlassAppBar extends StatelessWidget implements PreferredSizeWidget {
  const PharmaGlassAppBar({
    this.child,
    this.title,
    this.actions,
    this.height = 64,
    super.key,
  });
  final Widget? child, title;
  final List<Widget>? actions;
  final double height;
  @override
  Size get preferredSize => Size.fromHeight(height);
  @override
  Widget build(BuildContext context) => PharmaGlassSurface(
    radius: 0,
    shadow: false,
    color: PharmaVisuals.of(context).sidebar,
    child:
        child ??
        AppBar(
          toolbarHeight: height,
          backgroundColor: Colors.transparent,
          title: title,
          actions: actions,
        ),
  );
}

/// نافذة واحدة تلتقط الخلفية مرة عند فتح الحوار، مع بقاء AlertDialog وإدارة التركيز كما هي.
class PharmaGlassDialog extends StatelessWidget {
  const PharmaGlassDialog({required this.child, super.key});
  final Widget child;
  @override
  Widget build(BuildContext context) => BackdropGroup(
    child: BackdropFilter(
      filter: ui.ImageFilter.blur(sigmaX: 6, sigmaY: 6),
      child: child,
    ),
  );
}

/// رد فعل ضغط بصري فقط؛ زر Material يحتفظ بالإتاحة والتركيز وأفعال المستخدم الأصلية.
class PharmaGlassButton extends StatefulWidget {
  const PharmaGlassButton({
    required this.onPressed,
    required this.child,
    this.style,
    super.key,
  }) : icon = null;
  const PharmaGlassButton.icon({
    required this.onPressed,
    required Widget label,
    required this.icon,
    this.style,
    super.key,
  }) : child = label;
  final VoidCallback? onPressed;
  final Widget child;
  final Widget? icon;
  final ButtonStyle? style;
  @override
  State<PharmaGlassButton> createState() => _PharmaGlassButtonState();
}

class _PharmaGlassButtonState extends State<PharmaGlassButton> {
  bool _pressed = false;
  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: widget.onPressed == null
        ? null
        : (_) => setState(() => _pressed = true),
    onPointerUp: (_) => setState(() => _pressed = false),
    onPointerCancel: (_) => setState(() => _pressed = false),
    child: AnimatedScale(
      scale: _pressed && !GreenCareMotion.reduced(context) ? 0.98 : 1,
      duration: GreenCareMotion.duration(context, GreenCareMotion.quick),
      child: widget.icon == null
          ? FilledButton(
              onPressed: widget.onPressed,
              style: widget.style,
              child: widget.child,
            )
          : FilledButton.icon(
              onPressed: widget.onPressed,
              style: widget.style,
              icon: widget.icon!,
              label: widget.child,
            ),
    ),
  );
}

/// حقل موحّد يستخدم InputDecorationTheme؛ لا يغيّر التحقق أو سلوك كلمات المرور.
class PharmaGlassInput extends StatelessWidget {
  const PharmaGlassInput({
    this.controller,
    this.initialValue,
    this.enabled,
    this.obscureText = false,
    this.autocorrect = true,
    this.enableSuggestions = true,
    this.autofillHints,
    this.textInputAction,
    this.decoration = const InputDecoration(),
    this.validator,
    this.keyboardType,
    this.onChanged,
    this.onFieldSubmitted,
    this.maxLines = 1,
    this.minLines,
    this.maxLength,
    this.readOnly = false,
    this.onTap,
    this.inputFormatters,
    this.focusNode,
    this.textDirection,
    this.style,
    super.key,
  });
  final TextEditingController? controller;
  final String? initialValue;
  final bool? enabled;
  final bool obscureText, autocorrect, enableSuggestions, readOnly;
  final Iterable<String>? autofillHints;
  final TextInputAction? textInputAction;
  final InputDecoration decoration;
  final FormFieldValidator<String>? validator;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onChanged, onFieldSubmitted;
  final int? maxLines, minLines, maxLength;
  final VoidCallback? onTap;
  final List<TextInputFormatter>? inputFormatters;
  final FocusNode? focusNode;
  final TextDirection? textDirection;
  final TextStyle? style;
  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controller,
    initialValue: initialValue,
    enabled: enabled,
    obscureText: obscureText,
    autocorrect: autocorrect,
    enableSuggestions: enableSuggestions,
    autofillHints: autofillHints,
    textInputAction: textInputAction,
    decoration: decoration,
    validator: validator,
    keyboardType: keyboardType,
    onChanged: onChanged,
    onFieldSubmitted: onFieldSubmitted,
    maxLines: maxLines,
    minLines: minLines,
    maxLength: maxLength,
    readOnly: readOnly,
    onTap: onTap,
    inputFormatters: inputFormatters,
    focusNode: focusNode,
    textDirection: textDirection,
    style: style,
  );
}

/// طبقة أكثف للجداول والأسعار لحفظ وضوح الأرقام فوق الخلفية الدوائية.
class PharmaGlassTable extends StatelessWidget {
  const PharmaGlassTable({required this.child, super.key});
  final Widget child;
  @override
  Widget build(BuildContext context) => PharmaGlassSurface(
    blur: false,
    shadow: false,
    color: PharmaVisuals.of(context).strongGlass,
    child: child,
  );
}

/// دخول متدرج محدود؛ لا مؤقتات مستمرة وتُلغى الحركة بالكامل عند طلب تقليلها.
class PharmaEntrance extends StatelessWidget {
  const PharmaEntrance({required this.child, this.index = 0, super.key});
  final Widget child;
  final int index;
  @override
  Widget build(BuildContext context) => GreenCareMotion.reduced(context)
      ? child
      : TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: Duration(milliseconds: 320 + index.clamp(0, 8) * 32),
          curve: Interval(
            index.clamp(0, 8) * .035,
            1,
            curve: Curves.easeOutCubic,
          ),
          child: child,
          builder: (context, value, child) {
            final translated = Transform.translate(
              offset: Offset(0, 8 * (1 - value)),
              child: child,
            );
            // مسار Android المجرب على الجهاز يتجنب نشر alpha داخل محتوى Impeller الزجاجي.
            return Theme.of(context).platform == TargetPlatform.android
                ? translated
                : Opacity(opacity: value, child: translated);
          },
        );
}

/// تحميل هيكلي يوقف الـticker عند إخفاء الصفحة أو تفعيل reduced motion.
class PharmaSkeleton extends StatefulWidget {
  const PharmaSkeleton({this.lines = 4, super.key});
  final int lines;
  @override
  State<PharmaSkeleton> createState() => _PharmaSkeletonState();
}

class _PharmaSkeletonState extends State<PharmaSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  );
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (GreenCareMotion.reduced(context) ||
        !TickerMode.valuesOf(context).enabled) {
      _controller.stop();
    } else {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < widget.lines; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: FractionallySizedBox(
              widthFactor: i == widget.lines - 1 ? 0.62 : 1,
              alignment: AlignmentDirectional.centerStart,
              child: Container(
                height: i == 0 ? 24 : 16,
                decoration: BoxDecoration(
                  color: c.onSurface.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
      ],
    );
    return Semantics(
      label: Localizations.localeOf(context).languageCode == 'ar'
          ? 'جار التحميل'
          : 'Loading',
      child: ExcludeSemantics(
        child: GreenCareMotion.reduced(context)
            ? content
            : AnimatedBuilder(
                animation: _controller,
                child: content,
                builder: (context, child) => ShaderMask(
                  blendMode: BlendMode.srcATop,
                  shaderCallback: (bounds) => LinearGradient(
                    begin: Alignment(-2 + _controller.value * 4, 0),
                    end: Alignment(-1 + _controller.value * 4, 0),
                    colors: [
                      Colors.transparent,
                      c.surface.withValues(alpha: .3),
                      Colors.transparent,
                    ],
                  ).createShader(bounds),
                  child: child,
                ),
              ),
      ),
    );
  }
}

class PharmaSkeletonPage extends StatelessWidget {
  const PharmaSkeletonPage({super.key});
  @override
  Widget build(BuildContext context) => Center(
    child: SizedBox(
      width: 520,
      child: const PharmaGlassCard(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: PharmaSkeleton(lines: 5),
        ),
      ),
    ),
  );
}
