import 'package:flutter/material.dart';

import '../../../app/greencare_app.dart';
import '../../../l10n/app_localizations.dart';
import '../../catalog/domain/global_catalog_repository.dart';
import '../data/demo_repositories.dart';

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

  void _exitPreview() {
    setState(() {
      _role = null;
      _repositories = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final repositories = _repositories;
    if (_role == _PreviewRole.management && repositories != null) {
      return GreenCareApp(
        key: const ValueKey('demo-management'),
        locale: widget.locale,
        devSessionRepository: repositories.sessions,
        supplierRepository: repositories.suppliers,
        catalogRepository: repositories.catalog,
        inventoryRepository: repositories.inventory,
        previewSession: DemoRepositories.session,
        onExitPreview: _exitPreview,
      );
    }
    if (_role == _PreviewRole.customer) {
      return GreenCareApp(
        key: const ValueKey('demo-customer'),
        locale: widget.locale,
        referenceRepository: widget.referenceRepository,
        previewCustomer: true,
        onExitPreview: _exitPreview,
      );
    }
    return MaterialApp(
      locale: widget.locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF096B4D)),
        useMaterial3: true,
      ),
      home: Builder(
        builder: (context) {
          final strings = AppLocalizations.of(context)!;
          return Scaffold(
            appBar: AppBar(title: Text(strings.demoTitle)),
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
                      FilledButton.icon(
                        onPressed: () => setState(() {
                          _repositories = DemoRepositories();
                          _role = _PreviewRole.management;
                        }),
                        icon: const Icon(Icons.local_pharmacy_outlined),
                        label: Text(strings.demoManagement),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () => setState(() {
                          _role = _PreviewRole.customer;
                        }),
                        icon: const Icon(Icons.search),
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
