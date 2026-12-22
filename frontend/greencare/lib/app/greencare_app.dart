import 'package:greencare/app/pharma_icon.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'pharma_design.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../features/catalog/data/catalog_repository.dart';
import '../features/catalog/domain/global_catalog_repository.dart';
import '../features/catalog/presentation/global_catalog_page.dart';
import '../features/catalog/presentation/catalog_page.dart';
import '../features/pricing/domain/pricing_workspace.dart';
import '../features/pricing/data/pricing_repository.dart';
import '../features/dev_sessions/data/dev_session_repository.dart';
import '../features/dev_sessions/domain/dev_session.dart';
import '../features/dev_sessions/presentation/dev_sessions_cubit.dart';
import '../features/dev_sessions/presentation/dev_sessions_page.dart';
import '../features/demo/presentation/demo_dashboard_page.dart';
import '../features/demo/presentation/demo_customer_page.dart';
import '../features/demo/presentation/demo_operations_page.dart';
import '../features/demo/presentation/demo_workspace_page.dart';
import '../features/demo/presentation/demo_workspace_state.dart';
import '../features/inventory/data/inventory_repository.dart';
import '../features/inventory/presentation/inventory_page.dart';
import '../features/shelves/domain/storage_layout.dart';
import '../features/shelves/presentation/smart_shelves_page.dart';
import '../features/suppliers/data/supplier_repository.dart';
import '../features/suppliers/presentation/suppliers_page.dart';
import '../l10n/app_localizations.dart';
import 'dependencies.dart';
import 'greencare_theme.dart';
import 'greencare_motion.dart';
import 'management_navigation.dart';
import 'preview_controls.dart';

/// يهيئ مسارات التطبيق وسماته دون إتاحة جلسات التطوير في إصدارات الإنتاج.
class GreenCareApp extends StatefulWidget {
  const GreenCareApp({
    super.key,
    this.locale,
    this.devSessionRepository,
    this.supplierRepository,
    this.catalogRepository,
    this.inventoryRepository,
    this.referenceRepository,
    this.previewSession,
    this.onExitPreview,
    this.previewCustomer = false,
    this.themeMode = ThemeMode.system,
    this.onSwitchExperience,
    this.onToggleLanguage,
    this.onToggleTheme,
    this.demoBasket,
    this.demoWorkspace,
    this.pricingRepository,
    this.storageRepository,
  });

  final Locale? locale;
  final DevSessionRepository? devSessionRepository;
  final SupplierRepository? supplierRepository;
  final CatalogRepository? catalogRepository;
  final InventoryRepository? inventoryRepository;
  final GlobalCatalogRepository? referenceRepository;
  final DevSession? previewSession;
  final VoidCallback? onExitPreview;
  final bool previewCustomer;
  final ThemeMode themeMode;
  final VoidCallback? onSwitchExperience;
  final ValueChanged<Locale>? onToggleLanguage;
  final VoidCallback? onToggleTheme;
  final DemoBasketCubit? demoBasket;
  final DemoWorkspaceCubit? demoWorkspace;
  final PricingWorkspaceRepository? pricingRepository;
  final StorageLayoutRepository? storageRepository;

  @override
  State<GreenCareApp> createState() => _GreenCareAppState();
}

class _GreenCareAppState extends State<GreenCareApp> {
  late final GoRouter _router;
  final _navigationCollapsed = ValueNotifier(false);

