import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/pharmacy_operations.dart';

class WorkspaceRecordsState {
  const WorkspaceRecordsState({
    this.items = const [],
    this.query = '',
    this.filter = 'all',
    this.total = 0,
    this.loading = false,
    this.loadingMore = false,
    this.error = false,
  });
  final List<Map<String, dynamic>> items;
  final String query, filter;
  final int total;
  final bool loading, loadingMore, error;
  bool get hasMore => items.length < total;
}

/// البحث الجديد يخفي النتائج القديمة ويتجاهل الاستجابات المتأخرة لنفس الصيدلية.
class WorkspaceRecordsCubit extends Cubit<WorkspaceRecordsState> {
  WorkspaceRecordsCubit(this.repository, this.pharmacyId, this.kind)
    : super(const WorkspaceRecordsState());
  final WorkspaceRecordsRepository repository;
  final String pharmacyId, kind;
  int _generation = 0;
  Future<void> load({String? query, String? filter, bool next = false}) async {
    if (next && (state.loading || state.loadingMore || !state.hasMore)) return;
    final generation = ++_generation,
        value = (query ?? state.query).trim(),
        selection = filter ?? state.filter;
    final previous = state, offset = next ? state.items.length : 0;
    emit(
      WorkspaceRecordsState(
        items: next ? state.items : const [],
        query: value,
        filter: selection,
        total: next ? state.total : 0,
        loading: !next,
        loadingMore: next,
      ),
    );
    try {
      final page = await repository.records(
        pharmacyId,
        kind,
        query: value,
        filter: selection,
        offset: offset,
      );
      if (isClosed || generation != _generation) return;
      emit(
        WorkspaceRecordsState(
          items: next ? [...previous.items, ...page.items] : page.items,
          total: page.total,
          query: value,
          filter: selection,
        ),
      );
    } on Exception {
      if (!isClosed && generation == _generation) {
        emit(
          WorkspaceRecordsState(
            items: next ? previous.items : const [],
            total: next ? previous.total : 0,
            query: value,
            filter: selection,
            error: true,
          ),
        );
      }
    }
  }
}
