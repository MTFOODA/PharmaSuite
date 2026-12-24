import 'package:greencare/app/pharma_icon.dart';

import '../../../app/pharma_design.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/management_navigation.dart';
import '../../dev_sessions/domain/dev_session.dart';
import '../../../l10n/app_localizations.dart';
import '../data/inventory_repository.dart';
import '../domain/inventory.dart';
import 'inventory_cubit.dart';
import 'stock_transfer_dialog.dart';
import '../../../app/greencare_motion.dart';

/// يعرض أرصدة الدفعات الفعلية مع الفصل بين الكمية الموجودة والمتاحة للبيع.
class InventoryPage extends StatelessWidget {
  const InventoryPage({
    required this.session,
    required this.repository,
    super.key,
  });

  final DevSession session;
  final InventoryRepository repository;

  @override
  Widget build(BuildContext context) {
    final canRead = {
      'owner',
      'pharmacist',
      'warehouse_employee',
    }.contains(session.role);
    if (!canRead) {
      return Scaffold(
        body: Center(
          child: Text(AppLocalizations.of(context)!.permissionDenied),
        ),
      );
    }
    return BlocProvider(
      create: (_) =>
          InventoryCubit(repository, session)
            ..load(search: '', locationId: null),
      child: _InventoryView(
        session: session,
        transfers: repository is StockTransferRepository
            ? repository as StockTransferRepository
            : null,
      ),
    );
  }
}

class _InventoryView extends StatefulWidget {
  const _InventoryView({required this.session, this.transfers});
  final StockTransferRepository? transfers;

  final DevSession session;

  @override
  State<_InventoryView> createState() => _InventoryViewState();
}

