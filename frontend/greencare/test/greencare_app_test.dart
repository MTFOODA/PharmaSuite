import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:greencare/features/catalog/data/catalog_repository.dart';
import 'package:greencare/features/catalog/domain/catalog.dart';
import 'package:greencare/app/greencare_app.dart';
import 'package:greencare/features/dev_sessions/data/dev_session_repository.dart';
import 'package:greencare/features/dev_sessions/domain/dev_session.dart';
import 'package:greencare/features/inventory/data/inventory_repository.dart';
import 'package:greencare/features/inventory/domain/inventory.dart';
import 'package:greencare/features/suppliers/data/supplier_repository.dart';
import 'package:greencare/features/suppliers/domain/supplier.dart';

void main() {
  testWidgets('loads real supplier workflows through the development session', (
    tester,
  ) async {
    final suppliers = _FakeSupplierRepository();
    await tester.pumpWidget(
      GreenCareApp(
        devSessionRepository: _FakeDevSessionRepository(),
        supplierRepository: suppliers,
        catalogRepository: _FakeCatalogRepository(),
        locale: const Locale('en'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Choose a development session'), findsOneWidget);
    await tester.tap(find.text('Pharmacy owner'));
    await tester.pumpAndSettle();
    expect(find.text('Supplier directory').first, findsOneWidget);
    expect(find.text('Fictional Supply Co.'), findsOneWidget);
    await tester.drag(find.byType(ListView).last, const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(find.textContaining('INV-DEMO-001'), findsOneWidget);

    await tester.ensureVisible(find.text('Add supplier'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add supplier'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).first,
      'New Fictional Co.',
    );
    await tester.tap(find.text('Save supplier'));
    await tester.pumpAndSettle();

    expect(find.text('Supplier added'), findsOneWidget);
    expect(find.text('New Fictional Co.'), findsOneWidget);
    expect(suppliers.created, hasLength(1));
  });

  testWidgets('renders Arabic right-to-left and keeps a narrow layout usable', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      GreenCareApp(
        devSessionRepository: _FakeDevSessionRepository(),
        supplierRepository: _FakeSupplierRepository(),
        catalogRepository: _FakeCatalogRepository(),
        inventoryRepository: _FakeInventoryRepository(),
        locale: const Locale('ar'),
      ),
    );
    await tester.pumpAndSettle();

    final title = find.text('اختر جلسة تطوير');
    expect(title, findsOneWidget);
    expect(Directionality.of(tester.element(title)), TextDirection.rtl);
    await tester.tap(find.text('مالك الصيدلية'));
    await tester.pumpAndSettle();
    expect(find.text('الموردون').first, findsOneWidget);
    await tester.tap(find.text('المخزون').last);
    await tester.pumpAndSettle();
    expect(
      find.text('كميات الدفعات وتوفرها حسب موقع التخزين.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('cashier session cannot see supplier creation controls', (
    tester,
  ) async {
    await tester.pumpWidget(
      GreenCareApp(
        devSessionRepository: _FakeDevSessionRepository(),
        supplierRepository: _FakeSupplierRepository(),
        catalogRepository: _FakeCatalogRepository(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cashier'));
    await tester.pumpAndSettle();

    expect(find.text('Supplier directory').first, findsOneWidget);
    expect(find.text('Add supplier'), findsNothing);
    expect(find.byTooltip('Receive purchase'), findsNothing);
  });

  testWidgets('posts a purchase with selected supplier product and location', (
    tester,
  ) async {
    final suppliers = _FakeSupplierRepository();
    await tester.pumpWidget(
      GreenCareApp(
        devSessionRepository: _FakeDevSessionRepository(),
        supplierRepository: suppliers,
        catalogRepository: _FakeCatalogRepository(),
        locale: const Locale('en'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pharmacy owner'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Receive purchase'));
    await tester.pumpAndSettle();

    await _selectDropdown(tester, 0, 'Fictional Supply Co.');
    await tester.enterText(find.byType(TextFormField).at(0), 'INV-UI-001');
    await _selectDropdown(tester, 1, 'Main store');
    await _selectDropdown(tester, 2, 'Fictional Product');
    await tester.enterText(find.byType(TextFormField).at(2), 'LOT-UI-001');
    await tester.tap(find.text('Post purchase'));
    await tester.pumpAndSettle();

    expect(suppliers.createdPurchases, hasLength(1));
    expect(
      suppliers.createdPurchases.single['supplier_invoice_number'],
      'INV-UI-001',
    );
    expect(find.text('Purchase received'), findsOneWidget);
  });

  testWidgets('creates catalog categories and unverified product drafts', (
    tester,
  ) async {
    final catalog = _FakeCatalogRepository();
    await tester.pumpWidget(
      GreenCareApp(
        devSessionRepository: _FakeDevSessionRepository(),
        supplierRepository: _FakeSupplierRepository(),
        catalogRepository: catalog,
        locale: const Locale('en'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pharmacy owner'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Product Catalog').last);
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(find.text('Fictional Catalog Item'), findsOneWidget);

    await tester.tap(find.text('Add custom product'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'New Fictional Medicine',
    );
    await _selectDropdown(tester, 1, 'General');
    await tester.enterText(find.byType(TextFormField).at(4), '12.30');
    await tester.tap(find.text('Save draft'));
    await tester.pumpAndSettle();

    expect(catalog.createdProducts, hasLength(1));
    expect(catalog.createdProducts.single['selling_price'], '12.30');
    expect(catalog.createdProducts.single['category_id'], 'category-id');
    expect(find.text('New Fictional Medicine'), findsOneWidget);

    await tester.drag(find.byType(ListView).last, const Offset(0, 700));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add category'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'new-category');
    await tester.enterText(find.byType(TextFormField).at(1), 'New category');
    await tester.tap(find.text('Save category'));
    await tester.pumpAndSettle();
    expect(catalog.createdCategories, hasLength(1));
    expect(find.text('New category'), findsOneWidget);
  });

  testWidgets('catalog form offers only product kinds accepted by its API', (
    tester,
  ) async {
    final catalog = _FakeCatalogRepository(
      supportedProductKinds: HttpCatalogRepository(Dio()).supportedProductKinds,
    );
    await tester.pumpWidget(
      GreenCareApp(
        devSessionRepository: _FakeDevSessionRepository(),
        supplierRepository: _FakeSupplierRepository(),
        catalogRepository: catalog,
        locale: const Locale('en'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pharmacy owner'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Product Catalog').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Add custom product'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add custom product'));
    await tester.pumpAndSettle();

    expect(find.text('Health product'), findsOneWidget);
    await _selectDropdown(tester, 0, 'Medical device');
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'Fictional device',
    );
    await tester.enterText(find.byType(TextFormField).at(4), '12.30');
    await tester.tap(find.text('Save draft'));
    await tester.pumpAndSettle();

    expect(catalog.createdProducts.single['product_kind'], 'device');
  });

  testWidgets('loads and filters batch inventory by search and location', (
    tester,
  ) async {
    final inventory = _FakeInventoryRepository();
    await tester.pumpWidget(
      GreenCareApp(
        devSessionRepository: _FakeDevSessionRepository(),
        supplierRepository: _FakeSupplierRepository(),
        catalogRepository: _FakeCatalogRepository(),
        inventoryRepository: inventory,
        locale: const Locale('en'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pharmacy owner'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Inventory').last);
    await tester.pumpAndSettle();

    expect(find.text('Fictional stocked medicine'), findsOneWidget);
    expect(find.textContaining('LOT-INV-001'), findsOneWidget);
    await _selectDropdown(tester, 0, 'Main store');
    expect(inventory.lastLocationId, 'store-id');

    await tester.enterText(find.byType(TextField).last, 'LOT-INV-001');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(inventory.lastSearch, 'LOT-INV-001');
    expect(find.text('Fictional stocked medicine'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('inventory location filter can return to all locations', (
    tester,
  ) async {
    final inventory = _FakeInventoryRepository();
    await tester.pumpWidget(
      GreenCareApp(
        devSessionRepository: _FakeDevSessionRepository(),
        supplierRepository: _FakeSupplierRepository(),
        catalogRepository: _FakeCatalogRepository(),
        inventoryRepository: inventory,
        locale: const Locale('en'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pharmacy owner'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Inventory').last);
    await tester.pumpAndSettle();
    await _selectDropdown(tester, 0, 'Main store');
    expect(inventory.lastLocationId, 'store-id');

    await tester.tap(find.byType(DropdownButtonFormField<String>).first);
    await tester.pumpAndSettle();
    final allLocations = find.byWidgetPredicate(
      (widget) => widget is DropdownMenuItem<String> && widget.value == '',
    );
    expect(allLocations, findsWidgets);
    await tester.tap(find.text('All locations').last);
    await tester.pumpAndSettle();
    expect(inventory.lastLocationId, isNull);
  });

  testWidgets('pending inventory search uses the latest location', (
    tester,
  ) async {
    final inventory = _FakeInventoryRepository();
    await tester.pumpWidget(
      GreenCareApp(
        devSessionRepository: _FakeDevSessionRepository(),
        supplierRepository: _FakeSupplierRepository(),
        catalogRepository: _FakeCatalogRepository(),
        inventoryRepository: inventory,
        locale: const Locale('en'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pharmacy owner'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Inventory').last);
    await tester.pumpAndSettle();
    await _selectDropdown(tester, 0, 'Main store');

    await tester.enterText(find.byType(TextField).last, 'LOT-INV-001');
    await tester.pump();
    tester
        .widget<DropdownButtonFormField<String>>(
          find.byType(DropdownButtonFormField<String>).first,
        )
        .onChanged!('warehouse-id');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(inventory.lastLocationId, 'warehouse-id');
    expect(inventory.lastSearch, 'LOT-INV-001');
  });

  testWidgets('location-type choice does not display all-location stock', (
    tester,
  ) async {
    final inventory = _FakeInventoryRepository();
    await tester.pumpWidget(
      GreenCareApp(
        devSessionRepository: _FakeDevSessionRepository(),
        supplierRepository: _FakeSupplierRepository(),
        catalogRepository: _FakeCatalogRepository(),
        inventoryRepository: inventory,
        locale: const Locale('en'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pharmacy owner'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Inventory').last);
    await tester.pumpAndSettle();
    expect(find.text('Fictional stocked medicine'), findsOneWidget);

    await tester.tap(find.text('Warehouse').last);
    await tester.pumpAndSettle();
    expect(find.text('Fictional stocked medicine'), findsNothing);
    expect(find.text('Select a location to view stock.'), findsWidgets);

    await _selectDropdown(tester, 0, 'Main warehouse');
    expect(inventory.lastLocationId, 'warehouse-id');
    expect(find.text('Fictional stocked medicine'), findsNothing);
    expect(
      find.text('No inventory items match these filters.'),
      findsOneWidget,
    );

    await tester.tap(find.text('All locations').first);
    await tester.pumpAndSettle();
    expect(inventory.lastLocationId, isNull);
    expect(find.text('Fictional stocked medicine'), findsOneWidget);
  });

  testWidgets('inventory accepts scanner submit and clears the search', (
    tester,
  ) async {
    final inventory = _FakeInventoryRepository();
    await tester.pumpWidget(
      GreenCareApp(
        devSessionRepository: _FakeDevSessionRepository(),
        supplierRepository: _FakeSupplierRepository(),
        catalogRepository: _FakeCatalogRepository(),
        inventoryRepository: inventory,
        locale: const Locale('en'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pharmacy owner'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Inventory').last);
    await tester.pumpAndSettle();
    await _selectDropdown(tester, 0, 'Main store');

    final initialCalls = inventory.listCalls;
    await tester.enterText(find.byType(TextField).last, '12345678');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
    expect(inventory.lastSearch, '12345678');
    expect(inventory.lastLocationId, 'store-id');
    expect(inventory.listCalls, initialCalls + 1);
    await tester.pump(const Duration(milliseconds: 350));
    expect(inventory.listCalls, initialCalls + 1);

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    expect(inventory.lastSearch, '');
    expect(inventory.lastLocationId, 'store-id');
    expect(find.byTooltip('Clear search'), findsNothing);
  });

  testWidgets('warehouse can read inventory but cannot add catalog products', (
    tester,
  ) async {
    await tester.pumpWidget(
      GreenCareApp(
        devSessionRepository: _FakeDevSessionRepository(),
        supplierRepository: _FakeSupplierRepository(),
        catalogRepository: _FakeCatalogRepository(),
        inventoryRepository: _FakeInventoryRepository(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Warehouse employee'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Inventory').last);
    await tester.pumpAndSettle();

    expect(find.text('Fictional stocked medicine'), findsOneWidget);
    expect(find.text('Add product'), findsNothing);
  });
}

Future<void> _selectDropdown(
  WidgetTester tester,
  int index,
  String option,
) async {
  await tester.tap(find.byType(DropdownButtonFormField<String>).at(index));
  await tester.pumpAndSettle();
  await tester.tap(find.text(option).last);
  await tester.pumpAndSettle();
}

class _FakeDevSessionRepository implements DevSessionRepository {
  @override
  Future<List<DevSession>> fetchSessions() async => const [
    DevSession(
      role: 'owner',
      userId: 'owner-id',
      pharmacyId: 'pharmacy-id',
      accessToken: 'fictional-owner-token',
    ),
    DevSession(
      role: 'cashier',
      userId: 'cashier-id',
      pharmacyId: 'pharmacy-id',
      accessToken: 'fictional-cashier-token',
    ),
    DevSession(
      role: 'warehouse_employee',
      userId: 'warehouse-id',
      pharmacyId: 'pharmacy-id',
      accessToken: 'fictional-warehouse-token',
    ),
  ];
}

class _FakeInventoryRepository implements InventoryRepository {
  String? lastLocationId;
  String? lastSearch;
  int listCalls = 0;

  @override
  Future<List<InventoryLocation>> listLocations(
    String pharmacyId,
    String accessToken,
  ) async => const [
    InventoryLocation(
      id: 'warehouse-id',
      name: 'Main warehouse',
      locationType: 'warehouse',
    ),
    InventoryLocation(
      id: 'store-id',
      name: 'Main store',
      locationType: 'store',
    ),
  ];

  @override
  Future<List<InventoryItem>> listItems(
    String pharmacyId,
    String accessToken, {
    String? locationId,
    String? search,
    required int offset,
    int limit = 100,
  }) async {
    listCalls++;
    lastLocationId = locationId;
    lastSearch = search;
    if (locationId != null && locationId != 'store-id') return [];
    return [
      const InventoryItem(
        productId: 'inventory-product-id',
        nameEnglish: 'Fictional stocked medicine',
        productKind: 'medicine',
        verificationStatus: 'verified',
        listingStatus: 'published',
        sellingPrice: '3.25',
        batchId: 'inventory-batch-id',
        lotNumber: 'LOT-INV-001',
        expiresOn: '2027-01-15',
        unitCost: '1.20',
        locationId: 'store-id',
        locationName: 'Main store',
        locationType: 'store',
        storagePositionId: 'position-id',
        storagePositionCode: 'A-1',
        quantityOnHand: 8,
        quantityReserved: 2,
        availableQuantity: 6,
        minimumStock: 3,
      ),
    ];
  }
}

class _FakeSupplierRepository implements SupplierRepository {
  final List<Supplier> created = [];
  final List<Map<String, Object?>> createdPurchases = [];

  @override
  Future<Supplier> create(
    String pharmacyId,
    String accessToken,
    Map<String, Object?> supplier,
  ) async {
    final value = Supplier(
      id: 'supplier-${created.length}',
      companyName: supplier['company_name']! as String,
      isActive: true,
    );
    created.add(value);
    return value;
  }

  @override
  Future<List<Supplier>> list(String pharmacyId, String accessToken) async => [
    const Supplier(
      id: 'fictional-supplier',
      companyName: 'Fictional Supply Co.',
      contactName: 'Demo Contact',
      isActive: true,
    ),
    ...created,
  ];

  @override
  Future<List<PurchaseSummary>> listPurchases(
    String pharmacyId,
    String accessToken,
  ) async => [
    const PurchaseSummary(
      invoiceNumber: 'INV-DEMO-001',
      purchaseDate: '2026-01-15',
      subtotal: '125.00',
    ),
    ...createdPurchases.map(
      (purchase) => PurchaseSummary(
        invoiceNumber: purchase['supplier_invoice_number']! as String,
        purchaseDate: purchase['purchase_date']! as String,
        subtotal: '0.00',
      ),
    ),
  ];

  @override
  Future<List<CatalogProduct>> listProducts(
    String pharmacyId,
    String accessToken,
  ) async => const [
    CatalogProduct(
      id: 'product-id',
      nameEnglish: 'Fictional Product',
      nameArabic: 'منتج خيالي',
      productKind: 'vitamin',
      verificationStatus: 'unverified',
      listingStatus: 'draft',
      sellingPrice: '1.00',
      minimumStock: 0,
    ),
  ];

  @override
  Future<List<StockLocation>> listLocations(
    String pharmacyId,
    String accessToken,
  ) async => const [StockLocation(id: 'location-id', name: 'Main store')];

  @override
  Future<PurchaseSummary> createPurchase(
    String pharmacyId,
    String accessToken,
    Map<String, Object?> purchase,
  ) async {
    createdPurchases.add(purchase);
    return PurchaseSummary(
      invoiceNumber: purchase['supplier_invoice_number']! as String,
      purchaseDate: purchase['purchase_date']! as String,
      subtotal: '0.00',
    );
  }
}

class _FakeCatalogRepository implements CatalogRepository {
  _FakeCatalogRepository({this.supportedProductKinds = const ['vitamin']});

  @override
  final List<String> supportedProductKinds;

  final List<Map<String, Object?>> createdProducts = [];
  final List<Map<String, Object?>> createdCategories = [];

  @override
  Future<ProductCategory> createCategory(
    String pharmacyId,
    String accessToken,
    Map<String, Object?> category,
  ) async {
    createdCategories.add(category);
    return ProductCategory(
      id: 'created-category',
      slug: category['slug']! as String,
      nameEnglish: category['name_en']! as String,
      nameArabic: category['name_ar'] as String?,
    );
  }

  @override
  Future<CatalogProduct> createProduct(
    String pharmacyId,
    String accessToken,
    Map<String, Object?> product,
  ) async {
    createdProducts.add(product);
    return _productFromInput(product);
  }

  @override
  Future<List<ProductCategory>> listCategories(
    String pharmacyId,
    String accessToken,
  ) async => [
    const ProductCategory(
      id: 'category-id',
      slug: 'general',
      nameEnglish: 'General',
      nameArabic: 'عام',
    ),
    ...createdCategories.map(
      (category) => ProductCategory(
        id: 'created-category',
        slug: category['slug']! as String,
        nameEnglish: category['name_en']! as String,
        nameArabic: category['name_ar'] as String?,
      ),
    ),
  ];

  @override
  Future<List<CatalogProduct>> listProducts(
    String pharmacyId,
    String accessToken,
  ) async => [
    const CatalogProduct(
      id: 'catalog-product-id',
      nameEnglish: 'Fictional Catalog Item',
      productKind: 'vitamin',
      verificationStatus: 'unverified',
      listingStatus: 'draft',
      sellingPrice: '3.50',
      minimumStock: 0,
    ),
    ...createdProducts.map(_productFromInput),
  ];

  CatalogProduct _productFromInput(Map<String, Object?> product) =>
      CatalogProduct(
        id: 'created-product',
        nameEnglish: product['name_en']! as String,
        nameArabic: product['name_ar'] as String?,
        categoryId: product['category_id'] as String?,
        productKind: product['product_kind']! as String,
        verificationStatus: 'unverified',
        listingStatus: 'draft',
        sellingPrice: product['selling_price']! as String,
        minimumStock: product['minimum_stock']! as int,
      );
}
