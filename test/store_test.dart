import 'package:flutter_test/flutter_test.dart';
import 'package:restaurant_pos/data/models.dart';
import 'package:restaurant_pos/data/storage.dart';
import 'package:restaurant_pos/data/store.dart';
import 'package:restaurant_pos/domain/pricing.dart';

List<OrderLine> lines(int unitPrice, int quantity) => [
      OrderLine(itemId: 'it-kebab', name: 'كباب مشوي', unitPrice: unitPrice, quantity: quantity),
    ];

void main() {
  test('seeds the menu on first run', () async {
    final store = AppStore(storage: MemoryStorage());
    await store.load();
    expect(store.isLoaded, isTrue);
    expect(store.items, isNotEmpty);
    expect(store.categories, isNotEmpty);
    expect(store.zones, isNotEmpty);
    expect(store.orders, isEmpty);
  });

  test('records a cash order with change and persists it', () async {
    final storage = MemoryStorage();
    final store = AppStore(storage: storage, clock: () => DateTime(2026, 1, 1, 10));
    await store.load();

    final order = await store.recordOrder(
      lines: lines(10000, 2),
      type: OrderType.takeaway,
      discount: const Discount(kind: DiscountKind.percent, value: 10, label: 'خصم 10%'),
      method: PaymentMethod.cash,
      cashierName: 'كاشير 1',
      paidAmount: 20000,
    );

    expect(order.number, 1);
    expect(order.subtotal, 20000);
    expect(order.discountAmount, 2000);
    expect(order.total, 18000);
    expect(order.changeDue, 2000);
    expect(store.nextOrderNumber, 2);

    final reloaded = AppStore(storage: storage);
    await reloaded.load();
    expect(reloaded.orders.length, 1);
    expect(reloaded.orders.first.total, 18000);
    expect(reloaded.orders.first.lines.first.quantity, 2);
    expect(reloaded.nextOrderNumber, 2);
  });

  test('delivery orders charge the zone fee and never discount it', () async {
    final store = AppStore(storage: MemoryStorage());
    await store.load();
    final zone = store.zones.first;

    final order = await store.recordOrder(
      lines: lines(10000, 1),
      type: OrderType.delivery,
      discount: const Discount(kind: DiscountKind.fixed, value: 5000, label: 'خصم يدوي'),
      method: PaymentMethod.instapay,
      cashierName: 'كاشير',
      zone: zone,
      paidAmount: 0,
    );

    expect(order.deliveryFee, zone.fee);
    expect(order.total, 10000 - 5000 + zone.fee);
    expect(order.zoneName, zone.name);
    expect(order.changeDue, 0);
  });

  test('closing a shift stores a record and starts a fresh one', () async {
    final store = AppStore(storage: MemoryStorage(), clock: () => DateTime(2026, 1, 1, 14));
    await store.load();
    await store.recordOrder(
      lines: lines(5000, 2),
      type: OrderType.takeaway,
      discount: const Discount.none(),
      method: PaymentMethod.cash,
      cashierName: 'كاشير',
      paidAmount: 10000,
    );
    await store.recordOrder(
      lines: lines(3000, 1),
      type: OrderType.takeaway,
      discount: const Discount.none(),
      method: PaymentMethod.instapay,
      cashierName: 'كاشير',
      paidAmount: 3000,
    );

    final record = await store.closeShift();
    expect(record, isNotNull);
    expect(record!.index, 1);
    expect(record.orderCount, 2);
    expect(record.gross, 13000);
    expect(record.net, 13000);
    expect(record.byMethod[PaymentMethod.cash], 10000);
    expect(record.byMethod[PaymentMethod.instapay], 3000);
    expect(store.orders, isEmpty);
    expect(store.shifts.length, 1);

    expect(await store.closeShift(), isNull);
  });

  test('menu edits survive a reload', () async {
    final storage = MemoryStorage();
    final store = AppStore(storage: storage);
    await store.load();

    await store.saveItem(
      const MenuItem(id: 'it-new', categoryId: 'cat-grill', name: 'طاجن', price: 9500),
    );
    await store.toggleItemAvailability('it-kebab');
    await store.saveZone(
      const DeliveryZone(id: 'zone-new', name: 'حي الزهور', fee: 2500, etaMinutes: 45),
    );
    await store.savePromo(
      const PromoCode(code: 'NEW20', kind: DiscountKind.percent, value: 20),
    );
    await store.deleteItem('it-tea');

    final reloaded = AppStore(storage: storage);
    await reloaded.load();
    expect(reloaded.itemById('it-new')?.price, 9500);
    expect(reloaded.itemById('it-kebab')?.available, isFalse);
    expect(reloaded.itemById('it-tea'), isNull);
    expect(reloaded.zoneById('zone-new')?.fee, 2500);
    expect(reloaded.promos.any((promo) => promo.code == 'NEW20'), isTrue);
  });

  test('corrupt stored state falls back to the seed instead of crashing', () async {
    final store = AppStore(storage: MemoryStorage('{not json'));
    await store.load();
    expect(store.items, isNotEmpty);
    expect(store.orders, isEmpty);
  });

  test('a category with items cannot be deleted', () async {
    final store = AppStore(storage: MemoryStorage());
    await store.load();
    await store.deleteCategory('cat-grill');
    expect(store.categories.any((category) => category.id == 'cat-grill'), isTrue);
  });
}
