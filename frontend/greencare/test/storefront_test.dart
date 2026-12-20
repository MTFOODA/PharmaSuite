import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:greencare/app/greencare_theme.dart';
import 'package:greencare/app/pharma_design.dart';
import 'package:greencare/features/pricing/domain/egp_price.dart';
import 'package:greencare/features/storefront/data/supabase_storefront_repository.dart';
import 'package:greencare/features/storefront/domain/storefront.dart';
import 'package:greencare/features/storefront/presentation/storefront_cubit.dart';
import 'package:greencare/features/storefront/presentation/storefront_page.dart';
import 'package:greencare/l10n/app_localizations.dart';

StorefrontProduct item(String id) => StorefrontProduct(
  id: id,
  name: 'Fictional test care product',
  arabicName: 'منتج رعاية خيالي للاختبار',
  available: 8,
  packageSize: 'Test package',
  regular: EgpAmount.parse('150.00'),
  effective: EgpAmount.parse('120.00'),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
    for (final family in ['DMSans', 'Manrope', 'NotoSansArabic']) {
      await (FontLoader(
        family,
      )..addFont(rootBundle.load('assets/fonts/$family.ttf'))).load();
    }
  });
  test(
    'customer reads only the safe storefront RPC with exact EGP strings',
    () async {
      final requests = <http.Request>[];
      final client = SupabaseClient(
        'https://fixture.supabase.co',
        'fixture-key',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
        httpClient: MockClient((request) async {
          requests.add(request);
          return http.Response(
            jsonEncode([
              {
                'id': 'product-a',
                'name_en': 'Test',
                'regular_price': '150.00',
                'effective_price': '120.00',
                'currency': 'EGP',
                'available_quantity': 8,
              },
            ]),
            200,
            request: request,
            headers: {'content-type': 'application/json'},
          );
        }),
      );
      addTearDown(client.dispose);
      final products = await SupabaseStorefrontRepository(client)
          .products('tenant-a', query: 'عربي', offset: 40);
      expect(
        requests.single.url.path,
        '/rest/v1/rpc/browse_storefront_products',
      );
      expect(
        requests.single.headers['Content-Profile'] ??
            requests.single.headers['content-profile'],
        'greencare',
      );
      expect(jsonDecode(requests.single.body), {
        'p_pharmacy_id': 'tenant-a',
        'p_query': 'عربي',
        'p_limit': 40,
        'p_offset': 40,
      });
      expect(products.single.effective!.minor, 12000);
      expect(products.single.offer!.discountBasisPoints, 2000);
    },
  );
  test(
    'a stale pharmacy response cannot replace the newly selected shop',
    () async {
      final repository = _Shop();
      final cubit = StorefrontCubit(repository);
      addTearDown(cubit.close);
      await cubit.load();
      repository.pending = Completer<List<StorefrontProduct>>();
      final old = cubit.refresh();
      await cubit.select('b');
      repository.pending!.complete([item('stale')]);
      await old;
      expect(cubit.state.pharmacyId, 'b');
      expect(cubit.state.products.single.id, 'b');
    },
  );
  test('pagination appends the next page and stops at the end', () async {
    final repository = _Shop()..paginate = true;
    final cubit = StorefrontCubit(repository);
    addTearDown(cubit.close);
    await cubit.load();
    expect(cubit.state.hasMore, true);
    await cubit.refresh(more: true);
    expect(repository.offsets, [0, 40]);
    expect(cubit.state.products.length, 41);
    expect(cubit.state.hasMore, false);
  });
  test('dark text and primary controls retain readable contrast', () {
    final colors = GreenCareTheme.create(Brightness.dark).colorScheme;
    double contrast(Color a, Color b) {
      final x = a.computeLuminance(), y = b.computeLuminance();
      return ((x > y ? x : y) + .05) / ((x > y ? y : x) + .05);
    }

    expect(
      contrast(colors.onSurface, colors.surface),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      contrast(colors.onSurfaceVariant, colors.surfaceContainerLow),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      contrast(colors.onPrimary, colors.primary),
      greaterThanOrEqualTo(4.5),
    );
  });
  for (final size in [
    const Size(1440, 900),
    const Size(768, 1024),
    const Size(390, 844),
  ]) {
    for (final ar in [false, true]) {
      for (final dark in [false, true]) {
        testWidgets(
          'storefront ${size.width.toInt()} ${ar ? 'ar' : 'en'} ${dark ? 'dark' : 'light'}',
          (tester) async {
            tester.view.physicalSize = size;
            tester.view.devicePixelRatio = 1;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);
            final boundary = GlobalKey();
            await tester.pumpWidget(
              MaterialApp(
                builder: (context, child) => RepaintBoundary(
                  key: boundary,
                  child: PharmaBackground(
                    child: child ?? const SizedBox.shrink(),
                  ),
                ),
                locale: Locale(ar ? 'ar' : 'en'),
                theme: GreenCareTheme.create(
                  dark ? Brightness.dark : Brightness.light,
                ),
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: StorefrontPage(repository: _Shop()),
              ),
            );
            await tester.pumpAndSettle();
            expect(find.text('PharmaSuite'), findsOneWidget);
            await tester.scrollUntilVisible(
              find.byTooltip(ar ? 'إضافة للمفضلة' : 'Save favorite'),
              150,
              scrollable: find
                  .descendant(
                    of: find.byType(CustomScrollView),
                    matching: find.byType(Scrollable),
                  )
                  .first,
            );
            await tester.pumpAndSettle();
            await tester.tap(
              find.byTooltip(ar ? 'إضافة للمفضلة' : 'Save favorite'),
            );
            await tester.pumpAndSettle();
            expect(
              find.byTooltip(ar ? 'إزالة من المفضلة' : 'Remove favorite'),
              findsOneWidget,
            );
            expect(find.text('120.00 EGP'), findsOneWidget);
            expect(find.text('150.00 EGP'), findsOneWidget);
            expect(tester.takeException(), isNull);
            if (const bool.fromEnvironment('GREENCARE_CAPTURE_WIDGETS')) {
              tester
                  .state<ScrollableState>(
                    find
                        .descendant(
                          of: find.byType(CustomScrollView),
                          matching: find.byType(Scrollable),
                        )
                        .first,
                  )
                  .position
                  .jumpTo(0);
              await tester.pumpAndSettle();
              final imageWidgets = tester
                  .widgetList<Image>(find.byType(Image))
                  .toList();
              final imageContext = tester.element(
                find.byType(PharmaBackground),
              );
              await tester.runAsync(() async {
                for (final imageWidget in imageWidgets) {
                  final provider = imageWidget.image;
                  if (provider is AssetImage ||
                      (provider is ResizeImage &&
                          provider.imageProvider is AssetImage)) {
                    await precacheImage(provider, imageContext);
                  }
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
                final file = File(
                  '../../docs/visual-verification/glass-2026-12-20/after/customer-${size.width.toInt()}-${ar ? 'ar' : 'en'}-${dark ? 'dark' : 'light'}.png',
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

class _Shop implements StorefrontRepository {
  Completer<List<StorefrontProduct>>? pending;
  bool paginate = false;
  final offsets = <int>[];
  @override
  Future<List<ShopPharmacy>> pharmacies() async => const [
    ShopPharmacy('a', 'Test pharmacy'),
    ShopPharmacy('b', 'Second test pharmacy'),
  ];
  @override
  Future<List<StorefrontProduct>> products(
    String pharmacyId, {
    String query = '',
    int offset = 0,
  }) async {
    offsets.add(offset);
    if (pharmacyId == 'a' && pending != null) return pending!.future;
    return paginate
        ? List.generate(offset == 0 ? 40 : 1, (i) => item('$offset-$i'))
        : [item(pharmacyId)];
  }
}
