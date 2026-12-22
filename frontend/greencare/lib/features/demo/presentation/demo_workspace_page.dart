import 'package:greencare/app/pharma_icon.dart';

import '../../../app/pharma_design.dart';

import 'package:flutter/material.dart';

import '../../../app/greencare_motion.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/management_navigation.dart';
import '../../../app/preview_controls.dart';
import '../../../l10n/app_localizations.dart';
import '../../dev_sessions/domain/dev_session.dart';
import '../../inventory/data/inventory_repository.dart';
import '../../inventory/domain/inventory.dart';
import 'demo_workspace_state.dart';

/// يعرض أقسام الإدارة التجريبية دون منح صلاحيات أو تنفيذ معاملات.
class DemoWorkspacePage extends StatefulWidget {
  const DemoWorkspacePage({
    required this.section,
    required this.session,
    required this.inventory,
    required this.workspace,
    super.key,
  });

  final ManagementSection section;
  final DevSession session;
  final InventoryRepository inventory;
  final DemoWorkspaceCubit workspace;

  @override
  State<DemoWorkspacePage> createState() => _DemoWorkspacePageState();
}

class _DemoWorkspacePageState extends State<DemoWorkspacePage> {
  late Future<List<InventoryItem>> _items;
  String _query = '';
  String _location = 'all';
  String _alert = 'all';
  late final TextEditingController _name;
  late final TextEditingController _radius;
  String _period = 'week';
  final _settingsForm = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.workspace.state.pharmacyName);
    _radius = TextEditingController(text: widget.workspace.state.radius);
    _load();
  }

  @override
  void dispose() {
    _name.dispose();
    _radius.dispose();
    super.dispose();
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
                            _reportChart(context),
                            _summary(context),
                          ])
                        else if (widget.section == ManagementSection.staff)
                          _cards(context, [
                            _team(context),
                            _panel(
                              context,
                              s.teamActivity,
                              s.demoActivityEmpty,
                              Icons.history,
                            ),
                          ])
                        else
                          _cards(context, [
                            _settings(context),
                            _preferences(context),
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
          prefixIcon: const PharmaIcon(Icons.search),
        ),
        onChanged: (value) =>
            setState(() => _query = value.trim().toLowerCase()),
      ),
      if (!shelves) ...[
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          icon: const PharmaIcon(Icons.keyboard_arrow_down),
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
            return const PharmaSkeletonPage();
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
                  child: PharmaGlassCard(
                    margin: EdgeInsets.zero,
                    child: ListTile(
                      leading: CircleAvatar(
                        child: PharmaIcon(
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

  Widget _reportChart(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    final values = _period == 'week'
        ? [28.0, 52.0, 38.0, 76.0, 55.0, 92.0, 68.0]
        : [40.0, 30.0, 60.0, 48.0, 68.0, 58.0, 85.0];
    return PharmaGlassCard(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              s.dashboardSalesOverview,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            Text(s.demoReportNotice),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              icon: const PharmaIcon(Icons.keyboard_arrow_down),
              initialValue: _period,
              decoration: InputDecoration(labelText: s.demoPeriod),
              items: [
                DropdownMenuItem(value: 'week', child: Text(s.demoWeek)),
                DropdownMenuItem(value: 'month', child: Text(s.demoMonth)),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _period = value);
              },
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 110,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final value in values)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: Container(
                          height: value,
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.primary
                                .withValues(alpha: .45),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(s.demoExampleOnly),
          ],
        ),
      ),
    );
  }

  Widget _summary(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    return PharmaGlassCard(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              s.demoSummary,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            for (final title in [
              s.dashboardSales,
              s.dashboardTransactions,
              s.dashboardInventoryUnits,
              s.stockAlerts,
            ])
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(title),
                trailing: Text(s.dashboardUnavailable),
              ),
            Text(s.reportUnavailable),
          ],
        ),
      ),
    );
  }

  Widget _team(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    return PharmaGlassCard(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: BlocBuilder<DemoWorkspaceCubit, DemoWorkspaceState>(
          bloc: widget.workspace,
          builder: (context, state) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                s.teamMembers,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              Text(s.demoStaffNotice),
              for (final name in [
                s.demoStaffOwner,
                s.demoStaffPharmacist,
                ...state.members,
              ])
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const CircleAvatar(
                    child: PharmaIcon(Icons.person_outline),
                  ),
                  title: Text(name),
                  subtitle: Text(s.demoExampleOnly),
                ),
              OutlinedButton.icon(
                onPressed: () async {
                  var name = '';
                  final form = GlobalKey<FormState>();
                  final added = await showGreenCareDialog<String>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: Text(s.demoStaffAdd),
                      content: Form(
                        key: form,
                        child: PharmaGlassInput(
                          decoration: InputDecoration(
                            labelText: s.demoStaffName,
                          ),
                          onChanged: (value) => name = value,
                          validator: (value) =>
                              value == null || value.trim().isEmpty
                              ? s.requiredField
                              : null,
                        ),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: Text(s.cancel),
                        ),
                        PharmaGlassButton(
                          onPressed: () {
                            if (form.currentState!.validate()) {
                              Navigator.pop(context, name.trim());
                            }
                          },
                          child: Text(s.saveSettings),
                        ),
                      ],
                    ),
                  );
                  if (added != null && context.mounted) {
                    widget.workspace.addMember(added);
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text(s.demoStaffAdded)));
                  }
                },
                icon: const PharmaIcon(Icons.person_add_outlined),
                label: Text(s.demoStaffAdd),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _settings(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    return PharmaGlassCard(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _settingsForm,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                s.pharmacyDetails,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              Text(s.demoSettingsNotice),
              PharmaGlassInput(
                controller: _name,
                decoration: InputDecoration(labelText: s.demoPharmacyName),
                validator: (value) => value == null || value.trim().isEmpty
                    ? s.requiredField
                    : null,
              ),
              PharmaGlassInput(
                controller: _radius,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: s.demoRadius),
                validator: (value) {
                  final n = int.tryParse(value ?? '');
                  return n == null || n <= 0 ? s.invalidQuantity : null;
                },
              ),
              const SizedBox(height: 12),
              PharmaGlassButton(
                onPressed: () {
                  if (!_settingsForm.currentState!.validate()) return;
                  widget.workspace.saveSettings(
                    _name.text.trim(),
                    _radius.text,
                  );
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text(s.demoSettingsSaved)));
                },
                child: Text(s.saveSettings),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _preferences(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    return PharmaGlassCard(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: BlocBuilder<DemoWorkspaceCubit, DemoWorkspaceState>(
          bloc: widget.workspace,
          builder: (context, state) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.preferences,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              Text(s.demoSettingsNotice),
              ListTile(
                leading: const PharmaIcon(Icons.language),
                title: Text(s.switchLanguage),
                onTap: () =>
                    PreviewControls.maybeOf(context)
                        ?.onToggleLanguage(Localizations.localeOf(context)),
              ),
              ListTile(
                leading: const PharmaIcon(Icons.dark_mode_outlined),
                title: Text(s.switchTheme),
                onTap: PreviewControls.maybeOf(context)?.onToggleTheme,
              ),
              CheckboxListTile(
                value: state.notifications,
                onChanged: (value) =>
                    widget.workspace.setNotifications(value ?? false),
                title: Text(s.demoNotifications),
              ),
              OutlinedButton(
                onPressed: () => showGreenCareDialog<void>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: Text(s.demoPaymentPreview),
                    content: Text(s.demoCheckoutNotice),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text(s.close),
                      ),
                    ],
                  ),
                ),
                child: Text(s.demoPaymentPreview),
              ),
            ],
          ),
        ),
      ),
    );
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
  ) => PharmaGlassCard(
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
            child: PharmaIcon(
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
