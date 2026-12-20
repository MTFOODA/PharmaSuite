import '../../../app/pharma_design.dart';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/greencare_motion.dart';
import '../../../app/management_navigation.dart';
import '../../../l10n/app_localizations.dart';
import '../../dev_sessions/domain/dev_session.dart';
import '../../inventory/data/inventory_repository.dart';
import '../domain/storage_layout.dart';
import 'shelves_cubit.dart';

/// واجهة تخزين تفاعلية؛ مستودع المعاينة لا ينقل مخزوناً ولا ينشئ مواقع حقيقية.
class SmartShelvesPage extends StatelessWidget {
  const SmartShelvesPage({
    required this.session,
    required this.inventory,
    required this.layout,
    super.key,
  });
  final DevSession session;
  final InventoryRepository inventory;
  final StorageLayoutRepository layout;
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => ShelvesCubit(inventory, layout, session)..load(),
    child: _ShelvesView(session: session),
  );
}

class _ShelvesView extends StatefulWidget {
  const _ShelvesView({required this.session});
  final DevSession session;
  @override
  State<_ShelvesView> createState() => _ShelvesViewState();
}

class _ShelvesViewState extends State<_ShelvesView> {
  final _search = TextEditingController();
  final _anchors = <String, GlobalKey>{};
  final _details = GlobalKey();
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// يكشف الموضع المحدد مرة واحدة، ويحترم تقليل الحركة بدلاً من نبض دائم.
  void _reveal(String? id) {
    if (id == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final target = _anchors[id]?.currentContext ?? _details.currentContext;
      if (target != null) {
        Scrollable.ensureVisible(
          target,
          duration: GreenCareMotion.duration(context, GreenCareMotion.expand),
          curve: GreenCareMotion.curve,
          alignment: .25,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    final wide = MediaQuery.sizeOf(context).width >= 850;
    return Scaffold(
      bottomNavigationBar: wide
          ? null
          : ManagementNavigation(
              session: widget.session,
              section: ManagementSection.shelves,
              desktop: false,
            ),
      body: SafeArea(
        child: Row(
          children: [
            if (wide)
              ManagementNavigation(
                session: widget.session,
                section: ManagementSection.shelves,
                desktop: true,
              ),
            Expanded(
              child: Column(
                children: [
                  ManagementTopBar(title: s.smartShelves),
                  Expanded(
                    child: BlocConsumer<ShelvesCubit, ShelvesState>(
                      listenWhen: (old, next) =>
                          old.selectedId != next.selectedId ||
                          old.highlightedProductId != next.highlightedProductId,
                      listener: (_, state) => _reveal(state.selectedId),
                      builder: (context, state) {
                        if (state.loading) {
                          return const PharmaSkeletonPage();
                        }
                        if (state.error && state.locations.isEmpty) {
                          return Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(s.inventoryLoadFailed),
                                TextButton(
                                  onPressed: context.read<ShelvesCubit>().load,
                                  child: Text(s.retry),
                                ),
                              ],
                            ),
                          );
                        }
                        final cubit = context.read<ShelvesCubit>();
                        final arabic =
                            Localizations.localeOf(context).languageCode ==
                            'ar';
                        final nodes = state.nodes
                            .where(
                              (node) => node.locationId == state.locationId,
                            )
                            .toList();
                        final selected = state.nodes
                            .where((node) => node.id == state.selectedId)
                            .firstOrNull;
                        final query = state.query.toLowerCase();
                        final matches = query.isEmpty
                            ? <StorageNode>[]
                            : nodes
                                  .where(
                                    (node) =>
                                        '${node.name} ${node.arabicName} ${node.code} ${node.classification}'
                                            .toLowerCase()
                                            .contains(query) ||
                                        cubit
                                            .contents(node)
                                            .any(
                                              (item) =>
                                                  '${item.nameEnglish} ${item.nameArabic}'
                                                      .toLowerCase()
                                                      .contains(query),
                                            ),
                                  )
                                  .toList();
                        return ListView(
                          padding: EdgeInsets.all(wide ? 24 : 16),
                          children: [
                            Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              spacing: 16,
                              runSpacing: 12,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      s.smartShelves,
                                      style: Theme.of(context)
                                          .textTheme
                                          .headlineMedium,
                                    ),
                                    Text(s.storageHierarchyDescription),
                                  ],
                                ),
                                PharmaGlassButton.icon(
                                  onPressed:
                                      state.saving || state.locationId == null
                                      ? null
                                      : () => _edit(context),
                                  icon: const Icon(Icons.add),
                                  label: Text(s.addStorageUnit),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            if (cubit.layout.isPreview) ...[
                              Text(s.storagePreviewNotice),
                              Text(
                                s.demoLimit,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                            if (!cubit.layout.isPreview &&
                                state.items.length >= 100)
                              Text(
                                Localizations.localeOf(context).languageCode ==
                                        'ar'
                                    ? 'يعرض البحث أول 100 سجل مخزون محمّل. استخدم صفحة المخزون للبحث في جميع السجلات.'
                                    : 'Location search covers the first 100 loaded stock records. Use Inventory to search all records.',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            const SizedBox(height: 20),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final location in state.locations)
                                  ChoiceChip(
                                    avatar: Icon(
                                      location.locationType == 'warehouse'
                                          ? Icons.warehouse_outlined
                                          : Icons.local_pharmacy_outlined,
                                      size: 18,
                                    ),
                                    label: Text(location.name),
                                    selected: state.locationId == location.id,
                                    onSelected: (_) {
                                      _search.clear();
                                      cubit.selectLocation(location.id);
                                    },
                                  ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            TextField(
                              controller: _search,
                              onChanged: cubit.search,
                              decoration: InputDecoration(
                                labelText: s.findProductLocation,
                                prefixIcon: const Icon(Icons.search),
                                suffixIcon: state.query.isEmpty
                                    ? null
                                    : IconButton(
                                        tooltip: s.clearSearch,
                                        onPressed: () {
                                          _search.clear();
                                          cubit.search('');
                                        },
                                        icon: const Icon(Icons.close),
                                      ),
                              ),
                            ),
                            if (query.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              if (matches.isEmpty) Text(s.noPositions),
                              for (final node in matches)
                                PharmaGlassCard(
                                  child: ListTile(
                                    leading: Icon(_icon(node.kind)),
                                    title: Text(node.label(arabic)),
                                    subtitle: Text(
                                      cubit
                                          .path(node)
                                          .map((n) => n.code)
                                          .join(' / '),
                                    ),
                                    trailing: const Icon(Icons.my_location),
                                    onTap: () {
                                      final product = cubit
                                          .contents(node)
                                          .where(
                                            (item) =>
                                                '${item.nameEnglish} ${item.nameArabic}'
                                                    .toLowerCase()
                                                    .contains(query),
                                          )
                                          .firstOrNull;
                                      _search.clear();
                                      cubit.search('');
                                      cubit.select(
                                        node.id,
                                        productId: product?.productId,
                                      );
                                    },
                                  ),
                                ),
                            ],
                            const SizedBox(height: 20),
                            Wrap(
                              spacing: 12,
                              runSpacing: 12,
                              children: [
                                _metric(
                                  context,
                                  s.storageCabinets,
                                  nodes
                                      .where(
                                        (n) => n.kind == StorageKind.cabinet,
                                      )
                                      .length,
                                ),
                                _metric(
                                  context,
                                  s.storageDrawers,
                                  nodes
                                      .where(
                                        (n) => n.kind == StorageKind.drawer,
                                      )
                                      .length,
                                ),
                                _metric(
                                  context,
                                  s.products,
                                  state.items
                                      .where(
                                        (i) => i.locationId == state.locationId,
                                      )
                                      .map((i) => i.productId)
                                      .toSet()
                                      .length,
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            if (selected != null)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: Wrap(
                                  spacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    for (final node in cubit.path(selected))
                                      TextButton.icon(
                                        onPressed: () => cubit.select(node.id),
                                        icon: Icon(_icon(node.kind), size: 16),
                                        label: Text(node.label(arabic)),
                                      ),
                                  ],
                                ),
                              ),
                            LayoutBuilder(
                              builder: (context, bounds) {
                                final columns = bounds.maxWidth >= 960
                                    ? 3
                                    : bounds.maxWidth >= 580
                                    ? 2
                                    : 1;
                                final width =
                                    (bounds.maxWidth - (columns - 1) * 16) /
                                    columns;
                                final roots = nodes
                                    .where((n) => n.parentId == null)
                                    .toList();
                                return Wrap(
                                  spacing: 16,
                                  runSpacing: 16,
                                  children: [
                                    for (final node in roots)
                                      SizedBox(
                                        width: width,
                                        child: _cabinet(
                                          context,
                                          node,
                                          state,
                                          arabic,
                                        ),
                                      ),
                                  ],
                                );
                              },
                            ),
                            const SizedBox(height: 20),
                            GreenCareExpansion(
                              duration: GreenCareMotion.duration(
                                context,
                                GreenCareMotion.expand,
                              ),
                              curve: GreenCareMotion.curve,
                              alignment: AlignmentDirectional.topStart,
                              child: selected == null
                                  ? const SizedBox.shrink()
                                  : _selection(
                                      context,
                                      selected,
                                      state,
                                      arabic,
                                    ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _metric(BuildContext context, String label, int count) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Text(
      '$count  $label',
      style: Theme.of(context).textTheme.titleSmall,
    ),
  );

  Widget _cabinet(
    BuildContext context,
    StorageNode node,
    ShelvesState state,
    bool arabic,
  ) {
    final cubit = context.read<ShelvesCubit>();
    final open = state.openCabinets.contains(node.id);
    final s = AppLocalizations.of(context)!;
    return PharmaGlassCard(
      margin: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            leading: Icon(_icon(node.kind)),
            title: Text(node.label(arabic)),
            subtitle: Text(
              node.classification.isEmpty
                  ? node.code
                  : '${node.code} · ${node.classification}',
            ),
            trailing: IconButton(
              tooltip: open ? s.collapseStorage : s.expandStorage,
              onPressed: () => cubit.toggleCabinet(node.id),
              icon: AnimatedRotation(
                turns: open ? .5 : 0,
                duration: GreenCareMotion.duration(context),
                child: const Icon(Icons.expand_more),
              ),
            ),
            onTap: () => cubit.select(node.id),
          ),
          ClipRect(
            child: GreenCareExpansion(
              duration: GreenCareMotion.duration(
                context,
                GreenCareMotion.expand,
              ),
              curve: GreenCareMotion.curve,
              alignment: AlignmentDirectional.topStart,
              child: !open
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final shelf in state.nodes.where(
                            (n) => n.parentId == node.id,
                          )) ...[
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              child: Row(
                                children: [
                                  const Icon(Icons.shelves, size: 18),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      shelf.label(arabic),
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleSmall,
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: s.editStorageUnit,
                                    onPressed: () =>
                                        _edit(context, existing: shelf),
                                    icon: const Icon(
                                      Icons.edit_outlined,
                                      size: 18,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            for (final drawer in state.nodes.where(
                              (n) => n.parentId == shelf.id,
                            ))
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: _drawer(context, drawer, state, arabic),
                              ),
                          ],
                        ],
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _drawer(
    BuildContext context,
    StorageNode node,
    ShelvesState state,
    bool arabic,
  ) {
    final s = AppLocalizations.of(context)!;
    final items = context.read<ShelvesCubit>().contents(node);
    final selected = state.selectedId == node.id;
    return KeyedSubtree(
      key: _anchors.putIfAbsent(node.id, GlobalKey.new),
      child: GreenCareMotionSurface(
        key: ValueKey('storage-${node.id}'),
        selected: selected,
        onTap: () => context.read<ShelvesCubit>().select(node.id),
        semanticLabel: '${node.label(arabic)} ${node.code}',
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.inventory_2_outlined, size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          node.label(arabic),
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        Text(node.code, textDirection: TextDirection.ltr),
                      ],
                    ),
                  ),
                  Icon(
                    selected
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '${items.length} ${s.products}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              if (node.classification.isNotEmpty) Text(node.classification),
              GreenCareExpansion(
                duration: GreenCareMotion.duration(
                  context,
                  GreenCareMotion.expand,
                ),
                curve: GreenCareMotion.curve,
                child: !selected
                    ? const SizedBox.shrink()
                    : Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Divider(),
                            if (items.isEmpty) Text(s.emptyStorageDrawer),
                            for (final item in items)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 4,
                                ),
                                child: AnimatedContainer(
                                  duration: GreenCareMotion.duration(context),
                                  curve: GreenCareMotion.curve,
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color:
                                        item.productId ==
                                            state.highlightedProductId
                                        ? Theme.of(context).colorScheme.surface
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    '${arabic ? item.nameArabic ?? item.nameEnglish : item.nameEnglish} · ${item.availableQuantity}',
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _selection(
    BuildContext context,
    StorageNode node,
    ShelvesState state,
    bool arabic,
  ) {
    final s = AppLocalizations.of(context)!;
    final cubit = context.read<ShelvesCubit>();
    final contents = cubit.contents(node);
    return PharmaGlassCard(
      key: _details,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              runSpacing: 8,
              children: [
                Text(
                  node.label(arabic),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                TextButton.icon(
                  onPressed: () => _edit(context, existing: node),
                  icon: const Icon(Icons.edit_outlined),
                  label: Text(s.editStorageUnit),
                ),
              ],
            ),
            Text(
              cubit.path(node).map((n) => n.code).join(' / '),
              textDirection: TextDirection.ltr,
            ),
            const SizedBox(height: 12),
            if (state.error) Text(s.storageSaveFailed),
            if (contents.isEmpty) Text(s.emptyStorageDrawer),
            for (final item in contents)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: GreenCareMotionSurface(
                  selected: item.productId == state.highlightedProductId,
                  onTap: () => cubit.select(node.id, productId: item.productId),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          arabic
                              ? item.nameArabic ?? item.nameEnglish
                              : item.nameEnglish,
                        ),
                        Text(
                          '${s.availableQuantity}: ${item.availableQuantity} · ${item.lotNumber ?? ''}',
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _edit(BuildContext context, {StorageNode? existing}) async {
    final cubit = context.read<ShelvesCubit>();
    final node = await showGreenCareDialog<StorageNode>(
      context: context,
      builder: (_) => _StorageDialog(
        nodes: cubit.state.nodes,
        locationId: cubit.state.locationId!,
        existing: existing,
      ),
    );
    if (node != null && context.mounted) {
      final saved = await cubit.save(node);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              saved
                  ? AppLocalizations.of(context)!.storageSaved
                  : AppLocalizations.of(context)!.storageSaveFailed,
            ),
          ),
        );
      }
    }
  }
}

IconData _icon(StorageKind kind) => switch (kind) {
  StorageKind.cabinet => Icons.door_sliding_outlined,
  StorageKind.shelf => Icons.shelves,
  StorageKind.drawer => Icons.inventory_2_outlined,
};

class _StorageDialog extends StatefulWidget {
  const _StorageDialog({
    required this.nodes,
    required this.locationId,
    this.existing,
  });
  final List<StorageNode> nodes;
  final String locationId;
  final StorageNode? existing;
  @override
  State<_StorageDialog> createState() => _StorageDialogState();
}

class _StorageDialogState extends State<_StorageDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.existing?.name ?? '');
  late final _arabic = TextEditingController(
    text: widget.existing?.arabicName ?? '',
  );
  late final _code = TextEditingController(text: widget.existing?.code ?? '');
  late final _classification = TextEditingController(
    text: widget.existing?.classification ?? '',
  );
  late StorageKind _kind = widget.existing?.kind ?? StorageKind.cabinet;
  String? _parent;
  @override
  void dispose() {
    _name.dispose();
    _arabic.dispose();
    _code.dispose();
    _classification.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    final editing = widget.existing != null;
    final parents = widget.nodes
        .where(
          (n) =>
              n.locationId == widget.locationId &&
              ((_kind == StorageKind.shelf && n.kind == StorageKind.cabinet) ||
                  (_kind == StorageKind.drawer && n.kind == StorageKind.shelf)),
        )
        .toList();
    return AlertDialog(
      title: Text(editing ? s.editStorageUnit : s.addStorageUnit),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!editing)
                  DropdownButtonFormField<StorageKind>(
                    initialValue: _kind,
                    items: [
                      for (final kind in StorageKind.values)
                        DropdownMenuItem(
                          value: kind,
                          child: Text(switch (kind) {
                            StorageKind.cabinet => s.storageCabinet,
                            StorageKind.shelf => s.storageShelf,
                            StorageKind.drawer => s.storageDrawer,
                          }),
                        ),
                    ],
                    onChanged: (value) => setState(() {
                      _kind = value!;
                      _parent = null;
                    }),
                  ),
                if (!editing && _kind != StorageKind.cabinet)
                  DropdownButtonFormField<String>(
                    key: ValueKey(_kind),
                    initialValue: _parent,
                    decoration: InputDecoration(labelText: s.parentStorageUnit),
                    items: [
                      for (final parent in parents)
                        DropdownMenuItem(
                          value: parent.id,
                          child: Text('${parent.name} · ${parent.code}'),
                        ),
                    ],
                    onChanged: (value) => setState(() => _parent = value),
                    validator: (value) =>
                        value == null ? s.requiredField : null,
                  ),
                const SizedBox(height: 12),
                PharmaGlassInput(
                  controller: _name,
                  decoration: InputDecoration(labelText: s.storageNameEnglish),
                  validator: (value) =>
                      (value ?? '').trim().isEmpty ? s.requiredField : null,
                ),
                const SizedBox(height: 12),
                PharmaGlassInput(
                  controller: _arabic,
                  decoration: InputDecoration(labelText: s.storageNameArabic),
                ),
                const SizedBox(height: 12),
                PharmaGlassInput(
                  controller: _code,
                  readOnly: editing,
                  decoration: InputDecoration(labelText: s.storageCode),
                  validator: (value) => (value ?? '').trim().isEmpty
                      ? s.requiredField
                      : widget.nodes.any(
                          (n) =>
                              n.id != widget.existing?.id &&
                              n.locationId == widget.locationId &&
                              n.code.toLowerCase() ==
                                  value!.trim().toLowerCase(),
                        )
                      ? s.duplicateStorageCode
                      : null,
                ),
                const SizedBox(height: 12),
                PharmaGlassInput(
                  controller: _classification,
                  decoration: InputDecoration(
                    labelText: s.storageClassification,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(s.cancel),
        ),
        PharmaGlassButton(
          onPressed: () {
            if (_form.currentState!.validate()) {
              Navigator.pop(
                context,
                StorageNode(
                  id:
                      widget.existing?.id ??
                      'preview-storage-${DateTime.now().microsecondsSinceEpoch}',
                  locationId: widget.locationId,
                  parentId: widget.existing?.parentId ?? _parent,
                  kind: _kind,
                  name: _name.text.trim(),
                  arabicName: _arabic.text.trim().isEmpty
                      ? null
                      : _arabic.text.trim(),
                  code: _code.text.trim(),
                  classification: _classification.text.trim(),
                ),
              );
            }
          },
          child: Text(s.savePriceChange),
        ),
      ],
    );
  }
}
