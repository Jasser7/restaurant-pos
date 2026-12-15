import 'package:flutter/foundation.dart';

import '../data/models.dart';
import '../domain/cart.dart';
import '../domain/pricing.dart';

/// Screen state for the till: the cart, the chosen order type, the delivery
/// zone and the discount being applied.
class PosController extends ChangeNotifier {
  PosController({Cart? cart}) : _cart = cart ?? Cart();

  final Cart _cart;
  OrderType _type = OrderType.takeaway;
  DeliveryZone? _zone;
  Discount _discount = const Discount.none();
  String _note = '';

  List<OrderLine> get lines => _cart.lines;
  bool get isEmpty => _cart.isEmpty;
  int get itemCount => _cart.itemCount;
  OrderType get type => _type;
  DeliveryZone? get zone => _zone;
  Discount get discount => _discount;
  String get note => _note;

  int get deliveryFee => _type == OrderType.delivery ? (_zone?.fee ?? 0) : 0;

  PriceBreakdown get breakdown =>
      Pricing.price(lines: _cart.lines, discount: _discount, deliveryFee: deliveryFee);

  void addItem(MenuItem item) {
    if (!item.available) return;
    _cart.add(item);
    notifyListeners();
  }

  void increment(String itemId) {
    _cart.increment(itemId);
    notifyListeners();
  }

  void decrement(String itemId) {
    _cart.decrement(itemId);
    notifyListeners();
  }

  void removeLine(String itemId) {
    _cart.remove(itemId);
    notifyListeners();
  }

  void setType(OrderType type) {
    _type = type;
    if (type != OrderType.delivery) _zone = null;
    notifyListeners();
  }

  void setZone(DeliveryZone? zone) {
    _zone = zone;
    if (zone != null) _type = OrderType.delivery;
    notifyListeners();
  }

  void setNote(String note) {
    _note = note;
    notifyListeners();
  }

  void applyDiscount(Discount discount) {
    _discount = discount;
    notifyListeners();
  }

  void clearDiscount() {
    _discount = const Discount.none();
    notifyListeners();
  }

  /// Returns false when the code is unknown or inactive.
  bool applyPromo(String code, Iterable<PromoCode> promos) {
    final resolved = Discount.fromPromo(code, promos);
    if (resolved == null) return false;
    _discount = resolved;
    notifyListeners();
    return true;
  }

  void clear() {
    _cart.clear();
    _discount = const Discount.none();
    _note = '';
    _type = OrderType.takeaway;
    _zone = null;
    notifyListeners();
  }
}
