import 'package:flutter_test/flutter_test.dart';
import 'package:greencare/main.dart' as app;

void main() {
  testWidgets('debug entry point requires the explicit preview flag', (
    tester,
  ) async {
    await app.main();
    await tester.pumpAndSettle();
    if (const bool.fromEnvironment('GREENCARE_DEMO_MODE')) {
      expect(find.text('Development preview'), findsOneWidget);
    } else {
      expect(find.text('Development preview'), findsNothing);
      expect(
        find.text('The catalog connection is not configured for this build.'),
        findsOneWidget,
      );
    }
  });
}
