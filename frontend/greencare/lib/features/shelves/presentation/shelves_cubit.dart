import 'package:flutter_bloc/flutter_bloc.dart';

import '../../dev_sessions/domain/dev_session.dart';
import '../../inventory/data/inventory_repository.dart';
import '../../inventory/domain/inventory.dart';
import '../domain/storage_layout.dart';
import '../domain/trade_alphabet.dart';

/// لقطة واجهة التخزين؛ الحركة والبحث لا يغيران كميات المخزون أو موقع دفعة.
class ShelvesState {
  const ShelvesState({
    this.nodes = const [],
    this.items = const [],
    this.locations = const [],
    this.locationId,
    this.selectedId,
    this.highlightedProductId,
    this.openCabinets = const {},
    this.query = '',
    this.loading = false,
    this.saving = false,
    this.error = false,
  });
  final List<StorageNode> nodes;
  final List<InventoryItem> items;
  final List<InventoryLocation> locations;
  final String? locationId, selectedId, highlightedProductId;
  final Set<String> openCabinets;
  final String query;
  final bool loading, saving, error;
}

/// يفصل التنقل المادي والبحث عن الواجهة، ويربط الدفعة بمعرّف الموضع أو رمزه داخل نفس الموقع.
class ShelvesCubit extends Cubit<ShelvesState> {
  ShelvesCubit(this.inventory, this.layout, this.session)
    : super(const ShelvesState());
  final InventoryRepository inventory;
  final StorageLayoutRepository layout;
  final DevSession session;
  int _generation = 0;

  Future<void> load() async {
    final generation = ++_generation;
    emit(const ShelvesState(loading: true));
    try {
      final locations = await inventory.listLocations(
        session.pharmacyId,
        session.accessToken,
      );
      final nodes = await layout.load(session.pharmacyId);
      // الأرفف تحتاج كل أرصدة الدفعات؛ الصفحة الأولى وحدها تخفي منتجات بعد السجل 100.
      final items = <InventoryItem>[];
      while (true) {
        final page = await inventory.listItems(
          session.pharmacyId,
          session.accessToken,
          offset: items.length,
        );
        if (isClosed || generation != _generation) return;
        items.addAll(page);
        if (page.length < 100) break;
      }
      if (!isClosed && generation == _generation) {
        emit(
          ShelvesState(
            nodes: nodes,
            locations: locations,
            items: items,
            locationId: locations.firstOrNull?.id,
            openCabinets: {
              for (final node in nodes)
                if (node.kind == StorageKind.cabinet) node.id,
            },
          ),
        );
      }
    } on Exception {
      if (!isClosed && generation == _generation) {
        emit(const ShelvesState(error: true));
      }
    }
  }

  void _set({
    String? locationId,
    String? selectedId,
    String? productId,
    Set<String>? open,
    String? query,
    bool saving = false,
    bool error = false,
  }) {
    emit(
      ShelvesState(
        nodes: state.nodes,
        items: state.items,
        locations: state.locations,
        locationId: locationId ?? state.locationId,
        selectedId: selectedId,
        highlightedProductId: productId,
        openCabinets: open ?? state.openCabinets,
        query: query ?? state.query,
        saving: saving,
        error: error,
      ),
    );
  }

  void selectLocation(String id) => _set(locationId: id, query: '');
  void search(String query) => _set(query: query.trim());
  void toggleCabinet(String id) {
    final open = {...state.openCabinets};
    if (!open.remove(id)) open.add(id);
    _set(
      open: open,
      selectedId: state.selectedId,
      productId: state.highlightedProductId,
    );
  }

  void select(String id, {String? productId}) {
    final node = state.nodes.where((n) => n.id == id).firstOrNull;
    if (node == null) return;
    final open = {...state.openCabinets};
    for (final ancestor in path(node)) {
      if (ancestor.kind == StorageKind.cabinet) open.add(ancestor.id);
    }
    _set(
      locationId: node.locationId,
      selectedId: id,
      productId: productId,
      open: open,
    );
  }

  List<StorageNode> path(StorageNode node) {
    final path = <StorageNode>[node];
    var parent = node.parentId;
    final visited = {node.id};
    while (parent != null && visited.add(parent)) {
      final item = state.nodes.where((n) => n.id == parent).firstOrNull;
      if (item == null) break;
      path.insert(0, item);
      parent = item.parentId;
    }
    return path;
  }

  List<InventoryItem> contents(StorageNode node) =>
      state.items
          .where(
            (item) =>
                item.locationId == node.locationId &&
                (item.storagePositionId == node.id ||
                    (item.storagePositionCode != null &&
                        item.storagePositionCode == node.code)),
          )
          .toList()
        ..sort(
          (a, b) => TradeAlphabet.key(
            a.nameEnglish,
            a.nameArabic,
          ).compareTo(TradeAlphabet.key(b.nameEnglish, b.nameArabic)),
        );

  StorageNode? positionOf(InventoryItem item) => state.nodes
      .where(
        (node) =>
            node.locationId == item.locationId &&
            (node.id == item.storagePositionId ||
                node.code == item.storagePositionCode),
      )
      .firstOrNull;

  /// تغيير الاسم/التصنيف يحافظ على الرمز والهوية والوالد؛ يمنع فقد ارتباط المخزون.
  Future<bool> save(StorageNode node) async {
    if (state.saving) return false;
    _set(selectedId: state.selectedId, saving: true);
    try {
      await layout.save(session.pharmacyId, node);
      final nodes = await layout.load(session.pharmacyId);
      if (isClosed) return false;
      emit(
        ShelvesState(
          nodes: nodes,
          items: state.items,
          locations: state.locations,
          locationId: node.locationId,
          selectedId: nodes
              .where(
                (item) =>
                    item.locationId == node.locationId &&
                    item.code == node.code,
              )
              .firstOrNull
              ?.id,
          openCabinets: state.openCabinets,
        ),
      );
      return true;
    } on Exception {
      if (!isClosed) _set(selectedId: state.selectedId, error: true);
      return false;
    }
  }
}
