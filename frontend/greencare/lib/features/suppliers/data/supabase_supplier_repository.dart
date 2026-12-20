import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../app/request_id.dart';
import '../../catalog/data/catalog_repository.dart';
import '../../catalog/domain/catalog.dart';
import '../domain/supplier.dart';
import 'supplier_repository.dart';

/// يحافظ على عقود الواجهات ويجعل استلام الشراء والمخزون معاملة واحدة في PostgreSQL.
class SupabaseSupplierRepository implements SupplierRepository {
  SupabaseSupplierRepository(this.client);
  final SupabaseClient client;
  @override
  Future<List<Supplier>> list(String pharmacyId, String accessToken) async {
    final rows = await client
        .schema('greencare')
        .from('suppliers')
        .select()
        .eq('pharmacy_id', pharmacyId)
        .order('name');
    return rows
        .map(
          (row) => Supplier.fromJson({
            'id': row['id'],
            'company_name': row['name'],
            'contact_name': row['notes'],
            'phone': row['phone'],
            'email': row['email'],
            'is_active': row['active'],
          }),
        )
        .toList(growable: false);
  }

  @override
  Future<List<PurchaseSummary>> listPurchases(
    String pharmacyId,
    String accessToken,
  ) async {
    final rows = await client
        .schema('greencare')
        .from('purchases')
        .select()
        .eq('pharmacy_id', pharmacyId)
        .order('posted_at', ascending: false)
        .limit(100);
    return rows
        .map(
          (row) => PurchaseSummary.fromJson({
            'supplier_invoice_number': row['reference'] ?? row['id'],
            'purchase_date': row['purchase_date'],
            'subtotal': row['total'],
          }),
        )
        .toList(growable: false);
  }

  @override
  Future<List<CatalogProduct>> listProducts(
    String pharmacyId,
    String accessToken,
  ) => SupabaseCatalogRepository(client).listProducts(pharmacyId, accessToken);
  @override
  Future<List<StockLocation>> listLocations(
    String pharmacyId,
    String accessToken,
  ) async {
    final rows = await client
        .schema('greencare')
        .from('stock_locations')
        .select('id,name')
        .eq('pharmacy_id', pharmacyId)
        .eq('active', true)
        .order('name');
    return rows.map(StockLocation.fromJson).toList(growable: false);
  }

  @override
  Future<Supplier> create(
    String pharmacyId,
    String accessToken,
    Map<String, Object?> supplier,
  ) async {
    final row = await client
        .schema('greencare')
        .rpc(
          'save_supplier',
          params: {
            'p_pharmacy_id': pharmacyId,
            'p_name': supplier['company_name'],
            'p_phone': supplier['phone'],
            'p_email': supplier['email'],
            'p_contact': supplier['contact_name'],
          },
        );
    return Supplier.fromJson(Map<String, Object?>.from(row as Map));
  }

  @override
  Future<PurchaseSummary> createPurchase(
    String pharmacyId,
    String accessToken,
    Map<String, Object?> purchase,
  ) async {
    final row = await client
        .schema('greencare')
        .rpc(
          'receive_purchase',
          params: {
            'p_pharmacy_id': pharmacyId,
            'p_request_id': purchase['idempotency_key'] ?? newRequestId(),
            'p_supplier_id': purchase['supplier_id'],
            'p_location_id': purchase['location_id'],
            'p_reference': purchase['supplier_invoice_number'],
            'p_purchase_date': purchase['purchase_date'],
            'p_lines': purchase['items'],
          },
        );
    return PurchaseSummary.fromJson(Map<String, Object?>.from(row as Map));
  }
}
