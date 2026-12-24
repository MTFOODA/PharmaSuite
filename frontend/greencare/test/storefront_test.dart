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
      expect(requests.single.url.path, '/rest/v1/rpc/browse_customer_products');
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
        'p_saved_only': false,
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
  test(
    'favorites survive page recreation and filter from the repository',
    () async {
      final repository = _Shop();
      final first = StorefrontCubit(repository);
      await first.load();
      await first.toggleFavorite(first.state.products.single);
      expect(first.state.products.single.isFavorite, true);
      await first.close();
      final next = StorefrontCubit(repository);
      addTearDown(next.close);
      await next.load();
      expect(next.state.products.single.isFavorite, true);
      await next.showFavorites(true);
      expect(next.state.products.single.id, 'a');
      await next.select('b');
      expect(next.state.products, isEmpty);
      await next.select('a');
      await next.toggleFavorite(next.state.products.single);
      expect(next.state.products, isEmpty);
    },
  );
  test('lost mutation response retries the same desired state', () async {
    final repository = _Shop()..loseReply = true;
    final cubit = StorefrontCubit(repository);
    addTearDown(cubit.close);
    await cubit.load();
    await cubit.toggleFavorite(cubit.state.products.single);
    expect(cubit.state.failedFavorites, {'a'});
    expect(cubit.state.products.single.isFavorite, false);
    await cubit.toggleFavorite(cubit.state.products.single);
    expect(repository.writes, [true, true]);
    expect(cubit.state.products.single.isFavorite, true);
    expect(cubit.state.failedFavorites, isEmpty);
  });
  test(
    'pending save cannot overwrite another pharmacy and ignores repeated taps',
    () async {
      final repository = _Shop()..writeGate = Completer<void>();
      final cubit = StorefrontCubit(repository);
      addTearDown(cubit.close);
      await cubit.load();
      final product = cubit.state.products.single;
      final saving = cubit.toggleFavorite(product);
      await cubit.toggleFavorite(product);
      expect(repository.writes.length, 1);
      await cubit.select('b');
      repository.writeGate!.complete();
      await saving;
      expect(cubit.state.pharmacyId, 'b');
      expect(cubit.state.products.single.id, 'b');
      expect(cubit.state.products.single.isFavorite, false);
    },
  );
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
            if (const bool.fromEnvironment('GREENCARE_CAPTURE_WIDGETS') ||
                const bool.fromEnvironment('PHARMA_CAPTURE_FAVORITES')) {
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
              if (const bool.fromEnvironment('PHARMA_CAPTURE_FAVORITES')) {
                await tester.tap(find.text(ar ? 'المفضلة' : 'Favorites'));
                await tester.pumpAndSettle();
              }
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
                const folder = bool.fromEnvironment('PHARMA_CAPTURE_FAVORITES')
                    ? 'favorites-2026-12-24'
                    : 'glass-2026-12-20/after';
                final file = File(
                  '../../docs/visual-verification/$folder/customer-${size.width.toInt()}-${ar ? 'ar' : 'en'}-${dark ? 'dark' : 'light'}.png',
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
  final saved = <String>{};
  final writes = <bool>[];
  bool loseReply = false;
  Completer<void>? writeGate;
  @override
  Future<void> setFavorite(
    String pharmacyId,
    String productId,
    bool value,
  ) async {
    writes.add(value);
    if (writeGate != null) await writeGate!.future;
    final key = '$pharmacyId:$productId';
    if (value) {
      saved.add(key);
    } else {
      saved.remove(key);
    }
    if (loseReply) {
      loseReply = false;
      throw TimeoutException('Fictional lost response');
    }
  }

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
    bool favoritesOnly = false,
  }) async {
    offsets.add(offset);
    if (pharmacyId == 'a' && pending != null) return pending!.future;
    final items = paginate
        ? List.generate(offset == 0 ? 40 : 1, (i) => item('$offset-$i'))
        : [item(pharmacyId)];
    return items
        .map((p) => p.withFavorite(saved.contains('$pharmacyId:${p.id}')))
        .where((p) => !favoritesOnly || p.isFavorite)
        .where(
          (p) =>
              query.isEmpty ||
              p.name.contains(query) ||
              (p.arabicName?.contains(query) ?? false),
        )
        .toList();
  }
}
