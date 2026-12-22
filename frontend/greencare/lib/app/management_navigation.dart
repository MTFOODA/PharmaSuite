import 'package:greencare/app/pharma_icon.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/dev_sessions/domain/dev_session.dart';
import '../l10n/app_localizations.dart';
import 'greencare_theme.dart';
import 'preview_controls.dart';
import 'greencare_motion.dart';
import 'pharmasuite_brand.dart';
import 'pharma_design.dart';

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

/// تفضيل عرض محلي يستمر بين المسارات ويُزال عند إغلاق تجربة التطبيق.
class ManagementNavigationScope extends InheritedNotifier<ValueNotifier<bool>> {
  const ManagementNavigationScope({
    required ValueNotifier<bool> collapsed,
    required super.child,
    this.liveOperations = false,
    super.key,
  }) : super(notifier: collapsed);
  final bool liveOperations;
  static ValueNotifier<bool>? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<ManagementNavigationScope>()
      ?.notifier;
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
    final navigation = ManagementNavigationScope.maybeOf(context);
    final collapsed = navigation?.value ?? false;
    final live =
        context
            .dependOnInheritedWidgetOfExactType<ManagementNavigationScope>()
            ?.liveOperations ??
        false;
    final sales = live && session.role != 'warehouse_employee';
    final items = <_ManagementItem>[
      if (preview != null || sales)
        _ManagementItem(
          section: ManagementSection.dashboard,
          path: '/dashboard',
          icon: Icons.dashboard_outlined,
          label: strings.dashboardTitle,
        ),
      if (preview != null || sales)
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
      if (preview != null || sales)
        _ManagementItem(
          section: ManagementSection.orders,
          path: '/orders',
          icon: Icons.shopping_bag_outlined,
          label: strings.ordersTitle,
        ),
      if (preview != null ||
          ((context
                      .dependOnInheritedWidgetOfExactType<
                        ManagementNavigationScope
                      >()
                      ?.liveOperations ??
                  false) &&
              [
                'owner',
                'pharmacist',
                'warehouse_employee',
              ].contains(session.role)))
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
      if (preview != null || sales)
        _ManagementItem(
          section: ManagementSection.alerts,
          path: '/alerts',
          icon: Icons.notifications_none,
          label: strings.stockAlerts,
        ),
      if (preview != null || ['owner', 'pharmacist'].contains(session.role))
        _ManagementItem(
          section: ManagementSection.suppliers,
          path: '/suppliers',
          icon: Icons.local_shipping_outlined,
          label: strings.supplierTitle,
        ),
      if (preview != null || sales)
        _ManagementItem(
          section: ManagementSection.reports,
          path: '/reports',
          icon: Icons.bar_chart,
          label: strings.reportsTitle,
        ),
      if (preview != null || (live && session.role == 'owner'))
        _ManagementItem(
          section: ManagementSection.staff,
          path: '/staff',
          icon: Icons.people_outline,
          label: strings.staffTitle,
        ),
      if (preview != null || (live && session.role != 'cashier'))
        _ManagementItem(
          section: ManagementSection.settings,
          path: '/settings',
          icon: Icons.settings_outlined,
          label: strings.settingsTitle,
        ),
    ];

    void navigate(_ManagementItem item) =>
        context.go(item.path, extra: session);

