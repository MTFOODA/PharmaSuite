import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:greencare/app/greencare_theme.dart';
import 'package:greencare/app/pharma_sales_chart.dart';
import 'package:greencare/app/management_navigation.dart';
import 'package:greencare/features/demo/data/demo_repositories.dart';
import 'package:greencare/features/operations/data/current_location.dart';
import 'package:greencare/features/operations/data/pharmacy_settings_repository.dart';
import 'package:greencare/features/operations/presentation/pharmacy_settings_page.dart';
import 'package:greencare/l10n/app_localizations.dart';

void main() {
  testWidgets(
    'chart hover follows the curve vertically and displays actual daily amounts',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SizedBox(
              width: 600,
              child: PharmaSalesChart(
                values: const [10000, 90000, 20000],
                dates: [
                  DateTime(2026, 1, 1),
                  DateTime(2026, 1, 2),
                  DateTime(2026, 1, 3),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final box = tester.getRect(find.byType(PharmaSalesChart));
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer();
      addTearDown(mouse.removePointer);
      await mouse.moveTo(box.topLeft + const Offset(40, 120));
      await tester.pumpAndSettle();
      expect(find.textContaining('EGP 100.00'), findsOneWidget);
      final low = tester
          .getTopLeft(find.byKey(const ValueKey('sales-chart-tooltip')))
          .dy;
      await mouse.moveTo(box.topLeft + Offset(40 + (box.width - 48) / 2, 120));
      await tester.pumpAndSettle();
      expect(find.textContaining('EGP 900.00'), findsOneWidget);
      expect(
        tester.getTopLeft(find.byKey(const ValueKey('sales-chart-tooltip'))).dy,
        lessThan(low),
      );
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'counter changes through intermediate numbers and reduced motion finishes immediately',
    (tester) async {
      Widget app(int n, {bool reduced = false}) => MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduced),
          child: PharmaAnimatedNumber(value: n),
        ),
      );
      await tester.pumpWidget(app(1000));
      await tester.pump(const Duration(milliseconds: 200));
      final intermediate = int.parse(
        tester.widget<Text>(find.byType(Text)).data!.replaceAll(',', ''),
      );
      expect(intermediate, inExclusiveRange(0, 1000));
      await tester.pumpAndSettle();
      expect(find.text('1,000'), findsOneWidget);
      await tester.pumpWidget(app(2000, reduced: true));
      await tester.pumpAndSettle();
      expect(find.text('2,000'), findsOneWidget);
    },
  );
  testWidgets(
    'current location is requested explicitly; radius and areas persist with validation',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repo = _Settings(),
          location = _Location(),
          collapsed = ValueNotifier(false);
      addTearDown(collapsed.dispose);
      await tester.pumpWidget(
        ManagementNavigationScope(
          collapsed: collapsed,
          liveOperations: true,
          child: MaterialApp(
            theme: GreenCareTheme.create(Brightness.light),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: PharmacySettingsPage(
              session: DemoRepositories.session,
              repository: repo,
              currentLocation: location,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(location.calls, 0);
      await tester.ensureVisible(find.text('Use current location'));
      await tester.tap(find.text('Use current location'));
      await tester.pumpAndSettle();
      expect(location.calls, 1);
      expect(find.text('30.123456'), findsOneWidget);
      final coverage = find.byType(DropdownButtonFormField<String>);
      await tester.ensureVisible(coverage);
      await tester.tap(coverage);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Radius in kilometres').last);
      await tester.pumpAndSettle();
      final radius = find.widgetWithText(TextFormField, 'Delivery radius · km');
      await tester.enterText(radius, '2.345');
      await tester.ensureVisible(find.text('Save settings'));
      await tester.tap(find.text('Save settings'));
      await tester.pumpAndSettle();
      expect(repo.saved, isNull);
      await tester.enterText(radius, '2.50');
      await tester.ensureVisible(find.text('Save settings'));
      await tester.tap(find.text('Save settings'));
      await tester.pumpAndSettle();
      expect(repo.saved!['latitude'], '30.123456');
      expect(repo.saved!['longitude'], '31.123456');
      expect(repo.saved!['delivery_coverage_mode'], 'radius');
      expect(repo.saved!['delivery_radius_km'], '2.50');
      await tester.ensureVisible(coverage);
      await tester.tap(coverage);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Named delivery areas').last);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Areas · one per line'),
        'Nasr City\nمدينة نصر\nNasr City',
      );
      await tester.ensureVisible(find.text('Save settings'));
      await tester.tap(find.text('Save settings'));
      await tester.pumpAndSettle();
      expect(repo.saved!['delivery_radius_km'], isNull);
      expect(repo.saved!['delivery_areas'], ['Nasr City', 'مدينة نصر']);
      expect(tester.takeException(), isNull);
    },
  );
}

class _Location implements CurrentLocation {
  int calls = 0;
  @override
  Future<({double latitude, double longitude})> locate() async {
    calls++;
    return (latitude: 30.123456, longitude: 31.123456);
  }
}

class _Settings implements PharmacySettingsRepository {
  Map<String, dynamic>? saved;
  @override
  Future<Map<String, dynamic>> load(String id) async => {
    'address': '',
    'phone': '',
    'delivery_enabled': false,
    'delivery_fee': '0.00',
  };
  @override
  Future<void> save(
    String id,
    String request,
    Map<String, dynamic> values,
  ) async {
    saved = Map.of(values);
  }
}
