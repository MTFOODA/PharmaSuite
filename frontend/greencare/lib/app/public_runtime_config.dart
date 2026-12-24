import 'dart:convert';

import 'package:flutter/services.dart';

/// إعدادات عامة موحدة لكل المنصات؛ Run العادي لا يحتاج وسيطات إضافية لتفعيل Supabase.
class PublicRuntimeConfig {
  const PublicRuntimeConfig._(this.url, this.publishableKey);
  final String url, publishableKey;
  static const assetPath = 'config/runtime.public.json';

  /// التعريفات الصريحة تتقدم على الأصل المرفق، ويجب تمرير الزوج كاملًا لتجنب خلط مشروعين.
  static Future<PublicRuntimeConfig> load({
    AssetBundle? assets,
    String urlOverride = const String.fromEnvironment('SUPABASE_URL'),
    String keyOverride = const String.fromEnvironment(
      'SUPABASE_PUBLISHABLE_KEY',
    ),
  }) async {
    if (urlOverride.isNotEmpty || keyOverride.isNotEmpty) {
      return _validate(urlOverride, keyOverride);
    }
    final data = jsonDecode(await (assets ?? rootBundle).loadString(assetPath));
    if (data is! Map<String, dynamic> ||
        data.length != 2 ||
        !data.containsKey('SUPABASE_URL') ||
        !data.containsKey('SUPABASE_PUBLISHABLE_KEY')) {
      throw const FormatException(
        'Only public Supabase connection fields are supported.',
      );
    }
    return _validate(data['SUPABASE_URL'], data['SUPABASE_PUBLISHABLE_KEY']);
  }

  static PublicRuntimeConfig _validate(Object? url, Object? key) {
    final uri = url is String ? Uri.tryParse(url) : null;
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        (uri.path.isNotEmpty && uri.path != '/') ||
        key is! String ||
        !RegExp(r'^sb_publishable_[A-Za-z0-9_-]+$').hasMatch(key)) {
      // لا نطبع قيمة فاسدة ربما وضع فيها المطور سرًا بطريق الخطأ.
      throw const FormatException(
        'A valid HTTPS project URL and publishable key are required.',
      );
    }
    return PublicRuntimeConfig._(uri.origin, key);
  }
}