class _InventoryViewState extends State<_InventoryView> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;
  String _query = '';
  String _locationType = 'all';

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final isWide = MediaQuery.sizeOf(context).width >= 850;
    final canManageCatalog =
        widget.session.role == 'owner' || widget.session.role == 'pharmacist';
    return Scaffold(
      bottomNavigationBar: isWide
          ? null
          : ManagementNavigation(
              session: widget.session,
              section: ManagementSection.inventory,
              desktop: false,
            ),
      body: SafeArea(
        child: Row(
          children: [
            if (isWide)
              ManagementNavigation(
                session: widget.session,
                section: ManagementSection.inventory,
                desktop: true,
              ),
            Expanded(
              child: Column(
                children: [
                  ManagementTopBar(title: strings.inventoryTitle),
                  Expanded(
                    child: BlocConsumer<InventoryCubit, InventoryState>(
                      listener: (context, state) {
                        if (state.error != null && !state.isLoading) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(strings.inventoryLoadFailed),
                            ),
                          );
                        }
                      },
                      builder: (context, state) {
                        final locations = state.locations
                            .where(
                              (location) =>
                                  _locationType == 'all' ||
                                  location.locationType == _locationType,
                            )
                            .toList(growable: false);
                        // نوع الموقع وحده لا يقيّد استعلام المخزون؛ يلزم موقع محدد.
                        final selectedLocationId =
                            locations.any(
                              (location) => location.id == state.locationId,
                            )
                            ? state.locationId
                            : null;
                        final needsLocation =
                            _locationType != 'all' &&
                            selectedLocationId == null;
                        return RefreshIndicator(
                          onRefresh: () => needsLocation
                              ? Future<void>.value()
                              : context.read<InventoryCubit>().load(
                                  search: state.search,
                                  locationId: state.locationId,
                                ),
                          child: ListView(
                            padding: const EdgeInsets.all(24),
                            children: [
                              _InventoryBanner(
                                title: strings.inventoryTitle,
                                subtitle: strings.inventoryDescription,
                                action: canManageCatalog
                                    ? PharmaGlassButton.icon(
                                        onPressed: () => context.go(
                                          '/catalog',
                                          extra: widget.session,
                                        ),
                                        icon: const PharmaIcon(Icons.add),
                                        label: Text(
                                          strings.inventoryAddProduct,
                                        ),
                                      )
                                    : null,
                              ),
                              const SizedBox(height: 20),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  ChoiceChip(
                                    label: Text(strings.allLocations),
                                    selected: _locationType == 'all',
                                    onSelected: (_) =>
                                        _setLocationType(context, 'all'),
                                  ),
                                  ChoiceChip(
                                    label: Text(strings.pharmacyLocations),
                                    selected: _locationType == 'store',
                                    onSelected: (_) =>
                                        _setLocationType(context, 'store'),
                                  ),
                                  ChoiceChip(
                                    label: Text(strings.warehouseLocations),
                                    selected: _locationType == 'warehouse',
                                    onSelected: (_) =>
                                        _setLocationType(context, 'warehouse'),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              DropdownButtonFormField<String>(
                                icon: const PharmaIcon(
                                  Icons.keyboard_arrow_down,
                                ),
                                key: ValueKey(
                                  '$_locationType:${selectedLocationId ?? ''}',
                                ),
                                initialValue: selectedLocationId ?? '',
                                decoration: InputDecoration(
                                  labelText: strings.stockLocation,
                                  border: const OutlineInputBorder(),
                                ),
                                items: [
                                  DropdownMenuItem(
                                    value: '',
                                    child: Text(
                                      _locationType == 'all'
                                          ? strings.allLocations
                                          : strings.selectStockLocation,
                                    ),
                                  ),
                                  ...locations.map(
                                    (location) => DropdownMenuItem(
                                      value: location.id,
                                      child: Text(location.name),
                                    ),
                                  ),
                                ],
                                onChanged: (id) =>
                                    context.read<InventoryCubit>().load(
                                      search: _query,
                                      locationId: id == '' ? null : id,
                                    ),
                              ),
                              const SizedBox(height: 12),
                              TextField(
                                controller: _searchController,
                                onChanged: (value) {
                                  setState(() => _query = value);
                                  _searchDebounce?.cancel();
                                  _searchDebounce = Timer(
                                    const Duration(milliseconds: 300),
                                    () {
                                      if (mounted) {
                                        _submitSearch();
                                      }
                                    },
                                  );
                                },
                                onSubmitted: (_) => _submitSearch(),
                                textInputAction: TextInputAction.search,
                                decoration: InputDecoration(
                                  prefixIcon: const PharmaIcon(Icons.search),
                                  hintText: strings.searchInventory,
                                  suffixIcon: _query.isEmpty
                                      ? null
                                      : IconButton(
                                          tooltip: strings.clearSearch,
                                          icon: const PharmaIcon(Icons.clear),
                                          onPressed: () {
                                            _searchController.clear();
                                            setState(() => _query = '');
                                            _submitSearch();
                                          },
                                        ),
                                  border: const OutlineInputBorder(),
                                ),
                              ),
                              const SizedBox(height: 20),
                              if (needsLocation &&
                                  (state.locations.isNotEmpty ||
                                      (!state.isLoading &&
                                          state.error == null)))
                                _InventoryEmptyState(
                                  icon: Icons.location_on_outlined,
                                  message: strings.selectStockLocation,
                                )
                              else if (state.isLoading && state.items.isEmpty)
                                const Padding(
                                  padding: EdgeInsets.all(28),
                                  child: Center(
                                    child: CircularProgressIndicator(),
                                  ),
                                )
                              else if (state.error != null &&
                                  state.items.isEmpty)
                                _InventoryEmptyState(
                                  icon: Icons.cloud_off_outlined,
                                  message: strings.inventoryLoadFailed,
                                  action: TextButton(
                                    onPressed: () =>
                                        context.read<InventoryCubit>().load(
                                          search: _query,
                                          locationId: state.locationId,
                                        ),
                                    child: Text(strings.retry),
                                  ),
                                )
                              else if (state.items.isEmpty)
                                _InventoryEmptyState(
                                  icon: Icons.inventory_2_outlined,
                                  message: strings.noInventoryItems,
                                )
                              else ...[
                                for (final item in state.items)
                                  _InventoryCard(
                                    item: item,
                                    strings: strings,
                                    onTransfer:
                                        widget.transfers == null ||
                                            item.balanceId == null ||
                                            item.availableQuantity <= 0
                                        ? null
                                        : () async {
                                            final moved =
                                                await showGreenCareDialog<bool>(
                                                  context: context,
                                                  barrierDismissible: false,
                                                  builder: (_) =>
                                                      StockTransferDialog(
                                                        repository:
                                                            widget.transfers!,
                                                        pharmacyId: widget
                                                            .session
                                                            .pharmacyId,
                                                        item: item,
                                                      ),
                                                );
                                            if (moved == true &&
                                                context.mounted) {
                                              await context
                                                  .read<InventoryCubit>()
                                                  .load(
                                                    search: state.search,
                                                    locationId:
                                                        state.locationId,
                                                  );
                                            }
                                          },
                                  ),
                                if (state.hasMore)
                                  Center(
                                    child: TextButton.icon(
                                      onPressed: state.isLoadingMore
                                          ? null
                                          : context
                                                .read<InventoryCubit>()
                                                .loadMore,
                                      icon: state.isLoadingMore
                                          ? const SizedBox.square(
                                              dimension: 18,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                              ),
                                            )
                                          : const PharmaIcon(Icons.expand_more),
                                      label: Text(strings.loadMore),
                                    ),
                                  ),
                              ],
                            ],
                          ),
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

  /// يقبل إرسال ماسح لوحة المفاتيح فوراً ويلغي مؤقت الكتابة المعلق.
  void _submitSearch() {
    _searchDebounce?.cancel();
    final cubit = context.read<InventoryCubit>();
    if (_locationType != 'all' &&
        !cubit.state.locations.any(
          (location) =>
              location.id == cubit.state.locationId &&
              location.locationType == _locationType,
        )) {
      return;
    }
    cubit.load(search: _query, locationId: cubit.state.locationId);
  }

  void _setLocationType(BuildContext context, String type) {
    setState(() => _locationType = type);
    context.read<InventoryCubit>().load(search: _query, locationId: null);
  }
}

class _InventoryBanner extends StatelessWidget {
  const _InventoryBanner({
    required this.title,
    required this.subtitle,
    this.action,
  });

  final String title;
  final String subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return PharmaGlassCard(
      color: colors.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final heading = Row(
              children: [
                PharmaIcon(
                  Icons.inventory_2_outlined,
                  size: 36,
                  color: colors.primary,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 4),
                      Text(subtitle),
                    ],
                  ),
                ),
              ],
            );
            if (action == null) {
              return heading;
            }
            if (constraints.maxWidth < 520) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  heading,
                  const SizedBox(height: 12),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: action,
                  ),
                ],
              );
            }
            return Row(
              children: [
                Expanded(child: heading),
                action!,
              ],
            );
          },
        ),
      ),
    );
  }
}

