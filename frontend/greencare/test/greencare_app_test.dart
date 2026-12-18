import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:greencare/app/greencare_app.dart';
import 'package:greencare/features/dev_sessions/data/dev_session_repository.dart';
import 'package:greencare/features/dev_sessions/domain/dev_session.dart';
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
        locale: const Locale('en'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Choose a development session'), findsOneWidget);
    await tester.tap(find.text('Pharmacy owner'));
    await tester.pumpAndSettle();
    expect(find.text('Supplier directory').first, findsOneWidget);
    expect(find.text('Fictional Supply Co.'), findsOneWidget);
    expect(find.textContaining('INV-DEMO-001'), findsOneWidget);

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
    expect(tester.takeException(), isNull);
  });

  testWidgets('cashier session cannot see supplier creation controls', (
    tester,
  ) async {
    await tester.pumpWidget(
      GreenCareApp(
        devSessionRepository: _FakeDevSessionRepository(),
        supplierRepository: _FakeSupplierRepository(),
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
  ];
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