  @override
  void initState() {
    super.initState();
    // الجلسة التجريبية محلية فقط ولا تستخدم في مسار التشغيل العام.
    if (widget.devSessionRepository == null) {
      final reference =
          widget.referenceRepository ??
          (services.isRegistered<GlobalCatalogRepository>()
              ? services<GlobalCatalogRepository>()
              : null);
      _router = GoRouter(
        initialLocation: '/catalog',
        routes: [
          GoRoute(
            path: '/catalog',
            builder: (context, _) => _withPreviewBanner(
              context,
              kDebugMode && widget.previewCustomer
                  ? DemoCustomerPage(repository: reference)
                  : reference == null
                  ? const _RuntimeConfigurationPage()
                  : GlobalCatalogPage(
                      repository: reference,
                      pharmacyId: '',
                      canConfigure: false,
                    ),
            ),
          ),
        ],
      );
      return;
    }
    final devRepository =
        widget.devSessionRepository ?? services<DevSessionRepository>();
    final supplierRepository =
        widget.supplierRepository ?? services<SupplierRepository>();
    final catalogRepository = widget.catalogRepository;
    final inventoryRepository = widget.inventoryRepository;
    final routes = <RouteBase>[];
    if (kDebugMode) {
      if (widget.previewSession != null && inventoryRepository != null) {
        routes.add(
          GoRoute(
            path: '/dashboard',
            builder: (context, state) {
              final session = state.extra;
              if (session is! DevSession) {
                return const _AuthenticationDeferredPage();
              }
              return _withPreviewBanner(
                context,
                DemoDashboardPage(
                  session: session,
                  inventoryRepository: inventoryRepository,
                  operationsAvailable: widget.demoBasket != null,
                ),
              );
            },
          ),
        );
        if (widget.demoBasket != null) {
          routes.addAll([
            GoRoute(
              path: '/pos',
              builder: (context, state) {
                final session = state.extra;
                if (session is! DevSession) {
                  return const _AuthenticationDeferredPage();
                }
                return _withPreviewBanner(
                  context,
                  DemoPosPage(
                    session: session,
                    repository: inventoryRepository,
                    basket: widget.demoBasket!,
                  ),
                );
              },
            ),
            GoRoute(
              path: '/orders',
              builder: (context, state) {
                final session = state.extra;
                if (session is! DevSession) {
                  return const _AuthenticationDeferredPage();
                }
                return _withPreviewBanner(
                  context,
                  DemoOrdersPage(session: session),
                );
              },
            ),
          ]);
          if (widget.demoWorkspace != null) {
            for (final entry in {
              '/shelves': ManagementSection.shelves,
              '/alerts': ManagementSection.alerts,
              '/reports': ManagementSection.reports,
              '/staff': ManagementSection.staff,
              '/settings': ManagementSection.settings,
            }.entries) {
              routes.add(
                GoRoute(
                  path: entry.key,
                  builder: (context, state) {
                    final session = state.extra;
                    if (session is! DevSession) {
                      return const _AuthenticationDeferredPage();
                    }
                    return _withPreviewBanner(
                      context,
                      entry.value == ManagementSection.shelves &&
                              widget.storageRepository != null
                          ? SmartShelvesPage(
                              session: session,
                              inventory: inventoryRepository,
                              layout: widget.storageRepository!,
                            )
                          : DemoWorkspacePage(
                              section: entry.value,
                              session: session,
                              inventory: inventoryRepository,
                              workspace: widget.demoWorkspace!,
                            ),
                    );
                  },
                ),
              );
            }
          }
        }
      }
      routes
        ..add(
          GoRoute(
            path: '/dev-sessions',
            builder: (context, _) => BlocProvider(
              create: (_) => DevSessionsCubit(devRepository)..load(),
              child: const DevSessionsPage(),
            ),
          ),
        )
        ..add(
          GoRoute(
            path: '/suppliers',
            builder: (context, state) {
              final session = state.extra;
              if (session is! DevSession) {
                return const _AuthenticationDeferredPage();
              }
              return _withPreviewBanner(
                context,
                SuppliersPage(
                  session: session,
                  repository: supplierRepository,
                  purchaseEnabled: widget.previewSession == null,
                ),
              );
            },
          ),
        )
        ..add(
          GoRoute(
            path: '/catalog',
            builder: (context, state) {
              final session = state.extra;
              if (session is! DevSession) {
                return const _AuthenticationDeferredPage();
              }
              return _withPreviewBanner(
                context,
                CatalogPage(
                  session: session,
                  pricingRepository:
                      widget.pricingRepository ??
                      (widget.previewSession == null &&
                              services.isRegistered<PricingRepository>()
                          ? services<PricingRepository>()
                          : null),
                  repository:
                      catalogRepository ?? services<CatalogRepository>(),
                ),
              );
            },
          ),
        );
      routes.add(
        GoRoute(
          path: '/inventory',
          builder: (context, state) {
            final session = state.extra;
            if (session is! DevSession) {
              return const _AuthenticationDeferredPage();
            }
            return _withPreviewBanner(
              context,
              InventoryPage(
                session: session,
                repository:
                    inventoryRepository ?? services<InventoryRepository>(),
              ),
            );
          },
        ),
      );
    }
    routes.add(
      GoRoute(
        path: '/authentication-deferred',
        builder: (_, _) => const _AuthenticationDeferredPage(),
      ),
    );
    _router = GoRouter(
      initialLocation: kDebugMode
          ? (widget.previewSession == null
                ? '/dev-sessions'
                : inventoryRepository == null
                ? '/suppliers'
                : '/dashboard')
          : '/authentication-deferred',
      initialExtra: kDebugMode ? widget.previewSession : null,
      routes: routes,
    );
  }

