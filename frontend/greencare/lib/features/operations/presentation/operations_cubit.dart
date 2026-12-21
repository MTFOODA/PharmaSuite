import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/request_id.dart';
import '../../pricing/domain/egp_price.dart';
import '../domain/pharmacy_operations.dart';

/// يحتفظ بمفتاح العملية عند انقطاع الاتصال لمنع البيع المكرر عند إعادة المحاولة.
class PosState {
  const PosState({
    this.products = const [],
    this.lines = const [],
    this.query = '',
    this.demo = false,
    this.loading = false,
    this.busy = false,
    this.uncertain = false,
    this.more = false,
    this.error,
    this.receipt,
  });
  final List<PosProduct> products;
  final List<PosLine> lines;
  final String query;
  final bool demo, loading, busy, uncertain, more;
  final String? error;
  final Map<String, dynamic>? receipt;
  EgpAmount get total => EgpAmount(
    lines.fold(
      0,
      (sum, line) => sum + line.product.price.minor * line.quantity,
    ),
  );
}

class PosCubit extends Cubit<PosState> {
  PosCubit(this.repository, this.pharmacyId) : super(const PosState());
  final PharmacyOperationsRepository repository;
  final String pharmacyId;
  int _generation = 0, _offset = 0;
  String? _request;
  PosState _next({
    List<PosProduct>? products,
    List<PosLine>? lines,
    String? query,
    bool? demo,
    bool loading = false,
    bool busy = false,
    bool? uncertain,
    bool? more,
    String? error,
    Map<String, dynamic>? receipt,
  }) => PosState(
    products: products ?? state.products,
    lines: lines ?? state.lines,
    query: query ?? state.query,
    demo: demo ?? state.demo,
    loading: loading,
    busy: busy,
    uncertain: uncertain ?? state.uncertain,
    more: more ?? state.more,
    error: error,
    receipt: receipt,
  );
  Future<void> search({String? query, bool? demo, bool next = false}) async {
    if (state.busy || state.uncertain) return;
    final mode = demo ?? state.demo;
    if (mode != state.demo && state.lines.isNotEmpty) return;
    final generation = ++_generation;
    if (!next) _offset = 0;
    final value = query ?? state.query;
    emit(
      _next(
        query: value,
        demo: mode,
        loading: true,
        products: next ? state.products : const [],
      ),
    );
    try {
      final page = await repository.products(pharmacyId, value, mode, _offset);
      if (isClosed || generation != _generation) return;
      _offset += page.length;
      emit(
        _next(
          products: next ? [...state.products, ...page] : page,
          more: page.length == 40,
        ),
      );
    } on Exception {
      if (!isClosed && generation == _generation) {
        emit(_next(error: 'load_failed'));
      }
    }
  }

  void quantity(PosProduct product, int value) {
    if (state.busy ||
        state.uncertain ||
        value < 0 ||
        value > product.available ||
        value > 999 ||
        product.demo != state.demo) {
      return;
    }
    final lines = [
      for (final line in state.lines)
        if (line.product.id != product.id) line,
    ];
    if (value > 0) lines.add(PosLine(product, value));
    _request = null;
    emit(_next(lines: lines));
  }

  Future<void> confirm() async {
    if (state.busy || state.lines.isEmpty) return;
    _request ??= newRequestId();
    emit(_next(busy: true));
    try {
      final receipt = await repository.confirm(
        pharmacyId,
        _request!,
        state.lines,
        state.demo,
      );
      if (isClosed) return;
      _request = null;
      emit(_next(lines: const [], uncertain: false, receipt: receipt));
    } on OperationFailure catch (e) {
      if (isClosed) return;
      _request = null;
      if (e.code == 'price_changed') {
        try {
          final prices = await repository.quote(
            pharmacyId,
            state.lines.map((e) => e.product.id).toList(),
          );
          if (isClosed) return;
          emit(
            _next(
              lines: [
                for (final line in state.lines)
                  PosLine(
                    line.product.repriced(
                      prices[line.product.id] ?? line.product.price,
                    ),
                    line.quantity,
                  ),
              ],
              uncertain: false,
              error: 'price_changed',
            ),
          );
        } on Exception {
          if (!isClosed) emit(_next(uncertain: false, error: 'load_failed'));
        }
      } else {
        emit(_next(uncertain: false, error: e.code));
      }
    } on Exception {
      if (!isClosed) emit(_next(uncertain: true, error: 'retry_same_request'));
    }
  }
}

class WorkspaceState {
  const WorkspaceState({
    this.snapshot,
    this.loading = false,
    this.error = false,
    this.days = 7,
  });
  final WorkspaceSnapshot? snapshot;
  final bool loading, error;
  final int days;
}

/// آخر استجابة فقط تحدّث الفترة المختارة؛ لا تتسرب إحصاءات صيدلية إلى أخرى.
class WorkspaceCubit extends Cubit<WorkspaceState> {
  WorkspaceCubit(this.repository, this.pharmacyId)
    : super(const WorkspaceState());
  final PharmacyOperationsRepository repository;
  final String pharmacyId;
  int _generation = 0;
  Future<void> load([int? days]) async {
    final generation = ++_generation, period = days ?? state.days;
    emit(WorkspaceState(loading: true, days: period));
    try {
      final snapshot = await repository.workspace(pharmacyId, period);
      if (!isClosed && generation == _generation) {
        emit(WorkspaceState(snapshot: snapshot, days: period));
      }
    } on Exception {
      if (!isClosed && generation == _generation) {
        emit(WorkspaceState(error: true, days: period));
      }
    }
  }
}
