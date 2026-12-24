import '../../catalog/domain/catalog.dart';
import '../../pricing/domain/egp_price.dart';
import '../../pricing/domain/pricing_workspace.dart';

/// مخزن واجهة مؤقت لا يتصل بقاعدة البيانات ولا يمنح موافقة تنظيمية حقيقية.
class PreviewPricingRepository implements PricingWorkspaceRepository {
  final _items = <String, PricingWorkspace>{};
  final _requests = <String, String>{};
  int _offerSequence = 0;

  /// قراءة محلية لبطاقة المنتج دون تقديم بيانات المعاينة كسعر من الخادم.
  PricingWorkspace? peek(String productId) => _items[productId];

  /// التسجيل المتكرر لا يمحو الأسعار والعروض التي عدّلها المستخدم في المعاينة.
  void register(CatalogProduct product) {
    _items.putIfAbsent(
      product.id,
      () => PricingWorkspace(
        productId: product.id,
        name: product.nameEnglish,
        regular: EgpAmount.parse(product.sellingPrice),
        isMedicine: product.productKind == 'medicine',
        rule: product.productKind == 'medicine' ? 'unreviewed' : 'unregulated',
        preview: true,
      ),
    );
  }

  @override
  Future<PricingWorkspace> load(String pharmacyId, String productId) async {
    final data = _items[productId];
    if (data == null) throw const FormatException('Preview product missing');
    return data;
  }

  void _request(String key, String payload) {
    if (_requests.containsKey(key) && _requests[key] != payload) {
      throw const FormatException('Request key conflict');
    }
  }

  @override
  Future<void> updatePrice(
    String pharmacyId,
    String productId,
    EgpAmount amount,
    String requestId,
  ) async {
    final item = await load(pharmacyId, productId);
    final payload = 'price|$productId|${amount.decimal}';
    _request(requestId, payload);
    if (_requests.containsKey(requestId)) return;
    if (!item.canChangePrice || item.offers.any((offer) => offer.enabled)) {
      throw const FormatException('Price change not permitted');
    }
    _items[productId] = PricingWorkspace(
      productId: item.productId,
      name: item.name,
      regular: amount,
      rule: item.rule,
      isMedicine: item.isMedicine,
      preview: true,
      offers: item.offers,
      history: [
        PriceHistoryEntry(
          action: 'regular_price',
          at: DateTime.now().toUtc(),
          actor: 'Preview',
          detail: amount.display,
        ),
        ...item.history,
      ],
    );
    _requests[requestId] = payload;
  }

  @override
  Future<void> updateOffer(
    String pharmacyId,
    String productId,
    OfferChange change,
    String requestId,
  ) async {
    final item = await load(pharmacyId, productId);
    final payload =
        '$productId|${change.id}|${change.price.decimal}|${change.startLocal}|${change.endLocal}|${change.enabled}';
    _request(requestId, payload);
    if (_requests.containsKey(requestId)) return;
    final index = item.offers.indexWhere((offer) => offer.id == change.id);
    if (change.id != null && index < 0) {
      throw const FormatException('Offer missing');
    }
    if (change.enabled || change.id == null) {
      if (!item.canCreateOffer || change.price.minor >= item.regular.minor) {
        throw const FormatException('Offer not permitted');
      }
      final start = change.startLocal == null
          ? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true)
          : parseCairoInput(change.startLocal!);
      final end = change.endLocal == null
          ? null
          : parseCairoInput(change.endLocal!);
      if (end != null && !end.isAfter(start)) {
        throw const FormatException('Invalid period');
      }
      for (final existing in item.offers.where(
        (o) => o.enabled && o.id != change.id,
      )) {
        final oldStart = existing.startLocal == null
            ? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true)
            : parseCairoInput(existing.startLocal!);
        final oldEnd = existing.endLocal == null
            ? null
            : parseCairoInput(existing.endLocal!);
        if ((end == null || oldStart.isBefore(end)) &&
            (oldEnd == null || start.isBefore(oldEnd))) {
          throw const FormatException('Overlapping offer');
        }
      }
    }
    final old = index < 0 ? null : item.offers[index];
    final offer = PricingOfferRecord(
      id: change.id ?? 'preview-offer-${++_offerSequence}',
      price: change.enabled ? change.price : old!.price,
      enabled: change.enabled,
      startLocal: change.enabled ? change.startLocal : old?.startLocal,
      endLocal: change.enabled ? change.endLocal : old?.endLocal,
    );
    final offers = [...item.offers];
    if (index < 0) {
      offers.insert(0, offer);
    } else {
      offers[index] = offer;
    }
    _items[productId] = PricingWorkspace(
      productId: item.productId,
      name: item.name,
      regular: item.regular,
      rule: item.rule,
      isMedicine: item.isMedicine,
      preview: true,
      offers: List.unmodifiable(offers),
      history: [
        PriceHistoryEntry(
          action: change.enabled ? 'offer' : 'offer_disabled',
          at: DateTime.now().toUtc(),
          actor: 'Preview',
          detail: offer.price.display,
        ),
        ...item.history,
      ],
    );
    _requests[requestId] = payload;
  }
}
