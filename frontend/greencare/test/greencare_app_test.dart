import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:greencare/app/greencare_app.dart';

void main() {
  testWidgets('shows an honest setup status in English', (tester) async {
    await tester.pumpWidget(const GreenCareApp(locale: Locale('en')));

    expect(find.text('Getting GreenCare ready'), findsOneWidget);
    expect(
      find.text(
        'Authentication, pharmacy tools, and shopping are not available yet.',
      ),
      findsOneWidget,
    );
    expect(find.byType(ElevatedButton), findsNothing);
  });

  testWidgets('renders Arabic in a right-to-left layout', (tester) async {
    await tester.pumpWidget(const GreenCareApp(locale: Locale('ar')));

    final title = find.text('جارٍ إعداد جرين كير');
    expect(title, findsOneWidget);
    expect(Directionality.of(tester.element(title)), TextDirection.rtl);
  });

  testWidgets('fits a narrow screen and honors system dark mode', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

    await tester.pumpWidget(const GreenCareApp(locale: Locale('en')));

    final context = tester.element(find.text('Getting GreenCare ready'));
    expect(Theme.of(context).brightness, Brightness.dark);
    expect(tester.takeException(), isNull);
  });
}
