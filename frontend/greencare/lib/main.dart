import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/dependencies.dart';
import 'app/greencare_app.dart';

/// تهيئة SDK بقيم عامة فقط؛ لا يستخدم التطبيق رموز التطوير القديمة.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const url = String.fromEnvironment('SUPABASE_URL');
  const key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  if (url.isNotEmpty && key.startsWith('sb_publishable_')) {
    await Supabase.initialize(url: url, publishableKey: key);
    configureDependencies(supabaseClient: Supabase.instance.client);
  }
  runApp(const GreenCareApp());
}
