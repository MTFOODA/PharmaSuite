import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:greencare/app/greencare_theme.dart';
import 'package:greencare/features/accounts/domain/account.dart';
import 'package:greencare/features/accounts/presentation/account_cubit.dart';
import 'package:greencare/features/accounts/presentation/account_runtime_app.dart';
import 'package:greencare/features/catalog/domain/catalog.dart';
import 'package:greencare/features/catalog/domain/global_catalog_repository.dart';
import 'package:greencare/l10n/app_localizations.dart';
import 'package:greencare/features/storefront/domain/storefront.dart';
import 'package:greencare/features/storefront/presentation/storefront_page.dart';

void main() {
  testWidgets(
    'an identity change recreates the active account page and sign-out removes it',
    (tester) async {
      final repository = _Accounts()..signedIn = true;
      final client = (await tester.runAsync(
        () async => SupabaseClient(
          'https://fixture.supabase.co',
          'fixture-publishable',
          authOptions: const AuthClientOptions(autoRefreshToken: false),
        ),
      ))!;
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.runAsync(() async {
          await repository.dispose();
          await client.dispose();
        });
      });
      await tester.pumpWidget(
        AccountRuntimeApp(
          client: client,
          catalog: _Catalog(),
          repository: repository,
          vault: _Vault(),
          locale: const Locale('en'),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('account-page-fixture-id')),
        findsOneWidget,
      );
      repository.identity = 'fixture-second';
      repository.events.add(null);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('account-page-fixture-id')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('account-page-fixture-second')),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Sign out'));
      await tester.pumpAndSettle();
      expect(find.byType(AccountLoginPage), findsOneWidget);
      expect(
        find.byKey(const ValueKey('account-page-fixture-second')),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    },
  );
  test('refresh events cannot bypass a biometric lock; failed password keeps it locked', () async {
    final repository = _Accounts()..signedIn = true;
    final vault = _Vault()..enrolled = true;
    final cubit = AccountCubit(repository, vault);
    addTearDown(repository.dispose);
    addTearDown(cubit.close);
    await cubit.load();
    cubit.lock();
    repository.events.add(null);
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state.phase, AccountPhase.locked);
    repository.failPassword = true;
    expect(await cubit.signIn('fixture', 'wrong'), isFalse);
    expect(cubit.state.phase, AccountPhase.locked);
    expect(cubit.state.account, isNull);
  });
  test(
    'Google sign-in removes the old in-memory session before opening OAuth',
    () async {
      final repository = _Accounts()..signedIn = true;
      final vault = _Vault()..enrolled = true;
      final cubit = AccountCubit(repository, vault);
      addTearDown(repository.dispose);
      addTearDown(cubit.close);
      await cubit.load();
      cubit.lock();
      await cubit.google();
      expect(repository.signedOutBeforeGoogle, isTrue);
      expect(cubit.state.phase, AccountPhase.signedOut);
    },
  );
  test('old-password failure cannot activate management; success clears biometric cache', () async {
    final repository = _Accounts()
      ..signedIn = true
      ..needsChange = true;
    final vault = _Vault()..enrolled = true;
    final cubit = AccountCubit(repository, vault);
    addTearDown(repository.dispose);
    addTearDown(cubit.close);
    await cubit.load();
    repository.failPassword = true;
    expect(
      await cubit.changePassword('bad', 'Fixture-new-only-2026!'),
      isFalse,
    );
    expect(cubit.state.account!.passwordChangeRequired, isTrue);
    expect(vault.enrolled, isTrue);
    repository.failPassword = false;
    expect(
      await cubit.changePassword('Fixture-old-only', 'Fixture-new-only-2026!'),
      isTrue,
    );
    expect(cubit.state.account!.passwordChangeRequired, isFalse);
    expect(vault.enrolled, isFalse);
  });
  test(
    'sign-out revokes the server session even if secure storage fails',
    () async {
      final repository = _Accounts()..signedIn = true;
      final vault = _Vault()..failClear = true;
      final cubit = AccountCubit(repository, vault);
      addTearDown(repository.dispose);
      addTearDown(cubit.close);
      await cubit.load();
      expect(await cubit.signOut(), isTrue);
      expect(repository.hasSession, isFalse);
      expect(cubit.state.phase, AccountPhase.signedOut);
    },
  );
  testWidgets('Arabic mobile sign-in submits once and clears the password', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repository = _Accounts();
    final cubit = AccountCubit(repository, _Vault());
    addTearDown(repository.dispose);
    addTearDown(cubit.close);
    await cubit.load();
    await tester.pumpWidget(
      BlocProvider.value(
        value: cubit,
        child: MaterialApp(
          locale: const Locale('ar'),
          theme: GreenCareTheme.create(Brightness.light),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const AccountLoginPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'fixture');
    await tester.enterText(
      find.byType(TextFormField).last,
      'Fixture-password-only',
    );
    await tester.ensureVisible(find.text('تسجيل الدخول'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('تسجيل الدخول'));
    await tester.pumpAndSettle();
    expect(repository.signIns, 1);
    expect(
      tester
          .widget<TextFormField>(find.byType(TextFormField).last)
          .controller!
          .text,
      isEmpty,
    );
    expect(tester.takeException(), isNull);
  });
  testWidgets('a direct admin route cannot escape mandatory password change', (
    tester,
  ) async {
    final repository = _Accounts()
      ..signedIn = true
      ..needsChange = true
      ..admin = true;
    final client = (await tester.runAsync(
      () async => SupabaseClient(
        'https://fixture.supabase.co',
        'fixture-publishable',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
      ),
    ))!;
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(() async {
        await repository.dispose();
        await client.dispose();
      });
    });
    await tester.pumpWidget(
      AccountRuntimeApp(
        client: client,
        catalog: _Catalog(),
        repository: repository,
        vault: _Vault(),
        locale: const Locale('en'),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Change the temporary password before using management features.',
      ),
      findsOneWidget,
    );
    GoRouter.of(tester.element(find.byType(AccountSecurityPage))).go('/admin');
    await tester.pumpAndSettle();
    expect(find.byType(AccountSecurityPage), findsOneWidget);
    expect(find.text('Add pharmacy and owner'), findsNothing);
    GoRouter.of(tester.element(find.byType(AccountSecurityPage))).go('/shop');
    await tester.pumpAndSettle();
    expect(find.byType(AccountSecurityPage), findsOneWidget);
    expect(find.byType(StorefrontPage), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('ordinary accounts cannot open platform administration', (
    tester,
  ) async {
    final repository = _Accounts()..signedIn = true;
    final client = (await tester.runAsync(
      () async => SupabaseClient(
        'https://fixture.supabase.co',
        'fixture-publishable',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
      ),
    ))!;
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(() async {
        await repository.dispose();
        await client.dispose();
      });
    });
    await tester.pumpWidget(
      AccountRuntimeApp(
        client: client,
        catalog: _Catalog(),
        repository: repository,
        vault: _Vault(),
        locale: const Locale('en'),
      ),
    );
    await tester.pumpAndSettle();
    final context = tester.element(find.text('Hello fixture'));
    GoRouter.of(context).go('/admin');
    await tester.pumpAndSettle();
    expect(find.text('Platform administration'), findsNothing);
    expect(find.text('Hello fixture'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'admin can visit the customer shop and return without changing identity',
    (tester) async {
      final repository = _Accounts()
        ..signedIn = true
        ..admin = true;
      final client = (await tester.runAsync(
        () async => SupabaseClient(
          'https://fixture.supabase.co',
          'fixture-publishable',
          authOptions: const AuthClientOptions(autoRefreshToken: false),
        ),
      ))!;
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.runAsync(() async {
          await repository.dispose();
          await client.dispose();
        });
      });
      await tester.pumpWidget(
        AccountRuntimeApp(
          client: client,
          catalog: _Catalog(),
          repository: repository,
          vault: _Vault(),
          locale: const Locale('en'),
          storefront: _Shop(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('View as customer'));
      await tester.pumpAndSettle();
      expect(find.byType(StorefrontPage), findsOneWidget);
      expect(find.text('Platform administration'), findsNothing);
      expect(repository.admin, isTrue);
      expect(repository.hasSession, isTrue);
      await tester.tap(find.text('Back to workspace'));
      await tester.pumpAndSettle();
      expect(find.text('Platform administration'), findsOneWidget);
      expect(repository.signIns, 0);
      expect(tester.takeException(), isNull);
    },
  );
}

class _Shop implements StorefrontRepository {
  @override
  Future<List<ShopPharmacy>> pharmacies() async => [];
  @override
  Future<List<StorefrontProduct>> products(
    String pharmacyId, {
    String query = '',
    int offset = 0,
  }) async => [];
}

class _Accounts implements AccountRepository {
  final events = StreamController<void>.broadcast();
  bool signedIn = false,
      needsChange = false,
      admin = false,
      failPassword = false,
      signedOutBeforeGoogle = false;
  int signIns = 0;
  String identity = 'fixture-id';
  @override
  bool get hasSession => signedIn;
  @override
  Stream<void> get sessionChanges => events.stream;
  @override
  Future<AccountInfo> load() async => AccountInfo(
    userId: identity,
    username: 'fixture',
    active: true,
    passwordChangeRequired: needsChange,
    isPlatformAdmin: admin,
    memberships: const [],
  );
  @override
  Future<void> signIn(String username, String password) async {
    signIns++;
    if (failPassword) throw const FormatException('Fixture rejection');
    signedIn = true;
  }

  @override
  Future<void> google({bool link = false}) async {
    signedOutBeforeGoogle = !signedIn;
  }

  @override
  Future<void> changePassword(String oldPassword, String newPassword) async {
    if (failPassword) throw const FormatException('Fixture rejection');
    needsChange = false;
  }

  @override
  Future<void> signOut() async {
    signedIn = false;
  }

  @override
  Future<void> provision({
    required String requestId,
    required String username,
    required String email,
    required String password,
    required String role,
    String? pharmacyId,
    String? pharmacyName,
  }) async {}
  Future<void> dispose() => events.close();
}

class _Vault implements BiometricSessionVault {
  bool enrolled = false, failClear = false;
  @override
  Future<bool> enabled() async => enrolled;
  @override
  Future<bool> supported() async => true;
  @override
  Future<void> enroll() async {
    enrolled = true;
  }

  @override
  Future<void> unlock() async {}
  @override
  Future<void> refresh() async {}
  @override
  Future<void> clear() async {
    if (failClear) throw const FormatException('Fixture storage error');
    enrolled = false;
  }
}

class _Catalog implements GlobalCatalogRepository {
  @override
  List<String> get supportedProductKinds => ['other'];
  @override
  Future<List<GlobalCatalogProduct>> searchGlobalCatalog({
    required String pharmacyId,
    String? query,
    String? barcode,
    String? productKind,
    String? providerId,
    int limit = 50,
    int offset = 0,
  }) async => [];
  @override
  Future<CatalogProduct> selectGlobalProduct({
    required String pharmacyId,
    required String globalProductId,
    String? categoryId,
    required String sellingPrice,
    String? purchaseCost,
    int minimumStock = 0,
  }) => throw UnimplementedError();
}
