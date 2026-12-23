import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:greencare/app/greencare_theme.dart';
import 'package:greencare/app/management_navigation.dart';
import 'package:greencare/app/pharma_design.dart';
import 'package:greencare/app/pharma_icon.dart';
import 'package:greencare/features/demo/data/demo_repositories.dart';
import 'package:greencare/features/operations/domain/pharmacy_operations.dart';
import 'package:greencare/features/operations/presentation/pharmacy_workspace_page.dart';
import 'package:greencare/features/operations/presentation/workspace_record_cards.dart';
import 'package:greencare/features/operations/presentation/workspace_records_cubit.dart';
import 'package:greencare/features/operations/presentation/workspace_records_page.dart';
import 'package:greencare/features/pricing/domain/egp_price.dart';
import 'package:greencare/l10n/app_localizations.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    for (final family in [
      'DMSans',
      'Manrope',
      'NotoSansArabic',
      'MaterialIcons',
    ]) {
      await (FontLoader(family)..addFont(
            rootBundle.load(
              family == 'MaterialIcons'
                  ? 'fonts/MaterialIcons-Regular.otf'
                  : 'assets/fonts/$family.ttf',
            ),
          ))
          .load();
    }
  });
  test('application icons use the shared semantic entry point', () {
    for (final file
        in Directory('lib')
            .listSync(recursive: true)
            .whereType<File>()
            .where(
              (f) =>
                  f.path.endsWith('.dart') &&
                  !f.path.endsWith('pharma_icon.dart'),
            )) {
      expect(
        RegExp(r'\bIcon\(').hasMatch(file.readAsStringSync()),
        false,
        reason: 'Use PharmaIcon in ${file.path}',
      );
    }
  });
  testWidgets(
    'semantic icons inherit control size and keep recognizable glyphs',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(size: Size(390, 844)),
            child: Center(
              child: IconTheme(
                data: const IconThemeData(size: 32),
                child: const PharmaIcon(
                  Icons.inventory_2_outlined,
                  semanticLabel: 'Inventory',
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byType(PharmaIcon)), const Size(32, 32));
      expect(find.byType(Image), findsNothing);
      expect(
        tester.widget<Icon>(find.byType(Icon)).icon,
        Icons.inventory_2_outlined,
      );
      await tester.pumpWidget(
        const MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(size: Size(390, 844), highContrast: true),
            child: PharmaIcon(Icons.inventory_2_outlined),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(Image), findsNothing);
      expect(find.byType(Icon), findsOneWidget);
    },
  );
  test('list paging passes offsets and filters, stale search cannot overwrite new results', () async {
    final repo = _Repository(),
        cubit = WorkspaceRecordsCubit(repo, 'tenant', 'orders');
    addTearDown(cubit.close);
    await cubit.load();
    expect(cubit.state.items.length, 30);
    await cubit.load(next: true);
    expect(cubit.state.items.length, 60);
    await cubit.load(next: true);
    expect(cubit.state.items.length, 65);
    expect(cubit.state.hasMore, false);
    repo.pending = Completer();
    final old = cubit.load(query: 'old');
    await Future<void>.delayed(Duration.zero);
    repo.pending = null;
    await cubit.load(query: 'new', filter: 'demo');
    repo.old!.complete(const WorkspaceRecordPage(items: [], total: 0));
    await old;
    expect(cubit.state.query, 'new');
    expect(cubit.state.filter, 'demo');
    expect(cubit.state.items, isNotEmpty);
  });
  for (final width in [320.0, 390.0, 768.0, 1440.0]) {
    for (final ar in [false, true]) {
      for (final dark in [false, true]) {
        testWidgets(
          'two-column metrics $width ${ar ? 'ar' : 'en'} ${dark ? 'dark' : 'light'}',
          (tester) async {
            tester.view.physicalSize = Size(
              width,
              width >= 1000
                  ? 900
                  : width == 768
                  ? 1024
                  : 844,
            );
            tester.view.devicePixelRatio = 1;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);
            final repo = _Repository(),
                boundary = GlobalKey(),
                collapsed = ValueNotifier(false);
            addTearDown(collapsed.dispose);
            await tester.pumpWidget(
              RepaintBoundary(
                key: boundary,
                child: ManagementNavigationScope(
                  collapsed: collapsed,
                  liveOperations: true,
                  child: MaterialApp(
                    debugShowCheckedModeBanner: false,
                    locale: Locale(ar ? 'ar' : 'en'),
                    theme: GreenCareTheme.create(
                      dark ? Brightness.dark : Brightness.light,
                    ),
                    supportedLocales: AppLocalizations.supportedLocales,
                    localizationsDelegates:
                        AppLocalizations.localizationsDelegates,
                    builder: (context, child) =>
                        PharmaBackground(child: child!),
                    home: PharmacyWorkspacePage(
                      session: DemoRepositories.session,
                      repository: repo,
                    ),
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            final first = find.text(
                  ar ? 'الإيراد التجاري' : 'Commercial revenue',
                ),
                second = find.text(
                  ar ? 'الإيراد التجريبي' : 'Training revenue',
                );
            await tester.scrollUntilVisible(
              find.byKey(const ValueKey('workspace-metrics')),
              120,
              scrollable: find.byType(Scrollable).last,
            );
            await tester.pumpAndSettle();
            final a = tester.getTopLeft(first), b = tester.getTopLeft(second);
            expect((a.dy - b.dy).abs(), lessThan(2));
            expect((a.dx - b.dx).abs(), greaterThan(80));
            final list = tester.widget<ListView>(find.byType(ListView).last),
                children =
                    (list.childrenDelegate as SliverChildListDelegate).children;
            expect(children.whereType<WorkspaceAlertCard>().length, 3);
            expect(children.whereType<WorkspaceOrderCard>().length, 3);
            if (const bool.fromEnvironment('PHARMA_CAPTURE_COMPACT') &&
                width != 320) {
              final context = tester.element(find.byType(MaterialApp));
              final images = tester
                  .widgetList<Image>(find.byType(Image))
                  .toList();
              await tester.runAsync(() async {
                for (final image in images) {
                  await precacheImage(image.image, context);
                }
              });
              await tester.pumpAndSettle();
              await tester.runAsync(() async {
                final picture =
                    await (boundary.currentContext!.findRenderObject()!
                            as RenderRepaintBoundary)
                        .toImage();
                final bytes = await picture.toByteData(
                  format: ui.ImageByteFormat.png,
                );
                final file = File(
                  '../../docs/visual-verification/refinement-2026-12-23/dashboard-${width.toInt()}-${ar ? 'ar' : 'en'}-${dark ? 'dark' : 'light'}.png',
                );
                await file.parent.create(recursive: true);
                await file.writeAsBytes(bytes!.buffer.asUint8List());
                picture.dispose();
              });
            }
          },
        );
      }
    }
  }
  for (final kind in ['orders', 'alerts']) {
    for (final ar in [false, true]) {
      testWidgets(
        'See more $kind ${ar ? 'ar' : 'en'} opens searchable filtered complete page',
        (tester) async {
          tester.view.physicalSize = const Size(390, 844);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final repo = _Repository(),
              collapsed = ValueNotifier(false),
              boundary = GlobalKey();
          addTearDown(collapsed.dispose);
          final router = GoRouter(
            routes: [
              GoRoute(
                path: '/',
                builder: (_, _) => PharmacyWorkspacePage(
                  session: DemoRepositories.session,
                  repository: repo,
                ),
              ),
              GoRoute(
                path: '/$kind',
                builder: (_, _) => WorkspaceRecordsPage(
                  session: DemoRepositories.session,
                  repository: repo,
                  kind: kind,
                ),
              ),
            ],
          );
          addTearDown(router.dispose);
          await tester.pumpWidget(
            RepaintBoundary(
              key: boundary,
              child: ManagementNavigationScope(
                collapsed: collapsed,
                liveOperations: true,
                child: MaterialApp.router(
                  debugShowCheckedModeBanner: false,
                  routerConfig: router,
                  locale: Locale(ar ? 'ar' : 'en'),
                  theme: GreenCareTheme.create(Brightness.dark),
                  supportedLocales: AppLocalizations.supportedLocales,
                  localizationsDelegates:
                      AppLocalizations.localizationsDelegates,
                  builder: (context, child) => PharmaBackground(child: child!),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final button = find.byKey(ValueKey('see-all-$kind'));
          await tester.scrollUntilVisible(
            button,
            350,
            scrollable: find.byType(Scrollable).last,
          );
          await tester.pumpAndSettle();
          await tester.tap(button);
          await tester.pumpAndSettle();
          expect(
            find.text(
              kind == 'orders'
                  ? (ar ? 'كل الطلبات' : 'All orders')
                  : (ar ? 'كل تنبيهات المخزون' : 'All stock alerts'),
            ),
            findsOneWidget,
          );
          await tester.enterText(
            find.byType(TextFormField).first,
            'Arabic search',
          );
          await tester.pump(const Duration(milliseconds: 350));
          await tester.pumpAndSettle();
          expect(repo.query, 'Arabic search');
          expect(find.byType(DropdownButtonFormField<String>), findsOneWidget);
          await tester.tap(find.byType(DropdownButtonFormField<String>));
          await tester.pumpAndSettle();
          await tester.tap(find.text(ar ? 'تجريبي' : 'Training').last);
          await tester.pumpAndSettle();
          expect(repo.filter, 'demo');
          expect(tester.takeException(), isNull);
          if (const bool.fromEnvironment('PHARMA_CAPTURE_COMPACT')) {
            await tester.runAsync(() async {
              final context = tester.element(find.byType(MaterialApp));
              for (final image in tester.widgetList<Image>(
                find.byType(Image),
              )) {
                await precacheImage(image.image, context);
              }
            });
            await tester.pumpAndSettle();
            await tester.runAsync(() async {
              final picture =
                  await (boundary.currentContext!.findRenderObject()!
                          as RenderRepaintBoundary)
                      .toImage();
              final bytes = await picture.toByteData(
                format: ui.ImageByteFormat.png,
              );
              final file = File(
                '../../docs/visual-verification/refinement-2026-12-23/$kind-390-${ar ? 'ar' : 'en'}-dark.png',
              );
              await file.parent.create(recursive: true);
              await file.writeAsBytes(bytes!.buffer.asUint8List());
              picture.dispose();
            });
          }
        },
      );
    }
  }
}

// بيانات اختبار خيالية فقط؛ الإنتاج يستعمل RPC المؤجر.
class _Repository
    implements PharmacyOperationsRepository, WorkspaceRecordsRepository {
  Completer<WorkspaceRecordPage>? pending, old;
  String query = '', filter = 'all';
  Map<String, dynamic> order(int i) => {
    'id': 'order-$i',
    'status': 'completed',
    'is_demo': true,
    'created_at': '2026-12-21',
    'total': '12.00',
    'receipt_number': i,
    'receipt': null,
  };
  Map<String, dynamic> alert(int i) => {
    'id': 'alert-$i',
    'name_en': 'Fictional alert $i',
    'name_ar': 'تنبيه اختباري $i',
    'available': 1,
    'minimum_stock': 10,
    'expires_on': '2027-01-01',
    'demo_scenario': 'test',
  };
  @override
  Future<WorkspaceSnapshot> workspace(String id, int days) async =>
      WorkspaceSnapshot({
        'name': 'Fictional pharmacy',
        'products': 130,
        'units': 14352,
        'orders': 8,
        'demo_products': 0,
        'revenue': '0.00',
        'demo_revenue': '531.18',
        'series': [
          for (var i = 0; i < 7; i++)
            {
              'date': '2026-12-${15 + i}',
              'revenue': '0.00',
              'demo_revenue': [
                '21.18',
                '30.00',
                '100.00',
                '50.00',
                '80.00',
                '150.00',
                '100.00',
              ][i],
            },
        ],
        'recent_orders': [for (var i = 0; i < 8; i++) order(i)],
        'alerts': [for (var i = 0; i < 8; i++) alert(i)],
      });
  @override
  Future<WorkspaceRecordPage> records(
    String id,
    String kind, {
    required String query,
    required String filter,
    required int offset,
  }) async {
    this.query = query;
    this.filter = filter;
    if (pending != null) {
      old = pending;
      return pending!.future;
    }
    return WorkspaceRecordPage(
      items: [
        for (var i = offset; i < (offset + 30).clamp(0, 65); i++)
          kind == 'orders' ? order(i) : alert(i),
      ],
      total: 65,
    );
  }

  @override
  Future<List<PosProduct>> products(
    String id,
    String query,
    bool demo,
    int offset,
  ) async => [];
  @override
  Future<Map<String, dynamic>> confirm(
    String id,
    String request,
    List<PosLine> lines,
    bool demo,
  ) async => {};
  @override
  Future<Map<String, EgpAmount>> quote(String id, List<String> ids) async => {};
}
