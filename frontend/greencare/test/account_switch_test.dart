import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:greencare/app/greencare_theme.dart';
import 'package:greencare/app/pharma_design.dart';
import 'package:greencare/app/pharma_icon.dart';
import 'package:greencare/features/accounts/data/secure_session_storage.dart';
import 'package:greencare/features/accounts/domain/account.dart';
import 'package:greencare/features/accounts/presentation/account_cubit.dart';
import 'package:greencare/features/accounts/presentation/account_runtime_app.dart';
import 'package:greencare/features/accounts/presentation/staff_switch_dialog.dart';
import 'package:greencare/l10n/app_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    for (final family in [
      'DMSans',
      'Manrope',
      'NotoSansArabic',
      'MaterialIcons',
    ]) {
      await (FontLoader(family)..addFont(
            rootBundle.load(
              family == 'MaterialIcons'
                  ? 'fonts/MaterialIcons-Regular.otf'
                  : 'assets/fonts/$family.ttf',
            ),
          ))
          .load();
    }
  });
  test('secure storage restores a session across instances and logout cannot be overtaken by a write', () async {
    final platform = _Storage();
    final first = SecureSessionStorage(
      host: 'test.supabase.co',
      storage: platform,
    );
    await first.initialize();
    final session = jsonEncode({
      'access_token': 'fictional-test-only',
      'refresh_token': 'not-a-credential',
    });
    platform.block = Completer<void>();
    final writing = first.persistSession(session);
    final removing = first.removePersistedSession();
    await Future<void>.delayed(Duration.zero);
    platform.block!.complete();
    await Future.wait([writing, removing]);
    expect(await first.hasAccessToken(), false);
    platform.block = null;
    await first.persistSession(session);
    final restarted = SecureSessionStorage(
      host: 'test.supabase.co',
      storage: platform,
    );
    await restarted.initialize();
    expect(await restarted.accessToken(), session);
    expect(
      await SecureSessionStorage(
        host: 'other.supabase.co',
        storage: platform,
      ).hasAccessToken(),
      false,
    );
    await restarted.removePersistedSession();
    expect(await first.hasAccessToken(), false);
  });
  test('restored session stays signed in, revocation is respected and restart retains biometric lock', () async {
    final accounts = _Accounts(), vault = _Vault();
    final first = AccountCubit(accounts, vault);
    await first.load(restore: true);
    expect(first.state.phase, AccountPhase.ready);
    await first.close();
    final restarted = AccountCubit(accounts, vault);
    await restarted.load(restore: true);
    expect(restarted.state.account!.userId, 'current');
    vault.enrolled = true;
    await restarted.load(restore: true);
    expect(restarted.state.phase, AccountPhase.ready);
    restarted.lock();
    expect(restarted.state.phase, AccountPhase.locked);
    accounts.events.add(null);
    await Future<void>.delayed(Duration.zero);
    expect(restarted.state.phase, AccountPhase.locked);
    await restarted.unlock();
    expect(restarted.state.phase, AccountPhase.ready);
    await restarted.signOut();
    expect(restarted.state.phase, AccountPhase.signedOut);
    expect(vault.enrolled, false);
    await restarted.close();
    final loggedOut = AccountCubit(accounts, vault);
    await loggedOut.load(restore: true);
    expect(loggedOut.state.phase, AccountPhase.signedOut);
    await loggedOut.close();
    await accounts.events.close();
  });
  test('failed staff password preserves current identity; success clears old biometrics and reloads permissions', () async {
    final accounts = _Accounts(), vault = _Vault()..enrolled = true;
    final cubit = AccountCubit(accounts, vault);
    addTearDown(cubit.close);
    addTearDown(accounts.events.close);
    await cubit.load();
    expect(
      await cubit.switchStaff(accounts, 'tenant', _Accounts.target, 'wrong'),
      false,
    );
    expect(cubit.state.account!.userId, 'current');
    expect(vault.enrolled, true);
    expect(
      await cubit.switchStaff(
        accounts,
        'tenant',
        _Accounts.target,
        'valid-test-password',
      ),
      true,
    );
    expect(cubit.state.account!.userId, 'second');
    expect(cubit.state.account!.memberships.single.role, 'cashier');
    expect(vault.enrolled, false);
    expect(accounts.lastPharmacy, 'tenant');
    expect(cubit.state.busy, false);
  });
  test(
    'switching fails closed if the previous biometric cache cannot be cleared',
    () async {
      final accounts = _Accounts(), vault = _Vault()..failClear = true;
      final cubit = AccountCubit(accounts, vault);
      addTearDown(cubit.close);
      addTearDown(accounts.events.close);
      await cubit.load();
      expect(
        await cubit.switchStaff(
          accounts,
          'tenant',
          _Accounts.target,
          'valid-test-password',
        ),
        false,
      );
      expect(accounts.hasSession, false);
      expect(cubit.state.account, isNull);
      expect(cubit.state.phase, AccountPhase.signedOut);
    },
  );
  test('an old pending account load cannot restore the previous employee after switching', () async {
    final actual = _Accounts();
    final cubit = AccountCubit(actual, _Vault());
    addTearDown(cubit.close);
    addTearDown(actual.events.close);
    await cubit.load();
    final previous = cubit.state.account!;
    actual.pending = Completer<AccountInfo>();
    final pending = actual.pending!;
    final slow = cubit.load();
    await Future<void>.delayed(Duration.zero);
    actual.pending = null;
    await cubit.switchStaff(
      actual,
      'tenant',
      _Accounts.target,
      'valid-test-password',
    );
    pending.complete(previous);
    await slow;
    expect(cubit.state.account!.userId, 'second');
    expect(cubit.state.busy, false);
  });
  testWidgets(
    'theme icon changes between the sun and moon and respects reduced motion',
    (tester) async {
      for (final dark in [false, true]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: GreenCareTheme.create(
              dark ? Brightness.dark : Brightness.light,
            ),
            home: const MediaQuery(
              data: MediaQueryData(disableAnimations: true),
              child: Center(child: PharmaThemeIcon()),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          tester.widget<Icon>(find.byType(Icon)).icon,
          dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
        );
        expect(
          tester
              .widget<AnimatedSwitcher>(find.byType(AnimatedSwitcher))
              .duration,
          Duration.zero,
        );
      }
    },
  );
  testWidgets(
    'Google sign-in and linking use the official mark instead of the user image',
    (tester) async {
      final accounts = _Accounts()..signedIn = false;
      final cubit = AccountCubit(accounts, _Vault());
      addTearDown(cubit.close);
      addTearDown(accounts.events.close);
      await cubit.load();
      for (final brightness in [Brightness.light, Brightness.dark]) {
        await tester.pumpWidget(
          BlocProvider.value(
            value: cubit,
            child: MaterialApp(
              theme: GreenCareTheme.create(brightness),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const AccountLoginPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final googleButton = find.ancestor(
          of: find.text('Continue with Google'),
          matching: find.byType(OutlinedButton),
        );
        expect(googleButton, findsOneWidget);
        final images = tester.widgetList<Image>(
          find.descendant(of: googleButton, matching: find.byType(Image)),
        );
        expect(
          (images.single.image as AssetImage).assetName,
          'assets/brand/google-g.png',
        );
        expect(tester.takeException(), isNull);
      }
    },
  );
  for (final ar in [false, true]) {
    for (final dark in [false, true]) {
      testWidgets(
        'staff picker ${ar ? 'ar' : 'en'} ${dark ? 'dark' : 'light'} searches, verifies and switches on mobile',
        (tester) async {
          tester.view.physicalSize = const Size(390, 844);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final accounts = _Accounts();
          final cubit = AccountCubit(accounts, _Vault());
          addTearDown(cubit.close);
          addTearDown(accounts.events.close);
          final boundary = GlobalKey();
          await cubit.load();
          await tester.pumpWidget(
            RepaintBoundary(
              key: boundary,
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                locale: Locale(ar ? 'ar' : 'en'),
                theme: GreenCareTheme.create(
                  dark ? Brightness.dark : Brightness.light,
                ),
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                builder: (context, child) => PharmaBackground(child: child!),
                home: Builder(
                  builder: (context) => Center(
                    child: TextButton(
                      onPressed: () => showDialog<bool>(
                        context: context,
                        barrierDismissible: false,
                        builder: (_) => StaffSwitchDialog(
                          repository: accounts,
                          cubit: cubit,
                          pharmacyId: 'tenant',
                          currentUserId: 'current',
                        ),
                      ),
                      child: const Text('Open'),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.tap(find.text('Open'));
          await tester.pumpAndSettle();
          expect(find.text('fixture_current'), findsOneWidget);
          await tester.enterText(find.byType(TextFormField), 'second');
          await tester.pumpAndSettle();
          expect(find.text('fixture_current'), findsNothing);
          if (const bool.fromEnvironment('PHARMA_CAPTURE_ACCOUNTS')) {
            await tester.runAsync(() async {
              final context = tester.element(find.byType(MaterialApp));
              for (final image in tester.widgetList<Image>(
                find.byType(Image),
              )) {
                await precacheImage(image.image, context);
              }
            });
            await tester.pumpAndSettle();
            await tester.runAsync(() async {
              final picture =
                  await (boundary.currentContext!.findRenderObject()!
                          as RenderRepaintBoundary)
                      .toImage();
              final bytes = await picture.toByteData(
                format: ui.ImageByteFormat.png,
              );
              final file = File(
                '../../docs/visual-verification/accounts-2026-12-22/switch-390-${ar ? 'ar' : 'en'}-${dark ? 'dark' : 'light'}.png',
              );
              await file.parent.create(recursive: true);
              await file.writeAsBytes(bytes!.buffer.asUint8List());
              picture.dispose();
            });
          }
          await tester.tap(find.text('fixture_second'));
          await tester.pumpAndSettle();
          await tester.enterText(find.byType(TextFormField), 'wrong');
          await tester.tap(
            find.widgetWithText(
              PharmaGlassButton,
              ar ? 'تبديل المستخدم' : 'Switch user',
            ),
          );
          await tester.pumpAndSettle();
          expect(find.byType(StaffSwitchDialog), findsOneWidget);
          expect(
            tester
                .widget<TextFormField>(find.byType(TextFormField))
                .controller!
                .text,
            isEmpty,
          );
          await tester.enterText(
            find.byType(TextFormField),
            'valid-test-password',
          );
          await tester.tap(
            find.widgetWithText(
              PharmaGlassButton,
              ar ? 'تبديل المستخدم' : 'Switch user',
            ),
          );
          await tester.pumpAndSettle();
          expect(find.byType(StaffSwitchDialog), findsNothing);
          expect(cubit.state.account!.userId, 'second');
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}

class _Storage extends FlutterSecureStorage {
  final values = <String, String>{};
  Completer<void>? block;
  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => values[key];
  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (block != null) await block!.future;
    values[key] = value!;
  }

  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    values.remove(key);
  }
}

class _Accounts implements AccountRepository, StaffSwitchRepository {
  static const target = StaffIdentity(
    userId: 'second',
    username: 'fixture_second',
    role: 'cashier',
  );
  final events = StreamController<void>.broadcast();
  bool signedIn = true;
  String userId = 'current', lastPharmacy = '';
  Completer<AccountInfo>? pending;
  @override
  bool get hasSession => signedIn;
  @override
  Stream<void> get sessionChanges => events.stream;
  @override
  Future<AccountInfo> load() async => pending != null
      ? pending!.future
      : AccountInfo(
          userId: userId,
          username: 'fixture_$userId',
          active: true,
          passwordChangeRequired: false,
          isPlatformAdmin: false,
          memberships: [
            PharmacyAccess(
              pharmacyId: 'tenant',
              name: 'Fixture pharmacy',
              role: userId == 'current' ? 'owner' : 'cashier',
            ),
          ],
        );
  @override
  Future<void> signOut() async {
    signedIn = false;
  }

  @override
  Future<void> signIn(String username, String password) async {
    signedIn = true;
  }

  @override
  Future<void> google({bool link = false}) async {}
  @override
  Future<void> changePassword(String oldPassword, String newPassword) async {}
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
  @override
  Future<List<StaffIdentity>> staffDirectory(String pharmacyId) async => [
    const StaffIdentity(
      userId: 'current',
      username: 'fixture_current',
      role: 'owner',
    ),
    target,
  ];
  @override
  Future<void> switchStaff(
    String pharmacyId,
    StaffIdentity target,
    String password,
  ) async {
    if (password != 'valid-test-password') {
      throw const AuthException('invalid_credentials');
    }
    lastPharmacy = pharmacyId;
    userId = target.userId;
    signedIn = true;
  }
}

class _Vault implements BiometricSessionVault {
  bool enrolled = false, failClear = false;
  @override
  Future<bool> supported() async => true;
  @override
  Future<bool> enabled() async => enrolled;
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
    if (failClear) throw const FormatException('fixture failure');
    enrolled = false;
  }
}
