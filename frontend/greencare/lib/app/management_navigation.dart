import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/dev_sessions/domain/dev_session.dart';
import '../l10n/app_localizations.dart';

enum ManagementSection { suppliers, catalog, inventory }

/// يوفر تنقلاً متجاوباً بين وحدات الإدارة المصرح بها.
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
    final items = <_ManagementItem>[
      _ManagementItem(
        section: ManagementSection.suppliers,
        path: '/suppliers',
        icon: Icons.local_shipping_outlined,
        label: strings.supplierTitle,
      ),
      if (session.role == 'owner' || session.role == 'pharmacist')
        _ManagementItem(
          section: ManagementSection.catalog,
          path: '/catalog',
          icon: Icons.inventory_2_outlined,
          label: strings.catalogTitle,
        ),
      if (session.role == 'owner' ||
          session.role == 'pharmacist' ||
          session.role == 'warehouse_employee')
        _ManagementItem(
          section: ManagementSection.inventory,
          path: '/inventory',
          icon: Icons.warehouse_outlined,
          label: strings.inventoryTitle,
        ),
    ];
    final selectedIndex = items.indexWhere((item) => item.section == section);
    if (desktop) {
      return Container(
        width: 232,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: colors.surface,
          border: BorderDirectional(
            end: BorderSide(color: colors.outlineVariant),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'GreenCare',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: colors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 32),
            for (final item in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Material(
                  color: item.section == section
                      ? colors.primaryContainer
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  child: ListTile(
                    leading: Icon(
                      item.icon,
                      color: item.section == section ? colors.primary : null,
                    ),
                    title: Text(item.label),
                    onTap: () => context.go(item.path, extra: session),
                  ),
                ),
              ),
            const Spacer(),
            const Divider(),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const CircleAvatar(child: Icon(Icons.person_outline)),
              title: Text(strings.developmentSession),
            ),
          ],
        ),
      );
    }

    return NavigationBar(
      selectedIndex: selectedIndex,
      destinations: [
        for (final item in items)
          NavigationDestination(icon: Icon(item.icon), label: item.label),
      ],
      onDestinationSelected: (index) {
        final item = items[index];
        context.go(item.path, extra: session);
      },
    );
  }
}

class ManagementTopBar extends StatelessWidget {
  const ManagementTopBar({required this.title, super.key});

  final String title;

  @override
  Widget build(BuildContext context) => Container(
    height: 72,
    padding: const EdgeInsets.symmetric(horizontal: 24),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      border: Border(
        bottom: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
    ),
    child: Row(
      children: [
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.titleLarge),
        ),
        const Icon(Icons.notifications_none),
        const SizedBox(width: 18),
        const Icon(Icons.brightness_6_outlined),
      ],
    ),
  );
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
