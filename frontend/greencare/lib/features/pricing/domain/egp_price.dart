/// قيمة مصرية دقيقة بالقرش؛ لا تُستخدم أعداد عائمة في الحسابات المالية.
class EgpAmount {
  EgpAmount(this.minor) {
    if (minor < 0 || minor > 999999999999) {
      throw const FormatException('EGP amount out of bounds');
    }
  }
  final int minor;

  factory EgpAmount.parse(String value) {
    if (!RegExp(r'^\d{1,10}(\.\d{1,2})?$').hasMatch(value.trim())) {
      throw const FormatException('Invalid EGP amount');
    }
    final parts = value.trim().split('.');
    return EgpAmount(
      int.parse(parts[0]) * 100 +
          (parts.length == 1 ? 0 : int.parse(parts[1].padRight(2, '0'))),
    );
  }
  String get decimal =>
      '${minor ~/ 100}.${(minor % 100).toString().padLeft(2, '0')}';
  String get display => '$decimal EGP';
}

/// عرض مؤقت لا يغيّر السعر الأصلي؛ صلاحية البيع والتنظيم تُراجع على الخادم.
class PriceOffer {
  PriceOffer({
    required this.regular,
    required this.promotional,
    this.startsAt,
    this.endsAt,
    this.enabled = true,
  }) {
    if (regular.minor <= 0 ||
        promotional.minor < 0 ||
        promotional.minor >= regular.minor ||
        (startsAt != null && endsAt != null && !endsAt!.isAfter(startsAt!))) {
      throw const FormatException('Invalid promotion');
    }
  }
  final EgpAmount regular;
  final EgpAmount promotional;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final bool enabled;
  int get savedMinor => regular.minor - promotional.minor;
  int get discountBasisPoints => savedMinor * 10000 ~/ regular.minor;
  EgpAmount effectiveAt(DateTime instant) =>
      enabled &&
          (startsAt == null || !instant.isBefore(startsAt!)) &&
          (endsAt == null || instant.isBefore(endsAt!))
      ? promotional
      : regular;

  /// التقريب نصف قرش للأعلى يطابق round(numeric, 2) في PostgreSQL.
  static EgpAmount percentagePrice(EgpAmount regular, int basisPoints) {
    if (basisPoints <= 0 || basisPoints > 10000) {
      throw const FormatException('Invalid discount');
    }
    return EgpAmount(
      regular.minor - (regular.minor * basisPoints + 5000) ~/ 10000,
    );
  }
}
