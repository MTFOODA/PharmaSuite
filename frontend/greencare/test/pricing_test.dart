import 'package:flutter_test/flutter_test.dart';
import 'package:greencare/features/pricing/domain/egp_price.dart';
import 'package:greencare/features/demo/presentation/demo_shopping.dart';

void main() {
  test('EGP values remain exact and invalid precision is rejected', () {
    expect(EgpAmount.parse('150').minor, 15000);
    expect(EgpAmount.parse('0.10').decimal, '0.10');
    expect(() => EgpAmount.parse('1.001'), throwsFormatException);
    expect(() => EgpAmount(-1), throwsFormatException);
    expect(PriceOffer.percentagePrice(EgpAmount(15000), 2000).minor, 12000);
    expect(PriceOffer.percentagePrice(EgpAmount(5), 1000).minor, 4);
  });
  test(
    'offers activate at start and restore the genuine regular price at expiry',
    () {
      final start = DateTime.utc(2026, 12, 19, 10);
      final end = start.add(const Duration(hours: 2));
      final offer = PriceOffer(
        regular: EgpAmount(15000),
        promotional: EgpAmount(12000),
        startsAt: start,
        endsAt: end,
      );
      expect(offer.discountBasisPoints, 2000);
      expect(
        offer.effectiveAt(start.subtract(const Duration(seconds: 1))).minor,
        15000,
      );
      expect(offer.effectiveAt(start).minor, 12000);
      expect(offer.effectiveAt(end).minor, 15000);
      expect(
        () => PriceOffer(regular: EgpAmount(100), promotional: EgpAmount(100)),
        throwsFormatException,
      );
      expect(
        () => PriceOffer(
          regular: EgpAmount(100),
          promotional: EgpAmount(50),
          startsAt: end,
          endsAt: start,
        ),
        throwsFormatException,
      );
    },
  );
  test('preview cart recalculates while historical unit-price snapshots stay immutable', () async {
    final cubit = DemoShoppingCubit();
    cubit.change(DemoProduct.care, 2);
    cubit.setOffer(
      DemoProduct.care,
      PriceOffer(regular: EgpAmount(12500), promotional: EgpAmount(10000)),
    );
    expect(cubit.state.subtotal, 20000);
    cubit.saveDemoOrder();
    final order = cubit.state.orders.single;
    expect(order.unitPriceSnapshots[DemoProduct.care], 10000);
    cubit.setOffer(
      DemoProduct.care,
      PriceOffer(regular: EgpAmount(12500), promotional: EgpAmount(9000)),
    );
    expect(order.unitPriceSnapshots[DemoProduct.care], 10000);
    expect(order.totalMinor, 23500);
    expect(
      () => order.unitPriceSnapshots[DemoProduct.care] = 1,
      throwsUnsupportedError,
    );
    await cubit.close();
  });
}
