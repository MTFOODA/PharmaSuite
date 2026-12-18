import 'package:dio/dio.dart';

import '../domain/catalog.dart';

abstract interface class CatalogRepository {
  Future<List<ProductCategory>> listCategories(
    String pharmacyId,
    String accessToken,
  );

  Future<List<CatalogProduct>> listProducts(
    String pharmacyId,
    String accessToken,
  );

  Future<ProductCategory> createCategory(
    String pharmacyId,
    String accessToken,
    Map<String, Object?> category,
  );

  Future<CatalogProduct> createProduct(
    String pharmacyId,
    String accessToken,
    Map<String, Object?> product,
  );
}

class HttpCatalogRepository implements CatalogRepository {
  const HttpCatalogRepository(this._dio);

  final Dio _dio;

  Options _authorization(String accessToken) =>
      Options(headers: {'Authorization': 'Bearer $accessToken'});

  Future<List<T>> _listPages<T>(
    String path,
    String accessToken,
    T Function(Map<String, Object?>) parse,
  ) async {
    final results = <T>[];
    for (var offset = 0; offset < 10000; offset += 100) {
      final response = await _dio.get<List<dynamic>>(
        path,
        queryParameters: {'limit': 100, 'offset': offset},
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
  Future<List<ProductCategory>> listCategories(
    String pharmacyId,
    String accessToken,
  ) async {
    final response = await _dio.get<List<dynamic>>(
      '/v1/pharmacies/$pharmacyId/categories',
      options: _authorization(accessToken),
    );
    return (response.data ?? const [])
        .map(
          (item) =>
              ProductCategory.fromJson(Map<String, Object?>.from(item as Map)),
        )
        .toList(growable: false);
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
  Future<ProductCategory> createCategory(
    String pharmacyId,
    String accessToken,
    Map<String, Object?> category,
  ) async {
    final response = await _dio.post<Map<String, Object?>>(
      '/v1/pharmacies/$pharmacyId/categories',
      data: category,
      options: _authorization(accessToken),
    );
    final data = response.data;
    if (data == null) {
      throw const FormatException('Category response was empty');
    }
    return ProductCategory.fromJson(data);
  }

  @override
  Future<CatalogProduct> createProduct(
    String pharmacyId,
    String accessToken,
    Map<String, Object?> product,
  ) async {
    final response = await _dio.post<Map<String, Object?>>(
      '/v1/pharmacies/$pharmacyId/products',
      data: product,
      options: _authorization(accessToken),
    );
    final data = response.data;
    if (data == null) {
      throw const FormatException('Product response was empty');
    }
    return CatalogProduct.fromJson(data);
  }
}
