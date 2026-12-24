import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:greencare/app/dependencies.dart';
import 'package:greencare/features/accounts/presentation/account_runtime_app.dart';
import 'package:greencare/main.dart' as app;
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  testWidgets(
    'main starts configured accounts unless the preview flag is explicit',
    (tester) async {
      const preview = bool.fromEnvironment('GREENCARE_DEMO_MODE');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      const channels = [
        'plugins.it_nomads.com/flutter_secure_storage',
        'plugins.flutter.io/shared_preferences',
        'com.llfbandit.app_links/messages',
        'com.llfbandit.app_links/events',
      ];
      // مخازن وروابط منصة وهمية للاختبار فقط؛ لا جلسة حقيقية أو طلب Auth للشبكة.
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      for (final name in channels) {
        messenger.setMockMethodCallHandler(
          MethodChannel(name),
          (call) async => call.method == 'getAll' ? <String, Object>{} : null,
        );
      }
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.runAsync(() async {
          if (!preview) await Supabase.instance.dispose();
          await services.reset();
        });
        debugDefaultTargetPlatformOverride = null;
        for (final name in channels) {
          messenger.setMockMethodCallHandler(MethodChannel(name), null);
        }
      });
      await tester.runAsync(app.main);
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();
      if (preview) {
        expect(find.text('Development preview'), findsOneWidget);
      } else {
        expect(find.text('Development preview'), findsNothing);
        expect(
          find.text('The catalog connection is not configured for this build.'),
          findsNothing,
        );
        expect(find.byType(AccountRuntimeApp), findsOneWidget);
        expect(find.byType(AccountLoginPage), findsOneWidget);
      }
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride = null;
    },
  );
}
