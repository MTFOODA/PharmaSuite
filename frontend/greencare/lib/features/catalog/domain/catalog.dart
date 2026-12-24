class ProductCategory {
  const ProductCategory({
    required this.id,
    required this.slug,
    required this.nameEnglish,
    this.nameArabic,
  });

  final String id;
  final String slug;
  final String nameEnglish;
  final String? nameArabic;

  factory ProductCategory.fromJson(Map<String, Object?> json) =>
      ProductCategory(
        id: json['id']! as String,
        slug: json['slug']! as String,
        nameEnglish: json['name_en']! as String,
        nameArabic: json['name_ar'] as String?,
      );
}

class CatalogProduct {
  const CatalogProduct({
    required this.id,
    required this.nameEnglish,
    required this.productKind,
    required this.verificationStatus,
    required this.listingStatus,
    required this.sellingPrice,
    required this.minimumStock,
    this.categoryId,
    this.nameArabic,
    this.sku,
    this.demoScenario,
  });

  final String id;
  final String nameEnglish;
  final String productKind;
  final String verificationStatus;
  final String listingStatus;
  final String sellingPrice;
  final int minimumStock;
  final String? categoryId;
  final String? nameArabic;
  final String? sku, demoScenario;

  factory CatalogProduct.fromJson(Map<String, Object?> json) => CatalogProduct(
    id: json['id']! as String,
    nameEnglish: json['name_en']! as String,
    productKind: json['product_kind']! as String,
    verificationStatus: json['verification_status']! as String,
    listingStatus: json['listing_status']! as String,
    sellingPrice: json['selling_price'].toString(),
    minimumStock: json['minimum_stock']! as int,
    categoryId: json['category_id'] as String?,
    nameArabic: json['name_ar'] as String?,
    sku: json['sku'] as String?,
    demoScenario: json['demo_scenario'] as String?,
  );
}

/// يمثّل منتجاً مرجعياً مع مصدره وحالة التحقق دون اعتباره دواءً مسجلاً.
class GlobalCatalogProduct {
  const GlobalCatalogProduct({
    required this.id,
    required this.nameEnglish,
    required this.productKind,
    required this.verificationStatus,
    required this.marketStatus,
    required this.originClassification,
    this.nameArabic,
    this.brand,
    this.manufacturer,
    this.countryOfOrigin,
    this.imageUrl,
    this.sourceUrl,
    this.sourceName,
    this.sourceLicense,
  });

  final String id;
  final String nameEnglish;
  final String productKind;
  final String verificationStatus;
  final String marketStatus;
  final String originClassification;
  final String? nameArabic;
  final String? brand;
  final String? manufacturer;
  final String? countryOfOrigin;
  final String? imageUrl;
  final String? sourceUrl;
  final String? sourceName;
  final String? sourceLicense;

  factory GlobalCatalogProduct.fromJson(Map<String, Object?> json) =>
      GlobalCatalogProduct(
        id: json['id']! as String,
        nameEnglish: json['name_en']! as String,
        productKind: json['product_kind']! as String,
        verificationStatus: json['verification_status']! as String,
        marketStatus: json['egyptian_market_status']! as String,
        originClassification: json['origin_classification']! as String,
        nameArabic: json['name_ar'] as String?,
        brand: json['brand'] as String?,
        manufacturer: json['manufacturer'] as String?,
        countryOfOrigin: json['country_of_origin'] as String?,
        imageUrl: json['image_url'] as String?,
        sourceUrl: json['source_url'] as String?,
        sourceName: json['source_name'] as String?,
        sourceLicense: json['source_license'] as String?,
      );
}
