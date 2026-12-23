// Supabase documents these pinned SDK methods as experimental; isolate that API here.
// ignore_for_file: experimental_member_use

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:passkeys/authenticator.dart';
import 'package:passkeys/types.dart';
import 'package:passkeys_platform_interface/passkeys_platform_interface.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/account.dart';

/// مفتاح مرور يتحقق منه Supabase وينشئ جلسة جديدة بعد الخروج؛ لا كلمة مرور مخزنة.
/// لا نعتبر نجاح بصمة محلية دليلاً كافياً لإصدار هوية أو إعادة جلسة ملغاة.
class SupabasePasskeySessionVault implements RememberedBiometricSignIn {
  SupabasePasskeySessionVault(
    this.client, {
    required String projectHost,
    this.sessionStorage,
    PasskeyAuthenticator? authenticator,
    FlutterSecureStorage? storage,
    this.availability,
  }) : _authenticator = _VerifiedAuthenticator(
         authenticator ?? PasskeyAuthenticator(),
       ),
       _storage =
           storage ??
           const FlutterSecureStorage(
             aOptions: AndroidOptions(
               resetOnError: false,
               migrateWithBackup: true,
             ),
           ),
       _recordKey = 'pharmasuite.passkey.$projectHost.enrollment';

  final SupabaseClient client;
  final LocalStorage? sessionStorage;
  final PasskeyAuthenticator _authenticator;
  final FlutterSecureStorage _storage;
  final String _recordKey;
  final Future<bool> Function()? availability;

  @override
  Future<bool> supported() async {
    try {
      if (availability != null) return await availability!();
      if (kIsWeb) {
        if (Uri.base.host != 'pharmasuite.mtfooda.workers.dev') return false;
      } else if (![
        TargetPlatform.android,
        TargetPlatform.windows,
      ].contains(defaultTargetPlatform)) {
        return false;
      }
      // واجهة موحدة دون تحويل Future إلى نوع منصة فرعي؛ لا تفتح أي مراسم دخول.
      return (await PasskeysPlatform.instance.getAvailability())
          .hasPasskeySupport;
    } on UnimplementedError {
      return false;
    } on Exception {
      return false;
    }
  }

  Future<Map<String, String>> _records() async {
    final raw = await _storage.read(key: _recordKey);
    if (raw == null) return {};
    final decoded = Map<String, dynamic>.from(jsonDecode(raw) as Map);
    // ترحيل المعرف القديم دون نسخ جلسة؛ لكل موظف اعتماد مستقل على الجهاز المشترك.
    if (decoded['user_id'] is String && decoded['passkey_id'] is String) {
      return {decoded['user_id'] as String: decoded['passkey_id'] as String};
    }
    return decoded.cast<String, String>();
  }

  @override
  Future<bool> enabled() async {
    final records = await _records();
    final id = client.auth.currentUser?.id;
    return id == null ? records.isNotEmpty : records.containsKey(id);
  }

  @override
  Future<void> enroll() async {
    final id = client.auth.currentUser?.id;
    if (id == null || !await supported()) {
      throw const AuthException('passkey_unavailable');
    }
    final passkey = await client.auth.registerPasskey(
      _authenticator,
      friendlyName: 'PharmaSuite',
    );
    if (client.auth.currentUser?.id != id) {
      throw const AuthException('session_mismatch');
    }
    // المعرّفات هنا للعرض وإلغاء الاعتماد فقط؛ المفتاح الخاص يبقى لدى نظام التشغيل.
    final records = await _records();
    records[id] = passkey.id;
    await _storage.write(key: _recordKey, value: jsonEncode(records));
  }

  @override
  Future<void> unlock() async {
    if (client.auth.currentSession != null) {
      throw const AuthException('already_signed_in');
    }
    if (!await supported()) throw const AuthException('passkey_unavailable');
    final result = await client.auth.signInWithPasskey(_authenticator);
    final session = result.session;
    if (session == null) throw const AuthException('session_missing');
    await sessionStorage?.persistSession(jsonEncode(session.toJson()));
  }

  @override
  Future<void> refresh() async {
    // لا تشغّل مراسم دخول أو تمسح اعتماداً مستقلاً أثناء تجديد الجلسة أو تبديل موظف.
  }

  @override
  Future<void> clear() async {
    final id = client.auth.currentUser?.id;
    if (id == null) {
      throw const AuthException('session_mismatch');
    }
    final records = await _records();
    final credentialId = records[id];
    if (credentialId == null) return;
    await client.auth.passkey.delete(passkeyId: credentialId);
    records.remove(id);
    if (records.isEmpty) {
      await _storage.delete(key: _recordKey);
    } else {
      await _storage.write(key: _recordKey, value: jsonEncode(records));
    }
  }
}

/// الخادم قد يفضّل التحقق فقط؛ نطلبه إلزامياً في كل مراسم بدلاً من قبول حضور صامت.
class _VerifiedAuthenticator extends PasskeyAuthenticator {
  _VerifiedAuthenticator(this.delegate);
  final PasskeyAuthenticator delegate;
  @override
  Future<AuthenticateResponseType> authenticate(
    AuthenticateRequestType request,
  ) => delegate.authenticate(
    AuthenticateRequestType.fromJson(
      {...request.toJson(), 'userVerification': 'required'},
      mediation: request.mediation,
      preferImmediatelyAvailableCredentials: false,
      canBeSecurityKey: request.canBeSecurityKey,
    ),
  );
  @override
  Future<RegisterResponseType> register(RegisterRequestType request) =>
      delegate.register(
        RegisterRequestType.fromJson({
          ...request.toJson(),
          'authenticatorSelection': {
            ...?request.authSelectionType?.toJson(),
            'userVerification': 'required',
            'residentKey': 'required',
            'requireResidentKey': true,
          },
        }, mediation: request.mediation),
      );
}