  @override
  void dispose() {
    _navigationCollapsed.dispose();
    _router.dispose();
    super.dispose();
  }

  /// يُظهر وصف البيانات التجريبية داخل المسار ليبقى متاحاً لقارئات الشاشة.
  Widget _withPreviewBanner(BuildContext context, Widget child) {
    if (!kDebugMode || widget.onExitPreview == null) {
      return child;
    }
    final strings = AppLocalizations.of(context)!;
    return Column(
      children: [
        Material(
          color: Theme.of(context).colorScheme.tertiaryContainer,
          child: SafeArea(
            bottom: false,
            child: Row(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    child: Text(
                      widget.previewCustomer
                          ? strings.demoCustomerNotice
                          : strings.demoNotice,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                ),
                if (widget.previewCustomer && widget.onToggleLanguage != null)
                  TextButton(
                    onPressed: () => widget.onToggleLanguage!(
                      Localizations.localeOf(context),
                    ),
                    child: Text(
                      Localizations.localeOf(context).languageCode == 'ar'
                          ? 'EN'
                          : 'عربي',
                    ),
                  ),
                if (widget.previewCustomer && widget.onToggleTheme != null)
                  IconButton(
                    tooltip: strings.switchTheme,
                    onPressed: widget.onToggleTheme,
                    icon: const PharmaIcon(Icons.dark_mode_outlined),
                  ),
                if (widget.previewCustomer && widget.onSwitchExperience != null)
                  IconButton(
                    tooltip: strings.switchExperience,
                    onPressed: widget.onSwitchExperience,
                    icon: const PharmaIcon(Icons.swap_horiz),
                  ),
                Semantics(
                  label: strings.demoExit,
                  button: true,
                  child: InkWell(
                    key: const ValueKey('exit-preview'),
                    onTap: widget.onExitPreview,
                    child: const Padding(
                      padding: EdgeInsets.all(16),
                      child: PharmaIcon(Icons.exit_to_app),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(child: child),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = ManagementNavigationScope(
      collapsed: _navigationCollapsed,
      child: MaterialApp.router(
        builder: (context, child) =>
            PharmaBackground(child: child ?? const SizedBox.shrink()),
        onGenerateTitle: (context) => AppLocalizations.of(context)!.appTitle,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: widget.locale,
        debugShowCheckedModeBanner: widget.onExitPreview == null,
        theme: GreenCareTheme.create(Brightness.light),
        darkTheme: GreenCareTheme.create(Brightness.dark),
        themeMode: widget.themeMode,
        themeAnimationDuration: GreenCareMotion.duration(
          context,
          GreenCareMotion.theme,
        ),
        themeAnimationCurve: GreenCareMotion.curve,
        routerConfig: _router,
      ),
    );
    if (kDebugMode &&
        widget.previewSession != null &&
        widget.onSwitchExperience != null &&
        widget.onToggleLanguage != null &&
        widget.onToggleTheme != null) {
      return PreviewControls(
        onSwitchExperience: widget.onSwitchExperience!,
        onToggleLanguage: widget.onToggleLanguage!,
        onToggleTheme: widget.onToggleTheme!,
        child: app,
      );
    }
    return app;
  }
}

class _RuntimeConfigurationPage extends StatelessWidget {
  const _RuntimeConfigurationPage();
  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(AppLocalizations.of(context)!.runtimeConfigurationRequired),
      ),
    ),
  );
}

class _AuthenticationDeferredPage extends StatelessWidget {
  const _AuthenticationDeferredPage();

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const PharmaIcon(Icons.local_pharmacy_outlined, size: 48),
                const SizedBox(height: 20),
                Text(
                  strings.appTitle,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 12),
                Text(
                  strings.authenticationDeferred,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
