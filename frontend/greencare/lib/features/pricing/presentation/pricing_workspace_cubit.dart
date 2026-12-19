import 'dart:convert';
import 'dart:math';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/egp_price.dart';
import '../domain/pricing_workspace.dart';

/// تبقي البيانات السابقة ظاهرة أثناء الحفظ وتمنع إرسال تعديلين متزامنين.
class PricingWorkspaceState {
  const PricingWorkspaceState({
    this.data,
    this.loading = false,
    this.saving = false,
    this.error,
    this.saved = false,
  });
  final PricingWorkspace? data;
  final bool loading;
  final bool saving;
  final Object? error;
  final bool saved;
}

/// يحفظ مفتاح الطلب عند فشل الشبكة حتى لا يتكرر التغيير عند إعادة المحاولة.
class PricingWorkspaceCubit extends Cubit<PricingWorkspaceState> {
  PricingWorkspaceCubit(this.repository, this.pharmacyId, this.productId)
    : super(const PricingWorkspaceState());
  final PricingWorkspaceRepository repository;
  final String pharmacyId, productId;
  int _generation = 0;
  String? _pendingPayload, _pendingKey;
  Future<void> Function(String)? _retryAction;

  /// يعيد نفس التعديل ومفتاحه بعد فشل الشبكة، أو يعيد القراءة عند فشل التحميل.
  Future<bool> retry() async {
    final payload = _pendingPayload;
    final action = _retryAction;
    if (payload != null && action != null) {
      return _mutate(payload, action);
    } else {
      await load();
      return state.error == null;
    }
  }

  Future<void> load() async {
    if (isClosed || state.saving) return;
    final generation = ++_generation;
    emit(PricingWorkspaceState(data: state.data, loading: true));
    try {
      final data = await repository.load(pharmacyId, productId);
      if (!isClosed && generation == _generation) {
        emit(PricingWorkspaceState(data: data));
      }
    } on Exception catch (error) {
      if (!isClosed && generation == _generation) {
        emit(PricingWorkspaceState(data: state.data, error: error));
      }
    }
  }

  Future<bool> setPrice(EgpAmount price) => _mutate(
    jsonEncode(['price', price.decimal]),
    (key) => repository.updatePrice(pharmacyId, productId, price, key),
  );
  Future<bool> saveOffer(OfferChange change) => _mutate(
    jsonEncode([
      'offer',
      change.id,
      change.price.decimal,
      change.startLocal,
      change.endLocal,
      change.enabled,
    ]),
    (key) => repository.updateOffer(pharmacyId, productId, change, key),
  );
  Future<bool> _mutate(
    String payload,
    Future<void> Function(String) action,
  ) async {
    if (isClosed || state.saving || state.loading) return false;
    if (payload != _pendingPayload) {
      _pendingPayload = payload;
      _pendingKey = _newRequestId();
    }
    _retryAction = action;
    emit(PricingWorkspaceState(data: state.data, saving: true));
    try {
      await action(_pendingKey!);
      _pendingKey = null;
      _pendingPayload = null;
      _retryAction = null;
      if (isClosed) return false;
      emit(PricingWorkspaceState(data: state.data, saved: true));
      await load();
      return true;
    } on Exception catch (error) {
      if (!isClosed) {
        emit(PricingWorkspaceState(data: state.data, error: error));
      }
      return false;
    }
  }

  String _newRequestId() {
    final random = Random.secure();
    final bytes = List.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 15) | 64;
    bytes[8] = (bytes[8] & 63) | 128;
    final hex = bytes.map((v) => v.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }
}
