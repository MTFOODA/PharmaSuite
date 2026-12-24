import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// جلسة الجهاز تحفظ في مخزن نظام التشغيل الآمن؛ لا نحفظ كلمة مرور أو جلسات موظفين متعددة.
class SecureSessionStorage extends LocalStorage {
  SecureSessionStorage({required String host, FlutterSecureStorage? storage})
    : _key = 'pharmasuite.auth.$host.session',
      _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(
              resetOnError: false,
              migrateWithBackup: true,
            ),
          );
  final String _key;
  final FlutterSecureStorage _storage;
  Future<void> _pending = Future.value();

  @override
  Future<void> initialize() async {}
  @override
  Future<bool> hasAccessToken() async => await accessToken() != null;
  @override
  Future<String?> accessToken() async {
    await _pending;
    return _storage.read(key: _key);
  }

  /// ترتيب الكتابة والمسح يمنع اكتمال كتابة قديمة بعد مسح الجلسة عند الخروج.
  Future<void> _serialize(Future<void> Function() operation) {
    final next = _pending.then((_) => operation());
    _pending = next.catchError((Object _) {});
    return next;
  }

  @override
  Future<void> persistSession(String persistSessionString) => _serialize(
    () async {
      try {
        await _storage.write(key: _key, value: persistSessionString);
      } on Exception {
        // فشل تحديث الجلسة لا يترك جلسة موظف سابق لاسترجاعها عند الفتح التالي.
        await _storage.delete(key: _key);
        rethrow;
      }
    },
  );
  @override
  Future<void> removePersistedSession() =>
      _serialize(() => _storage.delete(key: _key));
}
