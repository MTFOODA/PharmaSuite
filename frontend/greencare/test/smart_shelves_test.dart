import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:greencare/app/greencare_motion.dart';
import 'package:greencare/app/greencare_theme.dart';
import 'package:greencare/app/preview_controls.dart';
import 'package:greencare/app/management_navigation.dart';
import 'package:greencare/features/demo/data/demo_repositories.dart';
import 'package:greencare/features/demo/data/preview_storage_repository.dart';
import 'package:greencare/features/demo/presentation/demo_preview_app.dart';
import 'package:greencare/features/shelves/domain/storage_layout.dart';
import 'package:greencare/features/shelves/presentation/shelves_cubit.dart';
import 'package:greencare/features/shelves/presentation/smart_shelves_page.dart';
import 'package:greencare/l10n/app_localizations.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
    for (final family in ['DMSans', 'Manrope', 'NotoSansArabic']) {
      final loader = FontLoader(family)
        ..addFont(rootBundle.load('assets/fonts/$family.ttf'));
      await loader.load();
    }
  });
  testWidgets(
    'sidebar collapse animates without overflow and persists across routes',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const DemoPreviewApp(locale: Locale('en')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pharmacy management'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Collapse navigation'));
      await tester.pump(const Duration(milliseconds: 110));
      expect(tester.takeException(), isNull);
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byType(ManagementNavigation)).width, 76);
      await tester.tap(find.byTooltip('Inventory'));
      await tester.pump(const Duration(milliseconds: 110));
      expect(tester.takeException(), isNull);
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byType(ManagementNavigation)).width, 76);
      await tester.tap(find.byTooltip('Expand navigation'));
      await tester.pump(const Duration(milliseconds: 110));
      expect(tester.takeException(), isNull);
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byType(ManagementNavigation)).width, 236);
    },
  );
  test(
    'storage paths isolate locations; renaming preserves inventory identity',
    () async {
      final repositories = DemoRepositories();
      final cubit = ShelvesCubit(
        repositories.inventory,
        repositories.storage,
        DemoRepositories.session,
      );
      addTearDown(cubit.close);
      await cubit.load();
      final drawer = cubit.state.nodes.firstWhere(
        (node) => node.id == 'demo-store-A-1',
      );
      expect(cubit.path(drawer).map((n) => n.kind), [
        StorageKind.cabinet,
        StorageKind.shelf,
        StorageKind.drawer,
      ]);
      expect(cubit.contents(drawer).single.availableQuantity, 8);
      cubit.toggleCabinet('demo-store-A');
      cubit.select(drawer.id, productId: 'demo-product');
      expect(cubit.state.openCabinets, contains('demo-store-A'));
      final renamed = StorageNode(
        id: drawer.id,
        locationId: drawer.locationId,
        parentId: drawer.parentId,
        code: drawer.code,
        kind: drawer.kind,
        name: 'Example drawer',
        classification: 'Example classification',
      );
      expect(await cubit.save(renamed), isTrue);
      expect(cubit.contents(renamed).single.availableQuantity, 8);
      final warehouse = cubit.state.nodes.firstWhere(
        (node) => node.id == 'demo-warehouse-A-1',
      );
      expect(cubit.contents(warehouse), isEmpty);
      cubit.selectLocation('demo-warehouse');
      expect(cubit.state.selectedId, isNull);
    },
  );

  test(
    'storage rejects duplicate codes, wrong hierarchy and identity changes',
    () async {
      final repository = PreviewStorageRepository();
      await expectLater(
        repository.save(
          'demo-pharmacy',
          const StorageNode(
            id: 'new',
            locationId: 'demo-store',
            parentId: 'demo-store-A-shelf',
            name: 'Duplicate',
            code: 'demo-a1',
            kind: StorageKind.drawer,
          ),
        ),
        throwsFormatException,
      );
      await expectLater(
        repository.save(
          'demo-pharmacy',
          const StorageNode(
            id: 'new',
            locationId: 'demo-store',
            parentId: 'demo-store-A-1',
            name: 'Wrong parent',
            code: 'new',
            kind: StorageKind.shelf,
          ),
        ),
        throwsFormatException,
      );
      await expectLater(
        repository.save(
          'demo-pharmacy',
          const StorageNode(
            id: 'demo-store-A-1',
            locationId: 'demo-store',
            parentId: 'demo-store-A-shelf',
            name: 'Changed code',
            code: 'lost-link',
            kind: StorageKind.drawer,
          ),
        ),
        throwsFormatException,
      );
    },
  );

  testWidgets(
    'product search reveals its drawer; dialog rename retains its code',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repositories = DemoRepositories();
      await tester.pumpWidget(_app(repositories));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Fictional sample');
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile, 'Drawer A1'));
      await tester.pump(const Duration(milliseconds: 110));
      expect(tester.takeException(), isNull);
      await tester.pumpAndSettle();
      expect(find.text('Fictional sample item'), findsWidgets);
      await tester.ensureVisible(
        find.text('Edit name and classification').last,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit name and classification').last);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextFormField).first,
        'Example drawer',
      );
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
      final nodes = await repositories.storage.load('demo-pharmacy');
      expect(
        nodes.firstWhere((node) => node.id == 'demo-store-A-1').name,
        'Example drawer',
      );
      expect(
        nodes.firstWhere((node) => node.id == 'demo-store-A-1').code,
        'DEMO-A1',
      );
      expect(tester.takeException(), isNull);
    },
  );

  for (final size in [
    const Size(1440, 900),
    const Size(768, 1024),
    const Size(390, 844),
  ]) {
    for (final arabic in [false, true]) {
      for (final dark in [false, true]) {
        testWidgets(
          'shelves layout ${size.width.toInt()} ${arabic ? 'ar' : 'en'} ${dark ? 'dark' : 'light'}',
          (tester) async {
            tester.view.physicalSize = size;
            tester.view.devicePixelRatio = 1;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);
            final boundary = GlobalKey();
            await tester.pumpWidget(
              RepaintBoundary(
                key: boundary,
                child: _app(
                  DemoRepositories(),
                  arabic: arabic,
                  dark: dark,
                  reduced: true,
                ),
              ),
            );
            await tester.pumpAndSettle();
            final view = find.byType(SmartShelvesPage);
            expect(
              GreenCareMotion.duration(tester.element(view)),
              Duration.zero,
            );
            await tester.scrollUntilVisible(
              find.text('DEMO-A1'),
              180,
              scrollable: find.byType(Scrollable).last,
            );
            await tester.pumpAndSettle();
            await tester.tap(find.text('DEMO-A1'));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            // صور اختبارية اختيارية؛ لا تُعد مقارنة بصرية مع Figma أو لقطة متصفح حي.
            if (const bool.fromEnvironment('GREENCARE_CAPTURE_WIDGETS')) {
              await tester.runAsync(() async {
                final image =
                    await (boundary.currentContext!.findRenderObject()!
                            as RenderRepaintBoundary)
                        .toImage();
                final bytes = await image.toByteData(
                  format: ui.ImageByteFormat.png,
                );
                final file = File(
                  '../../docs/visual-verification/2026-12-19/widget-renders/shelves-${size.width.toInt()}-${arabic ? 'ar' : 'en'}-${dark ? 'dark' : 'light'}.png',
                );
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

Widget _app(
  DemoRepositories repositories, {
  bool arabic = false,
  bool dark = false,
  bool reduced = false,
}) => MaterialApp(
  debugShowCheckedModeBanner: false,
  locale: Locale(arabic ? 'ar' : 'en'),
  theme: GreenCareTheme.create(dark ? Brightness.dark : Brightness.light),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
      child: PreviewControls(
        onSwitchExperience: () {},
        onToggleLanguage: (_) {},
        onToggleTheme: () {},
        child: SmartShelvesPage(
          session: DemoRepositories.session,
          inventory: repositories.inventory,
          layout: repositories.storage,
        ),
      ),
    ),
  ),
);
