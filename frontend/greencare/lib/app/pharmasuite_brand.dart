import 'package:flutter/material.dart';

/// هوية موحّدة تستخدم الصورة الأصلية الشفافة؛ النص مستقل ليبقى واضحاً في كل المقاسات.
class PharmaSuiteBrand extends StatelessWidget {
  const PharmaSuiteBrand({this.size = 44, this.showName = true, super.key});
  final double size;
  final bool showName;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Image.asset(
        'assets/brand/pharmasuite-emblem-3d-v2.png',
        width: size,
        height: size,
        filterQuality: FilterQuality.high,
        cacheWidth: (size * MediaQuery.devicePixelRatioOf(context) * 2).ceil(),
        excludeFromSemantics: showName,
        semanticLabel: 'PharmaSuite',
      ),
      if (showName) ...[
        const SizedBox(width: 10),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              'PharmaSuite',
              textDirection: TextDirection.ltr,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontFamily: 'Manrope',
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ],
    ],
  );
}
