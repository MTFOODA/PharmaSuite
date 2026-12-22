import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/account.dart';

/// خزنة Android ببصمة قوية؛ تحفظ رمز التجديد فقط وتعيد التحقق من الخادم عند الاستعادة.
class AndroidBiometricSessionVault implements BiometricSessionVault {
  AndroidBiometricSessionVault(this.client);
  final SupabaseClient client;
  final _local = LocalAuthentication();
  static const _preference = FlutterSecureStorage();
  static const _vault = FlutterSecureStorage(
    aOptions: AndroidOptions.biometric(
      enforceBiometrics: true,
      biometricType: AndroidBiometricType.strongBiometricOnly,
      biometricPromptTitle: 'PharmaSuite',
    ),
  );
  static const _enabledKey = 'pharmasuite.biometric.user';
  static const _tokenKey = 'pharmasuite.biometric.session';
  bool _writing = false;
  @override
  Future<bool> supported() async =>
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android &&
      await _local.canCheckBiometrics &&
      (await _local.getAvailableBiometrics()).isNotEmpty;
  @override
  Future<bool> enabled() async =>
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android &&
      await _preference.read(key: _enabledKey) != null;
  @override
  Future<void> enroll() async {
    if (!await supported() || client.auth.currentSession == null) {
      throw const AuthException('biometrics_unavailable');
    }
    if (!await _local.authenticate(
      localizedReason: 'PharmaSuite',
      biometricOnly: true,
    )) {
      throw const AuthException('biometrics_cancelled');
    }
    await _save();
    await _preference.write(
      key: _enabledKey,
      value: client.auth.currentUser!.id,
    );
  }

  Future<void> _save() async {
    final session = client.auth.currentSession;
    if (session?.refreshToken == null) {
      throw const AuthException('session_missing');
    }
    await _vault.write(
      key: _tokenKey,
      value: jsonEncode({
        'user_id': session!.user.id,
        'refresh_token': session.refreshToken,
      }),
    );
  }

  @override
  Future<void> unlock() async {
    if (!await enabled()) throw const AuthException('biometrics_unavailable');
    final raw = await _vault.read(key: _tokenKey);
    if (raw == null) throw const AuthException('session_missing');
    final saved = jsonDecode(raw) as Map;
    // SDK قد يجدد الجلسة المحفوظة أثناء القفل؛ لا نعيد استعمال رمز تجديد قديم بعد دورانه.
    final user = client.auth.currentUser?.id == saved['user_id']
        ? (await client.auth.getUser()).user
        : (await client.auth.setSession(saved['refresh_token'] as String)).user;
    if (user?.id != saved['user_id']) {
      await clear();
      await client.auth.signOut(scope: SignOutScope.local);
      throw const AuthException('session_mismatch');
    }
    await _save();
  }

  @override
  Future<void> refresh() async {
    if (_writing || !await enabled()) return;
    if (await _preference.read(key: _enabledKey) !=
        client.auth.currentUser?.id) {
      // تغيير الهوية لا يرث بصمة الحساب السابق على نفس الجهاز.
      await clear();
      return;
    }
    _writing = true;
    try {
      await _save();
    } finally {
      _writing = false;
    }
  }

  @override
  Future<void> clear() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _vault.delete(key: _tokenKey);
    } finally {
      await _preference.delete(key: _enabledKey);
    }
  }
}
