import 'package:flutter/material.dart';

import '../../../app/management_navigation.dart';
import '../../../app/preview_controls.dart';
import '../../../l10n/app_localizations.dart';
import '../../dev_sessions/domain/dev_session.dart';
import '../../inventory/data/inventory_repository.dart';
import '../../inventory/domain/inventory.dart';

/// يعرض أقسام الإدارة التجريبية دون منح صلاحيات أو تنفيذ معاملات.
class DemoWorkspacePage extends StatefulWidget {
  const DemoWorkspacePage({
    required this.section,
    required this.session,
    required this.inventory,
    super.key,
  });

  final ManagementSection section;
  final DevSession session;
  final InventoryRepository inventory;

  @override
  State<DemoWorkspacePage> createState() => _DemoWorkspacePageState();
}

class _DemoWorkspacePageState extends State<DemoWorkspacePage> {
  late Future<List<InventoryItem>> _items;
  String _query = '';
  String _location = 'all';
  String _alert = 'all';

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _items = widget.inventory.listItems(
      widget.session.pharmacyId,
      widget.session.accessToken,
      offset: 0,
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    final wide = MediaQuery.sizeOf(context).width >= 850;
    final title = switch (widget.section) {
      ManagementSection.shelves => s.smartShelves,
      ManagementSection.alerts => s.stockAlerts,
      ManagementSection.reports => s.reportsTitle,
      ManagementSection.staff => s.staffTitle,
      ManagementSection.settings => s.settingsTitle,
      _ => throw StateError('Unsupported preview section'),
    };
    final description = switch (widget.section) {
      ManagementSection.shelves => s.shelvesDescription,
      ManagementSection.alerts => s.alertsDescription,
      ManagementSection.reports => s.reportsDescription,
      ManagementSection.staff => s.staffDescription,
      ManagementSection.settings => s.settingsDescription,
      _ => throw StateError('Unsupported preview section'),
    };
    return Scaffold(
      bottomNavigationBar: wide
          ? null
          : ManagementNavigation(
              session: widget.session,
              section: widget.section,
              desktop: false,
            ),
      body: SafeArea(
        child: Row(
          children: [
            if (wide)
              ManagementNavigation(
                session: widget.session,
                section: widget.section,
                desktop: true,
              ),
            Expanded(
              child: Column(
                children: [
                  ManagementTopBar(title: title),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.all(20),
                      children: [
                        Text(
                          title,
                          style: Theme.of(context).textTheme.headlineMedium
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 4),
                        Text(description),
                        const SizedBox(height: 20),
                        if (widget.section == ManagementSection.shelves ||
                            widget.section == ManagementSection.alerts)
                          ..._inventoryContent(context)
                        else if (widget.section == ManagementSection.reports)
                          _cards(context, [
                            _panel(
                              context,
                              s.dashboardSalesOverview,
                              s.reportUnavailable,
                              Icons.bar_chart,
                            ),
                            _panel(
                              context,
                              s.dashboardInventoryUnits,
                              s.demoLimit,
                              Icons.inventory_2_outlined,
                            ),
                          ])
                        else if (widget.section == ManagementSection.staff)
                          _cards(context, [
                            _panel(
                              context,
                              s.teamMembers,
                              s.teamUnavailable,
                              Icons.people_outline,
                            ),
                            _panel(
                              context,
                              s.teamActivity,
                              s.dashboardUnavailable,
                              Icons.history,
                            ),
                          ])
                        else
                          _cards(context, [
                            _panel(
                              context,
                              s.pharmacyDetails,
                              s.settingsUnavailable,
                              Icons.store_outlined,
                            ),
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(20),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      s.preferences,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w800,
                                          ),
                                    ),
                                    ListTile(
                                      leading: const Icon(Icons.language),
                                      title: Text(s.switchLanguage),
                                      onTap: () =>
                                          PreviewControls.maybeOf(context)
                                              ?.onToggleLanguage(
                                                Localizations.localeOf(context),
                                              ),
                                    ),
                                    ListTile(
                                      leading: const Icon(
                                        Icons.dark_mode_outlined,
                                      ),
                                      title: Text(s.switchTheme),
                                      onTap: PreviewControls.maybeOf(context)
                                          ?.onToggleTheme,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ]),
                      ],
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

  List<Widget> _inventoryContent(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    final shelves = widget.section == ManagementSection.shelves;
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    return [
      Text(s.demoLimit),
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final option in [
            (value: 'all', label: s.allLocations),
            (value: 'store', label: s.pharmacyLocations),
            (value: 'warehouse', label: s.warehouseLocations),
          ])
            ChoiceChip(
              label: Text(option.label),
              selected: _location == option.value,
              onSelected: (_) => setState(() => _location = option.value),
            ),
        ],
      ),
      const SizedBox(height: 12),
      TextField(
        decoration: InputDecoration(
          labelText: s.searchPositions,
          prefixIcon: const Icon(Icons.search),
        ),
        onChanged: (value) =>
            setState(() => _query = value.trim().toLowerCase()),
      ),
      if (!shelves) ...[
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: _alert,
          decoration: InputDecoration(labelText: s.alertType),
          items: [
            DropdownMenuItem(value: 'all', child: Text(s.allAlerts)),
            DropdownMenuItem(value: 'low', child: Text(s.dashboardLowStock)),
            DropdownMenuItem(value: 'out', child: Text(s.dashboardOutOfStock)),
            DropdownMenuItem(value: 'expiry', child: Text(s.nearExpiry)),
          ],
          onChanged: (value) {
            if (value != null) setState(() => _alert = value);
          },
        ),
      ],
      const SizedBox(height: 16),
      FutureBuilder<List<InventoryItem>>(
        future: _items,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Column(
              children: [
                Text(s.inventoryLoadFailed),
                TextButton(
                  onPressed: () => setState(_load),
                  child: Text(s.retry),
                ),
              ],
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final now = DateTime.now();
          bool nearExpiry(InventoryItem item) {
            final expiry = item.expiresOn == null
                ? null
                : DateTime.tryParse(item.expiresOn!);
            return expiry != null &&
                !expiry.isBefore(DateTime(now.year, now.month, now.day)) &&
                expiry.isBefore(DateTime(now.year, now.month, now.day + 31));
          }

          final items = snapshot.data!.where((item) {
            final search =
                item.nameEnglish.toLowerCase().contains(_query) ||
                (item.nameArabic?.contains(_query) ?? false) ||
                (item.lotNumber?.toLowerCase().contains(_query) ?? false) ||
                (item.storagePositionCode?.toLowerCase().contains(_query) ??
                    false);
            final matchesLocation =
                _location == 'all' || item.locationType == _location;
            if (shelves) {
              return search &&
                  matchesLocation &&
                  item.storagePositionCode != null;
            }
            final out = item.availableQuantity <= 0;
            final low = !out && item.availableQuantity <= item.minimumStock;
            final expiry = nearExpiry(item);
            final matchesAlert = switch (_alert) {
              'out' => out,
              'low' => low,
              'expiry' => expiry,
              _ => out || low || expiry,
            };
            return search && matchesLocation && matchesAlert;
          }).toList();
          if (items.isEmpty) {
            return _panel(
              context,
              shelves ? s.storagePositions : s.stockAlerts,
              shelves ? s.noPositions : s.noAlerts,
              shelves ? Icons.grid_view : Icons.notifications_none,
            );
          }
          return Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final item in items)
                SizedBox(
                  width: 280,
                  child: Card(
                    margin: EdgeInsets.zero,
                    child: ListTile(
                      leading: CircleAvatar(
                        child: Icon(
                          shelves ? Icons.grid_view : Icons.warning_amber,
                        ),
                      ),
                      title: Text(
                        shelves
                            ? item.storagePositionCode!
                            : (arabic
                                  ? item.nameArabic ?? item.nameEnglish
                                  : item.nameEnglish),
                      ),
                      subtitle: Text(
                        '${item.locationName}\n${s.availableQuantity}: ${item.availableQuantity}',
                      ),
                      isThreeLine: true,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    ];
  }

  Widget _cards(BuildContext context, List<Widget> children) => LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.maxWidth >= 700
          ? (constraints.maxWidth - 16) / 2
          : constraints.maxWidth;
      return Wrap(
        spacing: 16,
        runSpacing: 16,
        children: [
          for (final child in children) SizedBox(width: width, child: child),
        ],
      );
    },
  );

  Widget _panel(
    BuildContext context,
    String title,
    String message,
    IconData icon,
  ) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 24),
          Center(
            child: Icon(
              icon,
              size: 36,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          const SizedBox(height: 12),
          Center(child: Text(message, textAlign: TextAlign.center)),
          const SizedBox(height: 16),
        ],
      ),
    ),
  );
}