    if (desktop) {
      return PharmaGlassSidebar(
        child: AnimatedContainer(
          duration: GreenCareMotion.duration(context),
          curve: GreenCareMotion.curve,
          width: collapsed ? 76 : GreenCareTokens.sidebarWidth,
          decoration: BoxDecoration(
            color: Colors.transparent,
            border: BorderDirectional(
              end: BorderSide(color: colors.outlineVariant),
            ),
          ),
          child: ClipRect(
            child: OverflowBox(
              minWidth: collapsed ? 76 : GreenCareTokens.sidebarWidth,
              maxWidth: collapsed ? 76 : GreenCareTokens.sidebarWidth,
              alignment: AlignmentDirectional.topStart,
              child: SizedBox(
                width: collapsed ? 76 : GreenCareTokens.sidebarWidth,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (navigation != null)
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: IconButton(
                          tooltip: collapsed
                              ? strings.expandSidebar
                              : strings.collapseSidebar,
                          onPressed: () => navigation.value = !collapsed,
                          icon: PharmaIcon(
                            collapsed ? Icons.menu_open : Icons.menu,
                          ),
                        ),
                      ),
                    if (!collapsed)
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            const PharmaSuiteBrand(size: 40, showName: false),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'PharmaSuite',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(fontWeight: FontWeight.w800),
                                  ),
                                  Text(
                                    preview != null
                                        ? strings.demoManagement
                                        : strings.workspace,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall,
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
                          if (!collapsed)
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
                              child: AnimatedContainer(
                                duration: GreenCareMotion.duration(
                                  context,
                                  GreenCareMotion.quick,
                                ),
                                curve: GreenCareMotion.curve,
                                decoration: BoxDecoration(
                                  color: item.section == section
                                      ? colors.primaryContainer
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Material(
                                  color: Colors.transparent,
                                  child: ListTile(
                                    dense: true,
                                    minLeadingWidth: 20,
                                    horizontalTitleGap: 12,
                                    leading: Tooltip(
                                      message: item.label,
                                      child: PharmaIcon(item.icon, size: 20),
                                    ),
                                    title: collapsed
                                        ? null
                                        : Text(
                                            item.label,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                    selected: item.section == section,
                                    onTap: () => navigate(item),
                                    contentPadding: collapsed
                                        ? const EdgeInsets.symmetric(
                                            horizontal: 16,
                                          )
                                        : null,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (preview != null && !collapsed)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: OutlinedButton.icon(
                          onPressed: preview.onSwitchExperience,
                          icon: const PharmaIcon(Icons.swap_horiz),
                          label: Text(strings.switchExperience),
                        ),
                      ),
                    const Divider(),
                    if (collapsed)
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Tooltip(
                          message: preview != null
                              ? strings.developmentSession
                              : strings.workspace,
                          child: CircleAvatar(
                            backgroundColor: colors.primaryContainer,
                            child: PharmaIcon(
                              Icons.person_outline,
                              color: colors.primary,
                            ),
                          ),
                        ),
                      )
                    else
                      ListTile(
                        leading: CircleAvatar(
                          backgroundColor: colors.primaryContainer,
                          child: PharmaIcon(
                            Icons.person_outline,
                            color: colors.primary,
                          ),
                        ),
                        title: collapsed
                            ? null
                            : Text(
                                preview != null
                                    ? strings.developmentSession
                                    : strings.workspace,
                              ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    if (preview == null && !live) {
      if (items.length < 2) return const SizedBox.shrink();
      return NavigationBar(
        selectedIndex: items
            .indexWhere((item) => item.section == section)
            .clamp(0, items.length - 1),
        destinations: [
          for (final item in items)
            NavigationDestination(
              icon: PharmaIcon(item.icon),
              label: item.label,
            ),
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
          NavigationDestination(icon: PharmaIcon(item.icon), label: item.label),
        NavigationDestination(
          icon: const PharmaIcon(Icons.menu),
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
                      leading: PharmaIcon(item.icon),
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
    return PharmaGlassAppBar(
      height: GreenCareTokens.topBarHeight,
      child: Container(
        height: GreenCareTokens.topBarHeight,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        decoration: BoxDecoration(
          color: Colors.transparent,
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
                icon: const PharmaIcon(Icons.dark_mode_outlined),
              ),
              IconButton(
                tooltip: strings.switchExperience,
                onPressed: preview.onSwitchExperience,
                icon: const PharmaIcon(Icons.swap_horiz),
              ),
            ],
          ],
        ),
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
