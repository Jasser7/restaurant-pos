import '../data/models.dart';

/// The cart a cashier is currently building. Kept separate from the persisted
/// state: an unfinished cart is not an order yet.
class Cart {
  Cart();

  final Map<String, OrderLine> _lines = <String, OrderLine>{};

  List<OrderLine> get lines => _lines.values.toList(growable: false);

  bool get isEmpty => _lines.isEmpty;

  int get itemCount => _lines.values.fold(0, (sum, line) => sum + line.quantity);

  void add(MenuItem item, {int quantity = 1}) {
    final existing = _lines[item.id];
    if (existing == null) {
      _lines[item.id] = OrderLine(
        itemId: item.id,
        name: item.name,
        unitPrice: item.price,
        quantity: quantity,
      );
    } else {
      _lines[item.id] = existing.copyWith(quantity: existing.quantity + quantity);
    }
  }

  void setQuantity(String itemId, int quantity) {
    final existing = _lines[itemId];
    if (existing == null) return;
    if (quantity <= 0) {
      _lines.remove(itemId);
    } else {
      _lines[itemId] = existing.copyWith(quantity: quantity);
    }
  }

  void increment(String itemId) {
    final existing = _lines[itemId];
    if (existing != null) setQuantity(itemId, existing.quantity + 1);
  }

  void decrement(String itemId) {
    final existing = _lines[itemId];
    if (existing != null) setQuantity(itemId, existing.quantity - 1);
  }

  void remove(String itemId) => _lines.remove(itemId);

  void clear() => _lines.clear();

  int quantityOf(String itemId) => _lines[itemId]?.quantity ?? 0;
}
