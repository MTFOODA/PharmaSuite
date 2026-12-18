import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../dev_sessions/domain/dev_session.dart';
import '../data/inventory_repository.dart';
import '../domain/inventory.dart';

class InventoryState {
  const InventoryState({
    this.isLoading = false,
    this.isLoadingMore = false,
    this.items = const [],
    this.locations = const [],
    this.search = '',
    this.locationId,
    this.hasMore = false,
    this.error,
  });

  final bool isLoading;
  final bool isLoadingMore;
  final List<InventoryItem> items;
  final List<InventoryLocation> locations;
  final String search;
  final String? locationId;
  final bool hasMore;
  final Object? error;
}

class InventoryCubit extends Cubit<InventoryState> {
  InventoryCubit(this._repository, this._session)
    : super(const InventoryState());

  static const _pageSize = 100;
  final InventoryRepository _repository;
  final DevSession _session;
  int _requestGeneration = 0;

  /// لا تعرض أرصدة مرشح سابق أثناء تحميل مرشح جديد أو عند تعذر تحميله.
  Future<void> load({
    required String search,
    required String? locationId,
  }) async {
    final generation = ++_requestGeneration;
    final filtersChanged =
        search != state.search || locationId != state.locationId;
    emit(
      InventoryState(
        isLoading: true,
        items: filtersChanged ? const [] : state.items,
        locations: state.locations,
        search: search,
        locationId: locationId,
      ),
    );
    try {
      final locations = state.locations.isEmpty
          ? await _repository.listLocations(
              _session.pharmacyId,
              _session.accessToken,
            )
          : state.locations;
      final items = await _repository.listItems(
        _session.pharmacyId,
        _session.accessToken,
        locationId: locationId,
        search: search,
        offset: 0,
        limit: _pageSize,
      );
      if (generation != _requestGeneration || isClosed) {
        return;
      }
      emit(
        InventoryState(
          items: items,
          locations: locations,
          search: search,
          locationId: locationId,
          hasMore: items.length == _pageSize,
        ),
      );
    } on DioException catch (error) {
      if (generation == _requestGeneration && !isClosed) {
        emit(
          InventoryState(
            items: state.items,
            locations: state.locations,
            search: search,
            locationId: locationId,
            error: error,
          ),
        );
      }
    } on FormatException catch (error) {
      if (generation == _requestGeneration && !isClosed) {
        emit(
          InventoryState(
            items: state.items,
            locations: state.locations,
            search: search,
            locationId: locationId,
            error: error,
          ),
        );
      }
    }
  }

  Future<void> loadMore() async {
    if (state.isLoading || state.isLoadingMore || !state.hasMore) {
      return;
    }
    final generation = _requestGeneration;
    final current = state;
    emit(
      InventoryState(
        isLoadingMore: true,
        items: current.items,
        locations: current.locations,
        search: current.search,
        locationId: current.locationId,
        hasMore: current.hasMore,
      ),
    );
    try {
      final nextPage = await _repository.listItems(
        _session.pharmacyId,
        _session.accessToken,
        locationId: current.locationId,
        search: current.search,
        offset: current.items.length,
        limit: _pageSize,
      );
      if (generation != _requestGeneration || isClosed) {
        return;
      }
      emit(
        InventoryState(
          items: [...current.items, ...nextPage],
          locations: current.locations,
          search: current.search,
          locationId: current.locationId,
          hasMore: nextPage.length == _pageSize,
        ),
      );
    } on DioException catch (error) {
      if (generation == _requestGeneration && !isClosed) {
        emit(
          InventoryState(
            items: current.items,
            locations: current.locations,
            search: current.search,
            locationId: current.locationId,
            hasMore: current.hasMore,
            error: error,
          ),
        );
      }
    } on FormatException catch (error) {
      if (generation == _requestGeneration && !isClosed) {
        emit(
          InventoryState(
            items: current.items,
            locations: current.locations,
            search: current.search,
            locationId: current.locationId,
            hasMore: current.hasMore,
            error: error,
          ),
        );
      }
    }
  }
}
