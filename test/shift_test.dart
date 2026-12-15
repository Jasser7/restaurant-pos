import 'package:flutter_test/flutter_test.dart';
import 'package:restaurant_pos/data/models.dart';
import 'package:restaurant_pos/domain/shift.dart';

Order order({
  required int number,
  required int subtotal,
  required int discount,
  required int delivery,
  required PaymentMethod method,
  int quantity = 1,
  bool settled = true,
}) =>
    Order(
      id: 'ord-$number',
      number: number,
      lines: [
        OrderLine(itemId: 'i', name: 'صنف', unitPrice: subtotal ~/ quantity, quantity: quantity),
      ],
      type: OrderType.takeaway,
      subtotal: subtotal,
      discountKind: discount > 0 ? DiscountKind.fixed : DiscountKind.none,
      discountValue: discount,
      discountAmount: discount,
      deliveryFee: delivery,
      total: subtotal - discount + delivery,
      method: method,
      paidAmount: subtotal - discount + delivery,
      changeDue: 0,
      createdAt: DateTime(2026, 1, 1, 12),
      cashierName: 'كاشير',
      settled: settled,
    );

void main() {
  test('summarises an empty shift', () {
    final summary = ShiftSummary.from(const []);
    expect(summary.orderCount, 0);
    expect(summary.net, 0);
    expect(summary.cashTotal, 0);
  });

  test('splits totals per payment method', () {
    final summary = ShiftSummary.from([
      order(number: 1, subtotal: 10000, discount: 1000, delivery: 0, method: PaymentMethod.cash),
      order(number: 2, subtotal: 5000, discount: 0, delivery: 1500, method: PaymentMethod.instapay),
      order(number: 3, subtotal: 2000, discount: 0, delivery: 0, method: PaymentMethod.cash),
    ]);
    expect(summary.orderCount, 3);
    expect(summary.gross, 17000);
    expect(summary.discounts, 1000);
    expect(summary.deliveryFees, 1500);
    expect(summary.net, 9000 + 6500 + 2000);
    expect(summary.cashTotal, 11000);
    expect(summary.instapayTotal, 6500);
    expect(summary.itemCount, 3);
  });

  test('ignores unsettled orders', () {
    final summary = ShiftSummary.from([
      order(number: 1, subtotal: 1000, discount: 0, delivery: 0, method: PaymentMethod.cash),
      order(
        number: 2,
        subtotal: 9000,
        discount: 0,
        delivery: 0,
        method: PaymentMethod.cash,
        settled: false,
      ),
    ]);
    expect(summary.orderCount, 1);
    expect(summary.net, 1000);
  });
}
