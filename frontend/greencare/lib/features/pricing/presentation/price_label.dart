import 'package:flutter/material.dart';

import '../domain/egp_price.dart';

/// يعرض الأصل الحقيقي مشطوباً فقط أثناء عرض صالح؛ السعر الغائب يحتاج تأكيداً.
class PriceLabel extends StatelessWidget {
  const PriceLabel({
    required this.regular,
    required this.confirmationLabel,
    this.offer,
    this.at,
    super.key,
  });
  final EgpAmount? regular;
  final PriceOffer? offer;
  final DateTime? at;
  final String confirmationLabel;
  @override
  Widget build(BuildContext context) {
    final original = regular;
    if (original == null) return Text(confirmationLabel);
    final current = offer?.effectiveAt(at ?? DateTime.now()) ?? original;
    final discounted =
        offer != null &&
        offer!.regular.minor == original.minor &&
        current.minor < original.minor;
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (discounted)
          Text(
            original.display,
            style: TextStyle(
              decoration: TextDecoration.lineThrough,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        Text(
          discounted ? current.display : original.display,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
        if (discounted)
          Text(
            '-${offer!.discountBasisPoints ~/ 100}${offer!.discountBasisPoints % 100 == 0 ? '' : '.${(offer!.discountBasisPoints % 100).toString().padLeft(2, '0')}'}%',
          ),
      ],
    );
  }
}
