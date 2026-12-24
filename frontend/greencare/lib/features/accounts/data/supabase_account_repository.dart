import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/account.dart';

/// Supabase Auth وحده يتحقق من الأسرار؛ لا توجد كلمة مرور افتراضية أو مفتاح خدمة في التطبيق.
class SupabaseAccountRepository
    implements AccountRepository, StaffSwitchRepository {
  SupabaseAccountRepository(this.client, {this.sessionStorage});
  final SupabaseClient client;
  final LocalStorage? sessionStorage;

  /// نجاح الدخول لا يسبق اكتمال الكتابة الآمنة؛ SDK يرسل أحداث الحفظ دون انتظارها.
  Future<void> _persist() async {
    final storage = sessionStorage;
    if (storage == null) return;
    final session = client.auth.currentSession;
    if (session == null) {
      await storage.removePersistedSession();
    } else {
      await storage.persistSession(jsonEncode(session.toJson()));
    }
  }

  @override
  bool get hasSession => client.auth.currentSession != null;
  @override
  Stream<void> get sessionChanges =>
      client.auth.onAuthStateChange.asyncMap((_) => _persist());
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
    await _persist();
  }

  @override
  Future<List<StaffIdentity>> staffDirectory(String pharmacyId) async {
    final rows =
        await client
                .schema('greencare')
                .rpc(
                  'staff_switch_directory',
                  params: {'p_pharmacy_id': pharmacyId},
                )
            as List;
    return rows
        .map(
          (row) =>
              StaffIdentity.fromJson(Map<String, dynamic>.from(row as Map)),
        )
        .toList(growable: false);
  }

  @override
  Future<void> switchStaff(
    String pharmacyId,
    StaffIdentity target,
    String password,
  ) async {
    final previous = client.auth.currentSession;
    if (previous == null) throw const AuthException('session_missing');
    final result = await client.functions.invoke(
      'account-login',
      body: {
        'username': target.username,
        'password': password,
        'pharmacy_id': pharmacyId,
        'target_user_id': target.userId,
      },
    );
    final data = result.data as Map?;
    if (data?['refresh_token'] is! String ||
        data?['access_token'] is! String ||
        data?['user_id'] != target.userId) {
      throw const AuthException('invalid_credentials');
    }
    // Auth يتحقق من الرمز قبل استبدال الجلسة؛ كلمة المرور الخاطئة لا تُخرج المستخدم الحالي.
    final next = await client.auth.setSession(
      data!['refresh_token'] as String,
      accessToken: data['access_token'] as String,
    );
    await _persist();
    if (next.user?.id != target.userId) {
      await client.auth.signOut(scope: SignOutScope.local);
      await client.auth.setSession(
        previous.refreshToken!,
        accessToken: previous.accessToken,
      );
      throw const AuthException('session_mismatch');
    }
    if (previous.user.id != target.userId) {
      try {
        // نفس مسار SDK للخروج المحلي، باستخدام رمز الجلسة القديمة فقط؛ الأجهزة الأخرى تبقى متصلة.
        await client.auth.admin.signOut(
          previous.accessToken,
          scope: SignOutScope.local,
        );
      } on Exception {
        // الجلسة القديمة حُذفت من الجهاز بالفعل؛ فشل الشبكة لا يلغي هوية الموظف الجديد.
      }
    }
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
  Future<void> signOut() async {
    try {
      await client.auth.signOut(scope: SignOutScope.local);
    } finally {
      if (!hasSession) await _persist();
    }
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
