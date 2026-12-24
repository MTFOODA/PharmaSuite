import '../../catalog/data/catalog_repository.dart';
import '../../catalog/domain/catalog.dart';
import '../../dev_sessions/data/dev_session_repository.dart';
import '../../dev_sessions/domain/dev_session.dart';
import '../../inventory/data/inventory_repository.dart';
import '../../inventory/domain/inventory.dart';
import '../../suppliers/data/supplier_repository.dart';
import '../../suppliers/domain/supplier.dart';
import 'preview_pricing_repository.dart';
import 'preview_storage_repository.dart';

/// بيانات عرض مؤقتة بالكامل ولا تتصل بسجلات الصيدليات أو مخازنها.
class DemoRepositories {
  DemoRepositories() {
    suppliers = _DemoSupplierRepository(catalog);
  }

  static const session = DevSession(
    role: 'owner',
    userId: 'demo-user',
    pharmacyId: 'demo-pharmacy',
    accessToken: '',
  );

  final DevSessionRepository sessions = _DemoSessionRepository();
  final CatalogRepository catalog = _DemoCatalogRepository();
  final InventoryRepository inventory = _DemoInventoryRepository();
  final PreviewPricingRepository pricing = PreviewPricingRepository();
  final PreviewStorageRepository storage = PreviewStorageRepository();
  late final SupplierRepository suppliers;
}

class _DemoSessionRepository implements DevSessionRepository {
  @override
  Future<List<DevSession>> fetchSessions() async => [DemoRepositories.session];
}

class _DemoCatalogRepository implements CatalogRepository {
  final _categories = <ProductCategory>[
    const ProductCategory(
      id: 'demo-category',
      slug: 'demo',
      nameEnglish: 'Fictional examples',
      nameArabic: 'أمثلة خيالية',
    ),
  ];
  final _products = <CatalogProduct>[
    const CatalogProduct(
      id: 'demo-product',
      nameEnglish: 'Fictional sample item',
      nameArabic: 'منتج تجريبي خيالي',
      productKind: 'health_product',
      verificationStatus: 'unverified',
      listingStatus: 'draft',
      sellingPrice: '10.00',
      minimumStock: 3,
      categoryId: 'demo-category',
    ),
  ];

  @override
  List<String> get supportedProductKinds => const [
    'health_product',
    'medicine',
    'device',
  ];

  @override
  Future<List<ProductCategory>> listCategories(
    String pharmacyId,
    String accessToken,
  ) async => List.unmodifiable(_categories);

  @override
  Future<List<CatalogProduct>> listProducts(
    String pharmacyId,
    String accessToken,
  ) async => List.unmodifiable(_products);

  @override
  Future<ProductCategory> createCategory(
    String pharmacyId,
    String accessToken,
    Map<String, Object?> category,
  ) async {
    final slug = category['slug']! as String;
    if (_categories.any((item) => item.slug == slug)) {
      throw const FormatException('Duplicate demo category');
    }
    final value = ProductCategory(
      id: 'demo-category-${_categories.length}',
      slug: slug,
      nameEnglish: category['name_en']! as String,
      nameArabic: category['name_ar'] as String?,
    );
    _categories.add(value);
    return value;
  }

  @override
  Future<CatalogProduct> createProduct(
    String pharmacyId,
    String accessToken,
    Map<String, Object?> product,
  ) async {
    final value = CatalogProduct(
      id: 'demo-product-${_products.length}',
      nameEnglish: product['name_en']! as String,
      nameArabic: product['name_ar'] as String?,
      categoryId: product['category_id'] as String?,
      productKind: product['product_kind']! as String,
      verificationStatus: 'unverified',
      listingStatus: 'draft',
      sellingPrice: product['selling_price']! as String,
      minimumStock: product['minimum_stock']! as int,
    );
    _products.add(value);
    return value;
  }
}

class _DemoSupplierRepository implements SupplierRepository {
  _DemoSupplierRepository(this._catalog);

  final CatalogRepository _catalog;
  final _suppliers = <Supplier>[
    const Supplier(
      id: 'demo-supplier',
      companyName: 'Fictional supplier',
      isActive: true,
    ),
  ];

  @override
  Future<List<Supplier>> list(String pharmacyId, String accessToken) async =>
      List.unmodifiable(_suppliers);

  @override
  Future<Supplier> create(
    String pharmacyId,
    String accessToken,
    Map<String, Object?> supplier,
  ) async {
    final value = Supplier(
      id: 'demo-supplier-${_suppliers.length}',
      companyName: supplier['company_name']! as String,
      contactName: supplier['contact_name'] as String?,
      phone: supplier['phone'] as String?,
      email: supplier['email'] as String?,
      isActive: true,
    );
    _suppliers.add(value);
    return value;
  }

  @override
  Future<List<PurchaseSummary>> listPurchases(
    String pharmacyId,
    String accessToken,
  ) async => [];

  @override
  Future<List<CatalogProduct>> listProducts(
    String pharmacyId,
    String accessToken,
  ) => _catalog.listProducts(pharmacyId, accessToken);

  @override
  Future<List<StockLocation>> listLocations(
    String pharmacyId,
    String accessToken,
  ) async => const [
    StockLocation(id: 'demo-store', name: 'Fictional pharmacy'),
    StockLocation(id: 'demo-warehouse', name: 'Fictional warehouse'),
  ];

  @override
  Future<PurchaseSummary> createPurchase(
    String pharmacyId,
    String accessToken,
    Map<String, Object?> purchase,
  ) => Future.error(
    const FormatException('Purchases are unavailable in demo mode'),
  );
}

class _DemoInventoryRepository implements InventoryRepository {
  static const _locations = [
    InventoryLocation(
      id: 'demo-store',
      name: 'Fictional pharmacy',
      locationType: 'store',
    ),
    InventoryLocation(
      id: 'demo-warehouse',
      name: 'Fictional warehouse',
      locationType: 'warehouse',
    ),
  ];
  static const _items = [
    InventoryItem(
      productId: 'demo-product',
      nameEnglish: 'Fictional sample item',
      nameArabic: 'منتج تجريبي خيالي',
      productKind: 'health_product',
      verificationStatus: 'unverified',
      listingStatus: 'draft',
      sellingPrice: '10.00',
      locationId: 'demo-store',
      locationName: 'Fictional pharmacy',
      locationType: 'store',
      batchId: 'demo-batch',
      lotNumber: 'DEMO-LOT',
      expiresOn: '2030-01-01',
      unitCost: '5.00',
      storagePositionCode: 'DEMO-A1',
      quantityOnHand: 8,
      quantityReserved: 0,
      availableQuantity: 8,
      minimumStock: 3,
    ),
  ];

  @override
  Future<List<InventoryLocation>> listLocations(
    String pharmacyId,
    String accessToken,
  ) async => _locations;

  @override
  Future<List<InventoryItem>> listItems(
    String pharmacyId,
    String accessToken, {
    String? locationId,
    String? search,
    required int offset,
    int limit = 100,
  }) async {
    final query = search?.trim().toLowerCase() ?? '';
    return _items
        .where((item) {
          return (locationId == null || item.locationId == locationId) &&
              (query.isEmpty ||
                  item.nameEnglish.toLowerCase().contains(query) ||
                  (item.nameArabic?.contains(query) ?? false) ||
                  (item.lotNumber?.toLowerCase().contains(query) ?? false));
        })
        .skip(offset)
        .take(limit)
        .toList(growable: false);
  }
}
