/// أنواع التخزين صريحة؛ لا نستنتج تسلسلاً مادياً من نص الباركود أو اسم الدرج.
enum StorageKind { cabinet, shelf, drawer }

/// هوية الموضع ثابتة حتى عند تغيير اسمه أو تصنيفه في المعاينة.
class StorageNode {
  const StorageNode({
    required this.id,
    required this.locationId,
    required this.name,
    required this.code,
    required this.kind,
    this.parentId,
    this.classification = '',
    this.arabicName,
  });
  final String id, locationId, name, code, classification;
  final String? parentId, arabicName;
  final StorageKind kind;
  String label(bool arabic) => arabic ? arabicName ?? name : name;
}

/// التعديلات تتطلب مستودعاً مخولاً؛ تطبيق المعاينة الوحيد لا يكتب إلى Supabase.
abstract interface class StorageLayoutRepository {
  bool get isPreview;
  Future<List<StorageNode>> load(String pharmacyId);
  Future<void> save(String pharmacyId, StorageNode node);
}
