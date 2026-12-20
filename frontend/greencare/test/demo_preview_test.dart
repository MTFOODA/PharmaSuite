import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:greencare/app/management_navigation.dart';
import 'package:greencare/features/catalog/domain/catalog.dart';
import 'package:greencare/features/catalog/domain/global_catalog_repository.dart';
import 'package:greencare/features/demo/data/demo_repositories.dart';
import 'package:greencare/features/demo/presentation/demo_preview_app.dart';

void main() {
  testWidgets('all management preview destinations open', (tester) async {
    tester.view.physicalSize = const Size(1600, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const DemoPreviewApp(locale: Locale('en')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pharmacy management'));
    await tester.pumpAndSettle();
    for (final entry in {
      'Dashboard': 'Welcome to PharmaSuite',
      'POS': 'Sale basket',
      'Orders': 'Prescription review',
      'Inventory': 'Batch-level quantities and availability by stock location.',
      'Smart Shelves': 'DEMO-A1',
      'Product Catalog': 'Custom products are unverified drafts. Medicines stay unpublished until an authorized review.',
      'Stock Alerts': 'No matching alerts in the loaded rows.',
      'Suppliers': 'Supplier directory',
      'Reports': 'Sales and financial reports are unavailable in preview.',
      'Staff': 'Team members',
      'Settings': 'Preferences',
    }.entries) {
      final item = find.descendant(
        of: find.byType(ManagementNavigation),
        matching: find.text(entry.key),
      );
      if (item.evaluate().isEmpty) {
        await tester.scrollUntilVisible(
          item,
          120,
          scrollable: find
              .descendant(
                of: find.byType(ManagementNavigation),
                matching: find.byType(Scrollable),
              )
              .first,
        );
      } else {
        await tester.ensureVisible(item);
      }
      await tester.tap(item);
      await tester.pumpAndSettle();
      expect(find.text(entry.value), findsWidgets, reason: entry.key);
    }
  });

  testWidgets('customer navigation keeps reference favorites local', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1600, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final reference = _ReferenceRepository();
    await tester.pumpWidget(
      DemoPreviewApp(
        referenceRepository: reference,
        locale: const Locale('en'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.text('Customer application: demo and public catalog'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Save favorite'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Favorites').first);
    await tester.pumpAndSettle();
    expect(find.text('Reference result for test'), findsOneWidget);
    await tester.tap(find.text('Categories').first);
    await tester.pumpAndSettle();
    expect(find.text('Choose a product category'), findsOneWidget);
    await tester.tap(find.text('Cart').first);
    await tester.pumpAndSettle();
    expect(find.text('Demo order summary'), findsOneWidget);
    await tester.tap(find.text('My Orders').first);
    await tester.pumpAndSettle();
    expect(find.text('No demo orders yet.'), findsOneWidget);
    await tester.tap(find.text('Profile').first);
    await tester.pumpAndSettle();
    expect(find.text('Customer details'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('exit-preview')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.text('Customer application: demo and public catalog'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Favorites').first);
    await tester.pumpAndSettle();
    expect(find.text('No favorite reference products yet.'), findsOneWidget);
  });

  testWidgets('demo checkout validates and stays local until preview exit', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1600, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      DemoPreviewApp(
        referenceRepository: _ReferenceRepository(),
        locale: const Locale('en'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.text('Customer application: demo and public catalog'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add demo item').first);
    await tester.tap(find.text('Cart').first);
    await tester.pumpAndSettle();
    expect(find.text('EGP 125.00'), findsWidgets);
    expect(find.text('EGP 35.00'), findsOneWidget);
    expect(find.text('EGP 160.00'), findsOneWidget);
    await tester.tap(find.text('Preview checkout'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save demo order locally'));
    await tester.pumpAndSettle();
    expect(find.text('Required'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), 'Example address');
    await tester.tap(find.text('Save demo order locally'));
    await tester.pumpAndSettle();
    expect(find.text('Your basket is empty.'), findsOneWidget);
    await tester.tap(find.text('My Orders').first);
    await tester.pumpAndSettle();
    expect(find.text('Demo order 1'), findsOneWidget);
    expect(find.text('EGP 160.00'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('exit-preview')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.text('Customer application: demo and public catalog'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('My Orders').first);
    await tester.pumpAndSettle();
    expect(find.text('No demo orders yet.'), findsOneWidget);
  });

  testWidgets('example staff validation and state are isolated', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1600, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const DemoPreviewApp(locale: Locale('en')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pharmacy management'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Staff').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add example team member'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save settings'));
    await tester.pumpAndSettle();
    expect(find.text('Required'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), 'Example colleague');
    await tester.tap(find.text('Save settings'));
    await tester.pumpAndSettle();
    expect(find.text('Example colleague'), findsOneWidget);
    await tester.tap(find.text('Settings').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Staff').first);
    await tester.pumpAndSettle();
    expect(find.text('Example colleague'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('exit-preview')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pharmacy management'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Staff').first);
    await tester.pumpAndSettle();
    expect(find.text('Example colleague'), findsNothing);
  });

  testWidgets('POS basket is limited, survives navigation and resets on exit', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1500, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const DemoPreviewApp(locale: Locale('en')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pharmacy management'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New sale'));
    await tester.pumpAndSettle();
    expect(find.text('Fictional sample item'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Sale basket')).dx,
      greaterThan(tester.getTopLeft(find.text('Fictional sample item')).dx),
    );
    await tester.enterText(find.byType(TextField), 'no match');
    await tester.pumpAndSettle();
    expect(
      find.text('No fictional products match your search.'),
      findsOneWidget,
    );
    await tester.enterText(find.byType(TextField), 'sample');
    await tester.pumpAndSettle();
    expect(find.text('Fictional sample item'), findsOneWidget);
    expect(
      find.text('Payment and receipts are unavailable in preview'),
      findsOneWidget,
    );
    await tester.tap(find.text('Add to basket'));
    await tester.pumpAndSettle();
    for (var i = 0; i < 7; i++) {
      await tester.tap(find.byTooltip('Add one'));
      await tester.pump();
    }
    expect(
      tester
          .widget<IconButton>(
            find.byWidgetPredicate(
              (widget) => widget is IconButton && widget.tooltip == 'Add one',
            ),
          )
          .onPressed,
      isNull,
    );
    await tester.tap(find.text('Orders').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('POS').first);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Remove one'), findsOneWidget);
    expect(
      tester
          .widget<IconButton>(
            find.byWidgetPredicate(
              (widget) => widget is IconButton && widget.tooltip == 'Add one',
            ),
          )
          .onPressed,
      isNull,
    );
    await tester.tap(find.byKey(const ValueKey('exit-preview')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pharmacy management'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New sale'));
    await tester.pumpAndSettle();
    expect(find.text('Your basket is empty.'), findsOneWidget);
  });

  testWidgets('orders can be filtered and opened without processing', (
    tester,
  ) async {
    await tester.pumpWidget(const DemoPreviewApp(locale: Locale('en')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pharmacy management'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Orders'));
    await tester.pumpAndSettle();
    expect(find.text('Example order A'), findsOneWidget);
    expect(find.text('Example order B'), findsOneWidget);
    await tester.tap(find.text('All').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Preparing').last);
    await tester.pumpAndSettle();
    expect(find.text('Example order A'), findsNothing);
    await tester.tap(find.text('Example order B'));
    await tester.pumpAndSettle();
    expect(
      find.text('Order processing is unavailable in preview.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
  });

  testWidgets('management preview is isolated and discarded on exit', (
    tester,
  ) async {
    final reference = _ReferenceRepository();
    await tester.pumpWidget(
      DemoPreviewApp(
        referenceRepository: reference,
        locale: const Locale('en'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pharmacy management'));
    await tester.pumpAndSettle();

    expect(find.textContaining('management data is fictional'), findsOneWidget);
    expect(find.text('Welcome to PharmaSuite'), findsOneWidget);
    expect(find.text('8'), findsOneWidget);
    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Suppliers').last);
    await tester.tap(find.text('Suppliers').last);
    await tester.pumpAndSettle();
    expect(find.text('Fictional supplier'), findsOneWidget);
    expect(find.byTooltip('Receive purchase'), findsNothing);
    expect(reference.searchCount, 0);

    await tester.tap(find.text('Add supplier'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).first,
      'Temporary supplier',
    );
    await tester.tap(find.text('Save supplier'));
    await tester.pumpAndSettle();
    expect(find.text('Temporary supplier'), findsOneWidget);

    await tester.tap(find.text('Inventory').last);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Fictional sample item'),
      300,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.text('Fictional sample item'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('exit-preview')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pharmacy management'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Suppliers').last);
    await tester.tap(find.text('Suppliers').last);
    await tester.pumpAndSettle();
    expect(find.text('Temporary supplier'), findsNothing);
    expect(find.text('Fictional supplier'), findsOneWidget);
  });

  testWidgets('preview switches theme, language and experience', (
    tester,
  ) async {
    final reference = _ReferenceRepository();
    await tester.pumpWidget(
      DemoPreviewApp(
        referenceRepository: reference,
        locale: const Locale('en'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pharmacy management'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Switch theme'));
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.text('Welcome to PharmaSuite'))).brightness,
      Brightness.dark,
    );
    await tester.tap(find.text('عربي'));
    await tester.pumpAndSettle();
    expect(find.text('مرحباً بك في جرين كير'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('مرحباً بك في جرين كير'))),
      TextDirection.rtl,
    );
    await tester.tap(find.byTooltip('تبديل التجربة'));
    await tester.pumpAndSettle();
    expect(reference.searchCount, 1);
    await tester.scrollUntilVisible(
      find.text('Reference result for test'),
      400,
    );
    expect(find.text('Reference result for test'), findsOneWidget);
    await tester.tap(find.byTooltip('تبديل التجربة'));
    await tester.pumpAndSettle();
    expect(find.text('مرحباً بك في جرين كير'), findsOneWidget);
  });

  testWidgets('customer entry uses the public reference repository only', (
    tester,
  ) async {
    final reference = _ReferenceRepository();
    await tester.pumpWidget(
      DemoPreviewApp(
        referenceRepository: reference,
        locale: const Locale('en'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.text('Customer application: demo and public catalog'),
    );
    await tester.pumpAndSettle();
    expect(reference.searchCount, 1);
    await tester.scrollUntilVisible(
      find.text('Reference result for test'),
      400,
    );
    expect(find.text('Reference result for test'), findsOneWidget);
    expect(find.textContaining('not a store'), findsOneWidget);
    expect(find.text('Configure product'), findsNothing);
    expect(find.text('Fictional sample item'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('exit-preview')));
    await tester.pumpAndSettle();
    expect(find.text('Pharmacy management'), findsOneWidget);
  });

  testWidgets('Arabic preview supports a narrow viewport', (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const DemoPreviewApp(locale: Locale('ar')));
    await tester.pumpAndSettle();
    final entry = find.text('إدارة الصيدلية');
    expect(Directionality.of(tester.element(entry)), TextDirection.rtl);
    await tester.tap(entry);
    await tester.pumpAndSettle();
    expect(find.textContaining('بيانات الإدارة خيالية ومؤقتة'), findsOneWidget);
    await tester.tap(find.text('البيع'));
    await tester.pumpAndSettle();
    expect(find.text('نقطة البيع'), findsWidgets);
    await tester.tap(find.text('الطلبات'));
    await tester.pumpAndSettle();
    expect(find.text('طلب تجريبي أ'), findsOneWidget);
  });

  testWidgets('customer navigation works in narrow Arabic preview', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      DemoPreviewApp(
        referenceRepository: _ReferenceRepository(),
        locale: const Locale('ar'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('تطبيق العميل: معاينة تجريبية وكتالوج عام'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('السلة'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('ملخص الطلب التجريبي'), 200);
    expect(find.text('ملخص الطلب التجريبي'), findsOneWidget);
    await tester.tap(find.text('المزيد'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('الملف الشخصي'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('بيانات العميل'), 200);
    expect(find.text('بيانات العميل'), findsOneWidget);
  });

  test('demo repository rejects financial writes', () async {
    final repositories = DemoRepositories();
    await expectLater(
      repositories.suppliers.createPurchase('demo-pharmacy', '', {}),
      throwsFormatException,
    );
    expect(
      await repositories.suppliers.listPurchases('demo-pharmacy', ''),
      isEmpty,
    );
  });

  test('demo catalog changes remain temporary and unverified', () async {
    final repositories = DemoRepositories();
    final freshRepositories = DemoRepositories();
    final session = DemoRepositories.session;
    final category = await repositories.catalog.createCategory(
      session.pharmacyId,
      session.accessToken,
      {'slug': 'custom', 'name_en': 'Temporary category', 'name_ar': null},
    );
    final product = await repositories.catalog.createProduct(
      session.pharmacyId,
      session.accessToken,
      {
        'name_en': 'Temporary product',
        'name_ar': null,
        'category_id': category.id,
        'product_kind': 'medicine',
        'selling_price': '1.00',
        'minimum_stock': 0,
      },
    );
    expect(product.verificationStatus, 'unverified');
    expect(product.listingStatus, 'draft');
    expect(
      await repositories.catalog.listProducts(session.pharmacyId, ''),
      hasLength(2),
    );
    expect(
      await freshRepositories.catalog.listProducts(session.pharmacyId, ''),
      hasLength(1),
    );
    await expectLater(
      repositories.catalog.createCategory(session.pharmacyId, '', {
        'slug': 'custom',
        'name_en': 'Duplicate',
      }),
      throwsFormatException,
    );
  });
}

class _ReferenceRepository implements GlobalCatalogRepository {
  int searchCount = 0;

  @override
  List<String> get supportedProductKinds => const ['health_product'];

  @override
  Future<List<GlobalCatalogProduct>> searchGlobalCatalog({
    required String pharmacyId,
    String? query,
    String? barcode,
    String? productKind,
    String? providerId,
    int limit = 50,
    int offset = 0,
  }) async {
    searchCount++;
    return const [
      GlobalCatalogProduct(
        id: 'test-reference',
        nameEnglish: 'Reference result for test',
        productKind: 'health_product',
        verificationStatus: 'unverified',
        marketStatus: 'unknown',
        originClassification: 'unknown',
      ),
    ];
  }

  @override
  Future<CatalogProduct> selectGlobalProduct({
    required String pharmacyId,
    required String globalProductId,
    String? categoryId,
    required String sellingPrice,
    String? purchaseCost,
    int minimumStock = 0,
  }) => throw StateError('Reference writes are not available in preview');
}