class _InventoryCard extends StatelessWidget {
  const _InventoryCard({
    required this.item,
    required this.strings,
    this.onTransfer,
  });
  final VoidCallback? onTransfer;

  final InventoryItem item;
  final AppLocalizations strings;

  @override
  Widget build(BuildContext context) {
    final useArabic = Localizations.localeOf(context).languageCode == 'ar';
    final colors = Theme.of(context).colorScheme;
    final name = useArabic && item.nameArabic?.isNotEmpty == true
        ? item.nameArabic!
        : item.nameEnglish;
    final category = useArabic && item.categoryNameArabic?.isNotEmpty == true
        ? item.categoryNameArabic
        : item.categoryNameEnglish;
    return PharmaGlassCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  backgroundColor: colors.primaryContainer,
                  child: PharmaIcon(
                    Icons.medication_outlined,
                    color: colors.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      if (category != null) Text(category),
                      if (item.sku != null) Text(item.sku!),
                      if (item.demoScenario != null)
                        Text(
                          useArabic
                              ? 'DEMO · مخزون وأسعار ودفعات تدريبية'
                              : 'DEMO · Synthetic stock, prices and batches',
                          style: Theme.of(context).textTheme.labelMedium,
                        ),
                      Text(
                        '${item.locationName}'
                        '${item.storagePositionCode == null ? '' : ' · ${item.storagePositionCode}'}',
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                if (item.lotNumber != null)
                  Chip(
                    avatar: const PharmaIcon(Icons.qr_code_2, size: 18),
                    label: Text('${strings.batchNumber}: ${item.lotNumber}'),
                  ),
                Chip(
                  avatar: const PharmaIcon(Icons.inventory_outlined, size: 18),
                  label: Text(
                    '${strings.quantityOnHand}: ${item.quantityOnHand}',
                  ),
                ),
                Chip(
                  avatar: const PharmaIcon(Icons.lock_outline, size: 18),
                  label: Text(
                    '${strings.quantityReserved}: ${item.quantityReserved}',
                  ),
                ),
                Chip(
                  avatar: const PharmaIcon(
                    Icons.check_circle_outline,
                    size: 18,
                  ),
                  label: Text(
                    '${strings.availableQuantity}: ${item.availableQuantity}',
                  ),
                ),
                Chip(
                  avatar: const PharmaIcon(
                    Icons.notifications_active_outlined,
                    size: 18,
                  ),
                  label: Text('${strings.minimumStock}: ${item.minimumStock}'),
                ),
              ],
            ),
            Wrap(
              spacing: 16,
              runSpacing: 4,
              children: [
                if (item.expiresOn != null)
                  Text('${strings.expiryDate}: ${item.expiresOn}'),
                Text('${strings.sellingPrice}: ${item.sellingPrice}'),
                if (item.unitCost != null)
                  Text('${strings.purchaseCost}: ${item.unitCost}'),
                if (onTransfer != null)
                  TextButton.icon(
                    onPressed: onTransfer,
                    icon: const PharmaIcon(Icons.swap_horiz),
                    label: Text(useArabic ? 'نقل المخزون' : 'Transfer stock'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _InventoryEmptyState extends StatelessWidget {
  const _InventoryEmptyState({
    required this.icon,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => PharmaGlassCard(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          PharmaIcon(icon, size: 32),
          const SizedBox(height: 10),
          Text(message, textAlign: TextAlign.center),
          ?action,
        ],
      ),
    ),
  );
}
