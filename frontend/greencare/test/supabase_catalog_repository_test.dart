import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:greencare/features/catalog/data/catalog_repository.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  late _RecordingHttpClient httpClient;
  late SupabaseClient client;
  late SupabaseCatalogRepository repository;

  setUp(() {
    httpClient = _RecordingHttpClient();
    client = SupabaseClient(
      'https://test-project.supabase.co',
      'test-publishable-key',
      httpClient: httpClient,
    );
    repository = SupabaseCatalogRepository(client);
  });

  tearDown(() {
    client.dispose();
    httpClient.close();
  });

  test(
    'lists pharmacy categories through the exposed business schema',
    () async {
      httpClient.respondWith(
        (request) async => http.Response(
          jsonEncode([
            {
              'id': 'category-1',
              'slug': 'skin-care',
              'name_en': 'Skincare',
              'name_ar': 'العناية بالبشرة',
            },
          ]),
          200,
          headers: {'content-type': 'application/json'},
        ),
      );

      final categories = await repository.listCategories('pharmacy-1', '');

      expect(categories.single.nameEnglish, 'Skincare');
      expect(categories.single.nameArabic, 'العناية بالبشرة');
      final request = httpClient.requests.single;
      expect(request.url.path, endsWith('/rest/v1/categories'));
      expect(request.headers['accept-profile'], 'greencare');
      expect(request.url.queryParameters['pharmacy_id'], 'eq.pharmacy-1');
      expect(request.url.queryParameters['is_active'], 'eq.true');
    },
  );

  test('creates an unverified draft through the narrow catalog RPC', () async {
    httpClient.respondWith(
      (request) async => http.Response(
        jsonEncode([
          {
            'id': 'product-1',
            'name_en': 'Local custom item',
            'name_ar': null,
            'product_kind': 'vitamin',
            'verification_status': 'unverified',
            'listing_status': 'draft',
            'selling_price': '12.50',
            'minimum_stock': 3,
            'category_id': null,
          },
        ]),
        200,
        headers: {'content-type': 'application/json'},
      ),
    );

    final product = await repository.createProduct('pharmacy-1', '', {
      'name_en': 'Local custom item',
      'name_ar': null,
      'description_en': 'Description',
      'description_ar': null,
      'product_kind': 'vitamin',
      'category_id': null,
      'selling_price': '12.50',
      'minimum_stock': 3,
    });

    expect(product.verificationStatus, 'unverified');
    expect(product.listingStatus, 'draft');
    expect(product.sellingPrice, '12.50');
    final request = httpClient.requests.single;
    expect(request.url.path, endsWith('/rest/v1/rpc/create_custom_product'));
    expect(request.headers['content-profile'], 'greencare');
    final body = jsonDecode((request as http.Request).body) as Map;
    expect(body['p_selling_price'], '12.50');
    expect(body['p_product_kind'], 'vitamin');
  });

  test('searches the global catalog through its owner-scoped RPC', () async {
    httpClient.respondWith(
      (request) async => http.Response(
        jsonEncode([
          {
            'id': 'global-1',
            'name_en': 'Sample lotion',
            'name_ar': 'لوشن تجريبي',
            'product_kind': 'skincare',
            'verification_status': 'unverified',
            'egyptian_market_status': 'unknown',
            'origin_classification': 'unknown',
            'brand': 'Sample',
            'manufacturer': null,
            'country_of_origin': null,
            'image_url': null,
          },
        ]),
        200,
        headers: {'content-type': 'application/json'},
      ),
    );

    final products = await repository.searchGlobalCatalog(
      pharmacyId: 'pharmacy-1',
      query: 'lotion',
      productKind: 'skincare',
      limit: 25,
      offset: 25,
    );

    expect(products.single.nameEnglish, 'Sample lotion');
    expect(products.single.verificationStatus, 'unverified');
    final request = httpClient.requests.single;
    expect(request.url.path, endsWith('/rest/v1/rpc/search_global_catalog'));
    expect(request.headers['content-profile'], 'greencare');
    final body = jsonDecode((request as http.Request).body) as Map;
    expect(body['p_pharmacy_id'], 'pharmacy-1');
    expect(body['p_query'], 'lotion');
    expect(body['p_product_kind'], 'skincare');
    expect(body['p_limit'], 25);
    expect(body['p_offset'], 25);
  });

  test(
    'selects a global catalog item using pharmacy-specific prices',
    () async {
      httpClient.respondWith(
        (request) async => http.Response(
          jsonEncode([
            {
              'id': 'product-2',
              'name_en': 'Sample lotion',
              'name_ar': 'لوشن تجريبي',
              'product_kind': 'skincare',
              'verification_status': 'unverified',
              'listing_status': 'draft',
              'selling_price': '125.00',
              'minimum_stock': 4,
              'category_id': 'category-1',
            },
          ]),
          200,
          headers: {'content-type': 'application/json'},
        ),
      );

      final product = await repository.selectGlobalProduct(
        pharmacyId: 'pharmacy-1',
        globalProductId: 'global-1',
        categoryId: 'category-1',
        sellingPrice: '125.00',
        purchaseCost: '80.00',
        minimumStock: 4,
      );

      expect(product.listingStatus, 'draft');
      expect(product.sellingPrice, '125.00');
      final request = httpClient.requests.single;
      expect(request.url.path, endsWith('/rest/v1/rpc/select_global_product'));
      final body = jsonDecode((request as http.Request).body) as Map;
      expect(body['p_pharmacy_id'], 'pharmacy-1');
      expect(body['p_global_product_id'], 'global-1');
      expect(body['p_selling_price'], '125.00');
      expect(body['p_purchase_cost'], '80.00');
    },
  );
}

class _RecordingHttpClient extends http.BaseClient {
  final List<http.BaseRequest> requests = [];
  Future<http.Response> Function(http.BaseRequest request)? _respond;

  void respondWith(
    Future<http.Response> Function(http.BaseRequest request) respond,
  ) {
    _respond = respond;
  }

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    requests.add(request);
    final response =
        await (_respond?.call(request) ??
            Future.value(http.Response('{}', 500)));
    return http.StreamedResponse(
      Stream.value(utf8.encode(response.body)),
      response.statusCode,
      headers: response.headers,
      request: request,
    );
  }
}
