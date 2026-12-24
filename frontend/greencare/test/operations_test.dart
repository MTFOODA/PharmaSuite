import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:greencare/app/greencare_theme.dart';
import 'package:greencare/app/pharma_design.dart';
import 'package:greencare/app/management_navigation.dart';
import 'package:greencare/features/demo/data/demo_repositories.dart';
import 'package:greencare/features/operations/domain/pharmacy_operations.dart';
import 'package:greencare/features/operations/presentation/operations_cubit.dart';
import 'package:greencare/features/operations/presentation/pharmacy_workspace_page.dart';
import 'package:greencare/features/operations/presentation/pos_page.dart';
import 'package:greencare/features/pricing/domain/egp_price.dart';
import 'package:greencare/features/shelves/domain/trade_alphabet.dart';
import 'package:greencare/l10n/app_localizations.dart';
import 'package:greencare/features/shelves/presentation/shelves_cubit.dart';
import 'package:greencare/features/shelves/domain/storage_layout.dart';
import 'package:greencare/features/inventory/domain/inventory.dart';
import 'package:greencare/features/inventory/data/inventory_repository.dart';
import 'package:greencare/features/inventory/presentation/inventory_cubit.dart';
import 'package:greencare/features/operations/presentation/pharmacy_settings_page.dart';
import 'package:greencare/features/operations/data/pharmacy_settings_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    for (final family in [
      'DMSans',
      'Manrope',
      'NotoSansArabic',
      'MaterialIcons',
    ]) {
      final file = family == 'MaterialIcons'
          ? 'fonts/MaterialIcons-Regular.otf'
          : 'assets/fonts/$family.ttf';
      await (FontLoader(family)..addFont(rootBundle.load(file))).load();
    }
  });
  test(
    'POS uses exact minor units and prevents invalid quantities or mode mixing',
    () async {
      final repo = _Operations(), cubit = PosCubit(repo, 'test-tenant');
      addTearDown(cubit.close);
      await cubit.search();
      final product = cubit.state.products.first;
      cubit.quantity(product, 3);
      expect(cubit.state.total.minor, 7650);
      cubit.quantity(product, 41);
      expect(cubit.state.lines.single.quantity, 3);
      await cubit.search(demo: true);
      expect(cubit.state.demo, false);
      cubit.quantity(product, 0);
      await cubit.search(demo: true);
      expect(cubit.state.demo, true);
      cubit.quantity(product, 1);
      expect(cubit.state.lines, isEmpty);
    },
  );
  test(
    'shelves load beyond the first 100 balances without losing positions',
    () async {
      final repo = _PagedStock(),
          cubit = ShelvesCubit(repo, _EmptyLayout(), DemoRepositories.session);
      addTearDown(cubit.close);
      await cubit.load();
      expect(cubit.state.items.length, 245);
      expect(repo.offsets, [0, 100, 200]);
    },
  );
  test(
    'Supabase-style repository exceptions become visible inventory errors',
    () async {
      final repo = _PagedStock()..fail = true,
          cubit = InventoryCubit(repo, DemoRepositories.session);
      addTearDown(cubit.close);
      await cubit.load(search: '', locationId: null);
      expect(cubit.state.error, isNotNull);
      expect(cubit.state.isLoading, false);
    },
  );
  test(
    'settings retry preserves request identity and initial payload',
    () async {
      final repo = _Settings(), cubit = PharmacySettingsCubit(repo, 'test');
      addTearDown(cubit.close);
      await cubit.load();
      await cubit.save({
        'address': 'First',
        'phone': '',
        'delivery_enabled': false,
        'delivery_fee': '0.00',
      });
      expect(cubit.state.uncertain, true);
      await cubit.save({'address': 'Must not replace uncertain request'});
      expect(repo.requests.first, repo.requests.last);
      expect(repo.payload!['address'], 'First');
      expect(cubit.state.saved, true);
    },
  );
  test('uncertain response preserves idempotency key and freezes editing until retry', () async {
    final repo = _Operations()..timeout = true,
        cubit = PosCubit(repo, 'test-tenant');
    addTearDown(cubit.close);
    await cubit.search();
    final product = cubit.state.products.first;
    cubit.quantity(product, 2);
    await cubit.confirm();
    expect(cubit.state.uncertain, true);
    cubit.quantity(product, 1);
    expect(cubit.state.lines.single.quantity, 2);
    await cubit.confirm();
    expect(repo.requests.length, 2);
    expect(repo.requests.first, repo.requests.last);
    expect(cubit.state.receipt, isNotNull);
    expect(cubit.state.lines, isEmpty);
  });
  test('changed price recalculates basket and requires another explicit confirmation', () async {
    final repo = _Operations()..changed = true,
        cubit = PosCubit(repo, 'test-tenant');
    addTearDown(cubit.close);
    await cubit.search();
    cubit.quantity(cubit.state.products.first, 3);
    await cubit.confirm();
    expect(cubit.state.error, 'price_changed');
    expect(cubit.state.total.minor, 3690);
    expect(cubit.state.receipt, isNull);
    await cubit.confirm();
    expect(repo.requests.first, isNot(repo.requests.last));
    expect(repo.lastLines.single.product.price.decimal, '12.30');
  });
  test(
    'trade ordering uses commercial names and normalized Arabic-only names',
    () {
      expect(TradeAlphabet.section('Branded medicine', 'دواء'), 'A–C');
      expect(TradeAlphabet.section('', 'أقراص'), 'أ–ج');
      expect(TradeAlphabet.section('', 'مَرْهَم'), 'ك–ي');
      final names = ['يود', 'ثوم', 'أقراص', 'بخاخ'];
      names.sort(
        (a, b) => TradeAlphabet.key('', a).compareTo(TradeAlphabet.key('', b)),
      );
      expect(names, ['أقراص', 'بخاخ', 'ثوم', 'يود']);
    },
  );
  for (final ar in [false, true]) {
    testWidgets(
      'persistent settings form ${ar ? 'Arabic mobile' : 'English desktop'}',
      (tester) async {
        tester.view.physicalSize = ar
            ? const Size(390, 844)
            : const Size(1440, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final collapsed = ValueNotifier(false);
        addTearDown(collapsed.dispose);
        await tester.pumpWidget(
          ManagementNavigationScope(
            collapsed: collapsed,
            liveOperations: true,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              locale: Locale(ar ? 'ar' : 'en'),
              theme: GreenCareTheme.create(Brightness.dark),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: PharmacySettingsPage(
                session: DemoRepositories.session,
                repository: _Settings(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final save = find.text(ar ? 'حفظ الإعدادات' : 'Save settings');
        await tester.ensureVisible(save);
        await tester.pumpAndSettle();
        await tester.tap(save);
        await tester.pumpAndSettle();
        final retry = find.text(ar ? 'إعادة نفس الحفظ' : 'Retry same save');
        expect(retry, findsOneWidget);
        await tester.ensureVisible(retry);
        await tester.tap(retry);
        await tester.pumpAndSettle();
        expect(
          find.text(ar ? 'تم حفظ الإعدادات.' : 'Settings saved.'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }
  testWidgets(
    'mobile POS records a labelled training receipt after explicit confirmation',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          theme: GreenCareTheme.create(Brightness.light),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: PharmacyPosPage(
            session: DemoRepositories.session,
            repository: _Operations(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Switch).first);
      await tester.pumpAndSettle();
      final product = find.text('Fictional test product 0');
      await tester.ensureVisible(product);
      await tester.tap(product);
      await tester.pumpAndSettle();
      final confirm = find.text('Record training sale');
      await tester.ensureVisible(confirm);
      await tester.pumpAndSettle();
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(find.text('TRAINING ONLY — no real payment'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
    },
  );
  for (final width in [1440.0, 768.0, 390.0]) {
    for (final ar in [false, true]) {
      for (final dark in [false, true]) {
        for (final pos in [false, true]) {
          testWidgets(
            '${pos ? 'POS' : 'workspace'} $width ${ar ? 'ar' : 'en'} ${dark ? 'dark' : 'light'}',
            (tester) async {
              tester.view.physicalSize = Size(
                width,
                width == 1440
                    ? 900
                    : width == 768
                    ? 1024
                    : 844,
              );
              tester.view.devicePixelRatio = 1;
              addTearDown(tester.view.resetPhysicalSize);
              addTearDown(tester.view.resetDevicePixelRatio);
              final boundary = GlobalKey(), collapsed = ValueNotifier(false);
              addTearDown(collapsed.dispose);
              await tester.pumpWidget(
                RepaintBoundary(
                  key: boundary,
                  child: ManagementNavigationScope(
                    collapsed: collapsed,
                    liveOperations: true,
                    child: MaterialApp(
                      locale: Locale(ar ? 'ar' : 'en'),
                      theme: GreenCareTheme.create(
                        dark ? Brightness.dark : Brightness.light,
                      ),
                      localizationsDelegates:
                          AppLocalizations.localizationsDelegates,
                      supportedLocales: AppLocalizations.supportedLocales,
                      builder: (context, child) =>
                          PharmaBackground(child: child!),
                      home: pos
                          ? PharmacyPosPage(
                              session: DemoRepositories.session,
                              repository: _Operations(),
                            )
                          : PharmacyWorkspacePage(
                              session: DemoRepositories.session,
                              repository: _Operations(),
                            ),
                    ),
                  ),
                ),
              );
              await tester.pumpAndSettle();
              expect(tester.takeException(), isNull);
              if (pos) {
                await tester.tap(find.byType(Switch).first);
                await tester.pumpAndSettle();
                expect(find.text('DEMO'), findsWidgets);
                expect(tester.takeException(), isNull);
              }
              if (const bool.fromEnvironment('PHARMA_CAPTURE_OPERATIONS')) {
                final context = tester.element(find.byType(MaterialApp).first);
                final images = tester
                    .widgetList<Image>(find.byType(Image))
                    .toList();
                await tester.runAsync(() async {
                  for (final img in images) {
                    await precacheImage(img.image, context);
                  }
                });
                await tester.pumpAndSettle();
                await tester.runAsync(() async {
                  final image =
                      await (boundary.currentContext!.findRenderObject()!
                              as RenderRepaintBoundary)
                          .toImage();
                  final bytes = await image.toByteData(
                    format: ui.ImageByteFormat.png,
                  );
                  final path =
                      '../../docs/visual-verification/operations-2026-12-21/${pos ? 'pos' : 'dashboard'}-${width.toInt()}-${ar ? 'ar' : 'en'}-${dark ? 'dark' : 'light'}.png';
                  final file = File(path);
                  await file.parent.create(recursive: true);
                  await file.writeAsBytes(bytes!.buffer.asUint8List());
                  image.dispose();
                });
              }
            },
          );
        }
      }
    }
  }
}

/// بيانات اختبار محلية فقط؛ لا تدخل حاوية الحقن أو البناء المنشور.
class _Operations implements PharmacyOperationsRepository {
  bool timeout = false, changed = false;
  final requests = <String>[];
  List<PosLine> lastLines = [];
  @override
  Future<List<PosProduct>> products(
    String pharmacyId,
    String query,
    bool demo,
    int offset,
  ) async => [
    for (var i = 0; i < 4; i++)
      PosProduct(
        id: 'test-$i',
        name: 'Fictional test product $i',
        arabicName: 'منتج اختباري خيالي $i',
        sku: 'TEST-$i',
        price: EgpAmount(2550),
        regular: EgpAmount(3000),
        available: 40,
        demo: demo,
      ),
  ];
  @override
  Future<Map<String, dynamic>> confirm(
    String pharmacyId,
    String requestId,
    List<PosLine> lines,
    bool demo,
  ) async {
    requests.add(requestId);
    lastLines = lines;
    if (timeout) {
      timeout = false;
      throw Exception('Simulated missing response');
    }
    if (changed) {
      changed = false;
      throw const OperationFailure('price_changed');
    }
    return {
      'order_id': 'test-order',
      'is_demo': demo,
      'total': '51.00',
      'cash': '51.00',
      'change': '0.00',
      'lines': [],
    };
  }

  @override
  Future<Map<String, EgpAmount>> quote(
    String pharmacyId,
    List<String> ids,
  ) async => {for (final id in ids) id: EgpAmount(1230)};
  @override
  Future<WorkspaceSnapshot> workspace(String pharmacyId, int days) async =>
      WorkspaceSnapshot({
        'name': 'Fictional test pharmacy',
        'name_ar': 'صيدلية اختبار خيالية',
        'products': 130,
        'demo_products': 130,
        'units': 1100,
        'staff': 1,
        'orders': 5,
        'revenue': '0.00',
        'demo_revenue': '255.00',
        'recent_orders': [],
        'alerts': [],
        'series': [
          for (var i = 0; i < 7; i++)
            {
              'date': '2026-12-${i + 15}',
              'revenue': '0.00',
              'demo_revenue': '${(i + 1) * 10}.00',
            },
        ],
      });
}

const _stock = InventoryItem(
  productId: 'test',
  nameEnglish: 'Test stock',
  productKind: 'other',
  verificationStatus: 'unverified',
  listingStatus: 'draft',
  sellingPrice: '1.00',
  locationId: 'test-store',
  locationName: 'Test store',
  locationType: 'store',
  quantityOnHand: 1,
  quantityReserved: 0,
  availableQuantity: 1,
  minimumStock: 1,
);

class _PagedStock implements InventoryRepository {
  final offsets = <int>[];
  bool fail = false;
  @override
  Future<List<InventoryLocation>> listLocations(
    String pharmacyId,
    String accessToken,
  ) async => [];
  @override
  Future<List<InventoryItem>> listItems(
    String pharmacyId,
    String accessToken, {
    String? locationId,
    String? search,
    required int offset,
    int limit = 100,
  }) async {
    if (fail) throw Exception('Simulated Data API failure');
    offsets.add(offset);
    return List.generate((245 - offset).clamp(0, limit), (_) => _stock);
  }
}

class _EmptyLayout implements StorageLayoutRepository {
  @override
  bool get isPreview => false;
  @override
  Future<List<StorageNode>> load(String pharmacyId) async => [];
  @override
  Future<void> save(String pharmacyId, StorageNode node) async {}
}

class _Settings implements PharmacySettingsRepository {
  final requests = <String>[];
  Map<String, dynamic>? payload;
  @override
  Future<Map<String, dynamic>> load(String pharmacyId) async => {
    'address': '',
    'phone': '',
    'delivery_fee': '0.00',
    'delivery_enabled': false,
  };
  @override
  Future<void> save(
    String pharmacyId,
    String requestId,
    Map<String, dynamic> values,
  ) async {
    requests.add(requestId);
    payload = values;
    if (requests.length == 1) throw Exception('Simulated uncertain response');
  }
}
