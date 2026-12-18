import 'package:dio/dio.dart';

import '../../catalog/domain/catalog.dart';
import '../domain/supplier.dart';

abstract interface class SupplierRepository {
  Future<List<Supplier>> list(String pharmacyId, String accessToken);

  Future<List<PurchaseSummary>> listPurchases(
    String pharmacyId,
    String accessToken,
  );

  Future<List<CatalogProduct>> listProducts(
    String pharmacyId,
    String accessToken,
  );

  Future<List<StockLocation>> listLocations(
    String pharmacyId,
    String accessToken,
  );

  Future<PurchaseSummary> createPurchase(
    String pharmacyId,
    String accessToken,
    Map<String, Object?> purchase,
  );

  Future<Supplier> create(
    String pharmacyId,
    String accessToken,
    Map<String, Object?> supplier,
  );
}

class HttpSupplierRepository implements SupplierRepository {
  const HttpSupplierRepository(this._dio);

  final Dio _dio;

  Options _authorization(String accessToken) =>
      Options(headers: {'Authorization': 'Bearer $accessToken'});

  Future<List<T>> _listPages<T>(
    String path,
    String accessToken,
    T Function(Map<String, Object?>) parse, {
    Map<String, Object?> queryParameters = const {},
  }) async {
    final results = <T>[];
    for (var offset = 0; offset < 10000; offset += 100) {
      final response = await _dio.get<List<dynamic>>(
        path,
        queryParameters: {...queryParameters, 'limit': 100, 'offset': offset},
        options: _authorization(accessToken),
      );
      final rows = (response.data ?? const [])
          .map((item) => parse(Map<String, Object?>.from(item as Map)))
          .toList(growable: false);
      results.addAll(rows);
      if (rows.length < 100) {
        break;
      }
    }
    return results;
  }

  @override
  Future<List<Supplier>> list(String pharmacyId, String accessToken) async {
    return _listPages(
      '/v1/pharmacies/$pharmacyId/suppliers',
      accessToken,
      Supplier.fromJson,
    );
  }

  @override
  Future<List<PurchaseSummary>> listPurchases(
    String pharmacyId,
    String accessToken,
  ) async {
    return _listPages(
      '/v1/pharmacies/$pharmacyId/purchases',
      accessToken,
      PurchaseSummary.fromJson,
    );
  }

  @override
  Future<List<CatalogProduct>> listProducts(
    String pharmacyId,
    String accessToken,
  ) => _listPages(
    '/v1/pharmacies/$pharmacyId/products',
    accessToken,
    CatalogProduct.fromJson,
  );

  @override
  Future<List<StockLocation>> listLocations(
    String pharmacyId,
    String accessToken,
  ) async {
    final response = await _dio.get<List<dynamic>>(
      '/v1/pharmacies/$pharmacyId/inventory/locations',
      options: _authorization(accessToken),
    );
    return (response.data ?? const [])
        .map(
          (item) =>
              StockLocation.fromJson(Map<String, Object?>.from(item as Map)),
        )
        .toList(growable: false);
  }

  @override
  Future<PurchaseSummary> createPurchase(
    String pharmacyId,
    String accessToken,
    Map<String, Object?> purchase,
  ) async {
    final response = await _dio.post<Map<String, Object?>>(
      '/v1/pharmacies/$pharmacyId/purchases',
      data: purchase,
      options: _authorization(accessToken),
    );
    final data = response.data;
    if (data == null) {
      throw const FormatException('Purchase response was empty');
    }
    return PurchaseSummary.fromJson(data);
  }

  @override
  Future<Supplier> create(
    String pharmacyId,
    String accessToken,
    Map<String, Object?> supplier,
  ) async {
    final response = await _dio.post<Map<String, Object?>>(
      '/v1/pharmacies/$pharmacyId/suppliers',
      data: supplier,
      options: _authorization(accessToken),
    );
    final data = response.data;
    if (data == null) {
      throw const FormatException('Supplier response was empty');
    }
    return Supplier.fromJson(data);
  }
}
