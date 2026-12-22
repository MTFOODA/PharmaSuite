import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/dependencies.dart';
import 'app/greencare_app.dart';
import 'features/demo/presentation/demo_preview_app.dart';
import 'features/accounts/presentation/account_runtime_app.dart';
import 'features/accounts/data/secure_session_storage.dart';
import 'features/catalog/domain/global_catalog_repository.dart';

/// تهيئة SDK بقيم عامة فقط؛ لا يستخدم التطبيق رموز التطوير القديمة.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const url = String.fromEnvironment('SUPABASE_URL');
  const key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  if (url.isNotEmpty && key.startsWith('sb_publishable_')) {
    await Supabase.initialize(
      url: url,
      publishableKey: key,
      authOptions: FlutterAuthClientOptions(
        persistSession: true,
        localStorage: kIsWeb
            ? null
            : SecureSessionStorage(host: Uri.parse(url).host),
        authFlowType: AuthFlowType.pkce,
      ),
    );
    configureDependencies(supabaseClient: Supabase.instance.client);
  }
  const demoRequested = bool.fromEnvironment('GREENCARE_DEMO_MODE');
  runApp(
    kDebugMode && demoRequested
        ? const DemoPreviewApp()
        : services.isRegistered<GlobalCatalogRepository>()
        ? AccountRuntimeApp(
            client: Supabase.instance.client,
            catalog: services<GlobalCatalogRepository>(),
          )
        : const GreenCareApp(),
  );
}
