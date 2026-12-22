import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/dependencies.dart';
import 'app/public_runtime_config.dart';
import 'features/demo/presentation/demo_preview_app.dart';
import 'features/accounts/presentation/account_runtime_app.dart';
import 'features/accounts/data/secure_session_storage.dart';
import 'features/catalog/domain/global_catalog_repository.dart';

/// تهيئة SDK بقيم عامة فقط؛ لا يستخدم التطبيق رموز التطوير القديمة.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const demoRequested = bool.fromEnvironment('GREENCARE_DEMO_MODE');
  if (kDebugMode && demoRequested) {
    runApp(const DemoPreviewApp());
    return;
  }
  final config = await PublicRuntimeConfig.load();
  final sessionStorage = kIsWeb
      ? null
      : SecureSessionStorage(host: Uri.parse(config.url).host);
  await Supabase.initialize(
    url: config.url,
    publishableKey: config.publishableKey,
    authOptions: FlutterAuthClientOptions(
      persistSession: true,
      localStorage: sessionStorage,
      authFlowType: AuthFlowType.pkce,
    ),
  );
  configureDependencies(supabaseClient: Supabase.instance.client);
  runApp(
    AccountRuntimeApp(
      client: Supabase.instance.client,
      sessionStorage: sessionStorage,
      catalog: services<GlobalCatalogRepository>(),
    ),
  );
}
