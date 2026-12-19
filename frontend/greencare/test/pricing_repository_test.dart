import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:greencare/features/pricing/data/pricing_repository.dart';
import 'package:greencare/features/pricing/domain/egp_price.dart';
import 'package:greencare/features/pricing/domain/pricing_workspace.dart';

void main() {
  test('pricing mutations preserve exact decimals, Cairo wall times and actor-derived identity', () async {
    final requests = <http.Request>[];
    final transport = MockClient((request) async {
      requests.add(request);
      return http.Response(
        '{}',
        200,
        request: request,
        headers: {'content-type': 'application/json'},
      );
    });
    final client = SupabaseClient(
      'https://test-project.supabase.co',
      'test-publishable',
      httpClient: transport,
    );
    final repository = PricingRepository(client);
    await repository.updatePrice(
      'pharmacy',
      'product',
      EgpAmount(12345),
      'request-price',
    );
    await repository.updateOffer(
      'pharmacy',
      'product',
      OfferChange(
        id: 'offer',
        price: EgpAmount(10000),
        startLocal: '2027-01-01 10:00',
        endLocal: '2027-01-02 10:00',
      ),
      'request-offer',
    );
    final price = jsonDecode(requests.first.body) as Map;
    expect(price['p_price'], '123.45');
    expect(price['p_request_id'], 'request-price');
    expect(price.keys, isNot(contains('actor_id')));
    expect(requests.first.headers['content-profile'], 'greencare');
    final offer = jsonDecode(requests.last.body) as Map;
    expect(offer['p_start_local'], '2027-01-01 10:00');
    expect(offer['p_end_local'], '2027-01-02 10:00');
    expect(offer['p_promotional_price'], '100.00');
    expect(offer['p_offer_id'], 'offer');
    await client.dispose();
    transport.close();
  });
  test('workspace reads are tenant/product scoped and absent review remains locked', () async {
    final requests = <http.Request>[];
    final transport = MockClient((request) async {
      requests.add(request);
      final body = request.url.path.endsWith('/products')
          ? jsonEncode({
              'id': 'product',
              'name_en': 'Fictional test item',
              'product_kind': 'other',
              'selling_price': '150.00',
              'global_product_id': null,
            })
          : '[]';
      return http.Response(
        body,
        200,
        request: request,
        headers: {'content-type': 'application/json'},
      );
    });
    final client = SupabaseClient(
      'https://test-project.supabase.co',
      'test-publishable',
      httpClient: transport,
    );
    final data = await PricingRepository(client).load('pharmacy', 'product');
    expect(data.canChangePrice, isFalse);
    expect(data.canCreateOffer, isFalse);
    expect(data.referenceClaim, isNull);
    expect(data.regular.minor, 15000);
    expect(requests.length, 4);
    for (final request in requests) {
      expect(request.url.queryParameters['pharmacy_id'], 'eq.pharmacy');
      expect(request.headers['accept-profile'], 'greencare');
    }
    expect(requests.last.url.queryParameters['limit'], '50');
    await client.dispose();
    transport.close();
  });
  test(
    'reviewed evidence stays separate from source claims and audit snapshots',
    () async {
      final transport = MockClient((request) async {
        final Object body = switch (request.url.path.split('/').last) {
          'products' => {
            'id': 'product',
            'name_en': 'Fictional test item',
            'product_kind': 'other',
            'selling_price': '150.00',
            'global_product_id': 'reference',
          },
          'product_pricing_reviews' => [
            {
              'rule': 'unregulated',
              'official_price': null,
              'package_description': 'Test package only',
              'evidence_url': 'https://example.com/test-review',
              'reviewed_at': '2026-12-01T00:00:00Z',
            },
          ],
          'product_offers' => [
            {
              'id': 'offer',
              'promotional_price': '120.00',
              'enabled': true,
              'starts_at': '2027-01-01T10:00:00+02:00',
              'ends_at': '2027-01-02T10:00:00+02:00',
            },
          ],
          'price_change_audit' => [
            {
              'action': 'offer',
              'actor_id': 'test-actor',
              'created_at': '2026-12-01T10:00:00Z',
              'after_value': {'enabled': false, 'promotional_price': '120.00'},
            },
          ],
          'global_products' => [
            {
              'source_claims': {'price': '90.00'},
              'source_url': 'https://example.com/test-candidate',
            },
          ],
          _ => [],
        };
        return http.Response(
          jsonEncode(body),
          200,
          request: request,
          headers: {'content-type': 'application/json'},
        );
      });
      final client = SupabaseClient(
        'https://test-project.supabase.co',
        'test-publishable',
        httpClient: transport,
      );
      addTearDown(client.dispose);
      addTearDown(transport.close);
      final data = await PricingRepository(client).load('pharmacy', 'product');
      expect(data.canChangePrice, isTrue);
      expect(data.referenceClaim, '90.00');
      expect(data.referenceSourceUrl, 'https://example.com/test-candidate');
      expect(data.official, isNull);
      expect(data.regular.minor, 15000);
      expect(data.packageDescription, 'Test package only');
      expect(data.offers.single.startUtc, DateTime.utc(2027, 1, 1, 8));
      expect(data.history.single.action, 'offer_disabled');
      expect(data.history.single.detail, '120.00 EGP');
    },
  );
}
