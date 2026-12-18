import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../dev_sessions/domain/dev_session.dart';
import '../data/catalog_repository.dart';
import '../domain/catalog.dart';

class CatalogState {
  const CatalogState({
    this.isLoading = false,
    this.isSaving = false,
    this.categories = const [],
    this.products = const [],
    this.error,
  });

  final bool isLoading;
  final bool isSaving;
  final List<ProductCategory> categories;
  final List<CatalogProduct> products;
  final Object? error;
}

class CatalogCubit extends Cubit<CatalogState> {
  CatalogCubit(this._repository, this._session) : super(const CatalogState());

  final CatalogRepository _repository;
  final DevSession _session;

  bool get canManage =>
      _session.role == 'owner' || _session.role == 'pharmacist';

  Future<void> load() async {
    emit(
      CatalogState(
        isLoading: true,
        categories: state.categories,
        products: state.products,
      ),
    );
    try {
      final categories = await _repository.listCategories(
        _session.pharmacyId,
        _session.accessToken,
      );
      final products = await _repository.listProducts(
        _session.pharmacyId,
        _session.accessToken,
      );
      emit(CatalogState(categories: categories, products: products));
    } on DioException catch (error) {
      emit(
        CatalogState(
          categories: state.categories,
          products: state.products,
          error: error,
        ),
      );
    } on FormatException catch (error) {
      emit(
        CatalogState(
          categories: state.categories,
          products: state.products,
          error: error,
        ),
      );
    }
  }

  Future<bool> createCategory(Map<String, Object?> category) async {
    emit(
      CatalogState(
        isSaving: true,
        categories: state.categories,
        products: state.products,
      ),
    );
    try {
      await _repository.createCategory(
        _session.pharmacyId,
        _session.accessToken,
        category,
      );
      await load();
      return true;
    } on DioException catch (error) {
      emit(
        CatalogState(
          categories: state.categories,
          products: state.products,
          error: error,
        ),
      );
      return false;
    } on FormatException catch (error) {
      emit(
        CatalogState(
          categories: state.categories,
          products: state.products,
          error: error,
        ),
      );
      return false;
    }
  }

  Future<bool> createProduct(Map<String, Object?> product) async {
    emit(
      CatalogState(
        isSaving: true,
        categories: state.categories,
        products: state.products,
      ),
    );
    try {
      await _repository.createProduct(
        _session.pharmacyId,
        _session.accessToken,
        product,
      );
      await load();
      return true;
    } on DioException catch (error) {
      emit(
        CatalogState(
          categories: state.categories,
          products: state.products,
          error: error,
        ),
      );
      return false;
    } on FormatException catch (error) {
      emit(
        CatalogState(
          categories: state.categories,
          products: state.products,
          error: error,
        ),
      );
      return false;
    }
  }
}
