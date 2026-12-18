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
  );
}
