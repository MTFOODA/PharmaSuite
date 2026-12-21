import 'package:dio/dio.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/catalog.dart';
import '../domain/global_catalog_repository.dart';

abstract interface class CatalogRepository {
  /// الأنواع التي يقبلها مصدر الكتالوج عند إنشاء منتج.
  List<String> get supportedProductKinds;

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

  @override
  List<String> get supportedProductKinds => const [
    'health_product',
    'medicine',
    'device',
  ];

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

class SupabaseCatalogRepository
    implements CatalogRepository, GlobalCatalogRepository {
  const SupabaseCatalogRepository(this._client);

  final SupabaseClient _client;

  @override
  List<String> get supportedProductKinds => const [
    'vitamin',
    'medicine',
    'skincare',
    'haircare',
    'oral_care',
    'personal_hygiene',
    'baby_care',
    'sweetener',
    'first_aid',
    'medical_device',
    'orthopedic_support',
    'medical_dressing',
    'other',
  ];

  SupabaseQuerySchema get _catalog => _client.schema('greencare');

  /// يبحث في الكتالوج المصرّح به مع حدود صفحات يفرضها الخادم.
  @override
  Future<List<GlobalCatalogProduct>> searchGlobalCatalog({
    required String pharmacyId,
    String? query,
    String? barcode,
    String? productKind,
    String? providerId,
    int limit = 50,
    int offset = 0,
  }) async {
    final response = await _catalog.rpc(
      'search_global_catalog',
      params: {
        'p_pharmacy_id': pharmacyId,
        'p_query': query,
        'p_barcode': barcode,
        'p_product_kind': productKind,
        'p_provider_id': providerId,
        'p_limit': limit,
        'p_offset': offset,
      },
    );
    if (response is! List) {
      throw const FormatException(
        'Global catalog RPC returned an invalid page',
      );
    }
    return response
        .map(
          (item) => GlobalCatalogProduct.fromJson(
            Map<String, Object?>.from(item as Map),
          ),
        )
        .toList(growable: false);
  }

  /// يضيف منتجاً مرجعياً كمسودة مستقلة عن أسعار ومخزون الصيدلية.
  @override
  Future<CatalogProduct> selectGlobalProduct({
    required String pharmacyId,
    required String globalProductId,
    String? categoryId,
    required String sellingPrice,
    String? purchaseCost,
    int minimumStock = 0,
  }) async {
    final response = await _catalog.rpc(
      'select_global_product',
      params: {
        'p_pharmacy_id': pharmacyId,
        'p_global_product_id': globalProductId,
        'p_category_id': categoryId,
        'p_selling_price': sellingPrice,
        'p_purchase_cost': purchaseCost,
        'p_minimum_stock': minimumStock,
      },
    );
    return CatalogProduct.fromJson(_singleRecord(response));
  }

  @override
  Future<List<ProductCategory>> listCategories(
    String pharmacyId,
    String accessToken,
  ) async {
    final response = await _catalog
        .from('categories')
        .select('id,slug,name_en,name_ar')
        .eq('pharmacy_id', pharmacyId)
        .eq('is_active', true)
        .order('name_en');
    return response
        .map(
          (item) => ProductCategory.fromJson(Map<String, Object?>.from(item)),
        )
        .toList(growable: false);
  }

  @override
  Future<List<CatalogProduct>> listProducts(
    String pharmacyId,
    String accessToken,
  ) async {
    final results = <CatalogProduct>[];
    for (var offset = 0; offset < 10000; offset += 100) {
      final response = await _catalog
          .from('products')
          .select(
            'id,name_en,name_ar,product_kind,verification_status,'
            'listing_status,selling_price,minimum_stock,category_id,sku,demo_scenario',
          )
          .eq('pharmacy_id', pharmacyId)
          .order('created_at', ascending: false)
          .range(offset, offset + 99);
      final page = response
          .map(
            (item) => CatalogProduct.fromJson(Map<String, Object?>.from(item)),
          )
          .toList(growable: false);
      results.addAll(page);
      if (page.length < 100) {
        return results;
      }
    }
    return results;
  }

  @override
  Future<ProductCategory> createCategory(
    String pharmacyId,
    String accessToken,
    Map<String, Object?> category,
  ) async {
    final response = await _catalog.rpc(
      'create_category',
      params: {
        'p_pharmacy_id': pharmacyId,
        'p_name_en': category['name_en'],
        'p_name_ar': category['name_ar'],
        'p_parent_id': category['parent_id'],
        'p_slug': category['slug'],
      },
    );
    return ProductCategory.fromJson(_singleRecord(response));
  }

  @override
  Future<CatalogProduct> createProduct(
    String pharmacyId,
    String accessToken,
    Map<String, Object?> product,
  ) async {
    final response = await _catalog.rpc(
      'create_custom_product',
      params: {
        'p_pharmacy_id': pharmacyId,
        'p_name_en': product['name_en'],
        'p_name_ar': product['name_ar'],
        'p_description_en': product['description_en'],
        'p_description_ar': product['description_ar'],
        'p_product_kind': product['product_kind'],
        'p_category_id': product['category_id'],
        'p_selling_price': product['selling_price'],
        'p_minimum_stock': product['minimum_stock'],
      },
    );
    return CatalogProduct.fromJson(_singleRecord(response));
  }

  Map<String, Object?> _singleRecord(Object? response) {
    if (response is Map) {
      return Map<String, Object?>.from(response);
    }
    if (response is List && response.length == 1 && response.single is Map) {
      return Map<String, Object?>.from(response.single as Map);
    }
    throw const FormatException('Supabase RPC returned no single catalog row');
  }
}
