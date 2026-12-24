import 'package:flutter_test/flutter_test.dart';
import 'package:dio/dio.dart';
import 'package:greencare/features/catalog/data/egyptian_reference_repository.dart';
import 'package:greencare/features/catalog/data/reference_catalog_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// اختبارات قراءة حقيقية بمفتاح عام فقط؛ لا تنشئ مستخدمين أو سجلات.
void main() {
  const url = String.fromEnvironment('SUPABASE_URL');
  const key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  final configured = url.isNotEmpty && key.startsWith('sb_publishable_');
  late SupabaseClient client;
  setUp(() {
    if (configured) client = SupabaseClient(url, key);
  });
  tearDown(() async {
    if (configured) await client.dispose();
  });

  test('live Egyptian community candidates remain unverified and separate from store products', () async {
    final dio = Dio();
    try {
      final repository = EgyptianReferenceRepository(
        ReferenceCatalogRepository(client),
        dio,
      );
      final rows = await repository.searchGlobalCatalog(
        pharmacyId: '',
        query: 'concor',
        productKind: 'medicine',
        limit: 2,
      );
      expect(rows, isNotEmpty);
      expect(
        rows.every(
          (p) =>
              p.id.startsWith('eg-drugs:') &&
              p.verificationStatus == 'unverified',
        ),
        isTrue,
      );
      expect(
        rows.every((p) => p.sourceLicense?.contains('CC BY 4.0') == true),
        isTrue,
      );
    } finally {
      dio.close();
    }
  }, skip: !configured ? 'Requires public runtime defines' : false);

  test(
    'live reference search preserves attribution and supports pagination',
    () async {
      final repository = ReferenceCatalogRepository(client);
      final first = await repository.searchGlobalCatalog(
        pharmacyId: '',
        limit: 25,
      );
      expect(first, isNotEmpty);
      expect(first.every((p) => p.productKind != 'medicine'), isTrue);
      expect(
        first.every(
          (p) =>
              p.sourceUrl?.startsWith(
                'https://world.openbeautyfacts.org/product/',
              ) ==
              true,
        ),
        isTrue,
      );
      expect(
        first.every((p) => p.sourceLicense == 'ODbL 1.0 / DbCL 1.0'),
        isTrue,
      );
      final second = await repository.searchGlobalCatalog(
        pharmacyId: '',
        limit: 25,
        offset: 25,
      );
      expect(
        first
            .map((p) => p.id)
            .toSet()
            .intersection(second.map((p) => p.id).toSet()),
        isEmpty,
      );
      final searched = await repository.searchGlobalCatalog(
        pharmacyId: '',
        query: first.first.nameEnglish,
      );
      expect(searched.any((p) => p.id == first.first.id), isTrue);
    },
    skip: !configured
        ? 'Requires public runtime defines; no credentials embedded'
        : false,
  );

  test(
    'live anonymous client cannot read pharmacy data or execute writes',
    () async {
      await expectLater(
        client.schema('greencare').from('pharmacies').select(),
        throwsA(
          isA<PostgrestException>().having((e) => e.code, 'SQLSTATE', '42501'),
        ),
      );
      await expectLater(
        client
            .schema('greencare')
            .rpc(
              'create_category',
              params: {
                'p_pharmacy_id': 'f2026121-8000-4000-8000-000000000001',
                'p_name_en': 'Must be denied',
              },
            ),
        throwsA(
          isA<PostgrestException>().having((e) => e.code, 'SQLSTATE', '42501'),
        ),
      );
    },
    skip: !configured
        ? 'Requires public runtime defines; no credentials embedded'
        : false,
  );
}
