import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/egp_price.dart';
import '../domain/pricing_workspace.dart';

/// يرسل قيماً عشرية وطلبات فريدة؛ لا يحدد هوية الموظف أو موافقة تنظيمية من العميل.
class PricingRepository implements PricingWorkspaceRepository {
  PricingRepository(this.client);
  final SupabaseClient client;
  @override
  Future<PricingWorkspace> load(String pharmacyId, String productId) async {
    final schema = client.schema('greencare');
    final product = await schema
        .from('products')
        .select('id,name_en,product_kind,selling_price,global_product_id')
        .eq('pharmacy_id', pharmacyId)
        .eq('id', productId)
        .single();
    final review = await schema
        .from('product_pricing_reviews')
        .select()
        .eq('pharmacy_id', pharmacyId)
        .eq('product_id', productId)
        .maybeSingle();
    final offers = await schema
        .from('product_offers')
        .select()
        .eq('pharmacy_id', pharmacyId)
        .eq('product_id', productId)
        .order('created_at', ascending: false);
    final history = await schema
        .from('price_change_audit')
        .select('action,actor_id,created_at,after_value')
        .eq('pharmacy_id', pharmacyId)
        .eq('product_id', productId)
        .order('created_at', ascending: false)
        .limit(50);
    Map<String, dynamic>? reference;
    if (product['global_product_id'] != null) {
      reference = await schema
          .from('global_products')
          .select('source_claims,source_url')
          .eq('id', product['global_product_id'])
          .maybeSingle();
    }
    return PricingWorkspace(
      productId: productId,
      name: product['name_en'] as String,
      regular: EgpAmount.parse(product['selling_price'].toString()),
      rule: review?['rule'] as String? ?? 'unreviewed',
      isMedicine: product['product_kind'] == 'medicine',
      official: review?['official_price'] == null
          ? null
          : EgpAmount.parse(review!['official_price'].toString()),
      referenceClaim: reference?['source_claims'] is Map
          ? (reference!['source_claims'] as Map)['price']?.toString()
          : null,
      referenceSourceUrl: reference?['source_url'] as String?,
      packageDescription: review?['package_description'] as String?,
      evidenceUrl: review?['evidence_url'] as String?,
      reviewedAt: DateTime.tryParse(review?['reviewed_at']?.toString() ?? ''),
      offers: offers
          .map(
            (row) => PricingOfferRecord(
              id: row['id'] as String,
              price: EgpAmount.parse(row['promotional_price'].toString()),
              enabled: row['enabled'] as bool,
              startUtc: DateTime.tryParse(row['starts_at'].toString())?.toUtc(),
              endUtc: DateTime.tryParse(row['ends_at']?.toString() ?? '')
                  ?.toUtc(),
            ),
          )
          .toList(growable: false),
      history: history
          .map(
            (row) => PriceHistoryEntry(
              action:
                  row['action'] == 'offer' &&
                      (row['after_value'] as Map)['enabled'] == false
                  ? 'offer_disabled'
                  : row['action'] as String,
              at: DateTime.parse(row['created_at'] as String).toUtc(),
              actor: row['actor_id'] as String,
              detail: _historyAmount(row['after_value'] as Map),
            ),
          )
          .toList(growable: false),
    );
  }

  String _historyAmount(Map value) {
    final amount =
        value['promotional_price'] ?? value['regular_price'] ?? value['price'];
    if (amount == null) return 'EGP';
    try {
      return EgpAmount.parse(amount.toString()).display;
    } on FormatException {
      return 'EGP';
    }
  }

  @override
  Future<void> updatePrice(
    String pharmacyId,
    String productId,
    EgpAmount amount,
    String requestId,
  ) async {
    await setRegular(
      pharmacyId: pharmacyId,
      productId: productId,
      price: amount,
      requestId: requestId,
    );
  }

  @override
  Future<void> updateOffer(
    String pharmacyId,
    String productId,
    OfferChange change,
    String requestId,
  ) async {
    await saveOffer(
      pharmacyId: pharmacyId,
      productId: productId,
      requestId: requestId,
      promotionalPrice: change.price,
      offerId: change.id,
      cairoStart: change.startLocal,
      cairoEnd: change.endLocal,
      enabled: change.enabled,
    );
  }

  Future<Object?> quote(String pharmacyId, List<String> productIds) => client
      .schema('greencare')
      .rpc(
        'quote_pharmacy_prices',
        params: {'p_pharmacy_id': pharmacyId, 'p_product_ids': productIds},
      );
  Future<Object?> setRegular({
    required String pharmacyId,
    required String productId,
    required EgpAmount price,
    required String requestId,
  }) => client
      .schema('greencare')
      .rpc(
        'set_pharmacy_price',
        params: {
          'p_pharmacy_id': pharmacyId,
          'p_product_id': productId,
          'p_price': price.decimal,
          'p_request_id': requestId,
        },
      );
  Future<Object?> saveOffer({
    required String pharmacyId,
    required String productId,
    required String requestId,
    required EgpAmount promotionalPrice,
    String? offerId,
    String? cairoStart,
    String? cairoEnd,
    bool enabled = true,
  }) => client
      .schema('greencare')
      .rpc(
        'save_product_offer',
        params: {
          'p_pharmacy_id': pharmacyId,
          'p_product_id': productId,
          'p_request_id': requestId,
          'p_promotional_price': promotionalPrice.decimal,
          'p_offer_id': offerId,
          'p_start_local': cairoStart,
          'p_end_local': cairoEnd,
          'p_enabled': enabled,
        },
      );
}
