import 'package:greencare/app/pharma_icon.dart';

import '../../../app/pharma_design.dart';

import 'package:flutter/material.dart';

import '../../../app/greencare_app.dart';
import '../../../app/greencare_theme.dart';
import '../../../app/greencare_motion.dart';
import '../../../l10n/app_localizations.dart';
import '../../catalog/domain/global_catalog_repository.dart';
import '../data/demo_repositories.dart';
import 'demo_operations_page.dart';
import 'demo_workspace_state.dart';

enum _PreviewRole { management, customer }

/// يفتح معاينة اختيارية للواجهات دون إنشاء هوية أو الوصول إلى بيانات خاصة.
class DemoPreviewApp extends StatefulWidget {
  const DemoPreviewApp({this.referenceRepository, this.locale, super.key});

  final GlobalCatalogRepository? referenceRepository;
  final Locale? locale;

  @override
  State<DemoPreviewApp> createState() => _DemoPreviewAppState();
}

class _DemoPreviewAppState extends State<DemoPreviewApp> {
  _PreviewRole? _role;
  DemoRepositories? _repositories;
  DemoBasketCubit? _basket;
  DemoWorkspaceCubit? _workspace;
  Locale? _locale;
  ThemeMode _themeMode = ThemeMode.system;

  @override
  void initState() {
    super.initState();
    _locale = widget.locale;
  }

  /// يبدّل الواجهة دون مشاركة بيانات المعاينة مع الكتالوج العام.
  void _switchExperience() {
    setState(() {
      if (_role == _PreviewRole.management) {
        _role = _PreviewRole.customer;
      } else {
        _repositories ??= DemoRepositories();
        _basket ??= DemoBasketCubit();
        _workspace ??= DemoWorkspaceCubit();
        _role = _PreviewRole.management;
      }
    });
  }

  void _toggleLanguage(Locale current) {
    setState(
      () => _locale = Locale(current.languageCode == 'ar' ? 'en' : 'ar'),
    );
  }

  void _toggleTheme() {
    final isDark =
        _themeMode == ThemeMode.dark ||
        (_themeMode == ThemeMode.system &&
            WidgetsBinding.instance.platformDispatcher.platformBrightness ==
                Brightness.dark);
    setState(() => _themeMode = isDark ? ThemeMode.light : ThemeMode.dark);
  }

  void _exitPreview() {
    _basket?.close();
    _workspace?.close();
    setState(() {
      _role = null;
      _repositories = null;
      _basket = null;
      _workspace = null;
    });
  }

  @override
  void dispose() {
    _basket?.close();
    _workspace?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final repositories = _repositories;
    if (_role == _PreviewRole.management && repositories != null) {
      return GreenCareApp(
        key: const ValueKey('demo-management'),
        locale: _locale,
        devSessionRepository: repositories.sessions,
        supplierRepository: repositories.suppliers,
        catalogRepository: repositories.catalog,
        pricingRepository: repositories.pricing,
        storageRepository: repositories.storage,
        inventoryRepository: repositories.inventory,
        demoBasket: _basket,
        demoWorkspace: _workspace,
        previewSession: DemoRepositories.session,
        onExitPreview: _exitPreview,
        themeMode: _themeMode,
        onSwitchExperience: _switchExperience,
        onToggleLanguage: _toggleLanguage,
        onToggleTheme: _toggleTheme,
      );
    }
    if (_role == _PreviewRole.customer) {
      return GreenCareApp(
        key: const ValueKey('demo-customer'),
        locale: _locale,
        referenceRepository: widget.referenceRepository,
        previewCustomer: true,
        onExitPreview: _exitPreview,
        themeMode: _themeMode,
        onSwitchExperience: _switchExperience,
        onToggleLanguage: _toggleLanguage,
        onToggleTheme: _toggleTheme,
      );
    }
    return MaterialApp(
      builder: (context, child) =>
          PharmaBackground(child: child ?? const SizedBox.shrink()),
      locale: _locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: GreenCareTheme.create(Brightness.light),
      darkTheme: GreenCareTheme.create(Brightness.dark),
      themeMode: _themeMode,
      themeAnimationDuration: GreenCareMotion.duration(
        context,
        GreenCareMotion.theme,
      ),
      home: Builder(
        builder: (context) {
          final strings = AppLocalizations.of(context)!;
          return Scaffold(
            appBar: PharmaGlassAppBar(title: Text(strings.demoTitle)),
            body: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(strings.demoNotice),
                      const SizedBox(height: 24),
                      Text(
                        strings.demoChoose,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 16),
                      PharmaGlassButton.icon(
                        onPressed: () => setState(() {
                          _repositories = DemoRepositories();
                          _basket = DemoBasketCubit();
                          _workspace = DemoWorkspaceCubit();
                          _role = _PreviewRole.management;
                        }),
                        icon: const PharmaIcon(Icons.local_pharmacy_outlined),
                        label: Text(strings.demoManagement),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () => setState(() {
                          _role = _PreviewRole.customer;
                        }),
                        icon: const PharmaIcon(Icons.search),
                        label: Text(strings.demoCustomer),
                      ),
                      const SizedBox(height: 12),
                      Text(strings.demoCustomerNotice),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
