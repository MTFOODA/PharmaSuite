import 'catalog.dart';

/// عقد الكتالوج المرجعي؛ تستمد الصلاحيات من جلسة Supabase ولا تقبل رموز التطوير.
abstract interface class GlobalCatalogRepository {
  List<String> get supportedProductKinds;

  Future<List<GlobalCatalogProduct>> searchGlobalCatalog({
    required String pharmacyId,
    String? query,
    String? barcode,
    String? productKind,
    String? providerId,
    int limit = 50,
    int offset = 0,
  });

  Future<CatalogProduct> selectGlobalProduct({
    required String pharmacyId,
    required String globalProductId,
    String? categoryId,
    required String sellingPrice,
    String? purchaseCost,
    int minimumStock = 0,
  });
}
