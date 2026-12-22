import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/account.dart';

/// قفل محلي لجلسة محفوظة: كل فتح يحتاج بصمة جديدة، ولا نخزن رمز تجديد ثانياً.
/// خلط مخزن Android العادي والبيومتري في نفس المساحة كان يبدل خوارزمية المفاتيح.
class AndroidBiometricSessionVault implements BiometricSessionVault {
  AndroidBiometricSessionVault(
    this.client, {
    LocalAuthentication? authentication,
    FlutterSecureStorage? storage,
  }) : _local = authentication ?? LocalAuthentication(),
       _preference =
           storage ??
           const FlutterSecureStorage(
             aOptions: AndroidOptions(
               resetOnError: false,
               migrateWithBackup: true,
             ),
           );
  final SupabaseClient client;
  final LocalAuthentication _local;
  final FlutterSecureStorage _preference;
  static const _enabledKey = 'pharmasuite.biometric.user';
  static const _legacyTokenKey = 'pharmasuite.biometric.session';
  bool get _android =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<bool> supported() async =>
      _android &&
      await _local.canCheckBiometrics &&
      (await _local.getAvailableBiometrics()).isNotEmpty;
  @override
  Future<bool> enabled() async =>
      _android && await _preference.read(key: _enabledKey) != null;

  Future<void> _authenticate() async {
    // لا نعتبر فتح مخزن مشفر سابقاً إثبات حضور؛ نطلب تحقق النظام في كل محاولة.
    if (!await _local.authenticate(
      localizedReason: 'Unlock your PharmaSuite session / افتح جلستك بالبصمة',
      biometricOnly: true,
    )) {
      throw const AuthException('biometrics_cancelled');
    }
  }

  @override
  Future<void> enroll() async {
    if (!await supported() || client.auth.currentSession == null) {
      throw const AuthException('biometrics_unavailable');
    }
    final id = client.auth.currentUser!.id;
    await _authenticate();
    if (client.auth.currentUser?.id != id) {
      throw const AuthException('session_mismatch');
    }
    await _preference.write(key: _enabledKey, value: id);
    await _preference.delete(key: _legacyTokenKey);
  }

  @override
  Future<void> unlock() async {
    if (!_android) throw const AuthException('biometrics_unavailable');
    final id = await _preference.read(key: _enabledKey);
    if (id == null) throw const AuthException('biometrics_unavailable');
    await _authenticate();
    // الجلسة الأصلية يجددها SDK؛ إلغاء البصمة لا يقرأ هوية الخادم ولا يفتح المسارات.
    if (client.auth.currentUser?.id != id) {
      throw const AuthException('session_missing');
    }
    final user = (await client.auth.getUser().timeout(
      const Duration(seconds: 20),
    )).user;
    if (user?.id != id || client.auth.currentUser?.id != id) {
      throw const AuthException('session_mismatch');
    }
    await _preference.delete(key: _legacyTokenKey);
  }

  @override
  Future<void> refresh() async {
    if (!_android) return;
    final id = await _preference.read(key: _enabledKey);
    if (id != null && client.auth.currentUser?.id != id) await clear();
    // تجديد الشبكة لا يشغّل البصمة ولا يعيد تخزين نسخة قديمة من رمز التجديد.
  }

  @override
  Future<void> clear() async {
    if (!_android) return;
    await _preference.delete(key: _enabledKey);
    await _preference.delete(key: _legacyTokenKey);
  }
}
