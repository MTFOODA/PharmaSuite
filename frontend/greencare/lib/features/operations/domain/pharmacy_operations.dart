import '../../pricing/domain/egp_price.dart';

/// الأسعار نصوص عشرية من الخادم؛ التجميع بالقرش فقط قبل العرض.
class PosProduct {
  const PosProduct({
    required this.id,
    required this.name,
    required this.arabicName,
    required this.sku,
    required this.price,
    required this.regular,
    required this.available,
    required this.demo,
  });
  final String id, name, arabicName, sku;
  final EgpAmount price, regular;
  final int available;
  final bool demo;
  factory PosProduct.fromJson(Map<String, dynamic> row) => PosProduct(
    id: row['id'] as String,
    name: row['name_en'] as String,
    arabicName: row['name_ar'] as String? ?? row['name_en'] as String,
    sku: row['sku'] as String? ?? '',
    price: EgpAmount.parse(row['effective_price'].toString()),
    regular: EgpAmount.parse(row['regular_price'].toString()),
    available: (row['available_quantity'] as num).toInt(),
    demo: row['demo_scenario'] != null,
  );
  PosProduct repriced(EgpAmount value) => PosProduct(
    id: id,
    name: name,
    arabicName: arabicName,
    sku: sku,
    price: value,
    regular: regular,
    available: available,
    demo: demo,
  );
}

class PosLine {
  const PosLine(this.product, this.quantity);
  final PosProduct product;
  final int quantity;
  Map<String, Object> toJson() => {
    'product_id': product.id,
    'quantity': quantity,
    'expected_price': product.price.decimal,
  };
}

/// إسقاط للوحة والتقارير: الإيراد التجريبي منفصل عن التجاري في المصدر نفسه.
class WorkspaceSnapshot {
  const WorkspaceSnapshot(this.data);
  final Map<String, dynamic> data;
  String text(String key) => data[key]?.toString() ?? '';
  int count(String key) => (data[key] as num? ?? 0).toInt();
  EgpAmount amount(String key) => EgpAmount.parse(data[key]?.toString() ?? '0');
  List<Map<String, dynamic>> rows(String key) =>
      (data[key] as List? ?? const [])
          .map((row) => Map<String, dynamic>.from(row as Map))
          .toList(growable: false);
}

class WorkspaceRecordPage {
  const WorkspaceRecordPage({required this.items, required this.total});
  final List<Map<String, dynamic>> items;
  final int total;
  factory WorkspaceRecordPage.fromJson(Map<String, dynamic> data) =>
      WorkspaceRecordPage(
        items: (data['items'] as List)
            .map((row) => Map<String, dynamic>.from(row as Map))
            .toList(growable: false),
        total: (data['total'] as num).toInt(),
      );
}

/// صفحات البحث مستقلة عن لقطة الداشبورد؛ لا يوجد حد خفي 50/100 لسجلات المستخدم.
abstract interface class WorkspaceRecordsRepository {
  Future<WorkspaceRecordPage> records(
    String pharmacyId,
    String kind, {
    required String query,
    required String filter,
    required int offset,
  });
}

class OperationFailure implements Exception {
  const OperationFailure(this.code);
  final String code;
}

abstract interface class PharmacyOperationsRepository {
  Future<WorkspaceSnapshot> workspace(String pharmacyId, int days);
  Future<List<PosProduct>> products(
    String pharmacyId,
    String query,
    bool demo,
    int offset,
  );
  Future<Map<String, dynamic>> confirm(
    String pharmacyId,
    String requestId,
    List<PosLine> lines,
    bool demo,
  );
  Future<Map<String, EgpAmount>> quote(String pharmacyId, List<String> ids);
}
