import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';

import '../features/catalog/data/catalog_repository.dart';
import '../features/dev_sessions/data/dev_session_repository.dart';
import '../features/inventory/data/inventory_repository.dart';
import '../features/suppliers/data/supplier_repository.dart';

final GetIt services = GetIt.instance;

/// يسجل خدمات الشبكة والمستودعات دون تخزين بيانات العمل داخل الواجهة.
void configureDependencies() {
  if (services.isRegistered<Dio>()) {
    return;
  }
  final baseUrl = const String.fromEnvironment(
    'GREENCARE_API_URL',
    defaultValue: 'http://127.0.0.1:8000',
  );
  services.registerLazySingleton<Dio>(
    () => Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 8),
        receiveTimeout: const Duration(seconds: 12),
        headers: const {'Accept': 'application/json'},
      ),
    ),
  );
  services.registerLazySingleton<DevSessionRepository>(
    () => HttpDevSessionRepository(services<Dio>()),
  );
  services.registerLazySingleton<SupplierRepository>(
    () => HttpSupplierRepository(services<Dio>()),
  );
  services.registerLazySingleton<CatalogRepository>(
    () => HttpCatalogRepository(services<Dio>()),
  );
  services.registerLazySingleton<InventoryRepository>(
    () => HttpInventoryRepository(services<Dio>()),
  );
}
