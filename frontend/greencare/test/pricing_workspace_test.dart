import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:greencare/features/demo/data/preview_pricing_repository.dart';
import 'package:greencare/features/catalog/domain/catalog.dart';
import 'package:greencare/features/pricing/domain/egp_price.dart';
import 'package:greencare/features/pricing/domain/pricing_workspace.dart';
import 'package:greencare/features/pricing/presentation/pricing_workbench.dart';
import 'package:greencare/features/pricing/presentation/pricing_workspace_cubit.dart';
import 'package:greencare/l10n/app_localizations.dart';
import 'package:greencare/features/demo/presentation/demo_preview_app.dart';
import 'package:greencare/app/management_navigation.dart';

void main() {
  testWidgets(
    'catalog opens the shared pricing workbench and retains preview changes across navigation',
    (tester) async {
      tester.view.physicalSize = const Size(1500, 1100);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const DemoPreviewApp(locale: Locale('en')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pharmacy management'));
      await tester.pumpAndSettle();
      final catalog = find.descendant(
        of: find.byType(ManagementNavigation),
        matching: find.text('Product Catalog'),
      );
      await tester.tap(catalog);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Prices and offers'),
        250,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Prices and offers'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Update regular price'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), '25.50');
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
      expect(find.text('25.50 EGP'), findsOneWidget);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(find.text('25.50 EGP'), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(ManagementNavigation),
          matching: find.text('Inventory'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(catalog);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Prices and offers'),
        250,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Prices and offers'));
      await tester.pumpAndSettle();
      expect(find.text('25.50 EGP'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );
  test(
    'Cairo wall-clock validation rejects rolled-over dates and wrong offsets',
    () {
      expect(
        parseCairoInput('2028-02-29 23:59'),
        DateTime.utc(2028, 2, 29, 23, 59),
      );
      expect(() => parseCairoInput('2026-02-29 10:00'), throwsFormatException);
      expect(() => parseCairoInput('2026-12-19 24:00'), throwsFormatException);
      expect(() => parseCairoInput('2026-12-19T12:00Z'), throwsFormatException);
    },
  );
  test('failed mutation reuses the request key; repeated clicks do not duplicate it', () async {
    final repository = _PendingRepository();
    final cubit = PricingWorkspaceCubit(repository, 'pharmacy', 'product');
    await cubit.load();
    final first = cubit.setPrice(EgpAmount(12000));
    expect(await cubit.setPrice(EgpAmount(12000)), isFalse);
    repository.requests.single.completeError(
      const FormatException('test network failure'),
    );
    expect(await first, isFalse);
    final retry = cubit.retry();
    expect(repository.keys[0], repository.keys[1]);
    repository.requests.last.complete();
    expect(await retry, isTrue);
    final changed = cubit.setPrice(EgpAmount(11000));
    expect(repository.keys.last, isNot(repository.keys.first));
    repository.requests.last.complete();
    await changed;
    await cubit.close();
  });
  test('preview rejects overlaps, preserves history, and allows repricing after cancellation', () async {
    final repository = _preview();
    final offer = OfferChange(
      price: EgpAmount(12000),
      startLocal: '2027-01-01 10:00',
      endLocal: '2027-01-02 10:00',
    );
    await repository.updateOffer('pharmacy', 'sample', offer, 'one');
    await repository.updateOffer('pharmacy', 'sample', offer, 'one');
    var data = await repository.load('pharmacy', 'sample');
    expect(data.offers.length, 1);
    await expectLater(
      repository.updateOffer(
        'pharmacy',
        'sample',
        OfferChange(price: EgpAmount(11000), startLocal: '2027-01-01 12:00'),
        'overlap',
      ),
      throwsFormatException,
    );
    await expectLater(
      repository.updatePrice('pharmacy', 'sample', EgpAmount(16000), 'price'),
      throwsFormatException,
    );
    await repository.updateOffer(
      'pharmacy',
      'sample',
      OfferChange(
        id: data.offers.single.id,
        price: data.offers.single.price,
        enabled: false,
      ),
      'disable',
    );
    await repository.updatePrice(
      'pharmacy',
      'sample',
      EgpAmount(16000),
      'price',
    );
    data = await repository.load('pharmacy', 'sample');
    expect(data.regular.minor, 16000);
    expect(data.history.length, 3);
  });
  testWidgets(
    'workbench creates, edits and cancels scheduled offers and shows price history',
    (tester) async {
      final repository = _preview();
      await tester.pumpWidget(_app(repository));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Create offer'), 250);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create offer'));
      await tester.pumpAndSettle();
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), '120');
      await tester.enterText(fields.at(1), '2027-01-01 10:00');
      await tester.enterText(fields.at(2), '2027-01-02 10:00');
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
      var data = await repository.load('pharmacy', 'sample');
      expect(data.offers.single.price.minor, 12000);
      await tester.ensureVisible(find.text('Edit offer'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit offer'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, '110');
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
      data = await repository.load('pharmacy', 'sample');
      expect(data.offers.single.price.minor, 11000);
      await tester.ensureVisible(find.text('Cancel offer'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel offer'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Cancel offer'));
      await tester.pumpAndSettle();
      data = await repository.load('pharmacy', 'sample');
      expect(data.offers.single.enabled, isFalse);
      expect(data.history.length, 3);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'narrow Arabic medicine workbench keeps protected edits disabled',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repository = _preview(medicine: true);
      await tester.pumpWidget(_app(repository, arabic: true));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'تعديل السعر العادي'),
            )
            .onPressed,
        isNull,
      );
      await tester.scrollUntilVisible(find.text('إنشاء عرض'), 200);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'إنشاء عرض'),
            )
            .onPressed,
        isNull,
      );
      expect(tester.takeException(), isNull);
    },
  );
}

PreviewPricingRepository _preview({bool medicine = false}) =>
    PreviewPricingRepository()..register(
      CatalogProduct(
        id: 'sample',
        nameEnglish: 'Fictional pricing test',
        productKind: medicine ? 'medicine' : 'other',
        verificationStatus: 'unverified',
        listingStatus: 'draft',
        sellingPrice: '150.00',
        minimumStock: 0,
      ),
    );
Widget _app(PricingWorkspaceRepository repository, {bool arabic = false}) =>
    MaterialApp(
      locale: Locale(arabic ? 'ar' : 'en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) => PricingWorkbench(
                repository: repository,
                pharmacyId: 'pharmacy',
                productId: 'sample',
              ),
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    );

class _PendingRepository implements PricingWorkspaceRepository {
  final requests = <Completer<void>>[];
  final keys = <String>[];
  @override
  Future<PricingWorkspace> load(String pharmacyId, String productId) async =>
      PricingWorkspace(
        productId: productId,
        name: 'test',
        regular: EgpAmount(15000),
      );
  @override
  Future<void> updatePrice(
    String pharmacyId,
    String productId,
    EgpAmount amount,
    String requestId,
  ) {
    keys.add(requestId);
    final request = Completer<void>();
    requests.add(request);
    return request.future;
  }

  @override
  Future<void> updateOffer(
    String pharmacyId,
    String productId,
    OfferChange change,
    String requestId,
  ) => throw UnimplementedError();
}
