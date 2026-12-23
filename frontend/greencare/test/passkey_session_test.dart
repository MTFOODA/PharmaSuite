// These ceremonies use fictional bytes and mocked Auth HTTP, never hosted accounts.
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:greencare/features/accounts/data/passkey_session_vault.dart';
import 'package:greencare/features/accounts/data/supabase_account_repository.dart';
import 'package:greencare/features/accounts/presentation/account_cubit.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:passkeys/authenticator.dart';
import 'package:passkeys/types.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SupabaseClient client;
  late _Authenticator platform;
  late SupabasePasskeySessionVault vault;
  final paths = <String>[];
  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    paths.clear();
    platform = _Authenticator();
    client = SupabaseClient(
      'https://fixture.supabase.co',
      'fixture-key',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((request) async {
        final path = request.url.path;
        paths.add(path);
        Object data = {};
        if (path.endsWith('/registration/options')) {
          data = {
            'challenge_id': 'register-test',
            'expires_at': 1893456000,
            'options': {
              'challenge': 'Zml4dHVyZQ',
              'rp': {'id': 'fixture.test', 'name': 'Fixture'},
              'user': {
                'id': 'dXNlcg',
                'name': 'fixture',
                'displayName': 'Fixture',
              },
              'pubKeyCredParams': [
                {'type': 'public-key', 'alg': -7},
              ],
              'excludeCredentials': [],
              'authenticatorSelection': {'userVerification': 'preferred'},
            },
          };
        }
        if (path.endsWith('/registration/verify')) {
          data = {
            'id': 'registered-key',
            'friendly_name': 'Fixture',
            'created_at': '2026-01-01T00:00:00Z',
          };
        }
        if (path.endsWith('/authentication/options')) {
          data = {
            'challenge_id': 'new-login-test',
            'expires_at': 1893456000,
            'options': {
              'challenge': 'Zml4dHVyZQ',
              'rpId': 'fixture.test',
              'userVerification': 'preferred',
              'allowCredentials': [],
            },
          };
        }
        if (path.endsWith('/authentication/verify')) {
          final body = jsonDecode(request.body) as Map;
          expect(body['challenge_id'], 'new-login-test');
          data = _session();
        }
        if (path.endsWith('/account_context')) {
          data = {
            'user_id': 'user',
            'username': 'fixture',
            'active': true,
            'password_change_required': false,
            'is_platform_admin': false,
            'memberships': [],
          };
        }
        return http.Response(
          jsonEncode(data),
          200,
          headers: {'content-type': 'application/json'},
          request: request,
        );
      }),
    );
    await client.auth.setInitialSession(jsonEncode(_session()));
    vault = SupabasePasskeySessionVault(
      client,
      projectHost: 'fixture.supabase.co',
      authenticator: platform,
      availability: () async => true,
    );
  });
  tearDown(() async {
    await client.dispose();
  });
  test('logout ends the session but preserves passkey; next sign-in obtains a fresh Auth session', () async {
    await vault.enroll();
    expect(await vault.enabled(), true);
    final cubit = AccountCubit(SupabaseAccountRepository(client), vault);
    addTearDown(cubit.close);
    await cubit.load(restore: true);
    expect(cubit.state.phase, AccountPhase.ready);
    await cubit.signOut();
    expect(client.auth.currentSession, isNull);
    expect(await vault.enabled(), true);
    expect(cubit.state.phase, AccountPhase.signedOut);
    expect(paths.where((p) => p.contains('registered-key')), isEmpty);
    await cubit.unlock();
    expect(client.auth.currentUser?.id, 'user');
    expect(cubit.state.phase, AccountPhase.ready);
    expect(platform.authentications, 1);
    expect(paths.where((p) => p.endsWith('/authentication/verify')).length, 1);
  });
  test(
    'cancelled ceremony never calls verification or creates a session',
    () async {
      await vault.enroll();
      await client.auth.signOut(scope: SignOutScope.local);
      platform.cancel = true;
      await expectLater(vault.unlock(), throwsA(isA<PlatformException>()));
      expect(client.auth.currentSession, isNull);
      expect(await vault.enabled(), true);
      expect(paths.where((p) => p.endsWith('/authentication/verify')), isEmpty);
    },
  );
  test(
    'disabling enrollment explicitly revokes the server credential',
    () async {
      await vault.enroll();
      await vault.clear();
      expect(await vault.enabled(), false);
      expect(paths.last, '/auth/v1/passkeys/registered-key');
    },
  );
  test(
    'shared-device enrollment and revocation stay account-specific',
    () async {
      await vault.enroll();
      await client.auth.setInitialSession(jsonEncode(_session('second')));
      expect(await vault.enabled(), false);
      await vault.enroll();
      await client.auth.setInitialSession(jsonEncode(_session()));
      expect(await vault.enabled(), true);
      await vault.clear();
      expect(await vault.enabled(), false);
      await client.auth.setInitialSession(jsonEncode(_session('second')));
      expect(await vault.enabled(), true);
    },
  );
}

Map<String, dynamic> _session([String userId = 'user']) => {
  'access_token': 'fictional-access-not-a-credential',
  'refresh_token': 'fictional-refresh',
  'token_type': 'bearer',
  'expires_in': 3600,
  'user': {
    'id': userId,
    'aud': 'authenticated',
    'created_at': '2026-01-01T00:00:00Z',
    'app_metadata': {},
    'user_metadata': {},
  },
};

class _Authenticator extends PasskeyAuthenticator {
  bool cancel = false;
  int authentications = 0;
  @override
  Future<RegisterResponseType> register(RegisterRequestType request) async {
    expect(request.authSelectionType!.userVerification, 'required');
    expect(request.authSelectionType!.requireResidentKey, true);
    return const RegisterResponseType(
      id: 'credential',
      rawId: 'Zml4dHVyZQ',
      clientDataJSON: 'Zml4dHVyZQ',
      attestationObject: 'Zml4dHVyZQ',
      transports: ['internal'],
    );
  }

  @override
  Future<AuthenticateResponseType> authenticate(
    AuthenticateRequestType request,
  ) async {
    authentications++;
    expect(request.userVerification, 'required');
    if (cancel) throw PlatformException(code: 'cancelled');
    return const AuthenticateResponseType(
      id: 'credential',
      rawId: 'Zml4dHVyZQ',
      clientDataJSON: 'Zml4dHVyZQ',
      authenticatorData: 'Zml4dHVyZQ',
      signature: 'Zml4dHVyZQ',
      userHandle: 'dXNlcg',
    );
  }
}
