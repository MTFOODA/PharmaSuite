import '../../pricing/domain/egp_price.dart';

/// هوية الصيدلية المعروضة؛ لا تحمل عضوية أو صلاحية إدارة أو تكلفة شراء.
class ShopPharmacy {
  const ShopPharmacy(this.id, this.name);
  final String id, name;
}

/// إسقاط البيع الآمن من الخادم؛ أسعار EGP دقيقة ولا تُقرأ أعمدة المنتج الخاصة.
class StorefrontProduct {
  const StorefrontProduct({
    required this.id,
    required this.name,
    this.arabicName,
    this.imageUrl,
    this.packageSize,
    this.regular,
    this.effective,
    this.endsAt,
    required this.available,
  });
  final String id, name;
  final String? arabicName, imageUrl, packageSize;
  final EgpAmount? regular, effective;
  final DateTime? endsAt;
  final int available;
  factory StorefrontProduct.fromJson(Map<String, dynamic> row) {
    final currency = row['currency'];
    EgpAmount? price(String key) => currency == 'EGP' && row[key] != null
        ? EgpAmount.parse(row[key].toString())
        : null;
    return StorefrontProduct(
      id: row['id'] as String,
      name: row['name_en'] as String,
      arabicName: row['name_ar'] as String?,
      imageUrl: row['image_url'] as String?,
      packageSize: row['package_size']?.toString(),
      regular: price('regular_price'),
      effective: price('effective_price'),
      available: (row['available_quantity'] as num).toInt(),
      endsAt: DateTime.tryParse(row['ends_at']?.toString() ?? '')?.toUtc(),
    );
  }
  PriceOffer? get offer =>
      regular != null && effective != null && effective!.minor < regular!.minor
      ? PriceOffer(regular: regular!, promotional: effective!, endsAt: endsAt)
      : null;
}

abstract interface class StorefrontRepository {
  Future<List<ShopPharmacy>> pharmacies();
  Future<List<StorefrontProduct>> products(
    String pharmacyId, {
    String query = '',
    int offset = 0,
  });
}
