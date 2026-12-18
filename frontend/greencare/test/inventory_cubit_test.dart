import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:greencare/features/dev_sessions/domain/dev_session.dart';
import 'package:greencare/features/inventory/data/inventory_repository.dart';
import 'package:greencare/features/inventory/domain/inventory.dart';
import 'package:greencare/features/inventory/presentation/inventory_cubit.dart';

void main() {
  const session = DevSession(
    role: 'owner',
    userId: 'fictional-user',
    pharmacyId: 'fictional-pharmacy',
    accessToken: 'fictional-token',
  );

  test(
    'changing filters hides old stock while loading and after failure',
    () async {
      final repository = _InventoryRepository();
      final cubit = InventoryCubit(repository, session);
      addTearDown(cubit.close);
      await cubit.load(search: '', locationId: null);
      expect(cubit.state.items, hasLength(1));

      repository.pending = Completer<List<InventoryItem>>();
      final loading = cubit.load(search: '', locationId: 'warehouse');
      expect(cubit.state.isLoading, isTrue);
      expect(cubit.state.items, isEmpty);
      await Future<void>.delayed(Duration.zero);
      repository.pending!.completeError(const FormatException('unavailable'));
      await loading;

      expect(cubit.state.locationId, 'warehouse');
      expect(cubit.state.items, isEmpty);
      expect(cubit.state.error, isA<FormatException>());
    },
  );

  test(
    'refreshing unchanged filters keeps existing stock on failure',
    () async {
      final repository = _InventoryRepository();
      final cubit = InventoryCubit(repository, session);
      addTearDown(cubit.close);
      await cubit.load(search: '', locationId: null);

      repository.pending = Completer<List<InventoryItem>>();
      final loading = cubit.load(search: '', locationId: null);
      expect(cubit.state.items, hasLength(1));
      await Future<void>.delayed(Duration.zero);
      repository.pending!.completeError(const FormatException('unavailable'));
      await loading;

      expect(cubit.state.items, hasLength(1));
      expect(cubit.state.error, isA<FormatException>());
    },
  );
}

class _InventoryRepository implements InventoryRepository {
  Completer<List<InventoryItem>>? pending;

  @override
  Future<List<InventoryLocation>> listLocations(
    String pharmacyId,
    String accessToken,
  ) async => const [];

  @override
  Future<List<InventoryItem>> listItems(
    String pharmacyId,
    String accessToken, {
    String? locationId,
    String? search,
    required int offset,
    int limit = 100,
  }) => pending?.future ?? Future.value([_item]);
}

const _item = InventoryItem(
  productId: 'fictional-product',
  nameEnglish: 'Fictional item',
  productKind: 'medicine',
  verificationStatus: 'unverified',
  listingStatus: 'draft',
  sellingPrice: '0',
  locationId: 'store',
  locationName: 'Fictional store',
  locationType: 'store',
  quantityOnHand: 1,
  quantityReserved: 0,
  availableQuantity: 1,
  minimumStock: 0,
);
