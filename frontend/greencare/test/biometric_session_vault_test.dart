import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:greencare/features/accounts/data/biometric_session_vault.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:local_auth/local_auth.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SupabaseClient client;
  late _Authentication authentication;
  late AndroidBiometricSessionVault vault;
  var requests = 0;
  setUp(() async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    FlutterSecureStorage.setMockInitialValues({
      'pharmasuite.biometric.user': 'fixture-id',
    });
    authentication = _Authentication();
    requests = 0;
    client = SupabaseClient(
      'https://fixture.supabase.co',
      'fixture-key',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((request) async {
        requests++;
        return http.Response(jsonEncode(_user('fixture-id')), 200);
      }),
    );
    await client.auth.setInitialSession(
      jsonEncode({
        'access_token': 'fixture-not-a-credential',
        'refresh_token': 'fixture-refresh',
        'token_type': 'bearer',
        'expires_in': 3600,
        'user': _user('fixture-id'),
      }),
    );
    vault = AndroidBiometricSessionVault(
      client,
      authentication: authentication,
    );
  });
  tearDown(() async {
    debugDefaultTargetPlatformOverride = null;
    await client.dispose();
  });
  test(
    'every unlock requests fresh biometrics before checking the server',
    () async {
      await vault.unlock();
      await vault.unlock();
      expect(authentication.prompts, 2);
      expect(requests, 2);
      expect(client.auth.currentUser?.id, 'fixture-id');
    },
  );
  test(
    'cancelled biometric prompt does not reach Auth or unlock the session',
    () async {
      authentication.accept = false;
      await expectLater(vault.unlock(), throwsA(isA<AuthException>()));
      expect(authentication.prompts, 1);
      expect(requests, 0);
      expect(await vault.enabled(), true);
      expect(client.auth.currentSession, isNotNull);
    },
  );
  test(
    'background refresh never prompts or writes a duplicate refresh token',
    () async {
      await vault.refresh();
      expect(authentication.prompts, 0);
      expect(
        await const FlutterSecureStorage().read(
          key: 'pharmasuite.biometric.session',
        ),
        isNull,
      );
    },
  );
  test('stale enrolled identity cannot unlock another account', () async {
    await const FlutterSecureStorage().write(
      key: 'pharmasuite.biometric.user',
      value: 'other-id',
    );
    await expectLater(vault.unlock(), throwsA(isA<AuthException>()));
    expect(authentication.prompts, 1);
    expect(requests, 0);
  });
}

Map<String, dynamic> _user(String id) => {
  'id': id,
  'aud': 'authenticated',
  'app_metadata': <String, dynamic>{},
  'user_metadata': <String, dynamic>{},
  'created_at': '2026-01-01T00:00:00Z',
};

class _Authentication extends LocalAuthentication {
  bool accept = true;
  int prompts = 0;
  @override
  Future<bool> authenticate({
    required String localizedReason,
    Iterable<dynamic> authMessages = const [],
    bool biometricOnly = false,
    bool sensitiveTransaction = true,
    bool persistAcrossBackgrounding = false,
  }) async {
    expect(biometricOnly, true);
    expect(sensitiveTransaction, true);
    expect(persistAcrossBackgrounding, false);
    prompts++;
    return accept;
  }
}
