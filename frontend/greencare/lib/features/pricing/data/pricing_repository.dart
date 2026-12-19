import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/egp_price.dart';

/// يرسل قيماً عشرية وطلبات فريدة؛ لا يحدد هوية الموظف أو موافقة تنظيمية من العميل.
class PricingRepository {
  PricingRepository(this.client);
  final SupabaseClient client;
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
