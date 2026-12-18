import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../domain/pricing.dart';
import '../domain/shift.dart';
import 'models.dart';
import 'seed.dart';
import 'storage.dart';

/// Holds the whole POS document: menu, delivery zones, promo codes, the orders
/// of the current shift and every closed shift. Every mutation persists
/// immediately so closing the app never loses a paid order.
class AppStore extends ChangeNotifier {
  AppStore({StateStorage? storage, DateTime Function()? clock})
      : _storage = storage ?? const SharedPreferencesStorage(),
        _clock = clock ?? DateTime.now;

  final StateStorage _storage;
  final DateTime Function() _clock;

  final List<MenuCategory> _categories = [];
  final List<MenuItem> _items = [];
  final List<DeliveryZone> _zones = [];
  final List<PromoCode> _promos = [];
  final List<Order> _orders = [];
  final List<ShiftRecord> _shifts = [];

  String _restaurantName = Seed.restaurantName;
  String _restaurantPhone = '';
  String _managerPin = Seed.managerPin;
  int _nextOrderNumber = 1;
  bool _loaded = false;
  bool _saving = false;

  bool get isLoaded => _loaded;
  String get restaurantName => _restaurantName;
  String get restaurantPhone => _restaurantPhone;
  String get managerPin => _managerPin;
  int get nextOrderNumber => _nextOrderNumber;

  List<MenuCategory> get categories =>
      List.unmodifiable(_categories..sort((a, b) => a.sortOrder.compareTo(b.sortOrder)));
  List<MenuItem> get items => List.unmodifiable(_items);
  List<DeliveryZone> get zones => List.unmodifiable(_zones);
  List<PromoCode> get promos => List.unmodifiable(_promos);

  /// Orders of the shift that is still open, newest first.
  List<Order> get orders => List.unmodifiable(_orders.reversed.toList());
  List<ShiftRecord> get shifts => List.unmodifiable(_shifts.reversed.toList());

  ShiftSummary get currentShift => ShiftSummary.from(_orders);

  List<MenuItem> itemsOf(String categoryId) =>
      _items.where((item) => item.categoryId == categoryId).toList(growable: false);

  MenuItem? itemById(String id) {
    for (final item in _items) {
      if (item.id == id) return item;
    }
    return null;
  }

  DeliveryZone? zoneById(String? id) {
    if (id == null) return null;
    for (final zone in _zones) {
      if (zone.id == id) return zone;
    }
    return null;
  }

  DateTime now() => _clock();

  // ---------------------------------------------------------------- lifecycle

  Future<void> load() async {
    final raw = await _storage.read();
    if (raw != null && raw.isNotEmpty) {
      try {
        _fromJson(jsonDecode(raw) as Map<String, dynamic>);
      } catch (_) {
        _seed();
      }
    } else {
      _seed();
    }
    _loaded = true;
    notifyListeners();
  }

  void _seed() {
    _categories
      ..clear()
      ..addAll(Seed.categories);
    _items
      ..clear()
      ..addAll(Seed.items);
    _zones
      ..clear()
      ..addAll(Seed.zones);
    _promos
      ..clear()
      ..addAll(Seed.promos);
    _orders.clear();
    _shifts.clear();
    _restaurantName = Seed.restaurantName;
    _managerPin = Seed.managerPin;
    _nextOrderNumber = 1;
  }

  Map<String, dynamic> toJson() => {
        'version': 1,
        'restaurantName': _restaurantName,
        'restaurantPhone': _restaurantPhone,
        'managerPin': _managerPin,
        'nextOrderNumber': _nextOrderNumber,
        'categories': _categories.map((c) => c.toJson()).toList(),
        'items': _items.map((i) => i.toJson()).toList(),
        'zones': _zones.map((z) => z.toJson()).toList(),
        'promos': _promos.map((p) => p.toJson()).toList(),
        'orders': _orders.map((o) => o.toJson()).toList(),
        'shifts': _shifts.map((s) => s.toJson()).toList(),
      };

  void _fromJson(Map<String, dynamic> json) {
    _restaurantName = json['restaurantName'] as String? ?? Seed.restaurantName;
    _restaurantPhone = json['restaurantPhone'] as String? ?? '';
    _managerPin = json['managerPin'] as String? ?? Seed.managerPin;
    _nextOrderNumber = (json['nextOrderNumber'] as num?)?.toInt() ?? 1;
    _categories
      ..clear()
      ..addAll((json['categories'] as List<dynamic>? ?? [])
          .map((raw) => MenuCategory.fromJson(raw as Map<String, dynamic>)));
    _items
      ..clear()
      ..addAll((json['items'] as List<dynamic>? ?? [])
          .map((raw) => MenuItem.fromJson(raw as Map<String, dynamic>)));
    _zones
      ..clear()
      ..addAll((json['zones'] as List<dynamic>? ?? [])
          .map((raw) => DeliveryZone.fromJson(raw as Map<String, dynamic>)));
    _promos
      ..clear()
      ..addAll((json['promos'] as List<dynamic>? ?? [])
          .map((raw) => PromoCode.fromJson(raw as Map<String, dynamic>)));
    _orders
      ..clear()
      ..addAll((json['orders'] as List<dynamic>? ?? [])
          .map((raw) => Order.fromJson(raw as Map<String, dynamic>)));
    _shifts
      ..clear()
      ..addAll((json['shifts'] as List<dynamic>? ?? [])
          .map((raw) => ShiftRecord.fromJson(raw as Map<String, dynamic>)));
    if (_categories.isEmpty && _items.isEmpty) _seed();
  }

