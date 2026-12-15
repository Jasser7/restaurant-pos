import 'package:flutter_test/flutter_test.dart';
import 'package:restaurant_pos/data/models.dart';
import 'package:restaurant_pos/domain/cart.dart';

MenuItem item(String id, String name, int price) =>
    MenuItem(id: id, categoryId: 'cat', name: name, price: price);

void main() {
  test('adding the same item twice merges quantities', () {
    final cart = Cart();
    cart.add(item('a', 'كباب', 18000));
    cart.add(item('a', 'كباب', 18000));
    cart.add(item('b', 'شاي', 1000));
    expect(cart.lines.length, 2);
    expect(cart.quantityOf('a'), 2);
    expect(cart.itemCount, 3);
  });

  test('decrement removes a line when it reaches zero', () {
    final cart = Cart()..add(item('a', 'كباب', 18000));
    cart.decrement('a');
    expect(cart.isEmpty, isTrue);
  });

  test('setQuantity to zero removes the line', () {
    final cart = Cart()..add(item('a', 'كباب', 18000), quantity: 3);
    cart.setQuantity('a', 0);
    expect(cart.lines, isEmpty);
  });

  test('clear empties the cart', () {
    final cart = Cart()..add(item('a', 'كباب', 18000));
    cart.clear();
    expect(cart.isEmpty, isTrue);
    expect(cart.itemCount, 0);
  });
}
