import '../../shelves/domain/storage_layout.dart';

/// هيكل خيالي صريح للمعاينة فقط؛ تُحذف الأسماء والتصنيفات عند مغادرة المعاينة.
class PreviewStorageRepository implements StorageLayoutRepository {
  @override
  bool get isPreview => true;
  final _nodes = <StorageNode>[
    for (final location in ['demo-store', 'demo-warehouse'])
      for (final letter in ['A', 'B', 'C']) ...[
        StorageNode(
          id: '$location-$letter',
          locationId: location,
          name: 'Cabinet $letter',
          arabicName: 'خزانة $letter',
          code: letter,
          kind: StorageKind.cabinet,
        ),
        StorageNode(
          id: '$location-$letter-shelf',
          locationId: location,
          parentId: '$location-$letter',
          name: 'Shelf $letter',
          arabicName: 'رف $letter',
          code: '$letter-S',
          kind: StorageKind.shelf,
        ),
        for (var drawer = 1; drawer <= 3; drawer++)
          StorageNode(
            id: '$location-$letter-$drawer',
            locationId: location,
            parentId: '$location-$letter-shelf',
            name: 'Drawer $letter$drawer',
            arabicName: 'درج $letter$drawer',
            code: 'DEMO-$letter$drawer',
            kind: StorageKind.drawer,
          ),
      ],
  ];
  @override
  Future<List<StorageNode>> load(String pharmacyId) async =>
      List.unmodifiable(_nodes);
  @override
  Future<void> save(String pharmacyId, StorageNode node) async {
    final index = _nodes.indexWhere((item) => item.id == node.id);
    if (node.name.trim().isEmpty || node.code.trim().isEmpty) {
      throw const FormatException('Storage name and code required');
    }
    if (index >= 0) {
      final current = _nodes[index];
      if (current.locationId != node.locationId ||
          current.parentId != node.parentId ||
          current.kind != node.kind ||
          current.code != node.code) {
        throw const FormatException('Storage identity is immutable');
      }
    }
    if (_nodes.any(
      (item) =>
          item.id != node.id &&
          item.locationId == node.locationId &&
          item.code.toLowerCase() == node.code.toLowerCase(),
    )) {
      throw const FormatException('Duplicate storage code');
    }
    final expectedParent = switch (node.kind) {
      StorageKind.cabinet => null,
      StorageKind.shelf => StorageKind.cabinet,
      StorageKind.drawer => StorageKind.shelf,
    };
    if ((expectedParent == null && node.parentId != null) ||
        (expectedParent != null &&
            !_nodes.any(
              (item) =>
                  item.id == node.parentId &&
                  item.locationId == node.locationId &&
                  item.kind == expectedParent,
            ))) {
      throw const FormatException('Invalid storage parent');
    }
    if (index < 0) {
      _nodes.add(node);
    } else {
      _nodes[index] = node;
    }
  }
}
