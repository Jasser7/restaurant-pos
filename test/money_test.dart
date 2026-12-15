import 'package:flutter_test/flutter_test.dart';
import 'package:restaurant_pos/core/money.dart';

void main() {
  group('Money.format', () {
    test('formats piastres as pounds with two decimals', () {
      expect(Money.format(123456), '1,234.56 ج.م');
      expect(Money.format(1000), '10.00 ج.م');
      expect(Money.format(5), '0.05 ج.م');
    });

    test('groups thousands', () {
      expect(Money.format(123456789, withCurrency: false), '1,234,567.89');
    });

    test('handles negatives', () {
      expect(Money.format(-1500, withCurrency: false), '-15.00');
    });
  });

  group('Money.parse', () {
    test('accepts whole pounds and decimals', () {
      expect(Money.parse('12'), 1200);
      expect(Money.parse('12.5'), 1250);
      expect(Money.parse('12.50'), 1250);
      expect(Money.parse(' 7,25 '), 725);
    });

    test('rejects nonsense', () {
      expect(Money.parse(''), isNull);
      expect(Money.parse('abc'), isNull);
      expect(Money.parse('-4'), isNull);
      expect(Money.parse('1.234'), isNull);
    });

    test('round trips through plain', () {
      expect(Money.parse(Money.plain(999)), 999);
    });
  });
}
