import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:greencare/app/management_navigation.dart';
import 'package:greencare/features/demo/presentation/demo_preview_app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    for (final family in ['DMSans', 'Manrope', 'NotoSansArabic']) {
      await (FontLoader(
        family,
      )..addFont(rootBundle.load('assets/fonts/$family.ttf'))).load();
    }
  });
  for (final dark in [false, true]) {
    for (final customer in [false, true]) {
      testWidgets(
        'all ${customer ? 'customer' : 'management'} screens ${dark ? 'dark' : 'light'}',
        (tester) async {
          tester.view.physicalSize = const Size(1440, 900);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final boundary = GlobalKey();
          await tester.pumpWidget(
            RepaintBoundary(
              key: boundary,
              child: const DemoPreviewApp(locale: Locale('en')),
            ),
          );
          await tester.pumpAndSettle();
          await _precacheArtwork(tester);
          await tester.tap(
            find.text(
              customer
                  ? 'Customer application: demo and public catalog'
                  : 'Pharmacy management',
            ),
          );
          await tester.pumpAndSettle();
          await _precacheArtwork(tester);
          if (dark) {
            await tester.tap(find.byTooltip('Switch theme').first);
            await tester.pumpAndSettle();
          }
          final screens = customer
              ? [
                  'Shop',
                  'Categories',
                  'Favorites',
                  'Cart',
                  'My Orders',
                  'Profile',
                ]
              : [
                  'Dashboard',
                  'POS',
                  'Orders',
                  'Inventory',
                  'Smart Shelves',
                  'Product Catalog',
                  'Stock Alerts',
                  'Suppliers',
                  'Reports',
                  'Staff',
                  'Settings',
                ];
          for (final label in screens) {
            final destination = customer
                ? find.text(label).first
                : find.descendant(
                    of: find.byType(ManagementNavigation),
                    matching: find.text(label),
                  );
            if (destination.evaluate().isEmpty && !customer) {
              await tester.scrollUntilVisible(
                destination,
                120,
                scrollable: find
                    .descendant(
                      of: find.byType(ManagementNavigation),
                      matching: find.byType(Scrollable),
                    )
                    .first,
              );
            } else {
              await tester.ensureVisible(destination);
            }
            await tester.pumpAndSettle();
            await tester.tap(destination);
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull, reason: label);
            if (const bool.fromEnvironment('GREENCARE_CAPTURE_WIDGETS')) {
              await _precacheArtwork(tester);
              await tester.runAsync(() async {
                final image =
                    await (boundary.currentContext!.findRenderObject()!
                            as RenderRepaintBoundary)
                        .toImage();
                final bytes = await image.toByteData(
                  format: ui.ImageByteFormat.png,
                );
                const phase = String.fromEnvironment(
                  'PHARMA_CAPTURE_PHASE',
                  defaultValue: 'after',
                );
                final file = File(
                  '../../docs/visual-verification/glass-2026-12-20/$phase/${label.toLowerCase().replaceAll(' ', '-')}-${dark ? 'dark' : 'light'}.png',
                );
                await file.parent.create(recursive: true);
                await file.writeAsBytes(bytes!.buffer.asUint8List());
                image.dispose();
              });
            }
          }
        },
      );
    }
  }
}

Future<void> _precacheArtwork(WidgetTester tester) async {
  final context = tester.element(find.byType(MaterialApp).first);
  final images = tester.widgetList<Image>(find.byType(Image)).toList();
  await tester.runAsync(() async {
    for (final image in images) {
      final provider = image.image;
      if (provider is AssetImage ||
          (provider is ResizeImage && provider.imageProvider is AssetImage)) {
        await precacheImage(provider, context);
      }
    }
  });
  await tester.pumpAndSettle();
}
