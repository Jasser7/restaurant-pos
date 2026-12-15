import '../data/models.dart';

/// A resolved discount: the kind, its raw value, and the label shown on the
/// receipt. Percent values are whole percentages (10 == 10%), fixed and promo
/// values are piastres.
class Discount {
  const Discount({required this.kind, required this.value, required this.label});

  const Discount.none()
      : kind = DiscountKind.none,
        value = 0,
        label = '';

  final DiscountKind kind;
  final int value;
  final String label;

  bool get isNone => kind == DiscountKind.none || value <= 0;

  /// Resolves a promo code against the active promo list (case insensitive).
  /// Returns null when the code is unknown or inactive.
  static Discount? fromPromo(String rawCode, Iterable<PromoCode> promos) {
    final code = rawCode.trim().toUpperCase();
    if (code.isEmpty) return null;
    for (final promo in promos) {
      if (promo.code.toUpperCase() == code) {
        if (!promo.active) return null;
        return Discount(kind: promo.kind, value: promo.value, label: promo.code.toUpperCase());
      }
    }
    return null;
  }
}

class PriceBreakdown {
  const PriceBreakdown({
    required this.subtotal,
    required this.discount,
    required this.discountAmount,
    required this.deliveryFee,
    required this.total,
  });

  final int subtotal;
  final Discount discount;
  final int discountAmount;
  final int deliveryFee;
  final int total;
}

/// The single place where money is calculated. Every screen reads its numbers
/// from here so a receipt, the cart panel and the shift report can never drift.
class Pricing {
  const Pricing._();

  static int lineTotal(OrderLine line) => line.unitPrice * line.quantity;

  static int subtotalOf(Iterable<OrderLine> lines) =>
      lines.fold(0, (sum, line) => sum + lineTotal(line));

  /// Percent discounts round half up on integer piastres; fixed and promo
  /// discounts can never exceed the subtotal, so a total is never negative.
  static int discountAmountFor(Discount discount, int subtotal) {
    if (subtotal <= 0 || discount.isNone) return 0;
    switch (discount.kind) {
      case DiscountKind.none:
        return 0;
      case DiscountKind.percent:
        final clamped = discount.value.clamp(0, 100);
        return (subtotal * clamped + 50) ~/ 100;
      case DiscountKind.fixed:
      case DiscountKind.promo:
        return discount.value < subtotal ? discount.value : subtotal;
    }
  }

  /// Delivery fees are charged on top of the discounted subtotal and are never
  /// themselves discounted.
  static PriceBreakdown price({
    required Iterable<OrderLine> lines,
    Discount discount = const Discount.none(),
    int deliveryFee = 0,
  }) {
    final subtotal = subtotalOf(lines);
    final discountAmount = discountAmountFor(discount, subtotal);
    final fee = deliveryFee > 0 ? deliveryFee : 0;
    final total = subtotal - discountAmount + fee;
    return PriceBreakdown(
      subtotal: subtotal,
      discount: discount,
      discountAmount: discountAmount,
      deliveryFee: fee,
      total: total,
    );
  }

  static int changeDue({required int paid, required int total}) =>
      paid > total ? paid - total : 0;
}
