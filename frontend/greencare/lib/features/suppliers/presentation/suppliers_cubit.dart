import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../catalog/domain/catalog.dart';
import '../../dev_sessions/domain/dev_session.dart';
import '../data/supplier_repository.dart';
import '../domain/supplier.dart';

class SuppliersState {
  const SuppliersState({
    this.isLoading = false,
    this.isSaving = false,
    this.suppliers = const [],
    this.purchases = const [],
    this.products = const [],
    this.locations = const [],
    this.error,
  });

  final bool isLoading;
  final bool isSaving;
  final List<Supplier> suppliers;
  final List<PurchaseSummary> purchases;
  final List<CatalogProduct> products;
  final List<StockLocation> locations;
  final Object? error;
}

class SuppliersCubit extends Cubit<SuppliersState> {
  SuppliersCubit(this._repository, this._session)
    : super(const SuppliersState());

  final SupplierRepository _repository;
  final DevSession _session;

  bool get canManage =>
      _session.role == 'owner' || _session.role == 'pharmacist';

  bool get canReceive => canManage || _session.role == 'warehouse_employee';

  Future<void> load() async {
    emit(
      SuppliersState(
        isLoading: true,
        suppliers: state.suppliers,
        purchases: state.purchases,
        products: state.products,
        locations: state.locations,
      ),
    );
    try {
      final suppliers = await _repository.list(
        _session.pharmacyId,
        _session.accessToken,
      );
      final purchases = await _repository.listPurchases(
        _session.pharmacyId,
        _session.accessToken,
      );
      final products = await _repository.listProducts(
        _session.pharmacyId,
        _session.accessToken,
      );
      final locations = await _repository.listLocations(
        _session.pharmacyId,
        _session.accessToken,
      );
      emit(
        SuppliersState(
          suppliers: suppliers,
          purchases: purchases,
          products: products,
          locations: locations,
        ),
      );
    } on DioException catch (error) {
      emit(
        SuppliersState(
          suppliers: state.suppliers,
          purchases: state.purchases,
          products: state.products,
          locations: state.locations,
          error: error,
        ),
      );
    } on FormatException catch (error) {
      emit(
        SuppliersState(
          suppliers: state.suppliers,
          purchases: state.purchases,
          products: state.products,
          locations: state.locations,
          error: error,
        ),
      );
    }
  }

  Future<bool> create(Map<String, Object?> supplier) async {
    emit(
      SuppliersState(
        isSaving: true,
        suppliers: state.suppliers,
        purchases: state.purchases,
        products: state.products,
        locations: state.locations,
      ),
    );
    try {
      await _repository.create(
        _session.pharmacyId,
        _session.accessToken,
        supplier,
      );
      await load();
      return true;
    } on DioException catch (error) {
      emit(
        SuppliersState(
          suppliers: state.suppliers,
          purchases: state.purchases,
          products: state.products,
          locations: state.locations,
          error: error,
        ),
      );
      return false;
    } on FormatException catch (error) {
      emit(
        SuppliersState(
          suppliers: state.suppliers,
          purchases: state.purchases,
          products: state.products,
          locations: state.locations,
          error: error,
        ),
      );
      return false;
    }
  }

  Future<bool> receivePurchase(Map<String, Object?> purchase) async {
    emit(
      SuppliersState(
        isSaving: true,
        suppliers: state.suppliers,
        purchases: state.purchases,
        products: state.products,
        locations: state.locations,
      ),
    );
    try {
      await _repository.createPurchase(
        _session.pharmacyId,
        _session.accessToken,
        purchase,
      );
      await load();
      return true;
    } on DioException catch (error) {
      emit(
        SuppliersState(
          suppliers: state.suppliers,
          purchases: state.purchases,
          products: state.products,
          locations: state.locations,
          error: error,
        ),
      );
      return false;
    } on FormatException catch (error) {
      emit(
        SuppliersState(
          suppliers: state.suppliers,
          purchases: state.purchases,
          products: state.products,
          locations: state.locations,
          error: error,
        ),
      );
      return false;
    }
  }
}
