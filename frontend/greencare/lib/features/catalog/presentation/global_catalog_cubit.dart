import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/catalog.dart';
import '../domain/global_catalog_repository.dart';

/// حالة صفحة مستقلة تحفظ نتائج البحث عند فشل الطلب وتمنع تكرار الحفظ.
class GlobalCatalogState {
  const GlobalCatalogState({
    this.products = const [],
    this.isLoading = false,
    this.isSaving = false,
    this.hasNext = false,
    this.offset = 0,
    this.error,
    this.selectedProduct,
  });

  final List<GlobalCatalogProduct> products;
  final bool isLoading;
  final bool isSaving;
  final bool hasNext;
  final int offset;
  final Object? error;
  final CatalogProduct? selectedProduct;
}

/// لا يرسل هوية أو دوراً من الواجهة؛ يتحقق RPC من جلسة المستخدم وعضويته.
class GlobalCatalogCubit extends Cubit<GlobalCatalogState> {
  GlobalCatalogCubit(this.repository, this.pharmacyId)
    : super(const GlobalCatalogState());

  final GlobalCatalogRepository repository;
  final String pharmacyId;
  static const pageSize = 25;
  int _generation = 0;
  String? _query;
  String? _barcode;
  String? _kind;
  int? _failedOffset;

  Future<void> search({String? query, String? barcode, String? kind}) {
    _query = _nonempty(query);
    _barcode = _nonempty(barcode);
    _kind = kind;
    return _load(0);
  }

  Future<void> refresh() => _load(state.offset);

  /// يعيد طلب الصفحة الفاشلة دون تغيير الصفحة الظاهرة حتى ينجح الطلب.
  Future<void> retry() => _load(_failedOffset ?? state.offset);

  Future<void> next() async {
    if (state.isLoading || !state.hasNext) return;
    await _load(state.offset + pageSize);
  }

  Future<void> previous() async {
    if (state.isLoading || state.offset == 0) return;
    await _load(state.offset - pageSize);
  }

  /// جيل الطلب يمنع استبدال بحث جديد بنتيجة أقدم أو نتيجة بعد إغلاق الصفحة.
  Future<void> _load(int offset) async {
    if (isClosed) return;
    final generation = ++_generation;
    _failedOffset = null;
    final old = state;
    emit(
      GlobalCatalogState(
        products: old.products,
        isLoading: true,
        isSaving: old.isSaving,
        offset: old.offset,
        hasNext: old.hasNext,
      ),
    );
    try {
      final rows = await repository.searchGlobalCatalog(
        pharmacyId: pharmacyId,
        query: _query,
        barcode: _barcode,
        productKind: _kind,
        limit: pageSize,
        offset: offset,
      );
      if (isClosed || generation != _generation) return;
      emit(
        GlobalCatalogState(
          products: rows,
          offset: offset,
          isSaving: state.isSaving,
          hasNext: rows.length == pageSize && offset + pageSize <= 10000,
        ),
      );
    } on Exception catch (error) {
      if (isClosed || generation != _generation) return;
      _failedOffset = offset;
      emit(
        GlobalCatalogState(
          products: old.products,
          offset: old.offset,
          hasNext: old.hasNext,
          isSaving: state.isSaving,
          error: error,
        ),
      );
    }
  }

  /// يحفظ السعر كنص عشري دقيق، ولا ينشئ مخزوناً أو ينشر المنتج تلقائياً.
  Future<bool> select({
    required String productId,
    required String sellingPrice,
    String? purchaseCost,
    String? categoryId,
    int minimumStock = 0,
  }) async {
    if (isClosed || state.isSaving) return false;
    _selectionState(saving: true);
    try {
      final product = await repository.selectGlobalProduct(
        pharmacyId: pharmacyId,
        globalProductId: productId,
        sellingPrice: sellingPrice,
        purchaseCost: purchaseCost,
        categoryId: categoryId,
        minimumStock: minimumStock,
      );
      if (isClosed) return false;
      _selectionState(selected: product);
      return true;
    } on Exception catch (error) {
      if (!isClosed) _selectionState(error: error);
      return false;
    }
  }

  void _selectionState({
    bool saving = false,
    Object? error,
    CatalogProduct? selected,
  }) {
    emit(
      GlobalCatalogState(
        products: state.products,
        offset: state.offset,
        hasNext: state.hasNext,
        isLoading: state.isLoading,
        isSaving: saving,
        error: error,
        selectedProduct: selected,
      ),
    );
  }

  String? _nonempty(String? value) =>
      value == null || value.trim().isEmpty ? null : value.trim();
}
