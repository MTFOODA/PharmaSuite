import 'egp_price.dart';

/// فصل الدليل التنظيمي عن ادعاء المصدر والسعر الخاص بالصيدلية.
class PricingWorkspace {
  const PricingWorkspace({
    required this.productId,
    required this.name,
    required this.regular,
    this.rule = 'unreviewed',
    this.isMedicine = false,
    this.official,
    this.referenceClaim,
    this.referenceSourceUrl,
    this.packageDescription,
    this.evidenceUrl,
    this.reviewedAt,
    this.offers = const [],
    this.history = const [],
    this.preview = false,
  });
  final String productId;
  final String name;
  final EgpAmount regular;
  final String rule;
  final bool isMedicine;
  final EgpAmount? official;
  final String? referenceClaim;
  final String? referenceSourceUrl;
  final String? packageDescription;
  final String? evidenceUrl;
  final DateTime? reviewedAt;
  final List<PricingOfferRecord> offers;
  final List<PriceHistoryEntry> history;
  final bool preview;
  bool get canChangePrice =>
      rule == 'unregulated' &&
      !isMedicine &&
      (preview || (evidenceUrl?.isNotEmpty == true && reviewedAt != null));
  bool get canCreateOffer => canChangePrice && regular.minor > 0;
}

/// الأوقات القادمة من الخادم لحظات UTC، ومدخلات الجدولة نصوص محلية صريحة للقاهرة.
class PricingOfferRecord {
  const PricingOfferRecord({
    required this.id,
    required this.price,
    required this.enabled,
    this.startUtc,
    this.endUtc,
    this.startLocal,
    this.endLocal,
  });
  final String id;
  final EgpAmount price;
  final bool enabled;
  final DateTime? startUtc;
  final DateTime? endUtc;
  final String? startLocal;
  final String? endLocal;
}

/// لقطة عرض لسجل الخادم؛ لا تتيح تعديل التاريخ أو هوية المسؤول عن التغيير.
class PriceHistoryEntry {
  const PriceHistoryEntry({
    required this.action,
    required this.at,
    required this.actor,
    required this.detail,
  });
  final String action;
  final DateTime at;
  final String actor;
  final String detail;
}

/// طلب تعديل العرض؛ يحوّل الخادم المواعيد المحلية للقاهرة ويتحقق من الصلاحيات.
class OfferChange {
  const OfferChange({
    required this.price,
    this.id,
    this.startLocal,
    this.endLocal,
    this.enabled = true,
  });
  final EgpAmount price;
  final String? id;
  final String? startLocal;
  final String? endLocal;
  final bool enabled;
}

/// يتحقق من تاريخ محلي دون تطبيق المنطقة الزمنية للجهاز على موعد القاهرة.
DateTime parseCairoInput(String value) {
  final match = RegExp(
    r'^(\d{4})-(\d{2})-(\d{2})[ T](\d{2}):(\d{2})(?::(\d{2}))?$',
  ).firstMatch(value.trim());
  if (match == null) throw const FormatException('Use YYYY-MM-DD HH:mm');
  final parts = [for (var i = 1; i <= 6; i++) int.parse(match.group(i) ?? '0')];
  final date = DateTime.utc(
    parts[0],
    parts[1],
    parts[2],
    parts[3],
    parts[4],
    parts[5],
  );
  if (date.year != parts[0] ||
      date.month != parts[1] ||
      date.day != parts[2] ||
      date.hour != parts[3] ||
      date.minute != parts[4] ||
      date.second != parts[5]) {
    throw const FormatException('Invalid calendar date');
  }
  return date;
}

/// عقد مشترك للواجهة؛ تفصل تهيئة التطبيق مستودع المعاينة عن مستودع Supabase.
abstract interface class PricingWorkspaceRepository {
  Future<PricingWorkspace> load(String pharmacyId, String productId);
  Future<void> updatePrice(
    String pharmacyId,
    String productId,
    EgpAmount amount,
    String requestId,
  );
  Future<void> updateOffer(
    String pharmacyId,
    String productId,
    OfferChange change,
    String requestId,
  );
}
