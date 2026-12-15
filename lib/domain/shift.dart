import '../data/models.dart';

/// Totals for one shift, derived only from the orders that belong to it.
class ShiftSummary {
  const ShiftSummary({
    required this.orderCount,
    required this.gross,
    required this.discounts,
    required this.deliveryFees,
    required this.net,
    required this.byMethod,
    required this.itemCount,
  });

  final int orderCount;

  /// Sum of order subtotals before discounts and before delivery fees.
  final int gross;
  final int discounts;
  final int deliveryFees;

  /// What the cashier should have in the drawer plus the wallet: the sum of
  /// order totals.
  final int net;
  final Map<PaymentMethod, int> byMethod;
  final int itemCount;

  int get cashTotal => byMethod[PaymentMethod.cash] ?? 0;
  int get instapayTotal => byMethod[PaymentMethod.instapay] ?? 0;

  static const ShiftSummary empty = ShiftSummary(
    orderCount: 0,
    gross: 0,
    discounts: 0,
    deliveryFees: 0,
    net: 0,
    byMethod: {PaymentMethod.cash: 0, PaymentMethod.instapay: 0},
    itemCount: 0,
  );

  static ShiftSummary from(Iterable<Order> orders) {
    var orderCount = 0;
    var gross = 0;
    var discounts = 0;
    var deliveryFees = 0;
    var net = 0;
    var itemCount = 0;
    final byMethod = <PaymentMethod, int>{
      PaymentMethod.cash: 0,
      PaymentMethod.instapay: 0,
    };

    for (final order in orders) {
      if (!order.settled) continue;
      orderCount += 1;
      gross += order.subtotal;
      discounts += order.discountAmount;
      deliveryFees += order.deliveryFee;
      net += order.total;
      itemCount += order.itemCount;
      byMethod[order.method] = (byMethod[order.method] ?? 0) + order.total;
    }

    return ShiftSummary(
      orderCount: orderCount,
      gross: gross,
      discounts: discounts,
      deliveryFees: deliveryFees,
      net: net,
      byMethod: byMethod,
      itemCount: itemCount,
    );
  }
}
