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
    this.favoritesOnly = false,
    this.savingFavorites = const {},
    this.failedFavorites = const {},
  });
  final List<ShopPharmacy> pharmacies;
  final List<StorefrontProduct> products;
  final String? pharmacyId;
  final String query;
  final bool loading, error, hasMore;
  final bool favoritesOnly;
  final Set<String> savingFavorites, failedFavorites;
  StorefrontState copyWith({
    List<StorefrontProduct>? products,
    String? query,
    bool? loading,
    bool? error,
    bool? hasMore,
    bool? favoritesOnly,
    Set<String>? savingFavorites,
    Set<String>? failedFavorites,
  }) => StorefrontState(
    pharmacies: pharmacies,
    pharmacyId: pharmacyId,
    products: products ?? this.products,
    query: query ?? this.query,
    loading: loading ?? this.loading,
    error: error ?? this.error,
    hasMore: hasMore ?? this.hasMore,
    favoritesOnly: favoritesOnly ?? this.favoritesOnly,
    savingFavorites: savingFavorites ?? this.savingFavorites,
    failedFavorites: failedFavorites ?? this.failedFavorites,
  );
}

/// يمنع استجابات قديمة من استبدال الصيدلية الحالية؛ المفضلة حسابية دون انتحال مستخدم.
class StorefrontCubit extends Cubit<StorefrontState> {
  StorefrontCubit(this.repository) : super(const StorefrontState());
  final StorefrontRepository repository;
  int _generation = 0;
  Timer? _debounce;
  final _desired = <String, bool>{};
  final _saving = <String>{}, _failed = <String>{};
  String _key(String pharmacy, String product) => '$pharmacy:$product';
  void _syncFavoriteStatus() {
    if (isClosed) return;
    final prefix = '${state.pharmacyId}:';
    Set<String> visible(Set<String> values) => values
        .where((s) => s.startsWith(prefix))
        .map((s) => s.substring(prefix.length))
        .toSet();
    emit(
      state.copyWith(
        savingFavorites: visible(_saving),
        failedFavorites: visible(_failed),
      ),
    );
  }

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
    emit(
      StorefrontState(
        pharmacies: state.pharmacies,
        pharmacyId: id,
        favoritesOnly: state.favoritesOnly,
      ),
    );
    _syncFavoriteStatus();
    await refresh();
  }

  Future<void> showFavorites(bool saved) async {
    _debounce?.cancel();
    ++_generation;
    emit(state.copyWith(favoritesOnly: saved, products: [], hasMore: false));
    await refresh();
  }

  void search(String value) {
    _debounce?.cancel();
    ++_generation;
    emit(
      state.copyWith(
        query: value.trim(),
        products: [],
        hasMore: false,
        error: false,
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
      state.copyWith(loading: true, error: false, hasMore: previous.hasMore),
    );
    try {
      final items = await repository.products(
        id,
        query: previous.query,
        offset: more ? previous.products.length : 0,
        favoritesOnly: previous.favoritesOnly,
      );
      if (!isClosed && generation == _generation) {
        emit(
          state.copyWith(
            products: more ? [...previous.products, ...items] : items,
            hasMore: items.length == 40,
            loading: false,
            error: false,
          ),
        );
      }
    } on Exception {
      if (!isClosed && generation == _generation) {
        emit(
          state.copyWith(
            products: previous.products,
            hasMore: previous.hasMore,
            error: true,
            loading: false,
          ),
        );
      }
    }
  }

  /// الطلب المجهول يعاد بالقيمة الأصلية؛ اختيار القلب لا يقلب نتيجة حُفظت بالفعل.
  Future<void> toggleFavorite(StorefrontProduct product) async {
    final pharmacy = state.pharmacyId;
    if (pharmacy == null || isClosed) return;
    final key = _key(pharmacy, product.id);
    if (_saving.contains(key)) return;
    final saved = _desired.putIfAbsent(key, () => !product.isFavorite);
    _saving.add(key);
    _failed.remove(key);
    _syncFavoriteStatus();
    try {
      await repository.setFavorite(pharmacy, product.id, saved);
      _desired.remove(key);
      if (!isClosed && state.pharmacyId == pharmacy) {
        emit(
          state.copyWith(
            products: state.products
                .map((p) => p.id == product.id ? p.withFavorite(saved) : p)
                .toList(),
          ),
        );
        await refresh();
      }
    } on Exception {
      _failed.add(key);
    } finally {
      _saving.remove(key);
      _syncFavoriteStatus();
    }
  }

  @override
  Future<void> close() {
    ++_generation;
    _debounce?.cancel();
    return super.close();
  }
}
