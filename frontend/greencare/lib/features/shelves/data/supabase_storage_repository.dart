import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/storage_layout.dart';

/// أسماء المواضع وتسلسلها محفوظة للصيدلية نفسها؛ لا ينقل تعديل الاسم دفعات المخزون.
class SupabaseStorageRepository implements StorageLayoutRepository {
  SupabaseStorageRepository(this.client);
  final SupabaseClient client;
  @override
  bool get isPreview => false;
  @override
  Future<List<StorageNode>> load(String pharmacyId) async {
    final rows = await client
        .schema('greencare')
        .from('storage_units')
        .select()
        .eq('pharmacy_id', pharmacyId)
        .order('code');
    return rows
        .map(
          (row) => StorageNode(
            id: row['id'] as String,
            locationId: row['location_id'] as String,
            parentId: row['parent_id'] as String?,
            code: row['code'] as String,
            name: row['name_en'] as String,
            arabicName: row['name_ar'] as String?,
            classification: row['classification'] as String,
            kind: StorageKind.values.byName(row['kind'] as String),
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<void> save(String pharmacyId, StorageNode node) async {
    await client
        .schema('greencare')
        .rpc(
          'save_storage_unit',
          params: {
            'p_pharmacy_id': pharmacyId,
            'p_location_id': node.locationId,
            'p_name_en': node.name,
            'p_name_ar': node.arabicName,
            'p_code': node.code,
            'p_kind': node.kind.name,
            'p_parent_id': node.parentId,
            'p_classification': node.classification,
            'p_id': node.id.startsWith('preview-storage-') ? null : node.id,
          },
        );
  }
}
