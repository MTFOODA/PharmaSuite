import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../features/catalog/data/catalog_repository.dart';
import '../features/catalog/domain/global_catalog_repository.dart';
import '../features/catalog/presentation/global_catalog_page.dart';
import '../features/catalog/presentation/catalog_page.dart';
import '../features/dev_sessions/data/dev_session_repository.dart';
import '../features/dev_sessions/domain/dev_session.dart';
import '../features/dev_sessions/presentation/dev_sessions_cubit.dart';
import '../features/dev_sessions/presentation/dev_sessions_page.dart';
import '../features/inventory/data/inventory_repository.dart';
import '../features/inventory/presentation/inventory_page.dart';
import '../features/suppliers/data/supplier_repository.dart';
import '../features/suppliers/presentation/suppliers_page.dart';
import '../l10n/app_localizations.dart';
import 'dependencies.dart';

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

  @override
  State<GreenCareApp> createState() => _GreenCareAppState();
}

class _GreenCareAppState extends State<GreenCareApp> {
  late final GoRouter _router;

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
              reference == null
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
          ? (widget.previewSession == null ? '/dev-sessions' : '/suppliers')
          : '/authentication-deferred',
      initialExtra: kDebugMode ? widget.previewSession : null,
      routes: routes,
    );
  }

  @override
  void dispose() {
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
                Semantics(
                  label: strings.demoExit,
                  button: true,
                  child: InkWell(
                    key: const ValueKey('exit-preview'),
                    onTap: widget.onExitPreview,
                    child: const Padding(
                      padding: EdgeInsets.all(16),
                      child: Icon(Icons.exit_to_app),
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
    const seedColor = Color(0xFF096B4D);
    final lightColors = ColorScheme.fromSeed(seedColor: seedColor);
    final darkColors = ColorScheme.fromSeed(
      seedColor: seedColor,
      brightness: Brightness.dark,
    );

    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context)!.appTitle,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: widget.locale,
      debugShowCheckedModeBanner: widget.onExitPreview == null,
      theme: ThemeData(
        colorScheme: lightColors,
        scaffoldBackgroundColor: const Color(0xFFF3F7F4),
        useMaterial3: true,
        cardTheme: const CardThemeData(
          elevation: 0,
          margin: EdgeInsets.only(bottom: 10),
        ),
      ),
      darkTheme: ThemeData(
        colorScheme: darkColors,
        scaffoldBackgroundColor: const Color(0xFF0D2018),
        useMaterial3: true,
        cardTheme: const CardThemeData(
          elevation: 0,
          margin: EdgeInsets.only(bottom: 10),
        ),
      ),
      routerConfig: _router,
    );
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
                const Icon(Icons.local_pharmacy_outlined, size: 48),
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
