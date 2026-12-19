import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/dev_sessions/domain/dev_session.dart';
import '../l10n/app_localizations.dart';
import 'greencare_theme.dart';
import 'preview_controls.dart';

enum ManagementSection {
  dashboard,
  pos,
  orders,
  suppliers,
  catalog,
  inventory,
  shelves,
  alerts,
  reports,
  staff,
  settings,
}

/// يوفر تنقلاً متجاوباً بين الوحدات المتاحة دون عرض مسارات غير منفذة.
class ManagementNavigation extends StatelessWidget {
  const ManagementNavigation({
    required this.session,
    required this.section,
    required this.desktop,
    super.key,
  });

  final DevSession session;
  final ManagementSection section;
  final bool desktop;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final preview = PreviewControls.maybeOf(context);
    final items = <_ManagementItem>[
      if (preview != null)
        _ManagementItem(
          section: ManagementSection.dashboard,
          path: '/dashboard',
          icon: Icons.dashboard_outlined,
          label: strings.dashboardTitle,
        ),
      if (preview != null)
        _ManagementItem(
          section: ManagementSection.pos,
          path: '/pos',
          icon: Icons.point_of_sale_outlined,
          label: strings.posShort,
        ),
      if (session.role == 'owner' ||
          session.role == 'pharmacist' ||
          session.role == 'warehouse_employee')
        _ManagementItem(
          section: ManagementSection.inventory,
          path: '/inventory',
          icon: Icons.inventory_2_outlined,
          label: strings.inventoryTitle,
        ),
      if (preview != null)
        _ManagementItem(
          section: ManagementSection.orders,
          path: '/orders',
          icon: Icons.shopping_bag_outlined,
          label: strings.ordersTitle,
        ),
      if (preview != null)
        _ManagementItem(
          section: ManagementSection.shelves,
          path: '/shelves',
          icon: Icons.grid_view,
          label: strings.smartShelves,
        ),
      if (session.role == 'owner' || session.role == 'pharmacist')
        _ManagementItem(
          section: ManagementSection.catalog,
          path: '/catalog',
          icon: Icons.menu_book_outlined,
          label: strings.catalogTitle,
        ),
      if (preview != null)
        _ManagementItem(
          section: ManagementSection.alerts,
          path: '/alerts',
          icon: Icons.notifications_none,
          label: strings.stockAlerts,
        ),
      _ManagementItem(
        section: ManagementSection.suppliers,
        path: '/suppliers',
        icon: Icons.local_shipping_outlined,
        label: strings.supplierTitle,
      ),
      if (preview != null) ...[
        _ManagementItem(
          section: ManagementSection.reports,
          path: '/reports',
          icon: Icons.bar_chart,
          label: strings.reportsTitle,
        ),
        _ManagementItem(
          section: ManagementSection.staff,
          path: '/staff',
          icon: Icons.people_outline,
          label: strings.staffTitle,
        ),
        _ManagementItem(
          section: ManagementSection.settings,
          path: '/settings',
          icon: Icons.settings_outlined,
          label: strings.settingsTitle,
        ),
      ],
    ];

    void navigate(_ManagementItem item) =>
        context.go(item.path, extra: session);

    if (desktop) {
      return Container(
        width: GreenCareTokens.sidebarWidth,
        decoration: BoxDecoration(
          color: colors.surface,
          border: BorderDirectional(
            end: BorderSide(color: colors.outlineVariant),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: colors.primary,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.add, color: colors.onPrimary, size: 28),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'GreenCare',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        Text(
                          strings.demoManagement,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                    child: Text(
                      strings.workspace.toUpperCase(),
                      style: Theme.of(context).textTheme.labelSmall
                          ?.copyWith(letterSpacing: 1.1),
                    ),
                  ),
                  for (final item in items)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Material(
                        color: item.section == section
                            ? colors.primaryContainer
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                        child: ListTile(
                          dense: true,
                          minLeadingWidth: 20,
                          horizontalTitleGap: 12,
                          leading: Icon(item.icon, size: 20),
                          title: Text(
                            item.label,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          selected: item.section == section,
                          onTap: () => navigate(item),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (preview != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: OutlinedButton.icon(
                  onPressed: preview.onSwitchExperience,
                  icon: const Icon(Icons.swap_horiz),
                  label: Text(strings.switchExperience),
                ),
              ),
            const Divider(),
            ListTile(
              leading: CircleAvatar(
                backgroundColor: colors.primaryContainer,
                child: Icon(Icons.person_outline, color: colors.primary),
              ),
              title: Text(strings.developmentSession),
            ),
          ],
        ),
      );
    }

    if (preview == null) {
      return NavigationBar(
        selectedIndex: items.indexWhere((item) => item.section == section),
        destinations: [
          for (final item in items)
            NavigationDestination(icon: Icon(item.icon), label: item.label),
        ],
        onDestinationSelected: (index) => navigate(items[index]),
      );
    }

    final primary = items
        .where(
          (item) =>
              item.section == ManagementSection.dashboard ||
              item.section == ManagementSection.pos ||
              item.section == ManagementSection.inventory ||
              item.section == ManagementSection.orders,
        )
        .toList();
    final isMore = !primary.any((item) => item.section == section);
    return NavigationBar(
      selectedIndex: isMore
          ? primary.length
          : primary.indexWhere((item) => item.section == section),
      destinations: [
        for (final item in primary)
          NavigationDestination(icon: Icon(item.icon), label: item.label),
        NavigationDestination(
          icon: const Icon(Icons.menu),
          label: strings.more,
        ),
      ],
      onDestinationSelected: (index) {
        if (index < primary.length) {
          navigate(primary[index]);
          return;
        }
        showModalBottomSheet<void>(
          context: context,
          showDragHandle: true,
          builder: (sheetContext) => SafeArea(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    strings.allDestinations,
                    style: Theme.of(sheetContext).textTheme.titleLarge,
                  ),
                  for (final item in items)
                    ListTile(
                      leading: Icon(item.icon),
                      title: Text(item.label),
                      onTap: () {
                        Navigator.pop(sheetContext);
                        navigate(item);
                      },
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// يعرض مسار الصفحة وأدوات اللغة والمظهر المتاحة في المعاينة.
class ManagementTopBar extends StatelessWidget {
  const ManagementTopBar({required this.title, super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final preview = PreviewControls.maybeOf(context);
    final colors = Theme.of(context).colorScheme;
    return Container(
      height: GreenCareTokens.topBarHeight,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(bottom: BorderSide(color: colors.outlineVariant)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          if (preview != null) ...[
            TextButton(
              onPressed: () =>
                  preview.onToggleLanguage(Localizations.localeOf(context)),
              child: Text(
                Localizations.localeOf(context).languageCode == 'ar'
                    ? 'EN'
                    : 'عربي',
              ),
            ),
            IconButton(
              tooltip: strings.switchTheme,
              onPressed: preview.onToggleTheme,
              icon: const Icon(Icons.dark_mode_outlined),
            ),
            IconButton(
              tooltip: strings.switchExperience,
              onPressed: preview.onSwitchExperience,
              icon: const Icon(Icons.swap_horiz),
            ),
          ],
        ],
      ),
    );
  }
}

class _ManagementItem {
  const _ManagementItem({
    required this.section,
    required this.path,
    required this.icon,
    required this.label,
  });

  final ManagementSection section;
  final String path;
  final IconData icon;
  final String label;
}
