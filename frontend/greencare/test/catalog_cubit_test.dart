import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:greencare/features/catalog/data/catalog_repository.dart';
import 'package:greencare/features/catalog/domain/catalog.dart';
import 'package:greencare/features/catalog/presentation/catalog_cubit.dart';
import 'package:greencare/features/dev_sessions/domain/dev_session.dart';

void main() {
  const session = DevSession(
    role: 'owner',
    userId: 'fictional-user',
    pharmacyId: 'fictional-pharmacy',
    accessToken: 'fictional-token',
  );

  test('a slower catalog refresh cannot replace newer results', () async {
    final repository = _PendingCatalogRepository();
    final cubit = CatalogCubit(repository, session);
    addTearDown(cubit.close);

    final older = cubit.load();
    await Future<void>.delayed(Duration.zero);
    final newer = cubit.load();
    await Future<void>.delayed(Duration.zero);
    repository.requests[1].complete([_product('newer')]);
    await newer;
    repository.requests[0].complete([_product('older')]);
    await older;

    expect(cubit.state.products.single.id, 'newer');
  });

  test('closing the catalog while loading does not emit after close', () async {
    final repository = _PendingCatalogRepository();
    final cubit = CatalogCubit(repository, session);

    final loading = cubit.load();
    await Future<void>.delayed(Duration.zero);
    await cubit.close();
    repository.requests.single.complete([_product('late')]);
    await loading;
  });
}

CatalogProduct _product(String id) => CatalogProduct(
  id: id,
  nameEnglish: id,
  productKind: 'medicine',
  verificationStatus: 'unverified',
  listingStatus: 'draft',
  sellingPrice: '0',
  minimumStock: 0,
);

class _PendingCatalogRepository implements CatalogRepository {
  final requests = <Completer<List<CatalogProduct>>>[];

  @override
  List<String> get supportedProductKinds => const ['medicine'];

  @override
  Future<List<ProductCategory>> listCategories(
    String pharmacyId,
    String accessToken,
  ) async => [];

  @override
  Future<List<CatalogProduct>> listProducts(
    String pharmacyId,
    String accessToken,
  ) {
    final request = Completer<List<CatalogProduct>>();
    requests.add(request);
    return request.future;
  }

  @override
  Future<ProductCategory> createCategory(
    String pharmacyId,
    String accessToken,
    Map<String, Object?> category,
  ) => throw UnimplementedError();

  @override
  Future<CatalogProduct> createProduct(
    String pharmacyId,
    String accessToken,
    Map<String, Object?> product,
  ) => throw UnimplementedError();
}
