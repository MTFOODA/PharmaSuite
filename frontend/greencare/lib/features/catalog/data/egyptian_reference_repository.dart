import 'package:dio/dio.dart';

import '../domain/catalog.dart';
import '../domain/global_catalog_repository.dart';

/// مرجع مجتمعي مرخص، لا يثبت التسجيل أو الصرف أو السعر الرسمي ولا ينشر أدوية.
class EgyptianReferenceRepository implements GlobalCatalogRepository {
  EgyptianReferenceRepository(this._base, this._dio);
  final GlobalCatalogRepository _base;
  final Dio _dio;
  final _cache = <String, (DateTime, List<GlobalCatalogProduct>)>{};
  final _pending = <String, Future<List<GlobalCatalogProduct>>>{};
  Future<void> _queue = Future.value();
  DateTime? _lastRequest;

  @override
  List<String> get supportedProductKinds => [
    'medicine',
    ..._base.supportedProductKinds,
  ];

  @override
  Future<List<GlobalCatalogProduct>> searchGlobalCatalog({
    required String pharmacyId,
    String? query,
    String? barcode,
    String? productKind,
    String? providerId,
    int limit = 50,
    int offset = 0,
  }) {
    if (productKind != 'medicine') {
      return _base.searchGlobalCatalog(
        pharmacyId: pharmacyId,
        query: query,
        barcode: barcode,
        productKind: productKind,
        providerId: providerId,
        limit: limit,
        offset: offset,
      );
    }
    final term = (barcode ?? query ?? '').trim();
    if (term.isEmpty) return Future.value([]);
    if (limit < 1 ||
        limit > 100 ||
        offset < 0 ||
        offset % limit != 0 ||
        term.length > 200 ||
        term.contains('%')) {
      return Future.error(const FormatException('Invalid reference search'));
    }
    final cacheKey = '$term|$limit|$offset';
    final cached = _cache[cacheKey];
    if (cached != null &&
        DateTime.now().difference(cached.$1) < const Duration(minutes: 5)) {
      return Future.value(cached.$2);
    }
    return _pending.putIfAbsent(cacheKey, () {
      final operation = _queue.then((_) async {
        // حد محافظ دون محاولات تلقائية تتجاوز قيد المصدر البالغ ٦٠ طلباً بالدقيقة.
        final wait = _lastRequest == null
            ? Duration.zero
            : const Duration(milliseconds: 1100) -
                  DateTime.now().difference(_lastRequest!);
        if (wait > Duration.zero) await Future<void>.delayed(wait);
        _lastRequest = DateTime.now();
        final response = await _dio.get<Map<String, dynamic>>(
          'https://eg-drugs-api.mahmoudfalous.workers.dev/v1/search',
          queryParameters: {
            'q': term,
            'page': offset ~/ limit + 1,
            'limit': limit,
          },
          options: Options(receiveTimeout: const Duration(seconds: 20)),
        );
        final rows = response.data?['results'];
        if (rows is! List) {
          throw const FormatException('Invalid provider response');
        }
        final products = rows
            .map((raw) {
              final row = Map<String, dynamic>.from(raw as Map);
              return GlobalCatalogProduct(
                id: 'eg-drugs:${row['id']}',
                nameEnglish: row['name'] as String,
                nameArabic: row['arabic'] as String?,
                productKind: 'medicine',
                verificationStatus: 'unverified',
                marketStatus: 'unverified',
                originClassification: 'unknown',
                sourceName: 'Egyptian Drug Database · Mahmoud Mohamed',
                sourceLicense: 'CC BY 4.0 · unverified community reference',
                sourceUrl:
                    'https://eg-drugs-api.mahmoudfalous.workers.dev/v1/drugs/${row['id']}',
              );
            })
            .toList(growable: false);
        _cache.remove(cacheKey);
        _cache[cacheKey] = (DateTime.now(), products);
        while (_cache.length > 32) {
          _cache.remove(_cache.keys.first);
        }
        return products;
      });
      _queue = operation.then<void>((_) {}, onError: (Object _) {});
      return operation.whenComplete(() {
        _pending.remove(cacheKey);
      });
    });
  }

  @override
  Future<CatalogProduct> selectGlobalProduct({
    required String pharmacyId,
    required String globalProductId,
    String? categoryId,
    required String sellingPrice,
    String? purchaseCost,
    int minimumStock = 0,
  }) => throw StateError(
    'Unverified community references require authorized review before selection',
  );
}
