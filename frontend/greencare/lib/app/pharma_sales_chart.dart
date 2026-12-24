import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' show DateFormat, NumberFormat;

import 'pharma_motion_tokens.dart';

/// حركة أرقام للعرض فقط؛ الحسابات المالية تظل أعداد قروش صحيحة في النطاق والخادم.
class PharmaAnimatedNumber extends StatelessWidget {
  const PharmaAnimatedNumber({
    required this.value,
    this.money = false,
    this.style,
    super.key,
  });
  final int value;
  final bool money;
  final TextStyle? style;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: value.toDouble()),
    duration: GreenCareMotion.duration(
      context,
      const Duration(milliseconds: 650),
    ),
    curve: Curves.easeOutCubic,
    builder: (_, number, _) {
      final n = number.round();
      final text = money
          ? 'EGP ${NumberFormat('#,##0.00').format(n / 100)}'
          : NumberFormat.decimalPattern().format(n);
      return Semantics(
        label: money ? 'EGP ${(value / 100).toStringAsFixed(2)}' : '$value',
        child: ExcludeSemantics(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
        ),
      );
    },
  );
}

/// رسم مبيعات بقيم الخادم: المؤشر يتبع الماوس/السحب مع إظهار قيمة اليوم الحقيقي.
class PharmaSalesChart extends StatefulWidget {
  const PharmaSalesChart({
    required this.values,
    required this.dates,
    super.key,
  });
  final List<int> values;
  final List<DateTime> dates;
  @override
  State<PharmaSalesChart> createState() => _PharmaSalesChartState();
}

class _PharmaSalesChartState extends State<PharmaSalesChart> {
  double? _selected;
  double _tooltipTop(double position, int ceiling) {
    if (widget.values.isEmpty) return 0;
    final lower = position.floor().clamp(0, widget.values.length - 1);
    final upper = (lower + 1).clamp(0, widget.values.length - 1);
    final t = position - lower, blend = t * t * (3 - 2 * t);
    final heightValue =
        widget.values[lower] +
        (widget.values[upper] - widget.values[lower]) * blend;
    return (40 + 166 * (1 - heightValue / ceiling) - 36)
        .clamp(0, 174)
        .toDouble();
  }

  void _select(double x, double width) {
    if (widget.values.isEmpty || width <= 48) return;
    setState(
      () => _selected = ((x - 40) / (width - 48) * (widget.values.length - 1))
          .clamp(0, math.max(0, widget.values.length - 1))
          .toDouble(),
    );
  }

