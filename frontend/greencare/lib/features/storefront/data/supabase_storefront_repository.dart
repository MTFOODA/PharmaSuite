import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/storefront.dart';

/// يعيد المنتجات المنشورة والمراجعة فقط عبر RPC الموجود، ولا يغير هوية الأدمن.
class SupabaseStorefrontRepository implements StorefrontRepository {
  SupabaseStorefrontRepository(this.client);
  final SupabaseClient client;
  @override
  Future<List<ShopPharmacy>> pharmacies() async {
    final rows = await client
        .schema('greencare')
        .from('pharmacies')
        .select('id,name')
        .order('name');
    return rows
        .map((r) => ShopPharmacy(r['id'] as String, r['name'] as String))
        .toList();
  }

  @override
  Future<List<StorefrontProduct>> products(
    String pharmacyId, {
    String query = '',
    int offset = 0,
    bool favoritesOnly = false,
  }) async {
    final rows = await client
        .schema('greencare')
        .rpc(
          'browse_customer_products',
          params: {
            'p_pharmacy_id': pharmacyId,
            'p_query': query,
            'p_limit': 40,
            'p_offset': offset,
            'p_saved_only': favoritesOnly,
          },
        );
    return (rows as List)
        .map(
          (r) =>
              StorefrontProduct.fromJson(Map<String, dynamic>.from(r as Map)),
        )
        .toList();
  }

  @override
  Future<void> setFavorite(
    String pharmacyId,
    String productId,
    bool saved,
  ) async {
    await client
        .schema('greencare')
        .rpc(
          'set_customer_favorite',
          params: {
            'p_pharmacy_id': pharmacyId,
            'p_product_id': productId,
            'p_saved': saved,
          },
        );
  }
}
