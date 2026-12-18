import 'package:get_it/get_it.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../features/catalog/data/catalog_repository.dart';
import '../features/catalog/data/reference_catalog_repository.dart';
import '../features/catalog/domain/global_catalog_repository.dart';

final GetIt services = GetIt.instance;

/// يسجل خدمات الشبكة والمستودعات دون تخزين بيانات العمل داخل الواجهة.
void configureDependencies({required SupabaseClient supabaseClient}) {
  if (!services.isRegistered<GlobalCatalogRepository>()) {
    services.registerLazySingleton<GlobalCatalogRepository>(
      () => ReferenceCatalogRepository(supabaseClient),
    );
    services.registerLazySingleton<CatalogRepository>(
      () => SupabaseCatalogRepository(supabaseClient),
    );
  }
}
