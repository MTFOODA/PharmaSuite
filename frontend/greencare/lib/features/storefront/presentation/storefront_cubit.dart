import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/storefront.dart';

class StorefrontState {
  const StorefrontState({
    this.pharmacies = const [],
    this.products = const [],
    this.pharmacyId,
    this.query = '',
    this.loading = false,
    this.error = false,
    this.hasMore = false,
  });
  final List<ShopPharmacy> pharmacies;
  final List<StorefrontProduct> products;
  final String? pharmacyId;
  final String query;
  final bool loading, error, hasMore;
}

/// يمنع استجابة بحث قديمة من استبدال صيدلية أو بحث أحدث؛ القراءة فقط دون انتحال مستخدم.
class StorefrontCubit extends Cubit<StorefrontState> {
  StorefrontCubit(this.repository) : super(const StorefrontState());
  final StorefrontRepository repository;
  int _generation = 0;
  Timer? _debounce;
  Future<void> load() async {
    final generation = ++_generation;
    emit(const StorefrontState(loading: true));
    try {
      final choices = await repository.pharmacies();
      if (isClosed || generation != _generation) return;
      emit(
        StorefrontState(
          pharmacies: choices,
          pharmacyId: choices.firstOrNull?.id,
        ),
      );
      if (choices.isNotEmpty) await refresh();
    } on Exception {
      if (!isClosed && generation == _generation) {
        emit(const StorefrontState(error: true));
      }
    }
  }

  Future<void> select(String id) async {
    _debounce?.cancel();
    if (!state.pharmacies.any((p) => p.id == id)) return;
    emit(StorefrontState(pharmacies: state.pharmacies, pharmacyId: id));
    await refresh();
  }

  void search(String value) {
    _debounce?.cancel();
    ++_generation;
    emit(
      StorefrontState(
        pharmacies: state.pharmacies,
        pharmacyId: state.pharmacyId,
        query: value.trim(),
        loading: true,
      ),
    );
    _debounce = Timer(
      const Duration(milliseconds: 250),
      () => unawaited(refresh()),
    );
  }

  Future<void> refresh({bool more = false}) async {
    final previous = state;
    final id = previous.pharmacyId;
    if (id == null || (more && (!previous.hasMore || previous.loading))) return;
    final generation = ++_generation;
    emit(
      StorefrontState(
        pharmacies: previous.pharmacies,
        pharmacyId: id,
        products: previous.products,
        query: previous.query,
        loading: true,
        hasMore: previous.hasMore,
      ),
    );
    try {
      final items = await repository.products(
        id,
        query: previous.query,
        offset: more ? previous.products.length : 0,
      );
      if (!isClosed && generation == _generation) {
        emit(
          StorefrontState(
            pharmacies: previous.pharmacies,
            pharmacyId: id,
            query: previous.query,
            products: more ? [...previous.products, ...items] : items,
            hasMore: items.length == 40,
          ),
        );
      }
    } on Exception {
      if (!isClosed && generation == _generation) {
        emit(
          StorefrontState(
            pharmacies: previous.pharmacies,
            pharmacyId: id,
            query: previous.query,
            products: previous.products,
            hasMore: previous.hasMore,
            error: true,
          ),
        );
      }
    }
  }

  @override
  Future<void> close() {
    ++_generation;
    _debounce?.cancel();
    return super.close();
  }
}
