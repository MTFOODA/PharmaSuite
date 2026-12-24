import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:greencare/features/catalog/domain/catalog.dart';
import 'package:greencare/features/catalog/domain/global_catalog_repository.dart';
import 'package:greencare/features/catalog/presentation/global_catalog_cubit.dart';
import 'package:greencare/features/catalog/presentation/global_catalog_page.dart';
import 'package:greencare/app/greencare_app.dart';
import 'package:greencare/l10n/app_localizations.dart';

void main() {
  testWidgets(
    'runtime opens the reference catalog without legacy dev sessions or write controls',
    (tester) async {
      final repository = _Repository()..rows = [_product('one')];
      await tester.pumpWidget(
        GreenCareApp(
          referenceRepository: repository,
          locale: const Locale('en'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Global catalog'), findsOneWidget);
      expect(find.text('Fictional test item'), findsOneWidget);
      expect(find.text('Configure product'), findsNothing);
      expect(find.text('Choose a development session'), findsNothing);
    },
  );
  test(
    'new bilingual query supersedes old result and resets pagination',
    () async {
      final repository = _Repository()..pending = true;
      final cubit = GlobalCatalogCubit(repository, 'pharmacy');
      final old = cubit.search(query: 'old');
      final current = cubit.search(
        query: ' كريم ',
        barcode: ' 123 ',
        kind: 'skincare',
      );
      repository.requests[1].complete([_product('current')]);
      await current;
      repository.requests[0].complete([_product('old')]);
      await old;
      expect(cubit.state.products.single.id, 'current');
      expect(repository.searches.last, {
        'query': 'كريم',
        'barcode': '123',
        'kind': 'skincare',
        'offset': 0,
      });
      await cubit.close();
    },
  );

  test(
    'pagination stays bounded and failed next page preserves results',
    () async {
      final repository = _Repository()
        ..rows = List.generate(25, (i) => _product('$i'));
      final cubit = GlobalCatalogCubit(repository, 'pharmacy');
      await cubit.search();
      expect(cubit.state.hasNext, isTrue);
      repository.fail = true;
      await cubit.next();
      expect(cubit.state.offset, 0);
      expect(cubit.state.products.length, 25);
      expect(cubit.state.error, isNotNull);
      repository.fail = false;
      repository.rows = [_product('last')];
      await cubit.retry();
      expect(cubit.state.offset, 25);
      expect(repository.searches.last['offset'], 25);
      expect(cubit.state.hasNext, isFalse);
      await cubit.next();
      expect(repository.searches.length, 3);
      await cubit.search(query: 'new');
      expect(repository.searches.last['offset'], 0);
      await cubit.close();
    },
  );

  test('retry after a failed new search starts at the first page', () async {
    final repository = _Repository()
      ..rows = List.generate(25, (i) => _product('$i'));
    final cubit = GlobalCatalogCubit(repository, 'pharmacy');
    await cubit.search();
    await cubit.next();
    expect(cubit.state.offset, 25);

    repository.fail = true;
    await cubit.search(query: 'new');
    expect(cubit.state.offset, 25);
    expect(cubit.state.error, isNotNull);
    repository.fail = false;
    repository.rows = [_product('matched')];
    await cubit.retry();

    expect(repository.searches.last['query'], 'new');
    expect(repository.searches.last['offset'], 0);
    expect(cubit.state.offset, 0);
    expect(cubit.state.products.single.id, 'matched');
    await cubit.close();
  });

  testWidgets('retry button requests the page that failed', (tester) async {
    final repository = _Repository()
      ..rows = List.generate(25, (i) => _product('$i'));
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: GlobalCatalogPage(
          repository: repository,
          pharmacyId: 'pharmacy',
          canConfigure: false,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final catalogScrollable = find
        .descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        )
        .first;
    repository.fail = true;
    await tester.scrollUntilVisible(
      find.text('Next'),
      500,
      scrollable: catalogScrollable,
    );
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    repository.fail = false;
    repository.rows = [_product('next-page')];
    await tester.scrollUntilVisible(
      find.text('Retry'),
      -500,
      scrollable: catalogScrollable,
    );
    expect(find.text('Could not load the product catalog.'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(repository.searches.last['offset'], 25);
    expect(find.text('2'), findsOneWidget);
  });

  test(
    'closed search ignores completion and selection prevents double submission',
    () async {
      final repository = _Repository()..pending = true;
      final cubit = GlobalCatalogCubit(repository, 'pharmacy');
      final load = cubit.search();
      await cubit.close();
      repository.requests.single.complete([]);
      await load;
      final saving = GlobalCatalogCubit(repository, 'pharmacy');
      repository.selection = Completer<CatalogProduct>();
      final first = saving.select(
        productId: 'one',
        sellingPrice: '12.50',
        purchaseCost: '0.10',
      );
      expect(
        await saving.select(productId: 'one', sellingPrice: '12.50'),
        isFalse,
      );
      expect(repository.selectionCalls, 1);
      expect(repository.price, '12.50');
      expect(repository.cost, '0.10');
      repository.selection!.complete(_draft);
      expect(await first, isTrue);
      expect(saving.state.selectedProduct!.listingStatus, 'draft');
      await saving.close();
    },
  );

  testWidgets(
    'Arabic compact page validates explicit price and saves a draft',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repository = _Repository()..rows = [_product('one')];
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: GlobalCatalogPage(
            repository: repository,
            pharmacyId: 'pharmacy',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        Directionality.of(
          tester.element(find.byKey(const Key('global-query'))),
        ),
        TextDirection.rtl,
      );
      await tester.ensureVisible(find.text('إعداد المنتج'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('إعداد المنتج'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('حفظ مسودة'));
      await tester.pumpAndSettle();
      expect(repository.selectionCalls, 0);
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), '18.25');
      await tester.enterText(fields.at(1), '10.10');
      await tester.tap(find.text('حفظ مسودة'));
      await tester.pumpAndSettle();
      expect(repository.selectionCalls, 1);
      expect(repository.price, '18.25');
      expect(repository.cost, '10.10');
      expect(find.byType(AlertDialog), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}

GlobalCatalogProduct _product(String id) => GlobalCatalogProduct(
  id: id,
  nameEnglish: 'Fictional test item',
  nameArabic: 'منتج اختباري',
  productKind: 'skincare',
  verificationStatus: 'unverified',
  marketStatus: 'unknown',
  originClassification: 'unknown',
);
const _draft = CatalogProduct(
  id: 'draft',
  nameEnglish: 'Test draft',
  productKind: 'skincare',
  verificationStatus: 'unverified',
  listingStatus: 'draft',
  sellingPrice: '12.50',
  minimumStock: 0,
);

class _Repository implements GlobalCatalogRepository {
  bool pending = false;
  bool fail = false;
  List<GlobalCatalogProduct> rows = [];
  final requests = <Completer<List<GlobalCatalogProduct>>>[];
  final searches = <Map<String, Object?>>[];
  Completer<CatalogProduct>? selection;
  int selectionCalls = 0;
  String? price;
  String? cost;

  @override
  List<String> get supportedProductKinds => ['skincare'];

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
    expect(pharmacyId, anyOf('pharmacy', ''));
    expect(limit, 25);
    searches.add({
      'query': query,
      'barcode': barcode,
      'kind': productKind,
      'offset': offset,
    });
    if (fail) throw const FormatException('Test failure');
    if (!pending) return rows;
    final request = Completer<List<GlobalCatalogProduct>>();
    requests.add(request);
    return request.future;
  }

  @override
  Future<CatalogProduct> selectGlobalProduct({
    required String pharmacyId,
    required String globalProductId,
    String? categoryId,
    required String sellingPrice,
    String? purchaseCost,
    int minimumStock = 0,
  }) async {
    selectionCalls++;
    price = sellingPrice;
    cost = purchaseCost;
    return selection == null ? _draft : selection!.future;
  }
}
