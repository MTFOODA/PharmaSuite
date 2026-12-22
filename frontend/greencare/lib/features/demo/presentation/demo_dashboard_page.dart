import 'package:greencare/app/pharma_icon.dart';

import '../../../app/pharma_design.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/management_navigation.dart';
import '../../../l10n/app_localizations.dart';
import '../../dev_sessions/domain/dev_session.dart';
import '../../inventory/data/inventory_repository.dart';
import '../../inventory/domain/inventory.dart';

/// تعرض لوحة المعاينة بيانات المخزون الخيالية دون محاكاة مبيعات أو طلبات.
class DemoDashboardPage extends StatefulWidget {
  const DemoDashboardPage({
    required this.session,
    required this.inventoryRepository,
    this.operationsAvailable = false,
    super.key,
  });

  final DevSession session;
  final InventoryRepository inventoryRepository;
  final bool operationsAvailable;

  @override
  State<DemoDashboardPage> createState() => _DemoDashboardPageState();
}

class _DemoDashboardPageState extends State<DemoDashboardPage> {
  late Future<List<InventoryItem>> _inventory;

  @override
  void initState() {
    super.initState();
    _loadInventory();
  }

  void _loadInventory() {
    _inventory = widget.inventoryRepository.listItems(
      widget.session.pharmacyId,
      widget.session.accessToken,
      offset: 0,
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final wide = MediaQuery.sizeOf(context).width >= 850;
    return Scaffold(
      bottomNavigationBar: wide
          ? null
          : ManagementNavigation(
              session: widget.session,
              section: ManagementSection.dashboard,
              desktop: false,
            ),
      body: SafeArea(
        child: Row(
          children: [
            if (wide)
              ManagementNavigation(
                session: widget.session,
                section: ManagementSection.dashboard,
                desktop: true,
              ),
            Expanded(
              child: Column(
                children: [
                  ManagementTopBar(title: strings.dashboardTitle),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final columns = constraints.maxWidth >= 900
                            ? 4
                            : constraints.maxWidth >= 320
                            ? 2
                            : 1;
                        final panelWidth = constraints.maxWidth >= 800
                            ? (constraints.maxWidth - 68) / 2
                            : constraints.maxWidth - 40;
                        final cardWidth =
                            (constraints.maxWidth - 40 - (columns - 1) * 12) /
                            columns;
                        return ListView(
                          padding: const EdgeInsets.all(20),
                          children: [
                            Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              runSpacing: 12,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      strings.dashboardTitle,
                                      style: Theme.of(context)
                                          .textTheme
                                          .headlineMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w800,
                                          ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(strings.dashboardSubtitle),
                                  ],
                                ),
                                if (widget.operationsAvailable)
                                  PharmaGlassButton.icon(
                                    onPressed: () => context.go(
                                      '/pos',
                                      extra: widget.session,
                                    ),
                                    icon: const PharmaIcon(Icons.add),
                                    label: Text(strings.newSale),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            Container(
                              padding: const EdgeInsets.all(24),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    colors.primaryContainer,
                                    colors.primaryContainer.withValues(
                                      alpha: .55,
                                    ),
                                  ],
                                  begin: AlignmentDirectional.centerStart,
                                  end: AlignmentDirectional.centerEnd,
                                ),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: colors.outlineVariant,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: colors.surface.withValues(
                                              alpha: .6,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              20,
                                            ),
                                            border: Border.all(
                                              color: colors.outlineVariant,
                                            ),
                                          ),
                                          child: Text(
                                            strings.dashboardOverview,
                                            style: TextStyle(
                                              color: colors.primary,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: 1,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 16),
                                        Text(
                                          strings.dashboardWelcome,
                                          style: Theme.of(context)
                                              .textTheme
                                              .headlineSmall,
                                        ),
                                        const SizedBox(height: 8),
                                        Text(strings.dashboardWelcomeDetail),
                                      ],
                                    ),
                                  ),
                                  if (constraints.maxWidth >= 600) ...[
                                    const SizedBox(width: 24),
                                    PharmaIcon(
                                      Icons.medical_services_outlined,
                                      size: 96,
                                      color: colors.primary.withValues(
                                        alpha: .45,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                            FutureBuilder<List<InventoryItem>>(
                              future: _inventory,
                              builder: (context, snapshot) {
                                final inventoryValue = snapshot.hasError
                                    ? strings.dashboardInventoryError
                                    : !snapshot.hasData
                                    ? '…'
                                    : snapshot.data!
                                          .fold<int>(
                                            0,
                                            (total, item) =>
                                                total + item.quantityOnHand,
                                          )
                                          .toString();
                                return Wrap(
                                  spacing: 12,
                                  runSpacing: 12,
                                  children: [
                                    _MetricCard(
                                      entranceIndex: 0,
                                      width: cardWidth,
                                      icon: Icons.payments_outlined,
                                      title: strings.dashboardSales,
                                      value: '—',
                                      subtitle: strings.dashboardUnavailable,
                                    ),
                                    _MetricCard(
                                      entranceIndex: 1,
                                      width: cardWidth,
                                      icon: Icons.receipt_long_outlined,
                                      title: strings.dashboardTransactions,
                                      value: '—',
                                      subtitle: strings.dashboardUnavailable,
                                    ),
                                    _MetricCard(
                                      entranceIndex: 2,
                                      width: cardWidth,
                                      icon: Icons.inventory_2_outlined,
                                      title: strings.dashboardInventoryUnits,
                                      value: inventoryValue,
                                      subtitle: strings.dashboardDemoInventory,
                                    ),
                                    _MetricCard(
                                      entranceIndex: 3,
                                      width: cardWidth,
                                      icon: Icons.shopping_bag_outlined,
                                      title: strings.dashboardPendingOrders,
                                      value: '—',
                                      subtitle: strings.dashboardUnavailable,
                                    ),
                                  ],
                                );
                              },
                            ),
                            const SizedBox(height: 16),
                            Wrap(
                              spacing: 16,
                              runSpacing: 16,
                              children: [
                                _DashboardPanel(
                                  width: panelWidth,
                                  title: strings.dashboardSalesOverview,
                                  subtitle: strings.dashboardSalesDescription,
                                  message: strings.dashboardUnavailable,
                                  icon: Icons.bar_chart_rounded,
                                ),
                                _DashboardPanel(
                                  width: panelWidth,
                                  title: strings.dashboardAlerts,
                                  subtitle: strings.dashboardAlertsDescription,
                                  message: strings.dashboardUnavailable,
                                  icon: Icons.notifications_none,
                                  action: TextButton(
                                    onPressed: () => context.go(
                                      '/inventory',
                                      extra: widget.session,
                                    ),
                                    child: Text(strings.dashboardViewInventory),
                                  ),
                                ),
                                _DashboardPanel(
                                  width: panelWidth,
                                  title: strings.dashboardRecentOrders,
                                  message: strings.dashboardUnavailable,
                                  icon: Icons.shopping_bag_outlined,
                                  action: widget.operationsAvailable
                                      ? TextButton(
                                          onPressed: () => context.go(
                                            '/orders',
                                            extra: widget.session,
                                          ),
                                          child: Text(strings.ordersTitle),
                                        )
                                      : null,
                                ),
                                _DashboardPanel(
                                  width: panelWidth,
                                  title: strings.dashboardActivity,
                                  message: strings.dashboardUnavailable,
                                  icon: Icons.history,
                                ),
                              ],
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
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.width,
    required this.icon,
    required this.title,
    required this.value,
    required this.subtitle,
    this.entranceIndex = 0,
  });
  final double width;
  final IconData icon;
  final String title;
  final String value;
  final String subtitle;
  final int entranceIndex;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      width: width,
      child: PharmaGlassCard(
        entranceIndex: entranceIndex,
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: PharmaIcon(icon, size: 19, color: colors.primary),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      title,
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                value,
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashboardPanel extends StatelessWidget {
  const _DashboardPanel({
    required this.width,
    required this.title,
    required this.message,
    required this.icon,
    this.subtitle,
    this.action,
  });
  final double width;
  final String title;
  final String? subtitle;
  final String message;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    child: PharmaGlassCard(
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
            if (subtitle != null)
              Text(subtitle!, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 30),
            Center(
              child: PharmaIcon(
                icon,
                size: 32,
                color: Theme.of(context).colorScheme.outline,
              ),
            ),
            const SizedBox(height: 8),
            Center(child: Text(message, textAlign: TextAlign.center)),
            const SizedBox(height: 16),
            if (action != null)
              Align(alignment: AlignmentDirectional.centerEnd, child: action),
          ],
        ),
      ),
    ),
  );
}