  @override
  void didUpdateWidget(covariant PharmaSalesChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.values.length != widget.values.length) _selected = null;
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final values = widget.values;
    final maxValue = values.fold<int>(0, math.max);
    final ceiling = maxValue == 0
        ? 10000
        : ((maxValue / 10000).ceil() * 10000 * 1.15).ceil();
    final index = values.isEmpty
        ? 0
        : (_selected ?? (values.length - 1).toDouble()).round().clamp(
            0,
            values.length - 1,
          );
    final locale = Localizations.localeOf(context).languageCode;
    return FocusableActionDetector(
      shortcuts: const {
        SingleActivator(LogicalKeyboardKey.arrowLeft): _ChartMove(-1),
        SingleActivator(LogicalKeyboardKey.arrowRight): _ChartMove(1),
      },
      actions: {
        _ChartMove: CallbackAction<_ChartMove>(
          onInvoke: (intent) {
            if (values.isNotEmpty) {
              setState(
                () => _selected = (index + intent.step)
                    .clamp(0, values.length - 1)
                    .toDouble(),
              );
            }
            return null;
          },
        ),
      },
      child: Semantics(
        label: locale == 'ar'
            ? 'المبيعات اليومية؛ اسحب لاستكشاف الأيام'
            : 'Daily sales; drag or use arrow keys to explore days',
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            return MouseRegion(
              cursor: SystemMouseCursors.precise,
              onHover: (e) => _select(e.localPosition.dx, width),
              onExit: (_) => setState(() => _selected = null),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (e) => _select(e.localPosition.dx, width),
                onHorizontalDragStart: (e) =>
                    _select(e.localPosition.dx, width),
                onHorizontalDragUpdate: (e) =>
                    _select(e.localPosition.dx, width),
                child: SizedBox(
                  height: 238,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(
                      begin: 0,
                      end:
                          _selected ??
                          (values.length - 1).clamp(0, 1000).toDouble(),
                    ),
                    duration: GreenCareMotion.duration(
                      context,
                      const Duration(milliseconds: 100),
                    ),
                    curve: Curves.easeOut,
                    builder: (context, position, _) => Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned.fill(
                          child: CustomPaint(
                            painter: _SalesChartPainter(
                              values,
                              widget.dates,
                              ceiling,
                              colors.primary,
                              colors.outlineVariant,
                              colors.onSurfaceVariant,
                              Theme.of(context).textTheme.labelSmall!,
                              locale,
                              position,
                              _selected != null,
                            ),
                          ),
                        ),
                        if (_selected != null && values.isNotEmpty)
                          Positioned(
                            left:
                                (40 +
                                        position /
                                            math.max(1, values.length - 1) *
                                            (width - 48) -
                                        60)
                                    .clamp(40, math.max(40, width - 130))
                                    .toDouble(),
                            top: _tooltipTop(position, ceiling),
                            child: IgnorePointer(
                              child: Container(
                                key: const ValueKey('sales-chart-tooltip'),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 7,
                                ),
                                constraints: const BoxConstraints(
                                  maxWidth: 160,
                                ),
                                decoration: BoxDecoration(
                                  color: colors.inverseSurface,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  '${DateFormat.MMMd(locale).format(widget.dates[index])} · EGP ${(values[index] / 100).toStringAsFixed(2)}',
                                  style: TextStyle(
                                    color: colors.onInverseSurface,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _ChartMove extends Intent {
  const _ChartMove(this.step);
  final int step;
}

class _SalesChartPainter extends CustomPainter {
  _SalesChartPainter(
    this.values,
    this.dates,
    this.ceiling,
    this.ink,
    this.grid,
    this.label,
    this.labelStyle,
    this.locale,
    this.position,
    this.active,
  );
  final List<int> values;
  final List<DateTime> dates;
  final int ceiling;
  final Color ink, grid, label;
  final TextStyle labelStyle;
  final String locale;
  final double position;
  final bool active;
  @override
  void paint(Canvas canvas, Size size) {
    const left = 40.0, top = 40.0;
    final width = size.width - 48, height = size.height - 72;
    void text(String value, Offset offset, {bool centered = false}) {
      final p = TextPainter(
        text: TextSpan(
          text: value,
          style: labelStyle.copyWith(
            color: label,
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      p.paint(canvas, offset - Offset(centered ? p.width / 2 : 0, 0));
    }

    for (var i = 0; i <= 4; i++) {
      final y = top + height * i / 4;
      final n = ceiling * (4 - i) / 400;
      text(
        n >= 1000 ? '${(n / 1000).toStringAsFixed(1)}k' : n.toStringAsFixed(0),
        Offset(0, y - 6),
      );
      for (var x = left; x < size.width - 8; x += 6) {
        canvas.drawLine(
          Offset(x, y),
          Offset(math.min(x + 3, size.width - 8), y),
          Paint()..color = grid.withValues(alpha: .7),
        );
      }
    }
    if (values.isEmpty) return;
    Offset point(int i) => Offset(
      left + width * i / math.max(1, values.length - 1),
      top + height * (1 - values[i] / ceiling),
    );
    final path = Path()..moveTo(point(0).dx, point(0).dy);
    for (var i = 1; i < values.length; i++) {
      final a = point(i - 1), b = point(i), dx = (b.dx - a.dx) / 3;
      path.cubicTo(a.dx + dx, a.dy, b.dx - dx, b.dy, b.dx, b.dy);
    }
    final fill = Path.from(path)
      ..lineTo(point(values.length - 1).dx, top + height)
      ..lineTo(left, top + height)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [ink.withValues(alpha: .28), ink.withValues(alpha: .015)],
        ).createShader(Rect.fromLTWH(left, top, width, height)),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round,
    );
    final step = math.max(
      1,
      ((values.length - 1) / math.max(1, (width / 56).floor())).ceil(),
    );
    for (var i = 0; i < dates.length; i += step) {
      text(
        DateFormat.E(locale).format(dates[i]),
        Offset(point(i).dx, top + height + 16),
        centered: true,
      );
    }
    if (active) {
      final lower = position.floor().clamp(0, values.length - 1),
          upper = (lower + 1).clamp(0, values.length - 1);
      final t = position - lower, blend = t * t * (3 - 2 * t);
      final a = point(lower), b = point(upper);
      final marker = Offset(
        a.dx + (b.dx - a.dx) * t,
        a.dy + (b.dy - a.dy) * blend,
      );
      canvas.drawLine(
        Offset(marker.dx, top),
        Offset(marker.dx, top + height),
        Paint()..color = ink.withValues(alpha: .16),
      );
      canvas.drawCircle(
        marker,
        15,
        Paint()..color = ink.withValues(alpha: .10),
      );
      canvas.drawCircle(marker, 5, Paint()..color = Colors.white);
      canvas.drawCircle(marker, 3.5, Paint()..color = ink);
    }
  }

  @override
  bool shouldRepaint(covariant _SalesChartPainter old) =>
      old.values != values ||
      old.position != position ||
      old.active != active ||
      old.ink != ink ||
      old.grid != grid ||
      old.labelStyle != labelStyle ||
      old.locale != locale;
}
