import 'package:greencare/app/pharma_icon.dart';

import '../../../app/pharma_design.dart';

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../app/greencare_motion.dart';
import '../../../app/greencare_theme.dart';
import '../../../app/management_navigation.dart';
import '../../../app/pharmasuite_brand.dart';
import '../../../app/request_id.dart';
import '../../../l10n/app_localizations.dart';
import '../../catalog/data/catalog_repository.dart';
import '../../catalog/domain/global_catalog_repository.dart';
import '../../catalog/presentation/catalog_page.dart';
import '../../catalog/presentation/global_catalog_page.dart';
import '../../dev_sessions/domain/dev_session.dart';
import '../../inventory/data/supabase_inventory_repository.dart';
import '../../inventory/presentation/inventory_page.dart';
import '../../pricing/data/pricing_repository.dart';
import '../../shelves/data/supabase_storage_repository.dart';
import '../../shelves/presentation/smart_shelves_page.dart';
import '../../suppliers/data/supabase_supplier_repository.dart';
import '../../suppliers/presentation/suppliers_page.dart';
import '../../storefront/domain/storefront.dart';
import '../../storefront/data/supabase_storefront_repository.dart';
import '../../storefront/presentation/storefront_page.dart';
import '../../operations/data/supabase_operations_repository.dart';
import '../../operations/presentation/pharmacy_workspace_page.dart';
import '../../operations/presentation/pos_page.dart';
import '../../operations/presentation/workspace_records_page.dart';
import '../../operations/presentation/pharmacy_settings_page.dart';
import '../../operations/data/pharmacy_settings_repository.dart';
import '../data/biometric_session_vault.dart';
import 'staff_switch_dialog.dart';
import '../data/supabase_account_repository.dart';
import '../domain/account.dart';
import 'account_cubit.dart';

String accountText(BuildContext context, String en, String ar) =>
    Localizations.localeOf(context).languageCode == 'ar' ? ar : en;

/// تطبيق الهوية الحقيقي؛ لا يستعمل حسابات المعاينة أو رمز خدمة في جهاز المستخدم.
class AccountRuntimeApp extends StatefulWidget {
  const AccountRuntimeApp({
    required this.client,
    required this.catalog,
    this.repository,
    this.vault,
    this.locale,
    this.storefront,
    this.sessionStorage,
    super.key,
  });
  final SupabaseClient client;
  final GlobalCatalogRepository catalog;
  final AccountRepository? repository;
  final BiometricSessionVault? vault;
  final Locale? locale;
  final StorefrontRepository? storefront;
  final LocalStorage? sessionStorage;
  @override
  State<AccountRuntimeApp> createState() => _AccountRuntimeAppState();
}

