import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/catalog.dart';
import '../domain/global_catalog_repository.dart';

/// يقرأ المرجع المفتوح عبر RLS، ولا يقدم عمليات إدارة أو أسعار صيدلية.
class ReferenceCatalogRepository implements GlobalCatalogRepository {
  ReferenceCatalogRepository(this._client);
  final SupabaseClient _client;

  @override
  List<String> get supportedProductKinds => const [
    'skincare',
    'haircare',
    'oral_care',
    'personal_hygiene',
    'sweetener',
    'other',
  ];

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
    final result = await _client
        .schema('greencare')
        .rpc(
          'browse_reference_catalog',
          params: {
            'p_query': query,
            'p_barcode': barcode,
            'p_product_kind': productKind,
            'p_limit': limit,
            'p_offset': offset,
          },
        );
    if (result is! List) {
      throw const FormatException('Invalid reference catalog response');
    }
    return result
        .map(
          (row) => GlobalCatalogProduct.fromJson(
            Map<String, Object?>.from(row as Map),
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<CatalogProduct> selectGlobalProduct({
    required String pharmacyId,
    required String globalProductId,
    String? categoryId,
    required String sellingPrice,
    String? purchaseCost,
    int minimumStock = 0,
  }) =>
      throw StateError('Reference browsing does not authorize pharmacy writes');
}
