import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:greencare/app/public_runtime_config.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('plain main startup loads the real bundled public configuration without defines', () async {
    final config = await PublicRuntimeConfig.load(
      urlOverride: '',
      keyOverride: '',
    );
    expect(Uri.parse(config.url).host, 'ughstqmynlougwlwsbgm.supabase.co');
    expect(config.publishableKey, startsWith('sb_publishable_'));
  });
  test('explicit build overrides take precedence without reading the bundled project', () async {
    final config = await PublicRuntimeConfig.load(
      assets: _Bundle('invalid'),
      urlOverride: 'https://fixture.supabase.co/',
      keyOverride: 'sb_publishable_fixture',
    );
    expect(config.url, 'https://fixture.supabase.co');
    expect(config.publishableKey, 'sb_publishable_fixture');
  });
  test('partial overrides cannot silently mix projects', () async {
    for (final pair in [
      ('', 'sb_publishable_fixture'),
      ('https://fixture.supabase.co', ''),
    ]) {
      await expectLater(
        PublicRuntimeConfig.load(urlOverride: pair.$1, keyOverride: pair.$2),
        throwsFormatException,
      );
    }
  });
  test('bundled config rejects privileged or unknown fields and non-public key types', () async {
    for (final data in [
      {
        'SUPABASE_URL': 'https://fixture.supabase.co',
        'SUPABASE_PUBLISHABLE_KEY': 'sb_secret_fixture',
      },
      {
        'SUPABASE_URL': 'http://fixture.supabase.co',
        'SUPABASE_PUBLISHABLE_KEY': 'sb_publishable_fixture',
      },
      {
        'SUPABASE_URL': 'https://user:password@fixture.supabase.co',
        'SUPABASE_PUBLISHABLE_KEY': 'sb_publishable_fixture',
      },
      {
        'SUPABASE_URL': 'https://fixture.supabase.co',
        'SUPABASE_PUBLISHABLE_KEY': 'sb_publishable_fixture',
        'SERVICE_ROLE': 'fixture',
      },
    ]) {
      await expectLater(
        PublicRuntimeConfig.load(
          assets: _Bundle(jsonEncode(data)),
          urlOverride: '',
          keyOverride: '',
        ),
        throwsFormatException,
      );
    }
  });
}

class _Bundle extends CachingAssetBundle {
  _Bundle(this.value);
  final String value;
  @override
  Future<ByteData> load(String key) async =>
      ByteData.sublistView(Uint8List.fromList(utf8.encode(value)));
}