class _AccountRuntimeAppState extends State<AccountRuntimeApp>
    with WidgetsBindingObserver {
  late final AccountCubit _account;
  late final GoRouter _router;
  late final StreamSubscription<AccountState> _subscription;
  final _changes = ValueNotifier(0);
  final _collapsed = ValueNotifier(false);
  Locale? _locale;
  ThemeMode _theme = ThemeMode.system;

  void _toggleLanguage(BuildContext context) => setState(
    () => _locale = Locale(
      Localizations.localeOf(context).languageCode == 'ar' ? 'en' : 'ar',
    ),
  );
  void _toggleTheme(BuildContext context) => setState(
    () => _theme = Theme.of(context).brightness == Brightness.dark
        ? ThemeMode.light
        : ThemeMode.dark,
  );

  PharmacyAccess? _access(GoRouterState route) {
    final extra = route.extra;
    final id =
        route.uri.queryParameters['pharmacy'] ??
        (extra is DevSession ? extra.pharmacyId : null);
    final memberships =
        _account.state.account?.memberships ?? const <PharmacyAccess>[];
    return id == null
        ? memberships.firstOrNull
        : memberships.where((m) => m.pharmacyId == id).firstOrNull;
  }

  DevSession _session(PharmacyAccess access) => DevSession(
    role: access.role == 'warehouse' ? 'warehouse_employee' : access.role,
    userId: _account.state.account!.userId,
    pharmacyId: access.pharmacyId,
    accessToken: widget.client.auth.currentSession!.accessToken,
  );

  /// كل تغيير للهوية يعيد إنشاء الصفحة وCubit؛ لا تنتقل سلة أو بيانات مستخدم لزميله.
  GoRoute _accountRoute({
    required String path,
    required Widget Function(BuildContext, GoRouterState) builder,
  }) => GoRoute(
    path: path,
    builder: (context, route) =>
        BlocSelector<AccountCubit, AccountState, String?>(
          selector: (state) => state.account?.userId,
          builder: (context, userId) => KeyedSubtree(
            key: ValueKey('account-page-${userId ?? 'signed-out'}'),
            child:
                userId == null &&
                    ![
                      '/login',
                      '/loading',
                      '/denied',
                      '/reference',
                      '/auth/callback',
                    ].contains(path)
                ? const SizedBox.shrink()
                : builder(context, route),
          ),
        ),
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _locale = widget.locale;
    _account = AccountCubit(
      widget.repository ??
          SupabaseAccountRepository(
            widget.client,
            sessionStorage: widget.sessionStorage,
          ),
      widget.vault ?? AndroidBiometricSessionVault(widget.client),
    );
    _subscription = _account.stream.listen((_) => _changes.value++);
    _router = GoRouter(
      refreshListenable: _changes,
      redirect: (context, route) {
        final state = _account.state;
        final path = route.uri.path;
        if (path == '/reference') return null;
        if (state.phase == AccountPhase.loading) {
          return path == '/loading' ? null : '/loading';
        }
        if (state.phase == AccountPhase.denied) {
          return path == '/denied' ? null : '/denied';
        }
        if (state.phase == AccountPhase.signedOut ||
            state.phase == AccountPhase.locked) {
          return path == '/login' ? null : '/login';
        }
        if (state.account!.passwordChangeRequired) {
          return path == '/account' ? null : '/account';
        }
        if ([
          '/login',
          '/loading',
          '/denied',
          '/auth/callback',
        ].contains(path)) {
          return '/';
        }
        if (path == '/admin' && !state.account!.isPlatformAdmin) return '/';
        if ([
          '/inventory',
          '/catalog',
          '/suppliers',
          '/shelves',
          '/staff',
          '/pharmacy',
          '/dashboard',
          '/pos',
          '/orders',
          '/reports',
          '/alerts',
          '/settings',
          '/locations',
        ].contains(path)) {
          final access = _access(route);
          if (access == null) return '/';
          if ([
                '/dashboard',
                '/pos',
                '/orders',
                '/reports',
                '/alerts',
              ].contains(path) &&
              access.role == 'warehouse') {
            return '/';
          }
          if (path == '/staff' && !access.canProvisionStaff) return '/';
          if (path == '/settings' && access.role == 'cashier') return '/';
          if (['/catalog', '/suppliers'].contains(path) &&
              !['owner', 'pharmacist'].contains(access.role)) {
            return '/';
          }
          if (['/inventory', '/shelves'].contains(path) &&
              access.role == 'cashier') {
            return '/';
          }
        }
        return null;
      },
      routes: [
        _accountRoute(
          path: '/login',
          builder: (context, _) => AccountLoginPage(
            onLanguage: () => _toggleLanguage(context),
            onTheme: () => _toggleTheme(context),
          ),
        ),
        _accountRoute(
          path: '/loading',
          builder: (_, _) => const Scaffold(body: PharmaSkeletonPage()),
        ),
        _accountRoute(
          path: '/auth/callback',
          builder: (_, _) => const Scaffold(body: PharmaSkeletonPage()),
        ),
        _accountRoute(
          path: '/reference',
          builder: (_, _) => GlobalCatalogPage(
            repository: widget.catalog,
            pharmacyId: '',
            canConfigure: false,
          ),
        ),
        ShellRoute(
          builder: (context, route, child) => _RuntimeFrame(
            access: _access(route),
            staffRepository: _account.repository is StaffSwitchRepository
                ? _account.repository as StaffSwitchRepository
                : null,
            customerView: route.uri.path == '/shop',
            onLanguage: () => _toggleLanguage(context),
            onTheme: () => _toggleTheme(context),
            child: child,
          ),
          routes: [
            _accountRoute(
              path: '/shop',
              builder: (_, _) => StorefrontPage(
                repository:
                    widget.storefront ??
                    SupabaseStorefrontRepository(widget.client),
              ),
            ),
            _accountRoute(
              path: '/',
              builder: (_, _) => _AccountHome(client: widget.client),
            ),
            _accountRoute(
              path: '/denied',
              builder: (context, _) => Scaffold(
                body: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          context.read<AccountCubit>().state.error
                              ? accountText(
                                  context,
                                  'Could not restore your workspace connection. Your saved session has not been signed out. Check the connection and retry.',
                                  'تعذر الاتصال بمساحة العمل. لم يتم تسجيل الخروج من جلستك المحفوظة. تحقق من الاتصال وأعد المحاولة.',
                                )
                              : accountText(
                                  context,
                                  'This account is inactive or has not been provisioned. Contact the administrator.',
                                  'الحساب غير مفعّل أو لم يتم تجهيزه. تواصل مع المسؤول.',
                                ),
                        ),
                        if (context.read<AccountCubit>().state.error)
                          TextButton(
                            onPressed: () => context.read<AccountCubit>().load(
                              restore: true,
                            ),
                            child: Text(
                              accountText(
                                context,
                                'Retry connection',
                                'إعادة الاتصال',
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            _accountRoute(
              path: '/account',
              builder: (_, _) => AccountSecurityPage(client: widget.client),
            ),
            _accountRoute(
              path: '/admin',
              builder: (_, _) => _AdminPage(client: widget.client),
            ),
            _accountRoute(
              path: '/staff',
              builder: (_, state) => OperationsScaffold(
                session: _session(_access(state)!),
                section: ManagementSection.staff,
                child: _StaffPage(
                  client: widget.client,
                  access: _access(state)!,
                ),
              ),
            ),
            _accountRoute(
              path: '/pharmacy',
              builder: (_, state) => _access(state)!.role == 'warehouse'
                  ? _PharmacyHome(
                      client: widget.client,
                      access: _access(state)!,
                    )
                  : PharmacyWorkspacePage(
                      session: _session(_access(state)!),
                      repository: SupabaseOperationsRepository(widget.client),
                    ),
            ),
            for (final section in [
              ManagementSection.dashboard,
              ManagementSection.orders,
              ManagementSection.reports,
              ManagementSection.alerts,
            ])
              _accountRoute(
                path: '/${section.name}',
                builder: (_, state) =>
                    [
                      ManagementSection.orders,
                      ManagementSection.alerts,
                    ].contains(section)
                    ? WorkspaceRecordsPage(
                        session: _session(_access(state)!),
                        repository: SupabaseOperationsRepository(widget.client),
                        kind: section.name,
                      )
                    : PharmacyWorkspacePage(
                        session: _session(_access(state)!),
                        repository: SupabaseOperationsRepository(widget.client),
                        section: section,
                      ),
              ),
            _accountRoute(
              path: '/pos',
              builder: (_, state) => PharmacyPosPage(
                session: _session(_access(state)!),
                repository: SupabaseOperationsRepository(widget.client),
              ),
            ),
            _accountRoute(
              path: '/settings',
              builder: (_, state) => PharmacySettingsPage(
                session: _session(_access(state)!),
                repository: SupabasePharmacySettingsRepository(widget.client),
              ),
            ),
            _accountRoute(
              path: '/locations',
              builder: (_, state) => OperationsScaffold(
                session: _session(_access(state)!),
                section: ManagementSection.settings,
                child: _PharmacyHome(
                  client: widget.client,
                  access: _access(state)!,
                ),
              ),
            ),
            _accountRoute(
              path: '/inventory',
              builder: (_, state) => InventoryPage(
                session: _session(_access(state)!),
                repository: SupabaseInventoryRepository(widget.client),
              ),
            ),
            _accountRoute(
              path: '/catalog',
              builder: (_, state) => CatalogPage(
                session: _session(_access(state)!),
                repository: SupabaseCatalogRepository(widget.client),
                pricingRepository: PricingRepository(widget.client),
              ),
            ),
            _accountRoute(
              path: '/suppliers',
              builder: (_, state) => SuppliersPage(
                session: _session(_access(state)!),
                repository: SupabaseSupplierRepository(widget.client),
              ),
            ),
            _accountRoute(
              path: '/shelves',
              builder: (_, state) => SmartShelvesPage(
                session: _session(_access(state)!),
                inventory: SupabaseInventoryRepository(widget.client),
                layout: SupabaseStorageRepository(widget.client),
              ),
            ),
          ],
        ),
      ],
    );
    unawaited(_account.load(restore: true));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!kIsWeb && state == AppLifecycleState.paused) _account.lock();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _subscription.cancel();
    _account.close();
    _router.dispose();
    _changes.dispose();
    _collapsed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocProvider.value(
    value: _account,
    child: ManagementNavigationScope(
      collapsed: _collapsed,
      liveOperations: true,
      child: MaterialApp.router(
        builder: (context, child) =>
            PharmaBackground(child: child ?? const SizedBox.shrink()),
        title: 'PharmaSuite',
        debugShowCheckedModeBanner: false,
        locale: _locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: GreenCareTheme.create(Brightness.light),
        darkTheme: GreenCareTheme.create(Brightness.dark),
        themeMode: _theme,
        themeAnimationDuration: GreenCareMotion.duration(
          context,
          GreenCareMotion.theme,
        ),
        themeAnimationCurve: GreenCareMotion.curve,
        routerConfig: _router,
      ),
    ),
  );
}

class _RuntimeFrame extends StatelessWidget {
  const _RuntimeFrame({
    required this.child,
    required this.onLanguage,
    required this.onTheme,
    this.customerView = false,
    this.access,
    this.staffRepository,
  });
  final Widget child;
  final VoidCallback onLanguage, onTheme;
  final bool customerView;
  final PharmacyAccess? access;
  final StaffSwitchRepository? staffRepository;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      PharmaGlassAppBar(
        child: Material(
          color: Colors.transparent,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) => Tooltip(
                        message: customerView
                            ? accountText(
                                context,
                                'Back to workspace',
                                'رجوع لمساحة العمل',
                              )
                            : 'PharmaSuite',
                        child: TextButton(
                          onPressed: () => context.go('/'),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            alignment: AlignmentDirectional.centerStart,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              PharmaIcon(
                                customerView
                                    ? Icons.arrow_back
                                    : Icons.home_outlined,
                              ),
                              if (constraints.maxWidth > 75) ...[
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    customerView
                                        ? MediaQuery.sizeOf(context).width < 600
                                              ? accountText(
                                                  context,
                                                  'Workspace',
                                                  'مساحة العمل',
                                                )
                                              : accountText(
                                                  context,
                                                  'Back to workspace',
                                                  'رجوع لمساحة العمل',
                                                )
                                        : 'PharmaSuite',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: accountText(
                          context,
                          'Switch to Arabic',
                          'Switch to English',
                        ),
                        onPressed: onLanguage,
                        icon: const PharmaIcon(Icons.translate),
                      ),
                      IconButton(
                        tooltip: accountText(context, 'Theme', 'المظهر'),
                        onPressed: onTheme,
                        icon: const PharmaThemeIcon(),
                      ),
                      if (access != null &&
                          staffRepository != null &&
                          !customerView)
                        BlocBuilder<AccountCubit, AccountState>(
                          builder: (context, state) =>
                              state.phase != AccountPhase.ready ||
                                  state.account?.passwordChangeRequired != false
                              ? const SizedBox.shrink()
                              : IconButton(
                                  tooltip: accountText(
                                    context,
                                    'Switch user',
                                    'تبديل المستخدم',
                                  ),
                                  icon: const PharmaIcon(
                                    Icons.switch_account_outlined,
                                  ),
                                  onPressed: state.busy
                                      ? null
                                      : () async {
                                          final cubit = context
                                              .read<AccountCubit>();
                                          final router = GoRouter.of(context);
                                          final changed =
                                              await showDialog<bool>(
                                                context: context,
                                                barrierDismissible: false,
                                                builder: (_) =>
                                                    StaffSwitchDialog(
                                                      repository:
                                                          staffRepository!,
                                                      cubit: cubit,
                                                      pharmacyId:
                                                          access!.pharmacyId,
                                                      currentUserId:
                                                          state.account!.userId,
                                                    ),
                                              );
                                          if (changed == true &&
                                              context.mounted) {
                                            router.go(
                                              '/pharmacy?pharmacy=${access!.pharmacyId}',
                                            );
                                          }
                                        },
                                ),
                        ),
                      IconButton(
                        tooltip: accountText(
                          context,
                          'Account security',
                          'أمان الحساب',
                        ),
                        onPressed: () => context.go('/account'),
                        icon: const PharmaIcon(Icons.manage_accounts_outlined),
                      ),
                      BlocBuilder<AccountCubit, AccountState>(
                        builder: (context, state) => IconButton(
                          tooltip: accountText(
                            context,
                            'Sign out',
                            'تسجيل الخروج',
                          ),
                          onPressed: state.busy
                              ? null
                              : context.read<AccountCubit>().signOut,
                          icon: const PharmaIcon(Icons.logout),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      Expanded(child: child),
    ],
  );
}

/// شاشة دخول ثنائية اللغة؛ لا يوجد تسجيل عام يمنح أدوار أصحاب الصيدليات.
class AccountLoginPage extends StatefulWidget {
  const AccountLoginPage({this.onLanguage, this.onTheme, super.key});
  final VoidCallback? onLanguage, onTheme;
  @override
  State<AccountLoginPage> createState() => _AccountLoginPageState();
}

class _AccountLoginPageState extends State<AccountLoginPage> {
  final _form = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _password = TextEditingController();
  bool _visible = false;
  bool _passwordFallback = false;
  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: widget.onLanguage == null && widget.onTheme == null
        ? null
        : PharmaGlassAppBar(
            actions: [
              TextButton(
                onPressed: widget.onLanguage,
                child: Text(
                  Localizations.localeOf(context).languageCode == 'ar'
                      ? 'EN'
                      : 'عربي',
                ),
              ),
              IconButton(
                onPressed: widget.onTheme,
                tooltip: AppLocalizations.of(context)!.switchTheme,
                icon: const PharmaThemeIcon(),
              ),
            ],
          ),
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: PharmaGlassCard(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: BlocBuilder<AccountCubit, AccountState>(
                  builder: (context, state) {
                    final cubit = context.read<AccountCubit>();
                    final locked = state.phase == AccountPhase.locked;
                    Future<void> signIn() async {
                      if (_form.currentState!.validate()) {
                        await cubit.signIn(_username.text, _password.text);
                        if (mounted) _password.clear();
                      }
                    }

                    return AutofillGroup(
                      child: Form(
                        key: _form,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Center(child: PharmaSuiteBrand(size: 90)),
                            const SizedBox(height: 24),
                            Text(
                              locked
                                  ? accountText(
                                      context,
                                      'Session locked',
                                      'الجلسة مقفلة',
                                    )
                                  : accountText(
                                      context,
                                      'Welcome back',
                                      'أهلًا بعودتك',
                                    ),
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              locked
                                  ? accountText(
                                      context,
                                      'Your account remains signed in on this device. Verify your fingerprint to open it.',
                                      'حسابك ما زال مسجلاً على هذا الجهاز. تحقق بالبصمة لفتح جلستك.',
                                    )
                                  : accountText(
                                      context,
                                      'Sign in with the account provided by your administrator or pharmacy owner.',
                                      'سجّل الدخول بالحساب الذي أنشأه الأدمن أو صاحب الصيدلية.',
                                    ),
                            ),
                            const SizedBox(height: 24),
                            if (state.error) _error(context),
                            if (state.biometricEnabled) ...[
                              OutlinedButton.icon(
                                onPressed: state.busy ? null : cubit.unlock,
                                icon: const PharmaIcon(Icons.fingerprint),
                                label: Text(
                                  accountText(
                                    context,
                                    'Unlock with fingerprint',
                                    'الدخول بالبصمة',
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                            ],
                            if (locked) ...[
                              TextButton(
                                onPressed: state.busy
                                    ? null
                                    : () => setState(
                                        () => _passwordFallback =
                                            !_passwordFallback,
                                      ),
                                child: Text(
                                  accountText(
                                    context,
                                    _passwordFallback
                                        ? 'Hide password sign-in'
                                        : 'Use password instead',
                                    _passwordFallback
                                        ? 'إخفاء الدخول بكلمة المرور'
                                        : 'استخدام كلمة المرور بدلاً من البصمة',
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: state.busy ? null : cubit.signOut,
                                child: Text(
                                  accountText(
                                    context,
                                    'Sign out / use another account',
                                    'تسجيل الخروج / استخدام حساب آخر',
                                  ),
                                ),
                              ),
                            ],
                            if (!locked || _passwordFallback) ...[
                              PharmaGlassInput(
                                controller: _username,
                                enabled: !state.busy,
                                autofillHints: const [AutofillHints.username],
                                textInputAction: TextInputAction.next,
                                decoration: InputDecoration(
                                  labelText: accountText(
                                    context,
                                    'Username',
                                    'اسم المستخدم',
                                  ),
                                  prefixIcon: const PharmaIcon(
                                    Icons.person_outline,
                                  ),
                                ),
                                validator: (value) =>
                                    (value ?? '').trim().isEmpty
                                    ? accountText(context, 'Required', 'مطلوب')
                                    : null,
                              ),
                              const SizedBox(height: 16),
                              PharmaGlassInput(
                                controller: _password,
                                enabled: !state.busy,
                                obscureText: !_visible,
                                enableSuggestions: false,
                                autocorrect: false,
                                autofillHints: const [AutofillHints.password],
                                onFieldSubmitted: (_) {
                                  if (!state.busy) unawaited(signIn());
                                },
                                decoration: InputDecoration(
                                  labelText: accountText(
                                    context,
                                    'Password',
                                    'كلمة المرور',
                                  ),
                                  prefixIcon: const PharmaIcon(
                                    Icons.lock_outline,
                                  ),
                                  suffixIcon: IconButton(
                                    tooltip: accountText(
                                      context,
                                      'Show or hide password',
                                      'إظهار أو إخفاء كلمة المرور',
                                    ),
                                    onPressed: () =>
                                        setState(() => _visible = !_visible),
                                    icon: PharmaIcon(
                                      _visible
                                          ? Icons.visibility_off
                                          : Icons.visibility,
                                    ),
                                  ),
                                ),
                                validator: (value) => (value ?? '').isEmpty
                                    ? accountText(context, 'Required', 'مطلوب')
                                    : null,
                              ),
                              const SizedBox(height: 24),
                              PharmaGlassButton(
                                onPressed: state.busy ? null : signIn,
                                child: Text(
                                  accountText(
                                    context,
                                    'Sign in',
                                    'تسجيل الدخول',
                                  ),
                                ),
                              ),
                            ],
                            if (!locked) ...[
                              const SizedBox(height: 12),
                              OutlinedButton.icon(
                                onPressed: state.busy
                                    ? null
                                    : () => cubit.google(),
                                icon: const PharmaIcon.google(size: 20),
                                label: Text(
                                  accountText(
                                    context,
                                    'Continue with Google',
                                    'الدخول باستخدام Google',
                                  ),
                                ),
                              ),
                            ],
                            if (state.busy)
                              const Padding(
                                padding: EdgeInsets.only(top: 16),
                                child: LinearProgressIndicator(),
                              ),
                            if (!locked) ...[
                              const SizedBox(height: 20),
                              Text(
                                accountText(
                                  context,
                                  'Use Google after linking it to your existing account.',
                                  'استخدم Google بعد ربطه بحسابك الحالي.',
                                ),
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

Widget _error(BuildContext context) => Padding(
  padding: const EdgeInsets.only(bottom: 16),
  child: Text(
    accountText(
      context,
      'Could not complete this action. Check your details, permissions and connection.',
      'تعذر إتمام العملية. راجع البيانات والصلاحيات والاتصال.',
    ),
    style: TextStyle(color: Theme.of(context).colorScheme.error),
  ),
);

class _AccountHome extends StatelessWidget {
  const _AccountHome({required this.client});
  final SupabaseClient client;
  @override
  Widget build(BuildContext context) => BlocBuilder<AccountCubit, AccountState>(
    builder: (context, state) {
      final account = state.account;
      if (account == null) return const SizedBox.shrink();
      return Scaffold(
        body: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const PharmaSuiteBrand(size: 64),
            const SizedBox(height: 24),
            Text(
              '${accountText(context, 'Hello', 'أهلًا')} ${account.username}',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 20),
            GreenCareMotionSurface(
              onTap: () => context.go('/shop'),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    PharmaIcon(
                      Icons.storefront_outlined,
                      color: Theme.of(context).colorScheme.primary,
                      size: 32,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            accountText(
                              context,
                              account.isPlatformAdmin
                                  ? 'View as customer'
                                  : 'Visit the shop',
                              account.isPlatformAdmin
                                  ? 'العرض كعميل'
                                  : 'زيارة المتجر',
                            ),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            accountText(
                              context,
                              'Browse published pharmacy products and return to your workspace at any time.',
                              'تصفح منتجات الصيدليات المنشورة وارجع لمساحة عملك في أي وقت.',
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    const PharmaIcon(Icons.arrow_forward),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            if (account.isPlatformAdmin)
              PharmaGlassCard(
                child: ListTile(
                  leading: const PharmaIcon(
                    Icons.admin_panel_settings_outlined,
                  ),
                  title: Text(
                    accountText(
                      context,
                      'Platform administration',
                      'إدارة المنصة',
                    ),
                  ),
                  subtitle: Text(
                    accountText(
                      context,
                      'Create a separate pharmacy and owner account.',
                      'إنشاء صيدلية وحساب مستقل لصاحبها.',
                    ),
                  ),
                  trailing: const PharmaIcon(Icons.arrow_forward),
                  onTap: () => context.go('/admin'),
                ),
              ),
            for (final membership in account.memberships)
              PharmaGlassCard(
                child: ListTile(
                  leading: const PharmaIcon(Icons.local_pharmacy_outlined),
                  title: Text(membership.name),
                  subtitle: Text(_role(context, membership.role)),
                  trailing: const PharmaIcon(Icons.arrow_forward),
                  onTap: () =>
                      context.go('/pharmacy?pharmacy=${membership.pharmacyId}'),
                ),
              ),
            if (!account.isPlatformAdmin && account.memberships.isEmpty)
              Text(
                accountText(
                  context,
                  'No active pharmacy membership. Contact your administrator.',
                  'لا توجد عضوية صيدلية مفعّلة. تواصل مع المسؤول.',
                ),
              ),
          ],
        ),
      );
    },
  );
}

String _role(BuildContext context, String role) => switch (role) {
  'owner' => accountText(context, 'Pharmacy owner', 'صاحب الصيدلية'),
  'pharmacist' => accountText(context, 'Pharmacist', 'صيدلي'),
  'cashier' => accountText(context, 'Cashier', 'كاشير'),
  'warehouse' => accountText(context, 'Warehouse employee', 'موظف مخزن'),
  _ => role,
};

class _AdminPage extends StatefulWidget {
  const _AdminPage({required this.client});
  final SupabaseClient client;
  @override
  State<_AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<_AdminPage> {
  late Future<List<Map<String, dynamic>>> _pharmacies;
  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _pharmacies = widget.client
        .schema('greencare')
        .from('pharmacies')
        .select('id,name')
        .order('name');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(
          accountText(context, 'Platform administration', 'إدارة المنصة'),
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 20),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: PharmaGlassButton.icon(
            icon: const PharmaIcon(Icons.add_business),
            label: Text(
              accountText(
                context,
                'Add pharmacy and owner',
                'إضافة صيدلية وصاحبها',
              ),
            ),
            onPressed: () async {
              await showGreenCareDialog<void>(
                context: context,
                barrierDismissible: false,
                builder: (_) => BlocProvider.value(
                  value: context.read<AccountCubit>(),
                  child: const _ProvisionDialog(),
                ),
              );
              if (mounted) setState(_load);
            },
          ),
        ),
        const SizedBox(height: 20),
        FutureBuilder(
          future: _pharmacies,
          builder: (context, snapshot) {
            if (snapshot.hasError) return _error(context);
            if (!snapshot.hasData) return const LinearProgressIndicator();
            if (snapshot.data!.isEmpty) {
              return Text(
                accountText(
                  context,
                  'No pharmacies yet.',
                  'لم تُضف صيدليات بعد.',
                ),
              );
            }
            return Column(
              children: [
                for (final pharmacy in snapshot.data!)
                  PharmaGlassCard(
                    child: ListTile(
                      leading: const PharmaIcon(Icons.local_pharmacy_outlined),
                      title: Text(pharmacy['name'] as String),
                      subtitle: Text(
                        accountText(
                          context,
                          'Independent pharmacy account and staff',
                          'حساب صيدلية وفريق مستقل',
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    ),
  );
}

class _StaffPage extends StatefulWidget {
  const _StaffPage({required this.client, required this.access});
  final SupabaseClient client;
  final PharmacyAccess access;
  @override
  State<_StaffPage> createState() => _StaffPageState();
}

class _StaffPageState extends State<_StaffPage> {
  late Future<List<Map<String, dynamic>>> _staff;
  @override
  void initState() {
    super.initState();
    _staff = _load();
  }

  Future<List<Map<String, dynamic>>> _load() async {
    final memberships = await widget.client
        .schema('greencare')
        .from('pharmacy_memberships')
        .select('user_id,role,status')
        .eq('pharmacy_id', widget.access.pharmacyId);
    if (memberships.isEmpty) return [];
    final accounts = await widget.client
        .schema('greencare')
        .from('accounts')
        .select('user_id,username,email')
        .inFilter('user_id', memberships.map((m) => m['user_id']).toList());
    return [
      for (final member in memberships)
        {
          ...member,
          ...?accounts
              .where((a) => a['user_id'] == member['user_id'])
              .firstOrNull,
        },
    ];
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(
          widget.access.name,
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 16),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: PharmaGlassButton.icon(
            icon: const PharmaIcon(Icons.person_add_alt),
            label: Text(
              accountText(context, 'Add staff account', 'إضافة حساب موظف'),
            ),
            onPressed: () async {
              await showGreenCareDialog<void>(
                context: context,
                barrierDismissible: false,
                builder: (_) => BlocProvider.value(
                  value: context.read<AccountCubit>(),
                  child: _ProvisionDialog(access: widget.access),
                ),
              );
              if (mounted) setState(() => _staff = _load());
            },
          ),
        ),
        const SizedBox(height: 20),
        FutureBuilder(
          future: _staff,
          builder: (context, snapshot) {
            if (snapshot.hasError) return _error(context);
            if (!snapshot.hasData) return const LinearProgressIndicator();
            return Column(
              children: [
                for (final user in snapshot.data!)
                  PharmaGlassCard(
                    child: ListTile(
                      leading: const PharmaIcon(Icons.badge_outlined),
                      title: Text(user['username'] as String? ?? '—'),
                      subtitle: Text(
                        '${_role(context, user['role'] as String)} · ${user['email'] ?? ''}',
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    ),
  );
}

/// نموذج الإنشاء يبقي معرّف الطلب ثابتاً عند إعادة المحاولة ولا يعرض كلمة المرور في النتائج.
class _ProvisionDialog extends StatefulWidget {
  const _ProvisionDialog({this.access});
  final PharmacyAccess? access;
  @override
  State<_ProvisionDialog> createState() => _ProvisionDialogState();
}

class _ProvisionDialogState extends State<_ProvisionDialog> {
  final _form = GlobalKey<FormState>();
  final _pharmacy = TextEditingController();
  final _username = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _requestId = newRequestId();
  String _roleValue = 'pharmacist';
  @override
  void dispose() {
    _pharmacy.dispose();
    _username.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<AccountCubit, AccountState>(
    builder: (context, state) {
      final owner = widget.access == null;
      return PopScope(
        canPop: !state.busy,
        child: AlertDialog(
          title: Text(
            accountText(
              context,
              owner ? 'Add pharmacy and owner' : 'Add staff account',
              owner ? 'إضافة صيدلية وصاحبها' : 'إضافة حساب موظف',
            ),
          ),
          content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Form(
                key: _form,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (state.error) _error(context),
                    if (owner) ...[
                      _field(
                        context,
                        _pharmacy,
                        'Pharmacy name',
                        'اسم الصيدلية',
                      ),
                      const SizedBox(height: 12),
                    ],
                    _field(
                      context,
                      _username,
                      'Username',
                      'اسم المستخدم',
                      validator: (value) =>
                          RegExp(r'^[a-z0-9][a-z0-9_.-]{2,31}$')
                              .hasMatch((value ?? '').trim().toLowerCase())
                          ? null
                          : accountText(
                              context,
                              'Use 3–32 letters, numbers, dot, dash or underscore.',
                              'استخدم ٣–٣٢ حرفًا إنجليزيًا أو رقمًا أو نقطة أو شرطة.',
                            ),
                    ),
                    const SizedBox(height: 12),
                    _field(
                      context,
                      _email,
                      'Email',
                      'البريد الإلكتروني',
                      keyboard: TextInputType.emailAddress,
                      validator: (value) =>
                          RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                              .hasMatch((value ?? '').trim())
                          ? null
                          : accountText(
                              context,
                              'Invalid email',
                              'بريد إلكتروني غير صحيح',
                            ),
                    ),
                    const SizedBox(height: 12),
                    _field(
                      context,
                      _password,
                      'Temporary password',
                      'كلمة مرور مؤقتة',
                      secret: true,
                      validator: (value) =>
                          (value ?? '').length >= 8 &&
                              (value ?? '').length <= 72
                          ? null
                          : accountText(
                              context,
                              'Use 8–72 characters.',
                              'استخدم ٨–٧٢ حرفًا.',
                            ),
                    ),
                    const SizedBox(height: 12),
                    if (!owner)
                      DropdownButtonFormField<String>(
                        icon: const PharmaIcon(Icons.keyboard_arrow_down),
                        initialValue: _roleValue,
                        items: [
                          for (final role in [
                            'pharmacist',
                            'cashier',
                            'warehouse',
                          ])
                            DropdownMenuItem(
                              value: role,
                              child: Text(_role(context, role)),
                            ),
                        ],
                        onChanged: state.busy
                            ? null
                            : (value) => setState(() => _roleValue = value!),
                      ),
                    const SizedBox(height: 12),
                    Text(
                      accountText(
                        context,
                        'The new user must change this password on first sign-in. Google can be linked later without a second account.',
                        'المستخدم الجديد هيغيّر كلمة المرور عند أول دخول. يقدر يربط Google لاحقًا بنفس الحساب.',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: state.busy ? null : () => Navigator.pop(context),
              child: Text(accountText(context, 'Cancel', 'إلغاء')),
            ),
            PharmaGlassButton(
              onPressed: state.busy
                  ? null
                  : () async {
                      if (!_form.currentState!.validate()) return;
                      final saved = await context
                          .read<AccountCubit>()
                          .provision(
                            requestId: _requestId,
                            username: _username.text,
                            email: _email.text,
                            password: _password.text,
                            role: owner ? 'owner' : _roleValue,
                            pharmacyName: owner ? _pharmacy.text : null,
                            pharmacyId: widget.access?.pharmacyId,
                          );
                      if (saved && context.mounted) Navigator.pop(context);
                    },
              child: Text(
                accountText(context, 'Create account', 'إنشاء الحساب'),
              ),
            ),
          ],
        ),
      );
    },
  );
}

Widget _field(
  BuildContext context,
  TextEditingController controller,
  String en,
  String ar, {
  bool secret = false,
  FormFieldValidator<String>? validator,
  TextInputType? keyboard,
}) => PharmaGlassInput(
  controller: controller,
  obscureText: secret,
  autocorrect: false,
  enableSuggestions: !secret,
  keyboardType: keyboard,
  decoration: InputDecoration(labelText: accountText(context, en, ar)),
  validator:
      validator ??
      (value) => (value ?? '').trim().isEmpty
          ? accountText(context, 'Required', 'مطلوب')
          : null,
);

/// كلمة المرور القديمة تُتحقق في Edge/Auth، وليس بمقارنة محلية أو بيانات metadata.
class AccountSecurityPage extends StatefulWidget {
  const AccountSecurityPage({required this.client, super.key});
  final SupabaseClient client;
  @override
  State<AccountSecurityPage> createState() => _AccountSecurityPageState();
}

class _AccountSecurityPageState extends State<AccountSecurityPage> {
  final _form = GlobalKey<FormState>();
  final _old = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();
  @override
  void dispose() {
    _old.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: BlocBuilder<AccountCubit, AccountState>(
      builder: (context, state) {
        final linked =
            widget.client.auth.currentUser?.identities?.any(
              (i) => i.provider == 'google',
            ) ??
            false;
        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: Theme.of(context)
                          .colorScheme
                          .primaryContainer,
                      child: PharmaIcon(
                        Icons.shield_outlined,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            accountText(
                              context,
                              'Account security',
                              'أمان الحساب',
                            ),
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            accountText(
                              context,
                              'Manage your password and connected sign-in methods.',
                              'إدارة كلمة المرور وطرق الدخول المرتبطة بحسابك.',
                            ),
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (state.account?.passwordChangeRequired == true)
              Text(
                accountText(
                  context,
                  'Change the temporary password before using management features.',
                  'غيّر كلمة المرور المؤقتة قبل استخدام صلاحيات الإدارة.',
                ),
              ),
            const SizedBox(height: 20),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: PharmaGlassCard(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Form(
                      key: _form,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (state.error) _error(context),
                          _field(
                            context,
                            _old,
                            'Current password',
                            'كلمة المرور الحالية',
                            secret: true,
                          ),
                          const SizedBox(height: 16),
                          _field(
                            context,
                            _new,
                            'New password',
                            'كلمة المرور الجديدة',
                            secret: true,
                            validator: (value) =>
                                (value ?? '').length < 8 ||
                                    (value ?? '').length > 72 ||
                                    value == _old.text
                                ? accountText(
                                    context,
                                    'Use a different password of 8–72 characters.',
                                    'استخدم كلمة مختلفة من ٨–٧٢ حرفًا.',
                                  )
                                : null,
                          ),
                          const SizedBox(height: 16),
                          _field(
                            context,
                            _confirm,
                            'Confirm new password',
                            'تأكيد كلمة المرور الجديدة',
                            secret: true,
                            validator: (value) => value != _new.text
                                ? accountText(
                                    context,
                                    'Passwords do not match.',
                                    'كلمتا المرور غير متطابقتين.',
                                  )
                                : null,
                          ),
                          const SizedBox(height: 20),
                          PharmaGlassButton(
                            onPressed: state.busy
                                ? null
                                : () async {
                                    if (!_form.currentState!.validate()) return;
                                    final saved = await context
                                        .read<AccountCubit>()
                                        .changePassword(_old.text, _new.text);
                                    if (saved && context.mounted) {
                                      _old.clear();
                                      _new.clear();
                                      _confirm.clear();
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                accountText(
                                                  context,
                                                  'Password changed.',
                                                  'تم تغيير كلمة المرور.',
                                                ),
                                              ),
                                            ),
                                          );
                                    }
                                  },
                            child: Text(
                              accountText(
                                context,
                                'Change password',
                                'تغيير كلمة المرور',
                              ),
                            ),
                          ),
                          const Divider(height: 32),
                          OutlinedButton.icon(
                            onPressed: state.busy || linked
                                ? null
                                : () => context.read<AccountCubit>().google(
                                    link: true,
                                  ),
                            icon: const PharmaIcon.google(size: 20),
                            label: Text(
                              accountText(
                                context,
                                linked
                                    ? 'Google is linked'
                                    : 'Link Google to this account',
                                linked
                                    ? 'Google مرتبط بالحساب'
                                    : 'ربط Google بنفس الحساب',
                              ),
                            ),
                          ),
                          if (state.biometricAvailable ||
                              state.biometricEnabled)
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                accountText(
                                  context,
                                  'Fingerprint sign-in',
                                  'الدخول بالبصمة',
                                ),
                              ),
                              subtitle: Text(
                                accountText(
                                  context,
                                  'This Android device only. Signing out disables it.',
                                  'على جهاز Android ده فقط. تسجيل الخروج يلغي تفعيلها.',
                                ),
                              ),
                              value: state.biometricEnabled,
                              onChanged:
                                  state.busy ||
                                      state.account?.passwordChangeRequired ==
                                          true
                                  ? null
                                  : context.read<AccountCubit>().setBiometrics,
                            ),
                          if (state.busy) const LinearProgressIndicator(),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
}

class _PharmacyHome extends StatefulWidget {
  const _PharmacyHome({required this.client, required this.access});
  final SupabaseClient client;
  final PharmacyAccess access;
  @override
  State<_PharmacyHome> createState() => _PharmacyHomeState();
}

class _PharmacyHomeState extends State<_PharmacyHome> {
  late Future<dynamic> _overview;
  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _overview = widget.client
        .schema('greencare')
        .rpc(
          'pharmacy_overview',
          params: {'p_pharmacy_id': widget.access.pharmacyId},
        );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(
          widget.access.name,
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 20),
        FutureBuilder(
          future: _overview,
          builder: (context, snapshot) {
            if (snapshot.hasError) return _error(context);
            if (!snapshot.hasData) return const LinearProgressIndicator();
            final values = Map<String, dynamic>.from(snapshot.data as Map);
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final key in [
                  'products',
                  'locations',
                  'staff',
                  'available_units',
                  'orders',
                ])
                  SizedBox(
                    width: 180,
                    child: PharmaGlassCard(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            Text(
                              '${values[key]}',
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                            Text(switch (key) {
                              'products' => accountText(
                                context,
                                'Products',
                                'المنتجات',
                              ),
                              'locations' => accountText(
                                context,
                                'Locations',
                                'المواقع',
                              ),
                              'staff' => accountText(
                                context,
                                'Staff',
                                'الفريق',
                              ),
                              'available_units' => accountText(
                                context,
                                'Available units',
                                'الوحدات المتاحة',
                              ),
                              _ => accountText(context, 'Orders', 'الطلبات'),
                            }),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 20),
        for (final route in <(String, String, String, IconData)>[
          if (widget.access.role != 'cashier') ...[
            ('/inventory', 'Inventory', 'المخزون', Icons.inventory_2_outlined),
            ('/shelves', 'Smart Shelves', 'الأرفف الذكية', Icons.shelves),
          ],
          if (['owner', 'pharmacist'].contains(widget.access.role)) ...[
            (
              '/catalog',
              'Product Catalog',
              'كتالوج المنتجات',
              Icons.medication_outlined,
            ),
            (
              '/suppliers',
              'Suppliers and purchases',
              'الموردون والمشتريات',
              Icons.local_shipping_outlined,
            ),
          ],
          if (widget.access.canProvisionStaff)
            (
              '/staff',
              'Staff accounts',
              'حسابات الفريق',
              Icons.groups_outlined,
            ),
        ])
          PharmaGlassCard(
            child: ListTile(
              leading: PharmaIcon(route.$4),
              title: Text(accountText(context, route.$2, route.$3)),
              trailing: const PharmaIcon(Icons.arrow_forward),
              onTap: () => context.go(
                '${route.$1}?pharmacy=${widget.access.pharmacyId}',
              ),
            ),
          ),
        if (widget.access.role == 'owner')
          OutlinedButton.icon(
            onPressed: () async {
              final saved = await showGreenCareDialog<bool>(
                context: context,
                builder: (_) => _LocationDialog(
                  client: widget.client,
                  pharmacyId: widget.access.pharmacyId,
                ),
              );
              if (saved == true && mounted) setState(_load);
            },
            icon: const PharmaIcon(Icons.add_location_alt_outlined),
            label: Text(
              accountText(
                context,
                'Add pharmacy / warehouse location',
                'إضافة موقع صيدلية / مخزن',
              ),
            ),
          ),
      ],
    ),
  );
}

class _LocationDialog extends StatefulWidget {
  const _LocationDialog({required this.client, required this.pharmacyId});
  final SupabaseClient client;
  final String pharmacyId;
  @override
  State<_LocationDialog> createState() => _LocationDialogState();
}

class _LocationDialogState extends State<_LocationDialog> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  String _type = 'store';
  bool _busy = false;
  bool _failed = false;
  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: AlertDialog(
      title: Text(
        accountText(context, 'Add stock location', 'إضافة موقع تخزين'),
      ),
      content: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_failed) _error(context),
            _field(context, _name, 'Location name', 'اسم الموقع'),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              icon: const PharmaIcon(Icons.keyboard_arrow_down),
              initialValue: _type,
              items: [
                DropdownMenuItem(
                  value: 'store',
                  child: Text(accountText(context, 'Pharmacy', 'صيدلية')),
                ),
                DropdownMenuItem(
                  value: 'warehouse',
                  child: Text(accountText(context, 'Warehouse', 'مخزن')),
                ),
              ],
              onChanged: _busy
                  ? null
                  : (value) => setState(() => _type = value!),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: Text(accountText(context, 'Cancel', 'إلغاء')),
        ),
        PharmaGlassButton(
          onPressed: _busy
              ? null
              : () async {
                  if (!_form.currentState!.validate()) return;
                  setState(() {
                    _busy = true;
                    _failed = false;
                  });
                  try {
                    await widget.client
                        .schema('greencare')
                        .rpc(
                          'save_stock_location',
                          params: {
                            'p_pharmacy_id': widget.pharmacyId,
                            'p_name': _name.text.trim(),
                            'p_type': _type,
                          },
                        );
                    if (context.mounted) Navigator.pop(context, true);
                  } on Exception {
                    if (mounted) {
                      setState(() {
                        _busy = false;
                        _failed = true;
                      });
                    }
                  }
                },
          child: Text(accountText(context, 'Save', 'حفظ')),
        ),
      ],
    ),
  );
}
