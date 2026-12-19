import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:greencare/features/catalog/data/egyptian_reference_repository.dart';
import 'package:greencare/features/catalog/data/reference_catalog_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide Headers;

void main() {
  test('community search preserves source separation, coalesces requests and caches pages', () async {
    final client = SupabaseClient(
      'https://test-project.supabase.co',
      'test-key',
    );
    final adapter = _Adapter();
    final dio = Dio()..httpClientAdapter = adapter;
    final repository = EgyptianReferenceRepository(
      ReferenceCatalogRepository(client),
      dio,
    );
    final first = repository.searchGlobalCatalog(
      pharmacyId: '',
      query: 'اسم اختبار',
      productKind: 'medicine',
      limit: 25,
    );
    final same = repository.searchGlobalCatalog(
      pharmacyId: '',
      query: 'اسم اختبار',
      productKind: 'medicine',
      limit: 25,
    );
    final rows = await first;
    await same;
    await repository.searchGlobalCatalog(
      pharmacyId: '',
      query: 'اسم اختبار',
      productKind: 'medicine',
      limit: 25,
    );
    expect(adapter.calls, 1);
    expect(adapter.request!.queryParameters['q'], 'اسم اختبار');
    expect(rows.single.id, 'eg-drugs:1');
    expect(rows.single.verificationStatus, 'unverified');
    expect(rows.single.countryOfOrigin, isNull);
    expect(rows.single.manufacturer, isNull);
    expect(rows.single.sourceLicense, contains('CC BY 4.0'));
    expect(
      () => repository.selectGlobalProduct(
        pharmacyId: '',
        globalProductId: rows.single.id,
        sellingPrice: '100',
      ),
      throwsStateError,
    );
    dio.close();
    await client.dispose();
  });
}

class _Adapter implements HttpClientAdapter {
  int calls = 0;
  RequestOptions? request;
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls++;
    request = options;
    return ResponseBody.fromString(
      '{"results":[{"id":1,"name":"Fictional test candidate","arabic":"مرشح اختباري","price":"20","company":"Unverified supplier"}]}',
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
