import 'package:supabase_flutter/supabase_flutter.dart';

import '../../pricing/domain/egp_price.dart';
import '../domain/pharmacy_operations.dart';

/// لا تكتب الواجهة أرصدة أو طلبات مباشرة؛ RPC يشتق الهوية ويتحقق من السعر والمخزون.
class SupabaseOperationsRepository
    implements PharmacyOperationsRepository, WorkspaceRecordsRepository {
  SupabaseOperationsRepository(this.client);
  final SupabaseClient client;
  @override
  Future<WorkspaceRecordPage> records(
    String pharmacyId,
    String kind, {
    required String query,
    required String filter,
    required int offset,
  }) async {
    final data = await client
        .schema('greencare')
        .rpc(
          'workspace_records',
          params: {
            'p_pharmacy_id': pharmacyId,
            'p_kind': kind,
            'p_query': query,
            'p_filter': filter,
            'p_limit': 30,
            'p_offset': offset,
          },
        );
    return WorkspaceRecordPage.fromJson(Map<String, dynamic>.from(data as Map));
  }

  @override
  Future<WorkspaceSnapshot> workspace(String pharmacyId, int days) async =>
      WorkspaceSnapshot(
        Map<String, dynamic>.from(
          await client
                  .schema('greencare')
                  .rpc(
                    'pharmacy_workspace',
                    params: {'p_pharmacy_id': pharmacyId, 'p_days': days},
                  )
              as Map,
        ),
      );
  @override
  Future<List<PosProduct>> products(
    String pharmacyId,
    String query,
    bool demo,
    int offset,
  ) async {
    final rows = await client
        .schema('greencare')
        .rpc(
          'pos_products',
          params: {
            'p_pharmacy_id': pharmacyId,
            'p_query': query,
            'p_demo': demo,
            'p_offset': offset,
          },
        );
    return (rows as List)
        .map((r) => PosProduct.fromJson(Map<String, dynamic>.from(r as Map)))
        .toList();
  }

  @override
  Future<Map<String, dynamic>> confirm(
    String pharmacyId,
    String requestId,
    List<PosLine> lines,
    bool demo,
  ) async {
    try {
      return Map<String, dynamic>.from(
        await client
                .schema('greencare')
                .rpc(
                  'confirm_pos_sale',
                  params: {
                    'p_pharmacy_id': pharmacyId,
                    'p_request_id': requestId,
                    'p_lines': lines.map((e) => e.toJson()).toList(),
                    'p_demo': demo,
                  },
                )
            as Map,
      );
    } on PostgrestException catch (e) {
      if (e.code == '22023' || e.code == '42501') {
        throw OperationFailure(e.message);
      }
      rethrow;
    }
  }

  @override
  Future<Map<String, EgpAmount>> quote(
    String pharmacyId,
    List<String> ids,
  ) async {
    final rows = await client
        .schema('greencare')
        .rpc(
          'quote_pharmacy_prices',
          params: {'p_pharmacy_id': pharmacyId, 'p_product_ids': ids},
        );
    return {
      for (final r in rows as List)
        r['product_id'] as String: EgpAmount.parse(
          r['effective_price'].toString(),
        ),
    };
  }
}
