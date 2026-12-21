import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/inventory.dart';
import 'inventory_repository.dart';

/// يستخدم JWT الحقيقي في SDK؛ رمز الجلسة القديم في عقد العرض لا يُرسل إلى خادم آخر.
class SupabaseInventoryRepository
    implements InventoryRepository, StockTransferRepository {
  SupabaseInventoryRepository(this.client);
  final SupabaseClient client;
  @override
  Future<List<StockTarget>> targets(String pharmacyId) async {
    final rows = await client
        .schema('greencare')
        .from('storage_units')
        .select('id,location_id,code,name_en')
        .eq('pharmacy_id', pharmacyId)
        .eq('kind', 'drawer')
        .order('code');
    return [
      for (final row in rows)
        (
          id: row['id'] as String,
          locationId: row['location_id'] as String,
          label: '${row['code']} · ${row['name_en']}',
        ),
    ];
  }

  @override
  Future<void> transfer(
    String pharmacyId,
    String requestId,
    String balanceId,
    StockTarget destination,
    int quantity,
  ) async {
    await client
        .schema('greencare')
        .rpc(
          'transfer_stock',
          params: {
            'p_pharmacy_id': pharmacyId,
            'p_request_id': requestId,
            'p_balance_id': balanceId,
            'p_destination_location': destination.locationId,
            'p_destination_unit': destination.id,
            'p_quantity': quantity,
          },
        );
  }

  @override
  Future<List<InventoryLocation>> listLocations(
    String pharmacyId,
    String accessToken,
  ) async {
    final rows = await client
        .schema('greencare')
        .from('stock_locations')
        .select('id,name,location_type')
        .eq('pharmacy_id', pharmacyId)
        .eq('active', true)
        .order('name');
    return rows.map(InventoryLocation.fromJson).toList(growable: false);
  }

  @override
  Future<List<InventoryItem>> listItems(
    String pharmacyId,
    String accessToken, {
    String? locationId,
    String? search,
    required int offset,
    int limit = 100,
  }) async {
    final rows = await client
        .schema('greencare')
        .rpc(
          'inventory_page',
          params: {
            'p_pharmacy_id': pharmacyId,
            'p_location_id': locationId,
            'p_query': search ?? '',
            'p_limit': limit,
            'p_offset': offset,
          },
        );
    return (rows as List)
        .map(
          (row) =>
              InventoryItem.fromJson(Map<String, Object?>.from(row as Map)),
        )
        .toList(growable: false);
  }
}
