import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:greencare/features/accounts/data/supabase_account_repository.dart';
import 'package:greencare/features/accounts/domain/account.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// رموز اختبار شكلية فقط لشبكة SDK الوهمية؛ لا أسرار أو حسابات مستضافة.
String _token(String id) {
  String part(Object value) =>
      base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');
  final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
  return '${part({'alg': 'HS256', 'typ': 'JWT'})}.${part({'sub': id, 'iat': now, 'exp': now + 3600})}.Zml4dHVyZQ';
}

Map<String, dynamic> _user(String id) => {
  'id': id,
  'app_metadata': <String, dynamic>{},
  'user_metadata': <String, dynamic>{},
  'aud': 'authenticated',
  'created_at': '2026-01-01T00:00:00Z',
};
Map<String, dynamic> _session(String id) => {
  'access_token': _token(id),
  'refresh_token': 'fixture-refresh-$id',
  'token_type': 'bearer',
  'expires_in': 3600,
  'user': _user(id),
};

void main() {
  const target = StaffIdentity(
    userId: 'second',
    username: 'fixture_staff',
    role: 'cashier',
  );
  for (final accepted in [false, true]) {
    test(
      'real repository ${accepted ? 'installs the new SDK session and revokes only the prior device session' : 'keeps the prior SDK session after password rejection'}',
      () async {
        final calls = <http.Request>[];
        final initial = _session('first');
        final client = SupabaseClient(
          'https://fixture.supabase.co',
          'fixture-key',
          authOptions: const AuthClientOptions(autoRefreshToken: false),
          httpClient: MockClient((request) async {
            calls.add(request);
            if (request.url.path.endsWith('/account-login')) {
              final body = jsonDecode(request.body) as Map;
              expect(body['pharmacy_id'], 'tenant');
              expect(body['target_user_id'], 'second');
              expect(
                request.headers['Authorization'] ??
                    request.headers['authorization'],
                'Bearer ${initial['access_token']}',
              );
              return http.Response(
                jsonEncode(
                  accepted
                      ? {..._session('second'), 'user_id': 'second'}
                      : {'error': 'invalid_credentials'},
                ),
                accepted ? 200 : 401,
                headers: {'content-type': 'application/json'},
              );
            }
            if (request.url.path == '/auth/v1/user') {
              return http.Response(jsonEncode(_user('second')), 200);
            }
            if (request.url.path == '/auth/v1/logout') {
              return http.Response('{}', 200);
            }
            throw StateError('Unexpected fixture request: ${request.url.path}');
          }),
        );
        addTearDown(client.dispose);
        await client.auth.setInitialSession(jsonEncode(initial));
        final repository = SupabaseAccountRepository(client);
        if (accepted) {
          await repository.switchStaff('tenant', target, 'fixture-password');
          expect(client.auth.currentUser!.id, 'second');
          final logout = calls.singleWhere(
            (r) => r.url.path == '/auth/v1/logout',
          );
          expect(logout.url.queryParameters['scope'], 'local');
          final oldToken =
              logout.headers['Authorization'] ??
              logout.headers['authorization'];
          expect(oldToken, 'Bearer ${initial['access_token']}');
          expect(
            oldToken,
            isNot('Bearer ${client.auth.currentSession!.accessToken}'),
          );
        } else {
          await expectLater(
            repository.switchStaff('tenant', target, 'wrong'),
            throwsA(isA<FunctionException>()),
          );
          expect(client.auth.currentUser!.id, 'first');
          expect(calls.any((r) => r.url.path == '/auth/v1/logout'), false);
        }
      },
    );
  }
}
