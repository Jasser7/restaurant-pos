import 'package:flutter_test/flutter_test.dart';
import 'package:restaurant_pos/data/models.dart';
import 'package:restaurant_pos/domain/pricing.dart';

OrderLine line(String id, int price, int qty) =>
    OrderLine(itemId: id, name: id, unitPrice: price, quantity: qty);

void main() {
  group('subtotal', () {
    test('sums unit price times quantity', () {
      expect(Pricing.subtotalOf([line('a', 1500, 2), line('b', 250, 3)]), 3750);
    });

    test('is zero for an empty cart', () {
      expect(Pricing.subtotalOf(const []), 0);
    });
  });

  group('discounts', () {
    test('percent rounds half up on piastres', () {
      // 10% of 1234.5 piastres -> 123 piastres (123.45 rounds down)
      expect(
        Pricing.discountAmountFor(
          const Discount(kind: DiscountKind.percent, value: 10, label: '10%'),
          1234,
        ),
        123,
      );
      // 10% of 1235 -> 124 (123.5 rounds up)
      expect(
        Pricing.discountAmountFor(
          const Discount(kind: DiscountKind.percent, value: 10, label: '10%'),
          1235,
        ),
        124,
      );
    });

    test('percent is clamped to 100', () {
      expect(
        Pricing.discountAmountFor(
          const Discount(kind: DiscountKind.percent, value: 250, label: 'x'),
          5000,
        ),
        5000,
      );
    });

    test('fixed discount never exceeds the subtotal', () {
      expect(
        Pricing.discountAmountFor(
          const Discount(kind: DiscountKind.fixed, value: 9999, label: 'x'),
          3000,
        ),
        3000,
      );
    });

    test('no discount means no money off', () {
      expect(Pricing.discountAmountFor(const Discount.none(), 3000), 0);
    });

    test('promo codes resolve case insensitively and respect active flag', () {
      const promos = [
        PromoCode(code: 'SAVE10', kind: DiscountKind.percent, value: 10),
        PromoCode(code: 'OLD5', kind: DiscountKind.fixed, value: 500, active: false),
      ];
      final resolved = Discount.fromPromo('save10', promos);
      expect(resolved, isNotNull);
      expect(resolved!.value, 10);
      expect(resolved.label, 'SAVE10');
      expect(Discount.fromPromo('OLD5', promos), isNull);
      expect(Discount.fromPromo('NOPE', promos), isNull);
    });
  });

  group('totals', () {
    test('discount applies to the items, never to delivery', () {
      final breakdown = Pricing.price(
        lines: [line('a', 10000, 1)],
        discount: const Discount(kind: DiscountKind.percent, value: 10, label: '10%'),
        deliveryFee: 1500,
      );
      expect(breakdown.subtotal, 10000);
      expect(breakdown.discountAmount, 1000);
      expect(breakdown.deliveryFee, 1500);
      expect(breakdown.total, 10500);
    });

    test('total never goes negative', () {
      final breakdown = Pricing.price(
        lines: [line('a', 1000, 1)],
        discount: const Discount(kind: DiscountKind.fixed, value: 5000, label: 'x'),
        deliveryFee: 0,
      );
      expect(breakdown.total, 0);
    });

    test('change due is never negative', () {
      expect(Pricing.changeDue(paid: 5000, total: 3200), 1800);
      expect(Pricing.changeDue(paid: 1000, total: 3200), 0);
    });
  });
}