  Future<void> _persist() async {
    if (_saving) return;
    _saving = true;
    try {
      await _storage.write(jsonEncode(toJson()));
    } finally {
      _saving = false;
    }
  }

  Future<void> _commit() async {
    notifyListeners();
    await _persist();
  }

  // ------------------------------------------------------------------- orders

  /// Prices the cart and stores the order. Returns the recorded order.
  Future<Order> recordOrder({
    required List<OrderLine> lines,
    required OrderType type,
    required Discount discount,
    required PaymentMethod method,
    required String cashierName,
    DeliveryZone? zone,
    int paidAmount = 0,
    String note = '',
  }) async {
    final deliveryFee = type == OrderType.delivery ? (zone?.fee ?? 0) : 0;
    final breakdown = Pricing.price(
      lines: lines,
      discount: discount,
      deliveryFee: deliveryFee,
    );
    final order = Order(
      id: 'ord-${_clock().microsecondsSinceEpoch}-$_nextOrderNumber',
      number: _nextOrderNumber,
      lines: List<OrderLine>.unmodifiable(lines),
      type: type,
      subtotal: breakdown.subtotal,
      discountKind: discount.kind,
      discountValue: discount.value,
      discountAmount: breakdown.discountAmount,
      discountLabel: discount.label,
      deliveryFee: breakdown.deliveryFee,
      total: breakdown.total,
      method: method,
      paidAmount: paidAmount,
      changeDue: Pricing.changeDue(paid: paidAmount, total: breakdown.total),
      createdAt: _clock(),
      cashierName: cashierName,
      zoneId: zone?.id,
      zoneName: zone?.name ?? '',
      note: note,
    );
    _orders.add(order);
    _nextOrderNumber += 1;
    await _commit();
    return order;
  }

  /// Voids a recorded order. The order stays in the list for the audit trail but
  /// is left out of the shift totals, which is how a mis-rung order is corrected
  /// after the customer has already paid.
  Future<Order?> voidOrder(String id) async {
    final index = _orders.indexWhere((order) => order.id == id);
    if (index == -1) return null;
    final voided = _orders[index].copyWith(settled: false);
    _orders[index] = voided;
    await _commit();
    return voided;
  }

  /// Closes the open shift, stores its totals and empties the order list.
  Future<ShiftRecord?> closeShift() async {
    if (_orders.isEmpty) return null;
    final summary = ShiftSummary.from(_orders);
    final record = ShiftRecord(
      index: _shifts.length + 1,
      closedAt: _clock(),
      orderCount: summary.orderCount,
      gross: summary.gross,
      discounts: summary.discounts,
      deliveryFees: summary.deliveryFees,
      net: summary.net,
      byMethod: summary.byMethod,
      itemCount: summary.itemCount,
    );
    _shifts.add(record);
    _orders.clear();
    await _commit();
    return record;
  }

  // --------------------------------------------------------------------- menu

  Future<void> saveItem(MenuItem item) async {
    final index = _items.indexWhere((existing) => existing.id == item.id);
    if (index == -1) {
      _items.add(item);
    } else {
      _items[index] = item;
    }
    await _commit();
  }

  Future<void> deleteItem(String id) async {
    _items.removeWhere((item) => item.id == id);
    await _commit();
  }

  Future<void> toggleItemAvailability(String id) async {
    final index = _items.indexWhere((item) => item.id == id);
    if (index == -1) return;
    _items[index] = _items[index].copyWith(available: !_items[index].available);
    await _commit();
  }

  Future<void> saveCategory(MenuCategory category) async {
    final index = _categories.indexWhere((existing) => existing.id == category.id);
    if (index == -1) {
      _categories.add(category.copyWith(sortOrder: _categories.length));
    } else {
      _categories[index] = category;
    }
    await _commit();
  }

  Future<void> deleteCategory(String id) async {
    if (itemsOf(id).isNotEmpty) return;
    _categories.removeWhere((category) => category.id == id);
    await _commit();
  }

  // ------------------------------------------------------------------- zones

  Future<void> saveZone(DeliveryZone zone) async {
    final index = _zones.indexWhere((existing) => existing.id == zone.id);
    if (index == -1) {
      _zones.add(zone);
    } else {
      _zones[index] = zone;
    }
    await _commit();
  }

  Future<void> deleteZone(String id) async {
    _zones.removeWhere((zone) => zone.id == id);
    await _commit();
  }

  // ------------------------------------------------------------------- promos

  Future<void> savePromo(PromoCode promo) async {
    final index = _promos.indexWhere(
        (existing) => existing.code.toUpperCase() == promo.code.toUpperCase());
    if (index == -1) {
      _promos.add(promo);
    } else {
      _promos[index] = promo;
    }
    await _commit();
  }

  Future<void> deletePromo(String code) async {
    _promos.removeWhere((promo) => promo.code.toUpperCase() == code.toUpperCase());
    await _commit();
  }

  // ---------------------------------------------------------------- settings

  Future<void> updateSettings({String? restaurantName, String? restaurantPhone, String? managerPin}) async {
    if (restaurantName != null && restaurantName.trim().isNotEmpty) {
      _restaurantName = restaurantName.trim();
    }
    if (restaurantPhone != null) {
      _restaurantPhone = restaurantPhone.trim();
    }
    if (managerPin != null && managerPin.length >= 4) {
      _managerPin = managerPin;
    }
    await _commit();
  }

  Future<void> resetToSeed() async {
    _seed();
    await _commit();
  }

  static String newId(String prefix) =>
      '$prefix-${DateTime.now().microsecondsSinceEpoch}';
}
