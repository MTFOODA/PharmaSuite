import 'package:dio/dio.dart';

import '../domain/inventory.dart';

typedef StockTarget = ({String id, String locationId, String label});

/// عقد نقل مستقل؛ مستودعات المعاينة القديمة لا تدّعي تنفيذ حركة مخزون.
abstract interface class StockTransferRepository {
  Future<List<StockTarget>> targets(String pharmacyId);
  Future<void> transfer(
    String pharmacyId,
    String requestId,
    String balanceId,
    StockTarget destination,
    int quantity,
  );
}

abstract interface class InventoryRepository {
  Future<List<InventoryLocation>> listLocations(
    String pharmacyId,
    String accessToken,
  );

  Future<List<InventoryItem>> listItems(
    String pharmacyId,
    String accessToken, {
    String? locationId,
    String? search,
    required int offset,
    int limit = 100,
  });
}

class HttpInventoryRepository implements InventoryRepository {
  const HttpInventoryRepository(this._dio);

  final Dio _dio;

  Options _authorization(String accessToken) =>
      Options(headers: {'Authorization': 'Bearer $accessToken'});

  @override
  Future<List<InventoryLocation>> listLocations(
    String pharmacyId,
    String accessToken,
  ) async {
    final response = await _dio.get<List<dynamic>>(
      '/v1/pharmacies/$pharmacyId/inventory/locations',
      options: _authorization(accessToken),
    );
    return (response.data ?? const [])
        .map(
          (item) => InventoryLocation.fromJson(
            Map<String, Object?>.from(item as Map),
          ),
        )
        .toList(growable: false);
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
    final queryParameters = <String, Object?>{'limit': limit, 'offset': offset};
    if (locationId != null) {
      queryParameters['location_id'] = locationId;
    }
    if (search != null && search.isNotEmpty) {
      queryParameters['search'] = search;
    }
    final response = await _dio.get<List<dynamic>>(
      '/v1/pharmacies/$pharmacyId/inventory/products',
      queryParameters: queryParameters,
      options: _authorization(accessToken),
    );
    return (response.data ?? const [])
        .map(
          (item) =>
              InventoryItem.fromJson(Map<String, Object?>.from(item as Map)),
        )
        .toList(growable: false);
  }
}
