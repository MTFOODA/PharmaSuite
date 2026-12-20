import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/account.dart';

/// Supabase Auth وحده يتحقق من الأسرار؛ لا توجد كلمة مرور افتراضية أو مفتاح خدمة في التطبيق.
class SupabaseAccountRepository implements AccountRepository {
  SupabaseAccountRepository(this.client);
  final SupabaseClient client;
  @override
  bool get hasSession => client.auth.currentSession != null;
  @override
  Stream<void> get sessionChanges => client.auth.onAuthStateChange.map((_) {});
  @override
  Future<AccountInfo> load() async => AccountInfo.fromJson(
    Map<String, dynamic>.from(
      await client.schema('greencare').rpc('account_context') as Map,
    ),
  );

  @override
  Future<void> signIn(String username, String password) async {
    final result = await client.functions.invoke(
      'account-login',
      body: {'username': username.trim().toLowerCase(), 'password': password},
    );
    final token = (result.data as Map?)?['refresh_token'];
    if (token is! String) throw const AuthException('invalid_credentials');
    // setSession يمر على خدمة Auth ويعتمد جلسة صالحة؛ لا نبني JWT أو نصطنع دوراً.
    await client.auth.setSession(token);
  }

  String get _callback => kIsWeb
      ? '${Uri.base.origin}/auth/callback'
      : 'io.pharmasuite.app://login-callback';
  @override
  Future<void> google({bool link = false}) async {
    if (link) {
      await client.auth.linkIdentity(
        OAuthProvider.google,
        redirectTo: _callback,
      );
    } else {
      await client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: _callback,
      );
    }
  }

  @override
  Future<void> changePassword(String oldPassword, String newPassword) async {
    await client.functions.invoke(
      'account-admin',
      body: {
        'action': 'change_password',
        'old_password': oldPassword,
        'new_password': newPassword,
      },
    );
  }

  @override
  Future<void> signOut() => client.auth.signOut(scope: SignOutScope.local);
  @override
  Future<void> provision({
    required String requestId,
    required String username,
    required String email,
    required String password,
    required String role,
    String? pharmacyId,
    String? pharmacyName,
  }) async {
    await client.functions.invoke(
      'account-admin',
      body: {
        'action': 'provision',
        'request_id': requestId,
        'username': username.trim().toLowerCase(),
        'email': email.trim().toLowerCase(),
        'password': password,
        'role': role,
        'pharmacy_id': pharmacyId,
        'pharmacy_name': pharmacyName?.trim(),
      },
    );
  }
}
