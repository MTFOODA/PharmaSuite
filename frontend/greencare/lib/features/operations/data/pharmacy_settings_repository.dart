import 'package:supabase_flutter/supabase_flutter.dart';

/// الإعدادات مؤجرة للصيدلية؛ حفظ المالك يمر عبر RPC مدقق ومفتاح طلب ثابت.
abstract interface class PharmacySettingsRepository {
  Future<Map<String, dynamic>> load(String pharmacyId);
  Future<void> save(
    String pharmacyId,
    String requestId,
    Map<String, dynamic> values,
  );
}

class SupabasePharmacySettingsRepository implements PharmacySettingsRepository {
  SupabasePharmacySettingsRepository(this.client);
  final SupabaseClient client;
  @override
  Future<Map<String, dynamic>> load(String pharmacyId) async =>
      Map<String, dynamic>.from(
        await client
                .schema('greencare')
                .rpc(
                  'pharmacy_settings_view',
                  params: {'p_pharmacy_id': pharmacyId},
                )
            as Map,
      );
  @override
  Future<void> save(
    String pharmacyId,
    String requestId,
    Map<String, dynamic> values,
  ) async {
    await client
        .schema('greencare')
        .rpc(
          'save_pharmacy_settings',
          params: {
            'p_pharmacy_id': pharmacyId,
            'p_request_id': requestId,
            'p_address': values['address'],
            'p_phone': values['phone'],
            'p_delivery_enabled': values['delivery_enabled'],
            'p_delivery_fee': values['delivery_fee'],
            'p_latitude': values['latitude'],
            'p_longitude': values['longitude'],
            'p_coverage_mode': values['delivery_coverage_mode'] ?? 'none',
            'p_radius_km': values['delivery_radius_km'],
            'p_areas': values['delivery_areas'] ?? <String>[],
          },
        );
  }
}
